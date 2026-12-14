.DEFAULT_GOAL := help

PYTHON ?= python3
SWIFT ?= swift
GO ?= go
XCODEBUILD ?= xcodebuild
IOS_DESTINATION ?= platform=iOS Simulator,name=iPhone 17e
IPAD_DESTINATION ?= platform=iOS Simulator,name=iPad Pro 13-inch (M5)
MAC_DESTINATION ?= platform=macOS,arch=arm64
# Tests run in a zone whose date differs from Japan's for most of the day, so
# code that formats with the device zone instead of Japan's fails on any
# machine. The KanoNavi and KanoNaviMac schemes set the same TZ in their Test
# action.
TEST_TZ := America/Los_Angeles
# Dependabot does not track this version; raise it by hand.
ACTIONLINT_VERSION := v1.7.12

.PHONY: help format format-check docs-check check-docs sensitive-check check-sensitive privacy-check boundary-check test-checks actionlint
.PHONY: test-package test-ios test-ios-unit test-ipad test-mac build-strict build-strict-ios build-strict-mac
.PHONY: ci-ios ci-mac-test ci-fast check release-package

help:
	@echo "Targets:"
	@echo "  ci-fast          Run format-check, docs-check, test-checks, sensitive-check, boundary-check, and actionlint"
	@echo "  format           Format Swift sources with swift format"
	@echo "  format-check     Lint Swift formatting without modifying files"
	@echo "  docs-check       Verify local Markdown links"
	@echo "  sensitive-check  Scan repository files for secrets, private paths, and unapproved hosts"
	@echo "  boundary-check   Check module imports, platform checks, concurrency escapes, ATS, and dependencies"
	@echo "  test-checks      Run unit tests for Tools check scripts"
	@echo "  actionlint       Lint the GitHub Actions workflows"
	@echo "  test-package     Run KanoNaviKit Swift package tests"
	@echo "  test-ios         Run KanoNavi scheme tests on iOS Simulator"
	@echo "  test-ios-unit    Run the app and widget unit tests, without UI tests, on iOS Simulator"
	@echo "  test-ipad        Run the UI tests on an iPad simulator"
	@echo "  test-mac         Run KanoNaviMac scheme tests on macOS"
	@echo "  build-strict     Build the iOS and macOS apps and their tests with warnings as errors"
	@echo "  build-strict-ios The iOS half of build-strict"
	@echo "  build-strict-mac The macOS half of build-strict"
	@echo "  ci-ios           Build the iOS app and its tests once with warnings as errors, then run the unit tests"
	@echo "  ci-mac-test      Run the macOS tests that build-strict-mac built"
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

# Shell snippets are additionally checked wherever shellcheck is installed.
actionlint:
	$(GO) run github.com/rhysd/actionlint/cmd/actionlint@$(ACTIONLINT_VERSION)

test-package:
	TZ=$(TEST_TZ) $(SWIFT) test --package-path Packages/KanoNaviKit

test-ios:
	$(XCODEBUILD) test -project KanoNavi.xcodeproj -scheme KanoNavi -destination '$(IOS_DESTINATION)'

test-ios-unit:
	$(XCODEBUILD) test -project KanoNavi.xcodeproj -scheme KanoNavi -destination '$(IOS_DESTINATION)' \
		-only-testing:KanoNaviTests -only-testing:KanoNaviWidgetsTests -collect-test-diagnostics never

test-ipad:
	$(XCODEBUILD) test -project KanoNavi.xcodeproj -scheme KanoNavi -destination '$(IPAD_DESTINATION)' -only-testing:KanoNaviUITests

test-mac:
	$(XCODEBUILD) test -project KanoNavi.xcodeproj -scheme KanoNaviMac -destination '$(MAC_DESTINATION)'

build-strict: build-strict-ios build-strict-mac

build-strict-ios:
	$(XCODEBUILD) build-for-testing -quiet -project KanoNavi.xcodeproj -scheme KanoNavi -destination 'generic/platform=iOS Simulator' \
		CODE_SIGNING_ALLOWED=NO SWIFT_TREAT_WARNINGS_AS_ERRORS=YES

# The macOS app builds for every Mac architecture; its tests build for
# MAC_DESTINATION alone, since the macOS testing frameworks have no x86_64 slice.
build-strict-mac:
	$(XCODEBUILD) build -quiet -project KanoNavi.xcodeproj -scheme KanoNaviMac -destination 'generic/platform=macOS' \
		SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
	$(XCODEBUILD) build-for-testing -quiet -project KanoNavi.xcodeproj -scheme KanoNaviMac -destination '$(MAC_DESTINATION)' \
		SWIFT_TREAT_WARNINGS_AS_ERRORS=YES

# CI builds each platform once and tests what it built. ci-ios builds every
# test target for the simulator it tests on, with warnings as errors, then
# runs the unit tests one at a time on that simulator: parallel testing would
# first clone and boot another one, which takes longer than the tests.
ci-ios:
	$(XCODEBUILD) build-for-testing -quiet -project KanoNavi.xcodeproj -scheme KanoNavi -destination '$(IOS_DESTINATION)' \
		SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
	$(XCODEBUILD) test-without-building -project KanoNavi.xcodeproj -scheme KanoNavi -destination '$(IOS_DESTINATION)' \
		-only-testing:KanoNaviTests -only-testing:KanoNaviWidgetsTests -parallel-testing-enabled NO -collect-test-diagnostics never

ci-mac-test:
	$(XCODEBUILD) test-without-building -project KanoNavi.xcodeproj -scheme KanoNaviMac -destination '$(MAC_DESTINATION)' \
		-collect-test-diagnostics never

ci-fast: format-check docs-check test-checks sensitive-check boundary-check actionlint

check: ci-fast test-package build-strict test-ios test-ipad test-mac

release-package:
	Tools/package-release.sh
