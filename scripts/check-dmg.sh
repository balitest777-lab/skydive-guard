#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
out="build/Skydive-Guard-2.0-beta6-arm64.dmg"
stage="$(mktemp -d "$PWD/build/mount.XXXXXX")"
trap 'rmdir "$stage" 2>/dev/null || true' EXIT
hdiutil attach -nobrowse -readonly -mountpoint "$stage" "$out"
trap 'hdiutil detach "$stage" && rmdir "$stage"' EXIT
[[ "$(readlink "$stage/Applications")" == '/Applications' ]]
bundle="$stage/Skydive Guard.app"
codesign --verify --strict --verbose=2 "$bundle"
cmp "build/Skydive Guard.app/Contents/MacOS/SkydiveGuard" "$bundle/Contents/MacOS/SkydiveGuard"
for item in Guide Guide-EN About-RU About-EN; do
  cmp "docs/$item.txt" "$bundle/Contents/Resources/$item.txt"
done
cmp docs/Guide.txt "$stage/Read Me — Инструкции/Установка и настройка.txt"
cmp docs/Guide-EN.txt "$stage/Read Me — Инструкции/Installation and setup.txt"
cmp docs/About-RU.txt "$stage/Read Me — Инструкции/О программе.txt"
cmp docs/About-EN.txt "$stage/Read Me — Инструкции/About.txt"
[[ "$(plutil -extract CFBundleIdentifier raw "$bundle/Contents/Info.plist")" == 'local.skydiveguard.mac' ]]
ls -A "$stage"
if [[ "${1:-}" == "--copy-test" ]]; then
    mkdir -p build/InstallCheck
    ditto "$bundle" "build/InstallCheck/Skydive Guard.app"
    codesign --verify --strict "build/InstallCheck/Skydive Guard.app"
fi
