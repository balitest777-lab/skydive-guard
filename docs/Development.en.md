# Build and test Skydive Guard

[Русский](Development.md) · [Quick start](Quickstart.md)

Use an Apple Silicon Mac with macOS 26 or later and the macOS 26 SDK. Guard uses SwiftUI, AppKit and macOS services with no third-party packages. Run the commands below from the project root.

## Local build

```sh
./scripts/test.sh
./scripts/build.sh
```

The locally signed app appears in `build/Skydive Guard.app`. Move it to Applications before enabling launch at login. If an older Guard or Guard Key is running, this version pauses protection.

## Test without connecting to Skydive

The test script checks countdowns, command parsing, interface states, first launch, date ranges, log resets, daily totals, New York time zone boundaries and switching between English and Russian. It uses no microphone or paid Skydive session.

```sh
./scripts/build.sh qa
```

1. Open GuardSessionQA from `build`. It reacts only to GuardMock, simulates launch at login and leaves the microphone off. If the window is hidden, open the app again. Set three minutes, select RU and enable protection.
2. Hide the panel and open GuardMock. After 40 seconds of waiting, the test simulates work, extends the timer and sends two identical shortcut events inside the test process. The mock closes. After about 50 seconds, look for `result 1 PASS` in the temporary log.
3. Select EN in GuardSessionQA, keep three minutes and open GuardMock again. Leave it alone for 235 seconds. This test simulates 40 seconds of waiting, a connection and a three-minute voice session. Look for `result 2 PASS` and two distinct reasons in **Stats → Sessions**. The mock exits on its own after 255 seconds if needed.
4. Quit GuardSessionQA through **More**. Synthetic events test the handler. Check the actual shortcut in a separate test session before a release.

Find the latest test logs with this command.

```sh
ls -t "$TMPDIR"/SkydiveGuard-QA-*.log | head
```

Run `./scripts/voice-test.sh` with the Samantha and Milena voices and en-US and ru-RU dictation assets installed. It creates 14 short audio files and checks recognition locally, including negative phrases that must leave the timer unchanged. It uses neither the microphone nor Skydive. Test live speech and background noise separately.

Run `./scripts/preview.sh` to render screenshots with sample data in `build`. Check each screenshot for personal details before copying it to `assets`.

For idle-exit testing, run `./scripts/build.sh replay`. Open GuardIdleQA, enable the timer and the 10-second idle option, then open GuardMock. Check that the timer waits ten seconds after a task returns to an empty input. Repeat in the other language. This mode simulates statuses and can quit only GuardMock.

## Disk image

```sh
./scripts/dmg.sh
./scripts/check-dmg.sh
```

The first script builds the app, adds an Applications link and checks the disk image. The second mounts the image read-only, checks the signature, compares the app and guides with the local build and ejects the disk.

For a Developer ID Application build, set the certificate name in `DEVELOPER_ID` before running the disk image script. This enables hardened runtime and the audio input entitlement. The repository contains no signing credentials. The scripts do not publish to GitHub or submit files to Apple.

For a stable Developer ID release, verify signatures, complete [Apple notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution), staple the ticket to the DMG, repeat verification and test a download on another Mac. Publish the final image checksum. Update the versions in Info.plist and the image name in the scripts for each new release.

## Scope

The production code in `src/Target.swift` checks the bundle identifier, executable name, developer signature and running instance. Recheck compatibility if Skydive changes identifiers or signing identity. Guard requests a normal quit. It does not simulate input in other apps or force quit processes. Early exit by shortcut depends on Skydive following the rule. Idle exit also checks the state of the input after work.
