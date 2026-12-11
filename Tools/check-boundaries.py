#!/usr/bin/env python3
"""Check the code boundaries that AGENTS.md states, so a change that crosses one
fails here instead of relying on a reader to remember the rule."""

from __future__ import annotations

import json
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

REPOSITORY_ROOT = Path(__file__).resolve().parent.parent
BOUNDARY_ALLOWLIST_FILE = "Tools/boundary-allowlist.json"

CORE_SOURCES = "Packages/KanoNaviKit/Sources/KanoNaviCore/"
COMPONENTS_SOURCES = "Packages/KanoNaviKit/Sources/KanoNaviComponents/"
PLATFORM_HELPERS = "KanoNavi/Shared/Platform/"
SCREEN_SOURCES = ("KanoNavi/", "KanoNaviWidgets/")

# KanoNaviCore is Foundation-only, so the app, the widgets, and `swift test` on
# the host all share it.
CORE_ALLOWED_IMPORTS = {"Foundation", "FoundationNetworking", "Observation", "Synchronization"}
# KanoNaviComponents is shared SwiftUI for the app and the widgets.
COMPONENTS_FORBIDDEN_IMPORTS = {"UIKit", "AppKit"}

IMPORT_RE = re.compile(
    r"^\s*(?:@[\w()]+\s+)*import\s+(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?(\w+)"
)
PLATFORM_CHECK_RE = re.compile(r"^\s*#(?:if|elseif)\b.*\b(?:os|canImport|targetEnvironment)\(")
UNSAFE_ESCAPE_RE = re.compile(r"@unchecked\s+Sendable|nonisolated\(unsafe\)|@preconcurrency\b")
ATS_KEY = "NSAppTransportSecurity"
ATS_FILE_SUFFIXES = (".plist", ".pbxproj", ".xcconfig", ".entitlements")
REMOTE_PACKAGE_KEY = "XCRemoteSwiftPackageReference"
PACKAGE_DEPENDENCY_RE = re.compile(r"\.package\s*\(")


@dataclass(frozen=True)
class BoundaryFinding:
    file: str
    line: int | None
    kind: str


def normalize_path(file: str) -> str:
    return file.replace("\\", "/")


def repository_files(root: Path = REPOSITORY_ROOT) -> list[str]:
    result = subprocess.run(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard", "-z"],
        cwd=root,
        capture_output=True,
        check=False,
    )
    if result.returncode == 0:
        return sorted(
            normalize_path(item) for item in result.stdout.decode("utf-8").split("\0") if item
        )
    return sorted(
        normalize_path(str(path.relative_to(root)))
        for path in root.rglob("*")
        if path.is_file() and ".git" not in path.relative_to(root).parts
    )


def parse_boundary_allowlist(contents: str) -> dict[str, int]:
    """Maps each file that may keep platform checks outside the platform
    helpers to the number of checks it may keep."""
    data = json.loads(contents)
    if not isinstance(data, dict) or data.get("version") != 1:
        raise ValueError(f"{BOUNDARY_ALLOWLIST_FILE} must be an object with version 1")
    entries = data.get("platformChecks")
    if not isinstance(entries, list):
        raise ValueError(f"{BOUNDARY_ALLOWLIST_FILE} needs a platformChecks list")
    allowed: dict[str, int] = {}
    for entry in entries:
        if not isinstance(entry, dict):
            raise ValueError(f"{BOUNDARY_ALLOWLIST_FILE}: each platformChecks entry is an object")
        file = entry.get("file")
        count = entry.get("count")
        reason = entry.get("reason")
        if not isinstance(file, str) or not file:
            raise ValueError(f"{BOUNDARY_ALLOWLIST_FILE}: an entry has no file")
        if not isinstance(count, int) or isinstance(count, bool) or count < 1:
            raise ValueError(f"{BOUNDARY_ALLOWLIST_FILE}: {file} needs a positive count")
        if not isinstance(reason, str) or not reason.strip():
            raise ValueError(f"{BOUNDARY_ALLOWLIST_FILE}: {file} needs a reason")
        if file in allowed:
            raise ValueError(f"{BOUNDARY_ALLOWLIST_FILE}: {file} is listed twice")
        allowed[file] = count
    return allowed


def is_screen_source(file: str) -> bool:
    return (
        file.endswith(".swift")
        and file.startswith(SCREEN_SOURCES)
        and not file.startswith(PLATFORM_HELPERS)
    )


def check_imports(file: str, lines: list[str], findings: list[BoundaryFinding]) -> None:
    if not file.endswith(".swift"):
        return
    for line_no, text in enumerate(lines, start=1):
        match = IMPORT_RE.match(text)
        if not match:
            continue
        module = match.group(1)
        if file.startswith(CORE_SOURCES) and module not in CORE_ALLOWED_IMPORTS:
            findings.append(
                BoundaryFinding(
                    file,
                    line_no,
                    f"KanoNaviCore imports {module}; it stays Foundation-only "
                    "(move UI code to KanoNaviComponents or the app)",
                )
            )
        if file.startswith(COMPONENTS_SOURCES) and module in COMPONENTS_FORBIDDEN_IMPORTS:
            findings.append(
                BoundaryFinding(
                    file,
                    line_no,
                    f"KanoNaviComponents imports {module}; it stays SwiftUI-only "
                    "so the widgets can share it",
                )
            )


