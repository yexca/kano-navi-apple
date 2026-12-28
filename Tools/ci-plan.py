#!/usr/bin/env python3
"""Decides whether a CI run needs the iOS and macOS jobs.

Usage: python3 Tools/ci-plan.py

A pull request that changes only documentation skips them; every other run,
and every full-tier run, needs them. The workflow passes the event in
GITHUB_EVENT_NAME and the pull request's base commit in CI_BASE_SHA, and reads
`apple=true` or `apple=false` from the file GITHUB_OUTPUT names. See
docs/development/testing.md#continuous-integration.
"""

from __future__ import annotations

import os
import subprocess
import sys

# Folders whose files the app, the widgets, their tests, or the package build
# or bundle: a Markdown file there can be a resource, so it is not docs-only.
# An AGENTS.md guide in them is excluded from every target.
BUILT_FOLDERS = (
    "KanoNavi/",
    "KanoNaviWidgets/",
    "KanoNaviTests/",
    "KanoNaviWidgetsTests/",
    "KanoNaviUITests/",
    "Packages/KanoNaviKit/Sources/",
    "Packages/KanoNaviKit/Tests/",
)


def is_documentation(path: str) -> bool:
    if path.startswith("docs/"):
        return True
    if not path.endswith(".md"):
        return False
    return not path.startswith(BUILT_FOLDERS) or path.rsplit("/", 1)[-1] == "AGENTS.md"


def needs_apple_jobs(event: str, changed_paths: list[str]) -> bool:
    """Only a pull request whose every changed path is documentation skips
    the iOS and macOS jobs; an empty or unknown change runs them."""
    if event != "pull_request" or not changed_paths:
        return True
    return not all(is_documentation(path) for path in changed_paths)


def changed_paths(base: str, repo: str = ".") -> list[str]:
    """Every path that differs from `base`; a moved file counts under both its
    old and its new path, so moving a source into docs/ is not docs-only."""
    diff = subprocess.run(
        ["git", "-C", repo, "diff", "--no-renames", "--name-only", base, "HEAD"],
        check=True,
        capture_output=True,
        text=True,
    )
    return [line for line in diff.stdout.splitlines() if line]


def main() -> int:
    event = os.environ.get("GITHUB_EVENT_NAME", "")
    base = os.environ.get("CI_BASE_SHA", "")
    paths = changed_paths(base) if event == "pull_request" and base else []
    apple = needs_apple_jobs(event, paths)
    print(f"{event or 'local'} run, {len(paths)} changed path(s): iOS and macOS jobs {'run' if apple else 'skip'}")
    output = os.environ.get("GITHUB_OUTPUT")
    if output:
        with open(output, "a", encoding="utf-8") as file:
            file.write(f"apple={'true' if apple else 'false'}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
