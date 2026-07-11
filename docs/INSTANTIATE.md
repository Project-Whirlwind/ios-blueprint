# Instantiating a product app from this template

Turns the Blueprint placeholder into a product app (Aliqua, MindBlossom).
Budget: one agent session for steps 1–6, against the mock API.

## 1. Create the repo

GitHub → "Use this template" → new repo (e.g. `Project-Whirlwind/aliqua-ios`).
Clone it; do not fork.

## 2. Rename the project

In `project.yml`:

- `name: Blueprint` → `name: Aliqua`
- `PRODUCT_BUNDLE_IDENTIFIER: app.example.blueprint` → `app.aliqua`
  (reverse of the product domain; extensions later nest under it, e.g.
  `app.aliqua.share`)
- `bundleIdPrefix: app.example` → `app.aliqua`
- `CFBundleDisplayName: Blueprint` → `Aliqua`

In `Makefile`: update `PROJECT`, `SCHEME`, and `BUNDLE` to match.
Rename `App/BlueprintApp.swift`'s `BlueprintApp` struct if you like (cosmetic).

## 3. Point at the backend

In `App/Resources/Config.xcconfig`:

```
API_BASE_URL = https:/$()/api.aliqua.app
```

(The `$()` breaks up `//`, which xcconfig would otherwise treat as a comment.)
Leave it empty while the backend contract isn't deployed; the app then runs
against the mock.

## 4. Verify the skeleton

```sh
make bootstrap
make test
make run
```

All three must pass before you change anything else.

## 5. Adapt the resource model

The template's generic `Item` (title/subtitle/body/tags) maps to the product
resource:

- `App/Core/Models/Item.swift`: rename the type and fields to the product's
  (e.g. `Entry`, `ShelfItem`); keep `Codable + Identifiable + Hashable + Sendable`.
- `App/Core/API/LiveAPIClient.swift`: change `/v1/items` paths to the product
  resource (e.g. `/v1/entries`).
- `App/Resources/Fixtures/items.json`: replace with product-shaped sample data.
- `App/Features/Items/`: adjust list rows, detail sections, and edit form fields.
- `Tests/` and `UITests/SmokeTests.swift`: update fixture-dependent assertions.

`make test` after each step; the tests are the contract.

## 6. Branding

- `App/Resources/Assets.xcassets/AppIcon.appiconset`: drop in a 1024×1024 icon.
- `AccentColor.colorset`: product accent color.
- `LoginView` title text and SF Symbol.

## 7. Going live (needs the backend + Apple Developer account)

- Backend must expose the API contract (see the design doc: token endpoints +
  versioned resource routes with the platform envelope).
- Set `API_BASE_URL`, remove `-mock-api` from the scheme's *run* arguments in
  `project.yml` (keep it for *test*), `make generate`.
- Set `DEVELOPMENT_TEAM` in `project.yml` settings for device installs and
  TestFlight signing.

## Checklist for "done"

- [ ] `make test` green (unit + smoke)
- [ ] `make run` shows the renamed, branded app against the mock
- [ ] CI green on the new repo
- [ ] AGENTS.md updated with any product-specific notes
