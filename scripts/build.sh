#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export MACOSX_DEPLOYMENT_TARGET=26.0
mode="${1:-app}"
name="Skydive Guard"
args=()
opts=(-swift-version 5 -O -target arm64-apple-macosx26.0 -file-prefix-map "$PWD=." -module-name SkydiveGuard)
case "$mode" in
app) ;;
qa) name="GuardSessionQA"; opts+=(-D SIMULATED -D SCENARIO test/Scenario.swift) ;;
replay) name="GuardIdleQA"; opts+=(-D SIMULATED -D IDLE_REPLAY test/IdleReplay.swift) ;;
*) echo 'Use build.sh, build.sh qa or build.sh replay' >&2; exit 1;;
esac
mkdir -p build
stage="$(mktemp -d "$PWD/build/compile.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
app="$stage/$name.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp docs/{Guide,Guide-EN,About-EN,About-RU}.txt "$app/Contents/Resources/"
cp -R docs/{en,ru}.lproj "$app/Contents/Resources/"
if [[ "$mode" != app ]]; then
    plutil -replace CFBundleIdentifier -string "local.guardqa.${mode}205" "$app/Contents/Info.plist"
    plutil -replace CFBundleName -string "$name" "$app/Contents/Info.plist"
    plutil -replace CFBundleDisplayName -string "$name" "$app/Contents/Info.plist"
fi
/usr/bin/plutil -lint "$app/Contents/Info.plist"
/usr/bin/swift Icon.swift
/usr/bin/iconutil -c icns build/Guard.iconset -o "$app/Contents/Resources/Guard.icns"
/usr/bin/swiftc "${opts[@]}" src/*.swift -o "$app/Contents/MacOS/SkydiveGuard"
if [[ "$mode" == app && -n "${DEVELOPER_ID:-}" ]]; then
    /usr/bin/codesign --force --timestamp --options runtime --entitlements docs/Entitlements.plist --sign "$DEVELOPER_ID" "$app"
else
    /usr/bin/codesign --force --sign - "$app"
fi
/usr/bin/codesign --verify --strict --verbose=2 "$app"
if [[ -e "build/$name.app" ]]; then mv "build/$name.app" "$stage/previous.app"; fi
mv "$app" build/
if [[ "$mode" != app ]]; then
    mock="build/GuardMock.app"
    mkdir -p "$mock/Contents/MacOS"
    cp test/Mock.plist "$mock/Contents/Info.plist"
    /usr/bin/swiftc -swift-version 5 test/Mock.swift -o "$mock/Contents/MacOS/GuardMock"
    /usr/bin/codesign --force --sign - "$mock"
    /usr/bin/codesign --verify --strict "$mock"
fi
