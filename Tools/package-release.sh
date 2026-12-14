#!/usr/bin/env bash
# Builds the release assets from the Release configuration: an unsigned IPA
# for iPhone and iPad, the ad-hoc-signed macOS app in a zip, and a SHA-256
# checksum file for both. Each asset name states its platform and signing.
#
# Usage: Tools/package-release.sh [tag]
#
# Given a tag such as v0.1.0, it stops unless the tag names MARKETING_VERSION.
# Assets go to build/release (RELEASE_DIR overrides it); intermediate archives
# go to build/release-work.
set -euo pipefail

cd "$(dirname "$0")/.."

project=KanoNavi.xcodeproj
out=${RELEASE_DIR:-build/release}
work=build/release-work

fail() {
    echo "error: $*" >&2
    exit 1
}

versions=$(sed -n 's/^[[:space:]]*MARKETING_VERSION = \(.*\);$/\1/p' "$project/project.pbxproj" | sort -u)
[ -n "$versions" ] || fail "no MARKETING_VERSION in $project"
[ "$(printf '%s\n' "$versions" | wc -l | tr -d ' ')" = 1 ] ||
    fail "targets disagree on MARKETING_VERSION: $(echo $versions)"
version=$versions
ipa_name=KanoNavi-$version-iOS-unsigned.ipa
mac_name=KanoNavi-$version-macOS-adhoc.zip

tag=${1:-}
if [ -n "$tag" ] && [ "$tag" != "v$version" ]; then
    fail "tag $tag does not match MARKETING_VERSION $version"
fi

rm -rf "$out" "$work"
mkdir -p "$out" "$work"
out=$(cd "$out" && pwd)

# archive <scheme> <destination> <name> [build settings...]
archive() {
    local scheme=$1 destination=$2 name=$3
    shift 3
    echo "==> Archiving $scheme for $destination"
    xcodebuild archive -quiet \
        -project "$project" \
        -scheme "$scheme" \
        -configuration Release \
        -destination "$destination" \
        -derivedDataPath "$work/DerivedData" \
        -archivePath "$work/$name.xcarchive" \
        "$@"
}

# app_in <archive name>: the one app an archive holds.
app_in() {
    local apps=("$work/$1.xcarchive/Products/Applications/"*.app)
    [ ${#apps[@]} = 1 ] && [ -d "${apps[0]}" ] || fail "expected one app in $1.xcarchive"
    echo "${apps[0]}"
}

# check_version <Info.plist>
check_version() {
    local shipped
    shipped=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$1")
    [ "$shipped" = "$version" ] || fail "$1 carries version $shipped, not $version"
}

archive KanoNavi "generic/platform=iOS" ios CODE_SIGNING_ALLOWED=NO
ios_app=$(app_in ios)
check_version "$ios_app/Info.plist"
if codesign -dv "$ios_app" >/dev/null 2>&1; then
    fail "the iOS app is signed"
fi
mkdir -p "$work/ipa/Payload"
ditto "$ios_app" "$work/ipa/Payload/$(basename "$ios_app")"
(cd "$work/ipa" && zip -qry -X "$out/$ipa_name" Payload)

archive KanoNaviMac "generic/platform=macOS" mac
mac_app=$(app_in mac)
check_version "$mac_app/Contents/Info.plist"
codesign --verify --deep --strict "$mac_app"
signature=$(codesign -dv "$mac_app" 2>&1)
grep -qx 'Signature=adhoc' <<<"$signature" || fail "the macOS app is not ad-hoc signed"
ditto -c -k --keepParent "$mac_app" "$out/$mac_name"

(cd "$out" && shasum -a 256 "$ipa_name" "$mac_name" > SHA256SUMS.txt)

echo "==> Release assets in $out:"
ls -l "$out"
