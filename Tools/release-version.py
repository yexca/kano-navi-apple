#!/usr/bin/env python3
"""Prints the release version: the one MARKETING_VERSION that every target of
KanoNavi.xcodeproj carries.

Usage: python3 Tools/release-version.py [tag]

Given a tag such as v0.1.0, it fails unless the tag is `v` followed by that
version. The Release workflow and Tools/package-release.sh both read the
version here.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
PROJECT_FILE = REPO_ROOT / "KanoNavi.xcodeproj" / "project.pbxproj"

VERSION_LINE = re.compile(r"^\s*MARKETING_VERSION = (.+);$", re.MULTILINE)


def release_version(project_text: str, tag: str | None = None) -> str:
    """Returns the project's single MARKETING_VERSION, checked against `tag`.

    Raises ValueError when the project holds none, its targets disagree, or
    the tag does not name the version.
    """
    versions = sorted(set(VERSION_LINE.findall(project_text)))
    if not versions:
        raise ValueError("no MARKETING_VERSION in the project")
    if len(versions) > 1:
        raise ValueError(f"targets disagree on MARKETING_VERSION: {', '.join(versions)}")
    version = versions[0]
    if tag is not None and tag != f"v{version}":
        raise ValueError(f"tag {tag} does not match MARKETING_VERSION {version}")
    return version


def main(argv: list[str]) -> int:
    if len(argv) > 1:
        print("usage: python3 Tools/release-version.py [tag]", file=sys.stderr)
        return 2
    try:
        version = release_version(PROJECT_FILE.read_text(encoding="utf-8"), argv[0] if argv else None)
    except ValueError as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    print(version)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
