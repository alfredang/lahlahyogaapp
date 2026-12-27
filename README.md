# LahLah Yoga

Yoga you watch instead of read. A native iOS app where every pose is an animated demo, with short timed flows
and a guided session that moves and breathes with you.

[![Download on the App Store](https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg)](https://apps.apple.com/app/id6782540959)

The app was called ZenAsana until version 2.0. The Android app, with the same
poses and flows, is [lahlahyogaapp_android](https://github.com/alfredang/lahlahyogaapp_android).

![LahLah Yoga](screenshot.png)

## Features

- **24 animated poses.** A figure moves step by step into each pose. Slow it down, pause it, switch sides, or tap a picture to jump to a step.
- **Feel it here.** A warm glow shows where each pose is felt.
- **6 timed flows**, from 3 to 6 minutes, each with a moving preview and a picture board of its poses.
- **Guided session.** The figure enters each pose, holds it and breathes until the time is up. The screen stays on.
- **Find poses by picture**, or search by English or Sanskrit name.
- **Light, dark or system theme**, and layouts for iPhone and iPad.
- **Private.** It works offline, with no account, ads or tracking.

## How the demos work

Each demo is a few key poses for one jointed figure, written in `scripts/motion/build_motions.py`. The script saves
them to `motions.json`, which both apps share. The app works out the knees and elbows as the figure moves
(two-bone inverse kinematics), so planted feet stay planted, and draws it with a SwiftUI `Canvas`. There are no videos.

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

To change a demo, edit `scripts/motion/build_motions.py`, then:

```bash
python3 scripts/motion/build_motions.py          # write and check
scripts/motion/sheet.sh /tmp/sheet.png tree      # see it without a simulator
```

## Privacy and safety

[Privacy Policy](https://www.tertiaryinfotech.com/privacy) · [Terms of Use](https://www.tertiaryinfotech.com/terms)

LahLah Yoga is for general wellness and education, not medical advice.

Built by [Tertiary Infotech Academy Pte Ltd](https://www.tertiaryinfotech.com).
