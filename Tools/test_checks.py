#!/usr/bin/env python3
"""Unit tests for Tools/check-doc-links.py, Tools/check-sensitive.py,
Tools/check-boundaries.py, Tools/release-version.py, and Tools/ci-plan.py,
and the build configuration contract they cannot see."""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
REPO_ROOT = TOOLS_DIR.parent


def load_module(name: str, path: Path):
    spec = importlib.util.spec_from_file_location(name, path)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    import sys

    sys.modules[name] = module
    spec.loader.exec_module(module)
    return module


check_doc_links = load_module("check_doc_links", TOOLS_DIR / "check-doc-links.py")
check_sensitive = load_module("check_sensitive", TOOLS_DIR / "check-sensitive.py")
check_boundaries = load_module("check_boundaries", TOOLS_DIR / "check-boundaries.py")
release_version = load_module("release_version", TOOLS_DIR / "release-version.py")
ci_plan = load_module("ci_plan", TOOLS_DIR / "ci-plan.py")


class DocLinksTests(unittest.TestCase):
    def test_passes_when_links_exist(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / "README.md").write_text("[Guide](docs/guide.md)\n", encoding="utf-8")
            (root / "docs" / "guide.md").write_text("[Home](../README.md#top)\n", encoding="utf-8")
            self.assertEqual(check_doc_links.check_markdown_links(root), 0)

    def test_fails_when_target_is_missing(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "docs").mkdir()
            (root / "README.md").write_text("[Missing](docs/missing.md)\n", encoding="utf-8")
            self.assertEqual(check_doc_links.check_markdown_links(root), 1)


class SensitiveCheckTests(unittest.TestCase):
    def test_parse_allowlist_validates_schema(self) -> None:
        hosts = check_sensitive.parse_privacy_allowlist(
            '{"version": 1, "hosts": [{"host": "kano.fans", "reason": "Public API"}]}'
        )
        self.assertEqual(hosts["kano.fans"], "Public API")

        with self.assertRaises(ValueError):
            check_sensitive.parse_privacy_allowlist('{"version": 2, "hosts": []}')

        with self.assertRaises(ValueError):
            check_sensitive.parse_privacy_allowlist(
                '{"version": 1, "hosts": [{"host": "https://kano.fans", "reason": "Bad"}]}'
            )

    def test_scan_line_flags_sensitive_values_and_allows_reserved(self) -> None:
        approved = {"kano.fans": "API"}

        findings: list = []
        check_sensitive.scan_line("a.swift", 1, 'let u = "https://api.example.com/v1"', findings, approved)
        check_sensitive.scan_line("a.swift", 2, 'let u = "https://kano.fans/api/health"', findings, approved)
        check_sensitive.scan_line("a.swift", 3, 'let token = "<REDACTED>"', findings, approved)
        self.assertEqual(findings, [])

        bad: list = []
        private_path = "".join(["/", "Users", "/alice/secret"])
        unknown_url = "".join(["https", "://private.fan/endpoint"])
        key_name = "".join(["api", "Key"])
        bad_ip = ".".join(["8", "8", "8", "8"])
        check_sensitive.scan_line("a.swift", 1, f'let p = "{private_path}"', bad, approved)
        check_sensitive.scan_line("a.swift", 2, f'let u = "{unknown_url}"', bad, approved)
        check_sensitive.scan_line("a.swift", 3, f'let {key_name} = "abcd1234efgh5678"', bad, approved)
        check_sensitive.scan_line("a.swift", 4, 'let ip = "198.51.100.42"', bad, approved)
        check_sensitive.scan_line("a.swift", 5, f'let ip = "{bad_ip}"', bad, approved)
        kinds = [item.kind for item in bad]
        self.assertEqual(
            kinds,
            [
                "private local path",
                "non-approved service URL",
                "literal value assigned to a sensitive key",
                "non-documentation IPv4 address",
            ],
        )

    def test_scan_line_reads_hosts_spelled_the_xcconfig_way(self) -> None:
        # `//` starts an xcconfig comment, so a setting writes `https:/$()/example.com`.
        approved = {"kano.fans": "API"}
        separator = "".join([":/", "$()", "/"])

        allowed: list = []
        check_sensitive.scan_line("Base.xcconfig", 1, f"API = https{separator}kano.fans", allowed, approved)
        check_sensitive.scan_line("Base.xcconfig", 2, f"API = https{separator}localhost:8443", allowed, approved)
        self.assertEqual(allowed, [])

        unknown: list = []
        check_sensitive.scan_line("Base.xcconfig", 1, f"API = https{separator}private.fan", unknown, approved)
        self.assertEqual([item.kind for item in unknown], ["non-approved service URL"])

    def test_scan_line_reads_websocket_hosts(self) -> None:
        approved = {"kano.fans": "API"}

        allowed: list = []
        check_sensitive.scan_line("a.swift", 1, 'let u = "wss://kano.fans/socket"', allowed, approved)
        check_sensitive.scan_line("a.swift", 2, 'let u = "ws://localhost:8080/socket"', allowed, approved)
        self.assertEqual(allowed, [])

        unknown: list = []
        for line_no, scheme in enumerate(["wss", "ws", "WSS"], start=1):
            url = "".join([scheme, "://private.fan/socket"])
            check_sensitive.scan_line("a.swift", line_no, f'let u = "{url}"', unknown, approved)
        self.assertEqual([item.line for item in unknown], [1, 2, 3])
        self.assertEqual({item.kind for item in unknown}, {"non-approved service URL"})

    def test_run_sensitive_check_scans_every_line_of_every_file(self) -> None:
        unknown_url = "".join(["https", "://private.fan/endpoint"])
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "Tools").mkdir()
            (root / "Tools" / "privacy-allowlist.json").write_text(
                '{"version": 1, "hosts": []}', encoding="utf-8"
            )
            (root / "Clean.swift").write_text('let u = "https://example.com"\n', encoding="utf-8")
            (root / "Leak.swift").write_text(f'// first line\nlet u = "{unknown_url}"\n', encoding="utf-8")

            files = check_sensitive.repository_files(root)
            stderr = io.StringIO()
            stdout = io.StringIO()
            with contextlib.redirect_stderr(stderr), contextlib.redirect_stdout(stdout):
                status = check_sensitive.run_sensitive_check(root)

        self.assertIn("Leak.swift", files)
        self.assertEqual(status, 1)
        self.assertIn("- Leak.swift:2: non-approved service URL", stderr.getvalue())
        self.assertNotIn("Clean.swift", stderr.getvalue())

    def test_sensitive_paths(self) -> None:
        self.assertTrue(check_sensitive.is_sensitive_path("Config/Local.xcconfig"))
        self.assertTrue(check_sensitive.is_sensitive_path("certs/dev.p12"))
        self.assertTrue(check_sensitive.is_sensitive_path(".env.local"))
        self.assertFalse(check_sensitive.is_sensitive_path(".env.example"))
        self.assertFalse(check_sensitive.is_sensitive_path("Config/Base.xcconfig"))


