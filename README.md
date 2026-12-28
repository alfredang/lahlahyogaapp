# LahLah Yoga

Yoga you watch instead of read. A native iOS app where every pose is an animated demo, with short timed flows
and a guided session that moves and breathes with you.

[![Download on the App Store](https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg)](https://apps.apple.com/app/id6782540959)

The app was called ZenAsana until version 2.0. The Android app, with the same
poses and flows, is [lahlahyogaapp_android](https://github.com/alfredang/lahlahyogaapp_android).

![LahLah Yoga](screenshot.png)

## Features

- **27 animated poses.** A figure moves step by step into each pose. Slow it down, pause it, switch sides, or tap a picture to jump to a step.
- **Feel it here.** A warm glow shows where each pose is felt.
- **6 timed flows**, from 3 to 6 minutes. Each is one unbroken movement: every step starts from the pose before it, on both sides of the body.
- **Guided session.** The figure enters each pose, holds it and breathes until the time is up. The screen stays on.
- **Find poses by picture**, or search by English or Sanskrit name.
- **Light, dark or system theme**, and layouts for iPhone and iPad.
- **Private.** It works offline, with no account, ads or tracking.

## How the demos work

Each demo is a few key poses for one jointed figure (`scripts/motion/poses.py`), and each flow is a chain of them with
the steps in between (`flows.py`). `motion_engine.py` turns them into smooth sampled curves: the figure never stops
between two held poses, planted hands and feet do not slide, and the head follows the hips a moment later.
`build_motions.py` checks the result and saves it to `motions.json`, which both apps share. The app works out the
knees and elbows (two-bone inverse kinematics) and draws the figure with a SwiftUI `Canvas`. There are no videos.

| Path | What it holds |
|---|---|
| `Sources/Motion/` | Motion engine and figure drawing |
| `Sources/Models/` | Poses, flows and the session timer |
| `Sources/Views/` | Screens |
| `Resources/motions.json` | The demos (generated) |
| `scripts/motion/` | Builds and checks the demos, contact sheets, export to Android |
| `scripts/icon/` | App icon and Google Play feature graphic |
| `Tests/`, `UITests/` | Unit and UI tests |

## Build

Needs Xcode 16 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
xcodegen generate
open LahLahYoga.xcodeproj
```

To change a demo or a flow, edit `scripts/motion/poses.py` or `flows.py`, then:

```bash
python3 scripts/motion/build_motions.py          # write and check
scripts/motion/sheet.sh /tmp/sheet.png tree      # see it without a simulator
scripts/motion/sheet.sh /tmp/flow.png --flow sun_a
```

## Privacy and safety

[Privacy Policy](https://www.tertiaryinfotech.com/privacy) · [Terms of Use](https://www.tertiaryinfotech.com/terms)

LahLah Yoga is for general wellness and education, not medical advice.

Built by [Tertiary Infotech Academy Pte Ltd](https://www.tertiaryinfotech.com).
