# Documentation Agent Guide

The root [`AGENTS.md`](../AGENTS.md) invariants apply here. This guide covers
`docs/`, `README.md`, `SECURITY.md`, the package and tool READMEs, and the
`AGENTS.md` guides. Where each topic belongs is in
[Documentation Rules](README.md#documentation-rules).

## Writing Rules

Docs describe the current application and its current decisions, not how it got
there.

- Write in present tense. Do not narrate change: no "previously", "no longer",
  "now", "as before", "was removed", "retired", "migration phase", version-dated
  asides, PR/issue/commit references, or before/after comparisons.
- When behavior changes, rewrite the affected section as if it had always been
  this way instead of appending a paragraph. Search for and remove every
  statement the change contradicts across architecture, user, and development
  pages.
- Reference docs contain no TODOs, plans, roadmaps, or dated measurement logs.
- State each rule or fact in one place and link to it instead of restating it.
  Keep one topic per architecture document; add a new document to its index
  rather than growing an unrelated one. Split a document that grows past about
  15K characters into an index and topic pages, as
  [Board and timelines](architecture/board-and-timelines.md) is.
- The [User guide](user/index.md) and `README.md` describe features as
  visitors see them without file paths, endpoints, or internal symbols. When
  visitor-visible behavior changes, update the matching user page.
- History belongs only in `history/` (release notes, with pending changes in
  `unreleased.md`). Follow
  [Release Notes](development/commit-and-release.md#release-notes).
- Documentation, including `README.md`, is English only.

## Agent Guides

- The root `AGENTS.md` holds only invariants, validation, and handoff rules,
  plus the table that routes each path to its guide. Area rules go in the
  `AGENTS.md` of that directory; detail and rationale go in a doc page that the
  guide links to.
- Prefer a check in `Tools/` over a new guide line when a rule can be checked.
- A new `AGENTS.md` inside a folder Xcode synchronizes needs a membership
  exception in `KanoNavi.xcodeproj`, as `KanoNavi/AGENTS.md` has, so it is not
  copied into the app.

## Validation

Run `make docs-check` after changing links; it checks that each linked file
exists but not the `#anchor`, so check anchors by hand.
