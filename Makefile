.DEFAULT_GOAL := help

PYTHON ?= python3
SWIFT ?= swift
XCODEBUILD ?= xcodebuild
IOS_DESTINATION ?= platform=iOS Simulator,name=iPhone 17e
IPAD_DESTINATION ?= platform=iOS Simulator,name=iPad Pro 13-inch (M5)
MAC_DESTINATION ?= platform=macOS,arch=arm64

.PHONY: help format format-check docs-check check-docs sensitive-check check-sensitive privacy-check boundary-check test-checks
.PHONY: test-package test-ios test-ipad test-mac build-strict ci-fast check release-package

help:
	@echo "Targets:"
	@echo "  ci-fast          Run format-check, docs-check, test-checks, sensitive-check, and boundary-check"
	@echo "  format           Format Swift sources with swift format"
	@echo "  format-check     Lint Swift formatting without modifying files"
	@echo "  docs-check       Verify local Markdown links"
	@echo "  sensitive-check  Scan repository files for secrets, private paths, and unapproved hosts"
	@echo "  boundary-check   Check module imports, platform checks, concurrency escapes, ATS, and dependencies"
	@echo "  test-checks      Run unit tests for Tools check scripts"
	@echo "  test-package     Run KanoNaviKit Swift package tests"
	@echo "  test-ios         Run KanoNavi scheme tests on iOS Simulator"
	@echo "  test-ipad        Run the UI tests on an iPad simulator"
	@echo "  test-mac         Run KanoNaviMac scheme tests on macOS"
	@echo "  build-strict     Build the iOS and macOS apps with warnings as errors"
	@echo "  check            Run ci-fast, package tests, build-strict, and app tests"
	@echo "  release-package  Build the release IPA, macOS zip, and checksums into build/release"

format:
	$(SWIFT) format format --in-place --recursive KanoNavi KanoNaviTests KanoNaviUITests KanoNaviWidgets KanoNaviWidgetsTests Packages/KanoNaviKit/Sources Packages/KanoNaviKit/Tests

format-check:
	$(SWIFT) format lint --recursive KanoNavi KanoNaviTests KanoNaviUITests KanoNaviWidgets KanoNaviWidgetsTests Packages/KanoNaviKit/Sources Packages/KanoNaviKit/Tests

docs-check:
	$(PYTHON) Tools/check-doc-links.py

check-docs: docs-check

sensitive-check:
	$(PYTHON) Tools/check-sensitive.py

check-sensitive privacy-check: sensitive-check

boundary-check:
	$(PYTHON) Tools/check-boundaries.py

test-checks:
	$(PYTHON) -m unittest Tools/test_checks.py

test-package:
	$(SWIFT) test --package-path Packages/KanoNaviKit

test-ios:
	$(XCODEBUILD) test -project KanoNavi.xcodeproj -scheme KanoNavi -destination '$(IOS_DESTINATION)'

test-ipad:
	$(XCODEBUILD) test -project KanoNavi.xcodeproj -scheme KanoNavi -destination '$(IPAD_DESTINATION)' -only-testing:KanoNaviUITests

test-mac:
	$(XCODEBUILD) test -project KanoNavi.xcodeproj -scheme KanoNaviMac -destination '$(MAC_DESTINATION)'

build-strict:
	$(XCODEBUILD) build -quiet -project KanoNavi.xcodeproj -scheme KanoNavi -destination 'generic/platform=iOS Simulator' \
		CODE_SIGNING_ALLOWED=NO SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
	$(XCODEBUILD) build -quiet -project KanoNavi.xcodeproj -scheme KanoNaviMac -destination 'generic/platform=macOS' \
		SWIFT_TREAT_WARNINGS_AS_ERRORS=YES

ci-fast: format-check docs-check test-checks sensitive-check boundary-check

check: ci-fast test-package build-strict test-ios test-ipad test-mac

release-package:
	Tools/package-release.sh