def write_files(root: Path, files: dict[str, str]) -> None:
    for name, contents in files.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(contents, encoding="utf-8")


def boundary_findings(files: dict[str, str], allowlist: list[dict] | None = None) -> tuple[int, str]:
    """Runs the boundary check over `files` in a scratch repository and returns
    its status and error output."""
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        write_files(root, files)
        write_files(
            root,
            {
                "Tools/boundary-allowlist.json": json.dumps(
                    {"version": 1, "platformChecks": allowlist or []}
                )
            },
        )
        stderr = io.StringIO()
        with contextlib.redirect_stderr(stderr), contextlib.redirect_stdout(io.StringIO()):
            status = check_boundaries.run_boundary_check(root)
    return status, stderr.getvalue()


CORE = "Packages/KanoNaviKit/Sources/KanoNaviCore/"
COMPONENTS = "Packages/KanoNaviKit/Sources/KanoNaviComponents/"


class BoundaryCheckTests(unittest.TestCase):
    def test_passes_on_clean_sources(self) -> None:
        status, errors = boundary_findings(
            {
                CORE + "Model.swift": "import Foundation\n#if canImport(FoundationNetworking)\n"
                "    import FoundationNetworking\n#endif\n",
                COMPONENTS + "Label.swift": "import KanoNaviCore\nimport SwiftUI\n",
                "KanoNavi/Shared/Platform/Pasteboard.swift": "#if os(iOS)\n    import UIKit\n#endif\n",
                "KanoNavi/Now/NowView.swift": "import SwiftUI\n",
            }
        )
        self.assertEqual(status, 0, errors)

    def test_core_stays_foundation_only(self) -> None:
        status, errors = boundary_findings(
            {CORE + "View.swift": "import Foundation\n@preconcurrency import SwiftUI\n// ok\n"}
        )
        self.assertEqual(status, 1)
        self.assertIn(CORE + "View.swift:2: KanoNaviCore imports SwiftUI", errors)

    def test_components_import_no_uikit_or_appkit(self) -> None:
        status, errors = boundary_findings(
            {COMPONENTS + "Font.swift": "import SwiftUI\n#if os(iOS)\n    import UIKit\n#endif\n"}
        )
        self.assertEqual(status, 1)
        self.assertIn(COMPONENTS + "Font.swift:3: KanoNaviComponents imports UIKit", errors)

    def test_unsafe_escapes_need_a_reason(self) -> None:
        status, errors = boundary_findings(
            {
                "KanoNavi/A.swift": "final class A: @unchecked Sendable {}\n",
                "KanoNavi/B.swift": "// The lock guards every access.\nfinal class B: @unchecked Sendable {}\n",
                "KanoNavi/C.swift": "nonisolated(unsafe) var c = 0  // Set once before launch.\n",
                "KanoNavi/D.swift": "@preconcurrency import AVFoundation\n",
            }
        )
        self.assertEqual(status, 1)
        self.assertIn("KanoNavi/A.swift:1: @unchecked Sendable without a comment", errors)
        self.assertIn("KanoNavi/D.swift:1: @preconcurrency without a comment", errors)
        self.assertNotIn("B.swift", errors)
        self.assertNotIn("C.swift", errors)

    def test_rejects_ats_exceptions_and_dependencies(self) -> None:
        status, errors = boundary_findings(
            {
                "KanoNavi/Info.plist": "<key>NSAppTransportSecurity</key>\n",
                "KanoNavi.xcodeproj/project.pbxproj": "/* Begin XCRemoteSwiftPackageReference section */\n",
                "Packages/KanoNaviKit/Package.swift": 'dependencies: [.package(url: "https://example.com/x")]\n',
            }
        )
        self.assertEqual(status, 1)
        self.assertIn("KanoNavi/Info.plist:1: App Transport Security exception", errors)
        self.assertIn("project.pbxproj:1: remote Swift package", errors)
        self.assertIn("Package.swift:1: package dependency", errors)

    def test_platform_checks_outside_helpers_follow_the_allowlist(self) -> None:
        screen = "KanoNavi/Now/NowView.swift"
        two_checks = "#if os(iOS)\n#elseif os(macOS)\n#endif\n"
        entry = {"file": screen, "count": 2, "reason": "Example."}

        status, errors = boundary_findings({screen: two_checks})
        self.assertEqual(status, 1)
        self.assertIn(f"{screen}: 2 platform check(s), 0 allowed", errors)

        status, errors = boundary_findings({screen: two_checks}, [entry])
        self.assertEqual(status, 0, errors)

        status, errors = boundary_findings({screen: "#if os(iOS)\n#endif\n"}, [entry])
        self.assertEqual(status, 1)
        self.assertIn("lower the count", errors)

        status, errors = boundary_findings({screen: "import SwiftUI\n"}, [entry])
        self.assertEqual(status, 1)
        self.assertIn("remove the entry", errors)

    def test_allowlist_validates_schema(self) -> None:
        with self.assertRaises(ValueError):
            check_boundaries.parse_boundary_allowlist('{"version": 2, "platformChecks": []}')
        with self.assertRaises(ValueError):
            check_boundaries.parse_boundary_allowlist(
                '{"version": 1, "platformChecks": [{"file": "a.swift", "count": 1, "reason": ""}]}'
            )
        with self.assertRaises(ValueError):
            check_boundaries.parse_boundary_allowlist(
                '{"version": 1, "platformChecks": [{"file": "a.swift", "count": 0, "reason": "x"}]}'
            )



