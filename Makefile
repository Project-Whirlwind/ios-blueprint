PROJECT := Blueprint.xcodeproj
SCHEME  := Blueprint
BUNDLE  := app.example.blueprint
DERIVED := .build
# First available iPhone simulator; override with `make test SIM="iPhone 17 Pro"`
# OPAREN dodges make's paren-matching inside $(shell ...)
OPAREN := (
SIM ?= $(shell xcrun simctl list devices available | grep -oE -m1 'iPhone [^$(OPAREN)]+' | sed 's/ *$$//')
DEST := platform=iOS Simulator,name=$(SIM)

.PHONY: bootstrap generate build test unit-test run format format-check clean

bootstrap:
	command -v xcodegen >/dev/null || brew install xcodegen
	xcodegen

generate:
	xcodegen

build: generate
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)' \
		-derivedDataPath $(DERIVED) build

test: generate
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)' \
		-derivedDataPath $(DERIVED) -retry-tests-on-failure test

unit-test: generate
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -destination '$(DEST)' \
		-derivedDataPath $(DERIVED) -retry-tests-on-failure test -only-testing:BlueprintTests

run: build
	xcrun simctl boot "$(SIM)" 2>/dev/null || true
	open -a Simulator
	xcrun simctl install "$(SIM)" $(DERIVED)/Build/Products/Debug-iphonesimulator/$(SCHEME).app
	xcrun simctl launch "$(SIM)" $(BUNDLE) -mock-api

format:
	swift format --in-place --recursive App Tests UITests

format-check:
	swift format lint --strict --recursive App Tests UITests

clean:
	rm -rf $(DERIVED) $(PROJECT)
