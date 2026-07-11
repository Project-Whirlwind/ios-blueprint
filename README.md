# ios-blueprint

Reusable iOS app template for Project Whirlwind products. A complete, runnable
SwiftUI app (tab navigation, list/detail, settings, login) with token auth,
keychain storage, a read-through offline cache, and a bundled mock API, so it
works in the simulator with zero backend.

Products copy this repo ("Use this template"), rename it, and diverge freely:
Aliqua first, then MindBlossom. See [docs/INSTANTIATE.md](docs/INSTANTIATE.md).
The full architecture and API contract live in the design doc
(`mindblossom` repo, `docs/design/ios-blueprint/design.md`, issue mindblossom#97).

## Quickstart

Requires Xcode 16+ and [Homebrew](https://brew.sh).

```sh
make bootstrap   # installs xcodegen, generates Blueprint.xcodeproj
make test        # unit tests + UI smoke test
make run         # launches the app in a simulator against the mock API
```

Sign in with any well-formed email and any password.

## Layout

```
project.yml     XcodeGen manifest — the project definition (xcodeproj is generated)
App/Core/       API client (live + mock), auth/keychain, cache, models
App/Features/   Items list/detail/edit, login, settings
Tests/          Swift Testing units (auth refresh, envelope, cache, mock)
UITests/        one XCUITest smoke test
docs/           INSTANTIATE.md + plan
AGENTS.md       headless build/test/run reference for agents and humans
```

## What's deliberately not here

No architecture framework, no third-party dependencies, no sync engine, no
share extension or push yet (designed in the doc, filed as issues). The
template optimizes for being understood and modified in one sitting.
