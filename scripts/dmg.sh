#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/build.sh
out="build/Skydive-Guard-2.0-beta6-arm64.dmg"
stage="$(mktemp -d "$PWD/build/disk.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
ditto 'build/Skydive Guard.app' "$stage/Skydive Guard.app"
ln -s /Applications "$stage/Applications"
mkdir -p "$stage/Read Me — Инструкции"
cp docs/Guide.txt "$stage/Read Me — Инструкции/Установка и настройка.txt"
cp docs/Guide-EN.txt "$stage/Read Me — Инструкции/Installation and setup.txt"
cp docs/About-RU.txt "$stage/Read Me — Инструкции/О программе.txt"
cp docs/About-EN.txt "$stage/Read Me — Инструкции/About.txt"
hdiutil create -ov -fs HFS+ -format UDZO -volname 'Skydive Guard' -srcfolder "$stage" "$out"
if [[ -n "${DEVELOPER_ID:-}" ]]; then
    codesign --timestamp --sign "$DEVELOPER_ID" "$out"
fi
hdiutil verify "$out"
