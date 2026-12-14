# Local Development

## Prerequisites

- Xcode 27 or later with iOS 26.5 (or newer) Simulator runtimes and macOS 26 SDK
- Swift 6 toolchain (bundled with Xcode)
- Python 3 (for repository validation scripts and the local backend seeder)
- Go (for the workflow lint in `make ci-fast`)
- Optional for local API integration ([Tools/local-backend/README.md](../../Tools/local-backend/README.md)):
  Go matching `kano-navi`'s `backend/go.mod`, OpenSSL, and `curl`

## Configuration

`Config/Base.xcconfig` sets the built-in [servers](../architecture/servers.md):
`API_BASE_URL` to the default Kano Navi HTTPS origin (`https://kano.fans`,
written as `https:/$()/kano.fans` because `//` starts a comment in `.xcconfig`
files) and `MAINLAND_API_BASE_URL` to the mainland China one
(`https://xiaolubao.com`). Both `Info.plist` and `Widgets-Info.plist` expose
them as `KanoNaviAPIBaseURL` and `KanoNaviMainlandAPIBaseURL`.

The project's Debug configuration reads `Config/Debug.xcconfig`, which
includes `Base.xcconfig` and then an optional, git-ignored
`Config/Local.xcconfig` that overrides either server for a single machine
(such as a local backend endpoint). The Release configuration, which archives
use, reads `Config/Release.xcconfig`, which includes `Base.xcconfig` alone, so
a Release build or archive always carries the built-in servers whatever
`Local.xcconfig` says. A running app of either configuration can add a server
by address under **Settings → Server**, which is how a Release build reaches a
local backend.

## Local HTTPS Backend

`Tools/local-backend/` runs a local checkout of
[`kano-navi`](https://github.com/yexca/kano-navi) with an isolated SQLite
snapshot, synthetic time-relative data, and a local HTTPS TLS proxy so the app
uses the same HTTPS transport rules as production. See
[Tools/local-backend/README.md](../../Tools/local-backend/README.md) for
`start`, `restart`, `reseed`, `trust-simulators`, `configure-app`, and
`unconfigure-app`.

## Formatting

Format Swift code with `swift format` using `.swift-format` (4-space
indentation, 110-column line limit):

```bash
make format
make format-check
```

Fix compiler and strict-concurrency warnings at their source. Do not silence
warnings with `@unchecked Sendable`, `nonisolated(unsafe)`, or `@preconcurrency`
unless a comment explains why the annotation is invariant-safe.

## Agent Skills

Coding agents load three general Swift skills alongside the repository's
[agent guides](../../AGENTS.md); where a skill and a guide disagree, the guide
wins.

| Area                                                   | Skill                   | Invoke                   |
| ------------------------------------------------------ | ----------------------- | ------------------------ |
| SwiftUI views, navigation, layout, accessibility, i18n | `swiftui-pro`           | `/swiftui-pro`           |
| async/await, actors, `Task`, `Sendable`, isolation     | `swift-concurrency-pro` | `/swift-concurrency-pro` |
| Unit and integration tests                             | `swift-testing-pro`     | `/swift-testing-pro`     |

- When one change spans several areas, load each skill. Pass a focus for a
  partial review, for example `/swiftui-pro Check for deprecated API` or
  `/swift-concurrency-pro actor reentrancy`.
- Claude Code loads skills from `~/.claude/skills/`. Other agents install them
  with `npx skills add https://github.com/twostraws/<repo> --skill <name>` from
  [SwiftUI-Agent-Skill](https://github.com/twostraws/SwiftUI-Agent-Skill),
  [Swift-Concurrency-Agent-Skill](https://github.com/twostraws/Swift-Concurrency-Agent-Skill),
  and [Swift-Testing-Agent-Skill](https://github.com/twostraws/Swift-Testing-Agent-Skill).
- SwiftData Pro is not part of this setup; adopt it only if the app adopts
  SwiftData.

## Change Workflow

1. Read [AGENTS.md](../../AGENTS.md), the guide it routes the change to, and the
   docs that guide names,
   then inspect `git status --short`.
2. Preserve existing user changes and work within existing target/package
   boundaries.
3. Run proportional validation from [Testing](testing.md) and `make ci-fast`.
4. Review `git diff --cached` before any requested commit; keep configured
   commit signing enabled.

## Related Docs

- [Testing and validation](testing.md)
- [Design and interaction](design.md)
- [Secure development](security.md)
- [Commit and release](commit-and-release.md)
