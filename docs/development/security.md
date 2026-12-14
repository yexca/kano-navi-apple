# Secure Development

## Transport and Outbound Boundaries

- The app reads API data only from the selected Kano Navi HTTPS server: a
  built-in one (`API_BASE_URL` and `MAINLAND_API_BASE_URL` in
  `Config/Base.xcconfig`, or in Debug builds git-ignored
  `Config/Local.xcconfig`) or one the person adds, which must be HTTPS and serve
  a compatible dashboard ([Servers](../architecture/servers.md)). API requests
  follow redirects only on that server
  ([API and caching](../architecture/api-and-caching.md#networking-caching-and-refresh)).
- Media comes from the server's media routes or from absolute addresses the
  service names, which may be on a CDN host. Media and video load over HTTPS
  only, every redirect included
  ([Media and viewer](../architecture/media-and-viewer.md#images)).
- Use HTTPS only and add no App Transport Security (`NSAppTransportSecurity`)
  exceptions; the [boundary check](testing.md#boundary-check) rejects one.
- External provenance and watch links (`x.com`, `youtube.com`, `bilibili.com`,
  `nicovideo.jp`, `lineblog.me`, official sites) are opened via the system's
  `openURL` only; the app never fetches them in code. An address from the API
  opens only when `OutsideURL` finds it is an `http` or `https` web page
  ([API and caching](../architecture/api-and-caching.md#api-contract)); add any
  new place that opens one through the same filter.
- Adding a new outbound host requires a stated reason and an entry in
  `Tools/privacy-allowlist.json`.
- Do not add analytics, tracking, advertising SDKs, or third-party
  dependencies without an explicit request; the boundary check rejects a
  Swift package dependency.

## Sandboxing, Secrets, and Signing Material

- On macOS, `Config/KanoNavi-macOS.entitlements` and
  `Config/Widgets-macOS.entitlements` enable App Sandbox with
  `com.apple.security.network.client` only.
- Secrets, Apple Developer signing certificates, provisioning profiles,
  `Config/Local.xcconfig`, `.env`, `xcuserdata/`, `DerivedData/`, and
  `Tools/local-backend/.state/` never enter Git.
- Ignore rules are not a secrecy boundary: tracked files are always scanned even
  if listed in `.gitignore`.

## Workflows and Dependency Updates

- GitHub Actions workflows hold no secrets beyond the job's own
  `GITHUB_TOKEN` and grant it only the permissions a job needs:
  `contents: write` for the release's publish job alone, which builds
  nothing, and `actions: read` for its verify job, which reads the CI runs of
  the tagged commit. They check out without persisting credentials and pin
  each action to a full commit SHA with its version in a comment.
- `make actionlint`, part of `make ci-fast`, lints the workflows with a pinned
  `actionlint` release.
- Dependabot (`.github/dependabot.yml`) proposes the pinned actions' updates
  weekly, once a release is seven days old, in one grouped pull request with
  a `ci(actions)` subject. The app and the `KanoNaviKit` package have no
  dependencies for it to track; the `actionlint` version in the `Makefile` is
  raised by hand.

## Sensitive-Information Scan

`Tools/check-sensitive.py` checks tracked and unignored repository files for:

- credential-like tokens (`ghp_`, `AKIA`, `Bearer`, private-key headers);
- literal values assigned to sensitive keys (`password`, `secret`, `token`,
  `apiKey`);
- credentials embedded in URLs or sensitive query parameters;
- personal machine paths and non-documentation IPv4 addresses;
- sensitive filenames (`Config/Local.xcconfig`, `.env` except `.env.example`,
  `.p12`, `.mobileprovision`, `.cer`, `.der`, `.pem`, `.key`, `.db`, `.sqlite`,
  `.log`);
- non-reserved HTTP(S) and WebSocket (`ws`, `wss`) URLs whose host is missing
  from `Tools/privacy-allowlist.json`, including hosts written the xcconfig way
  (`https:/$()/example.com`, since `//` starts an xcconfig comment).

Run locally before handoff or commit:

```bash
make sensitive-check
make test-checks
```

When a finding appears, fix the source or document a justified public host in
`Tools/privacy-allowlist.json`. Never hide a finding with an allow comment or
string obfuscation.

## Related Docs

- [Security policy](../../SECURITY.md)
- [Targets, platforms, and entitlements](../architecture/targets-and-platforms.md)
- [Commit and release](commit-and-release.md)
