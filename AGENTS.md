# ios-blueprint

Reusable iOS app template for Project Whirlwind products (Aliqua, MindBlossom).
Copy-and-diverge: instantiated apps share no code with this repo afterward.
Design doc: mindblossom repo, `docs/design/ios-blueprint/design.md`.

## The one rule

**Never edit the `.xcodeproj`.** It is generated and gitignored. The project is
defined entirely by `project.yml` (XcodeGen). After changing `project.yml`,
adding files is fine without regenerating only if they land in already-included
folders (`App/`, `Tests/`, `UITests/`); everything else needs `make generate`.

## Commands (all headless, no Xcode UI needed)

```sh
make bootstrap    # install xcodegen if missing + generate the project
make test         # unit tests + UI smoke test on a simulator
make unit-test    # unit tests only (faster)
make run          # build, boot a simulator, install, launch (mock API)
make format       # swift-format in place
make format-check # what CI runs
```

Override the simulator: `make test SIM="iPhone 17 Pro"`.

## Verifying real behavior (not just tests)

```sh
make run
# capture app logs:
xcrun simctl spawn booted log stream --predicate 'subsystem CONTAINS "app.example"' --style compact
# screenshot:
xcrun simctl io booted screenshot /tmp/screen.png
# uninstall (clears keychain + cache):
xcrun simctl uninstall booted app.example.blueprint
```

Airplane-mode check for the cache: `make run`, sign in, wait for the list, then
relaunch with networking off. Cached items must render with the offline banner.
(With the mock API there is no network, so exercise this against a live backend
or by temporarily making LiveAPIClient throw `.transport`.)

## Architecture in six lines

- Vanilla SwiftUI, iOS 17+, Swift 6 strict concurrency. No third-party dependencies.
- `App/Core/API/APIClient.swift` is the whole backend surface; `MockAPIClient`
  (in-memory, seeded from `App/Resources/Fixtures/items.json`) and
  `LiveAPIClient` (URLSession, platform API conventions) implement it.
- `AuthSession` (@Observable, @MainActor) owns tokens: keychain persistence,
  single-flight refresh, forced sign-out on rejected refresh.
- `ResponseCache` is a read-through file cache; list loads publish cached data
  first, then fresh (stale-while-revalidate). Writes go straight to the API.
- Mock vs live: `-mock-api` launch argument forces mock; otherwise
  `API_BASE_URL` in `App/Resources/Config.xcconfig` selects live. Empty = mock.
- Composition happens once, in `BlueprintApp.init`.

## Auth to the mock

Any well-formed email (has `@` and `.`) with a non-empty password signs in.

## Conventions

- Formatting via `.swift-format`; CI enforces `make format-check`.
- Tests: Swift Testing (`@Test`/`#expect`) for units in `Tests/`; XCUITest only
  for the smoke test in `UITests/`.
- Accessibility identifiers (`login-email`, `new-item`, `edit-save`, ...) exist
  for UI tests; keep them stable.
- Branches `feat/...`, `fix/...`, `docs/...`; `main` is the only permanent
  branch. CI must be green to merge.

## Instantiating a product app

Follow `docs/INSTANTIATE.md`. Short version: new repo from this template, edit
`project.yml` + `Config.xcconfig`, `make bootstrap`, rename `Item` to the
product resource, replace fixtures and branding.
