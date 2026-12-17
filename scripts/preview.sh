#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
/usr/bin/swift Icon.swift
/usr/bin/swiftc -swift-version 5 -D SIMULATED -target arm64-apple-macosx26.0 src/{Core,Usage,Language,Statistics,Key,Setup,Monitor,Panel,Target,Speech}.swift test/Preview.swift -o build/Preview
build/Preview -setup-v2 NO -armed YES -defaultSeconds 180 -announce NO -voiceEnabled NO -statuses NO
