# Agent Guide

This repository is the iOS, iPadOS, and macOS app for Kano Navi, the
unofficial status board for Kano Mahoro (鹿乃まほろ): SwiftUI app and widgets
over the `KanoNaviKit` Swift package, reading the public API of the
[`kano-navi`](https://github.com/yexca/kano-navi) service. Read `AGENTS.local.md`
at the root when it exists (git-ignored machine-local notes: `kano-navi`
checkout path, simulators, helper agents); keep machine-specific details
there, never in tracked files.

## Where To Read Next

Before changing files under a path, read its guide, then open only the doc
pages it names.

| Path | Guide |
| --- | --- |
| `Packages/KanoNaviKit/` | [`Packages/KanoNaviKit/AGENTS.md`](Packages/KanoNaviKit/AGENTS.md) |
| `KanoNavi/`, `KanoNaviWidgets/` | [`KanoNavi/AGENTS.md`](KanoNavi/AGENTS.md) |
| `KanoNaviTests/`, `KanoNaviWidgetsTests/`, `KanoNaviUITests/` | The guide of the code under test, and [Testing](docs/development/testing.md#test-scope-and-layers) |
| `Config/`, `Tools/`, `.github/` | [Local development](docs/development/local-dev.md), [Secure development](docs/development/security.md), [Boundary check](docs/development/testing.md#boundary-check) |
| `docs/`, `README.md`, any Markdown | [`docs/AGENTS.md`](docs/AGENTS.md) |
| Commits, merges, releases | [Commit and release](docs/development/commit-and-release.md) |

Load the installed Swift skills for their areas (`swiftui-pro`,
`swift-concurrency-pro`, `swift-testing-pro`;
[setup](docs/development/local-dev.md#agent-skills)). These guides win where
they disagree.

## Product Invariants

```text
The app reads the Kano Navi public API. It never fetches X, YouTube, Bilibili,
or model providers itself, and never calls admin or MCP control endpoints.
```

- The `kano-navi`
  [Public API](https://github.com/yexca/kano-navi/blob/main/docs/architecture/public-api.md)
  owns the contract. The server decides and the app renders; when the app
  needs data the API does not offer, change `kano-navi` first.
- A failed request keeps the last good data on screen and shows its status; it
  never blanks the view.
- English is the base locale, plus Japanese and Simplified Chinese. Event
  times display in `Asia/Tokyo` (JST); calendar days are Japan dates.
- Kano Navi is an independent fan project. Do not use official branding or
  imply affiliation.

## Security and Privacy

- The app talks only to the selected Kano Navi server and the media it names,
  over HTTPS, with no App Transport Security exceptions. External links open
  via `openURL` only. Details: [Secure development](docs/development/security.md).
- A new allowlisted host needs a stated reason in `Tools/privacy-allowlist.json`;
  when a scanner reports a finding, fix the source rather than hiding it.
- Add no analytics, tracking, advertising SDK, or third-party dependency
  without an explicit request.
- Server addresses live in `Config/Base.xcconfig` (overridden only in
  git-ignored `Config/Local.xcconfig`). Never commit secrets, signing
  material, provisioning profiles, or personal paths; ignore rules are not a
  secrecy boundary.

## Validation

The `Makefile` is canonical; run the smallest sufficient target.

| Change | Target |
| --- | --- |
| Any change, before handoff | `make ci-fast` (format lint, links, tool tests, sensitive scan, boundary check, workflow lint) |
| Docs only | `make docs-check` |
| `KanoNaviKit` | `make test-package` |
| App or widgets | `make build-strict`, then `make test-ios`, `make test-ipad`, or `make test-mac` |
| Everything | `make check` |

- Begin with `git status --short` and preserve existing user changes; do not
  use destructive reset or checkout commands.
- Read schemes and destinations from `xcodebuild -list`; never guess them.
  Format with `make format`.
- CI runs `make ci-fast test-package`, `make ci-ios`, and
  `make build-strict-mac` on every pull request, skipping the last two for
  documentation alone, and adds `make ci-mac-test` on every push to `main`; a
  release needs that run to pass
  ([CI](docs/development/testing.md#continuous-integration)). Tests run in a non-Japan
  [time zone](docs/development/testing.md#test-time-zone). Fix warnings at
  their source. Do not relax a check, its allowlist, or the workflow to get a
  change through.
- Tests protect concrete behaviors at the lowest sufficient layer, with
  synthetic records and reserved domains (`example.com`, `example.org`,
  `example.invalid`). They never call the live API or external platforms.

## Commits and Handoff

- Commit, amend, rebase, push, or merge only when the user explicitly asks.
  Follow [Commit and release](docs/development/commit-and-release.md) for the
  commit format, the merge method (squash when unsure), and releases.
- Keep commit signing enabled; if the signer is missing or locked, stop and
  ask.
- Stage only the requested scope and review `git diff --cached`. Never commit
  `Config/Local.xcconfig`, `Tools/local-backend/.state/`, `xcuserdata/`,
  `DerivedData/`, build output, `.DS_Store`, or unrelated user changes.
- Do not invent identifiers. Bundle ID, version, and build number come from
  `KanoNavi.xcodeproj` or the user.

## Documentation

Docs describe the current application only, in English; the writing rules are
in [`docs/AGENTS.md`](docs/AGENTS.md).