def has_reason_comment(lines: list[str], index: int) -> bool:
    """True when the line at `index` carries a `//` comment, or the nearest
    non-blank line above it is a comment."""
    if "//" in lines[index]:
        return True
    for previous in reversed(lines[:index]):
        stripped = previous.strip()
        if not stripped or stripped.startswith("@"):
            continue
        return stripped.startswith("//")
    return False


def check_unsafe_escapes(file: str, lines: list[str], findings: list[BoundaryFinding]) -> None:
    if not file.endswith(".swift"):
        return
    for index, text in enumerate(lines):
        match = UNSAFE_ESCAPE_RE.search(text)
        if match and not has_reason_comment(lines, index):
            findings.append(
                BoundaryFinding(
                    file,
                    index + 1,
                    f"{match.group(0)} without a comment saying why it is safe "
                    "(fix the warning at its source, or explain on the line above)",
                )
            )


def check_ats(file: str, lines: list[str], findings: list[BoundaryFinding]) -> None:
    if not file.endswith(ATS_FILE_SUFFIXES):
        return
    for line_no, text in enumerate(lines, start=1):
        if ATS_KEY in text:
            findings.append(
                BoundaryFinding(
                    file, line_no, "App Transport Security exception; the app uses HTTPS only"
                )
            )


def check_dependencies(file: str, lines: list[str], findings: list[BoundaryFinding]) -> None:
    for line_no, text in enumerate(lines, start=1):
        if file.endswith(".pbxproj") and REMOTE_PACKAGE_KEY in text:
            findings.append(
                BoundaryFinding(
                    file,
                    line_no,
                    "remote Swift package; add no third-party dependency without an explicit request",
                )
            )
            return
        if file.endswith("Package.swift") and PACKAGE_DEPENDENCY_RE.search(text):
            findings.append(
                BoundaryFinding(
                    file,
                    line_no,
                    "package dependency; add no third-party dependency without an explicit request",
                )
            )


def count_platform_checks(lines: list[str]) -> int:
    return sum(1 for text in lines if PLATFORM_CHECK_RE.match(text))


def check_platform_counts(
    counts: dict[str, int], allowed: dict[str, int], findings: list[BoundaryFinding]
) -> None:
    for file, count in sorted(counts.items()):
        limit = allowed.get(file, 0)
        if count > limit:
            findings.append(
                BoundaryFinding(
                    file,
                    None,
                    f"{count} platform check(s), {limit} allowed; put the platform difference in a "
                    f"helper under {PLATFORM_HELPERS}",
                )
            )
        elif count < limit:
            findings.append(
                BoundaryFinding(
                    file,
                    None,
                    f"{count} platform check(s) but {BOUNDARY_ALLOWLIST_FILE} allows {limit}; "
                    "lower the count (or remove the entry at 0) so the list keeps shrinking",
                )
            )
    for file in sorted(set(allowed) - set(counts)):
        findings.append(
            BoundaryFinding(
                file,
                None,
                f"listed in {BOUNDARY_ALLOWLIST_FILE} but has no platform checks; remove the entry",
            )
        )


def read_text_file(path: Path) -> str | None:
    if path.is_symlink() or not path.is_file():
        return None
    raw = path.read_bytes()
    if b"\x00" in raw:
        return None
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError:
        return None


def run_boundary_check(root: Path = REPOSITORY_ROOT) -> int:
    allowed = parse_boundary_allowlist(
        (root / BOUNDARY_ALLOWLIST_FILE).read_text(encoding="utf-8")
    )
    findings: list[BoundaryFinding] = []
    platform_counts: dict[str, int] = {}
    scanned = 0

    for file in repository_files(root):
        if not file.endswith((".swift", *ATS_FILE_SUFFIXES)):
            continue
        contents = read_text_file(root / file)
        if contents is None:
            continue
        scanned += 1
        lines = contents.splitlines()
        check_imports(file, lines, findings)
        check_unsafe_escapes(file, lines, findings)
        check_ats(file, lines, findings)
        check_dependencies(file, lines, findings)
        if is_screen_source(file):
            count = count_platform_checks(lines)
            if count:
                platform_counts[file] = count

    check_platform_counts(platform_counts, allowed, findings)

    if findings:
        print(f"Boundary check found {len(findings)} item(s):", file=sys.stderr)
        for finding in findings:
            location = finding.file if finding.line is None else f"{finding.file}:{finding.line}"
            print(f"- {location}: {finding.kind}", file=sys.stderr)
        return 1

    print(f"Boundary check passed ({scanned} file(s)).")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(run_boundary_check())
    except Exception as exc:
        print(exc, file=sys.stderr)
        sys.exit(2)
