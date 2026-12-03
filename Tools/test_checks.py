#!/usr/bin/env python3
"""Unit tests for Tools/check-doc-links.py and Tools/check-sensitive.py, and the
build configuration contract they cannot see."""

from __future__ import annotations

import contextlib
import importlib.util
import io
import re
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


if __name__ == "__main__":
    unittest.main()