def xcconfig_closure(path: Path) -> set[str]:
    """Names of the xcconfig files `path` reads, itself included, following
    `#include` and `#include?` whether or not the included file exists."""
    seen: set[str] = set()
    pending = [path]
    while pending:
        current = pending.pop()
        if current.name in seen:
            continue
        seen.add(current.name)
        if not current.exists():
            continue
        for match in re.finditer(r'^#include\??\s+"([^"]+)"', current.read_text(encoding="utf-8"), re.M):
            pending.append(current.parent / match.group(1))
    return seen


def configurations_reading(root: Path, xcconfig: str) -> set[str]:
    """Names of the project's build configurations whose base configuration
    file reads `xcconfig`."""
    project = (root / "KanoNavi.xcodeproj" / "project.pbxproj").read_text(encoding="utf-8")
    references = dict(
        re.findall(r"(\w+) /\* [^*]+ \*/ = \{isa = PBXFileReference;[^}]*?path = ([^;]+);", project)
    )
    configurations = re.findall(
        r"isa = XCBuildConfiguration;\s*baseConfigurationReference = (\w+) .*?\bname = (\w+);",
        project,
        re.S,
    )
    return {
        name
        for reference, name in configurations
        if xcconfig in xcconfig_closure(root / "Config" / references[reference])
    }


