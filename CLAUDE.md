# CLAUDE.md

**LahLah Yoga** (ZenAsana until 2.0): SwiftUI, iOS 17+, XcodeGen, no backend, no account. The Android app is
`~/projects/tertiary/mobile/Android/lahlahyogaapp` and must stay at the same features and version.

## Keep
- Bundle ID `com.tertiaryinfotech.zenasana` and ASC app 6782540959: they cannot change with the name.
- The name is spelled "LahLah". LahLah Ember palette in `Sources/Theme.swift`. No chips, no filler space.
- Show, don't tell: poses are taught by the animated figure. The text steps in `Yoga.swift` are for VoiceOver.

## Demos
- Edit `scripts/motion/build_motions.py`, never `motions.json`. It writes both apps' files; any `CHECK` line is a fault.
- A hand that passes the shoulder needs `arc=` so the elbow does not whip (`testNothingJumps` catches it).
- `Motion.swift` / `FigureRenderer.swift` and the Android `Motion.kt` / `FigureRenderer.kt` mirror each other: change both.
- After changing poses or flows in `Yoga.swift`, run `scripts/motion/export_library.sh`.
- Icon: `scripts/icon/make_icon.swift`. Play feature graphic: `scripts/icon/feature.sh`.

## Test and release
- `xcodegen generate`, then test on the simulators "LahLah Yoga iPhone" and "LahLah Yoga iPad" (use `-destination id=`).
- Store text is `store/appstore.json`, screenshots `store/screenshots/`, taken with the launch hooks in `ScreenshotNav.swift`.
- Release both apps with `/submit-apps`.
