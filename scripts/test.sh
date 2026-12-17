#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
/usr/bin/swiftc -swift-version 5 src/Core.swift src/Language.swift src/Usage.swift test/CoreTests.swift -o build/TestTimer
build/TestTimer
/usr/bin/swiftc -swift-version 5 src/Core.swift src/Language.swift src/Usage.swift src/Target.swift test/Modes.swift -o build/TestStatus
build/TestStatus
/usr/bin/swiftc -swift-version 5 src/{Core,Language,Usage,Target}.swift test/AfterWork.swift -o build/TestAfterWork
build/TestAfterWork
/usr/bin/swiftc -swift-version 5 -D SIMULATED src/{Core,Usage,Language,Monitor,Key,Setup,Speech,Target}.swift test/FirstRun.swift -o build/TestFirstRun
build/TestFirstRun -setup-v2 NO -armed YES -announce NO -voiceEnabled NO -statuses NO
/usr/bin/swiftc -swift-version 5 src/{Core,Usage,Language}.swift test/UsageTests.swift -o build/UsageTests
build/UsageTests