class BuildConfigurationTests(unittest.TestCase):
    def test_only_debug_reads_the_local_override(self) -> None:
        # A Release or archive build must ship the servers in Base.xcconfig,
        # never this machine's Local.xcconfig.
        self.assertEqual(configurations_reading(REPO_ROOT, "Local.xcconfig"), {"Debug"})
        self.assertEqual(configurations_reading(REPO_ROOT, "Base.xcconfig"), {"Debug", "Release"})


class ReleaseVersionTests(unittest.TestCase):
    PROJECT = (
        "\t\t\t\tCURRENT_PROJECT_VERSION = 3;\n"
        "\t\t\t\tMARKETING_VERSION = 1.2.3;\n"
        "\t\t\t\tMARKETING_VERSION = 1.2.3;\n"
    )

    def test_reads_the_version_and_accepts_its_tag(self) -> None:
        self.assertEqual(release_version.release_version(self.PROJECT), "1.2.3")
        self.assertEqual(release_version.release_version(self.PROJECT, "v1.2.3"), "1.2.3")

    def test_rejects_a_tag_that_names_another_version(self) -> None:
        for tag in ("v1.2.4", "1.2.3", "v1.2.3-beta"):
            with self.subTest(tag=tag), self.assertRaisesRegex(ValueError, "does not match"):
                release_version.release_version(self.PROJECT, tag)

    def test_rejects_targets_that_disagree_or_a_missing_version(self) -> None:
        with self.assertRaisesRegex(ValueError, "disagree"):
            release_version.release_version(self.PROJECT + "\t\t\t\tMARKETING_VERSION = 1.2.4;\n")
        with self.assertRaisesRegex(ValueError, "no MARKETING_VERSION"):
            release_version.release_version("\t\t\t\tCURRENT_PROJECT_VERSION = 3;\n")


class CIPlanTests(unittest.TestCase):
    def test_a_documentation_only_pull_request_skips_the_apple_jobs(self) -> None:
        paths = ["docs/development/testing.md", "docs/assets/screen.png", "README.md", "KanoNavi/AGENTS.md"]
        self.assertFalse(ci_plan.needs_apple_jobs("pull_request", paths))

    def test_a_pull_request_with_any_other_change_runs_them(self) -> None:
        for path in (
            "KanoNavi/App/AppSession.swift",
            "Makefile",
            ".github/workflows/ci.yml",
            "KanoNavi/Resources/Notes.md",
            "Packages/KanoNaviKit/Sources/KanoNaviCore/README.md",
        ):
            with self.subTest(path=path):
                self.assertTrue(ci_plan.needs_apple_jobs("pull_request", ["docs/index.md", path]))

    def test_full_tier_and_unknown_changes_run_them(self) -> None:
        self.assertTrue(ci_plan.needs_apple_jobs("push", ["docs/index.md"]))
        self.assertTrue(ci_plan.needs_apple_jobs("workflow_dispatch", ["docs/index.md"]))
        self.assertTrue(ci_plan.needs_apple_jobs("pull_request", []))

    def test_a_file_moved_into_the_docs_counts_under_its_old_path_too(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)

            def git(*arguments: str) -> str:
                identity = ["-c", "user.name=Test", "-c", "user.email=test@example.com"]
                result = subprocess.run(
                    ["git", "-C", tmp, *identity, "-c", "commit.gpgsign=false", *arguments],
                    check=True,
                    capture_output=True,
                    text=True,
                )
                return result.stdout.strip()

            (root / "KanoNavi").mkdir()
            (root / "docs").mkdir()
            (root / "KanoNavi" / "Notes.md").write_text("A note.\n" * 20, encoding="utf-8")
            git("init", "--quiet")
            git("add", ".")
            git("commit", "--quiet", "--message", "base")
            base = git("rev-parse", "HEAD")
            git("mv", "KanoNavi/Notes.md", "docs/Notes.md")
            git("commit", "--quiet", "--message", "move")

            paths = ci_plan.changed_paths(base, repo=tmp)

        self.assertEqual(sorted(paths), ["KanoNavi/Notes.md", "docs/Notes.md"])
        self.assertTrue(ci_plan.needs_apple_jobs("pull_request", paths))


if __name__ == "__main__":
    unittest.main()
