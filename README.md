<p align="center"><img src="docs/pictures/logo.svg" width="160" alt="Untilup: a black bolt on orange"></p>

<h1 align="center">Untilup</h1>

<h3 align="center">Rings until you move.</h3>

<p align="center"><a href="https://symonbaikov.github.io/untilup/">Website</a> · <a href="https://symonbaikov.github.io/untilup/support.html">Help</a></p>

An alarm for movement breaks, for iPhone. It rings while you sit at your desk, and comes back until you have done your set:
squats, push-ups, both, or a hundred steps. You choose how many reps, and they can take turns. The camera counts for you.

<p align="center">
  <img src="docs/pictures/home.png" width="19%" alt="The large widget on the Home Screen: the next break is at 11:20, 50 reps today, and the boar rides a wave">
  <img src="docs/pictures/set.png" width="19%" alt="A set: the camera counts squats, here with a stick figure">
  <img src="docs/pictures/done.png" width="19%" alt="The break is done, and a small boar is glad about it">
  <img src="docs/pictures/progress.png" width="19%" alt="Progress: a calendar of the month">
  <img src="docs/pictures/awards.png" width="19%" alt="Awards: medals">
</p>

It is not in the App Store yet.

## The camera, and what happens to the picture

An app that watches you through the camera should be open about it. That is why the code is here.

- **Nothing is recorded.** Each picture is looked at once on the phone, by Apple's Vision, which answers with the places of shoulders, hips, knees and so on.
  The picture is then dropped. See [`CameraPoseSource.swift`](ios/App/CameraPoseSource.swift).
- **The camera runs during a set only,** and iOS shows its green dot while it does. (Debug builds have a test screen for it, too.)
- **No microphone.** The app never asks for it.
- **No network.** The app has no code that sends or fetches anything, no account, no analytics, no advertisements. A few links open your browser, when you tap them.
- [`tools/check-privacy.sh`](tools/check-privacy.sh) looks for all of this and runs with the tests.

You can also do without the camera: count by hand, or walk. More in [PRIVACY.md](PRIVACY.md).

## Check it yourself

- **On your iPhone.** Use the app in airplane mode. Or turn on Settings, Privacy & Security, [App Privacy Report](https://support.apple.com/102188), and look after a few days:
  Untilup should not be under App Network Activity. This works for the copy from the App Store, too.
- **In the code.** Versions for the App Store are built by [`tools/release.sh`](tools/release.sh), which refuses code that is not public here. The app names its commit on the page "Privacy".
- **In the build.** GitHub [builds the app](https://github.com/symonbaikov/untilup/actions/workflows/build.yml) from each version's code, looks for anything that uses the network, and signs the sums
  of the two programs in it. `tools/release.sh check` does the same on your Mac. With the same Xcode the sums should be the same.
  For the file from GitHub: `gh attestation verify Untilup-unsigned.zip --repo symonbaikov/untilup`.

What nobody can see from outside is that the copy in the App Store was made from exactly this code: Apple signs and encrypts it. To be sure, build it yourself.

## What it does

- Rings with the system's own alarm, also in silent mode and with the app closed. It can have a sound of its own: pigs that oink in time with a beat.
- Waits while you are in a meeting, by hand or by your calendar.
- Counts days in a row, with freezes for a day that went wrong. Streaks can be hidden.
- Widgets for the Home Screen and the Lock Screen: when the next break rings, how far you are today, and the large one with the reps of the week. The picture changes with every break.

  <img src="docs/pictures/widgets.png" width="100%" alt="The small widget at four times of a day: the boar on a wave, on a swing at sunset, at a camp fire, and fishing for stars from the moon">

- Medals, a calendar, and a look back at the year. The history can be saved as a file and put back.
- A small fire boar who is glad about your breaks. When the last push-ups get hard, he comes and does them with you. He can be switched off.
- Ten languages: English, Russian, Ukrainian, German, French, Spanish, Italian, Portuguese, Dutch, Polish.

How a day, a streak or a hold is counted is written down in [docs/rules.md](docs/rules.md).

## Build it

You need a Mac with Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen). The app needs iOS 26.

```bash
cd ios
xcodegen generate
open Breaks.xcodeproj    # scheme Breaks, any iPhone simulator
```

For your own iPhone copy `ios/Local.xcconfig.example` to `ios/Local.xcconfig` and put in your team and an id of your own.

A simulator has no camera. Debug builds can pretend: start the app with `-demo mission` for a set, `-demo journal` for a history,
or `-catalog 11` for all stories of the boar. The other names are in [`Demo.swift`](ios/App/Demo.swift).

```bash
tools/test.sh            # every test, at once on: iPhone 17, 17e, Air, 18 Pro, 18 Pro Max
cd ios/Core && swift test    # the rules alone, without a simulator
```

| where | what |
| --- | --- |
| `ios/App` | screens, camera, alarms, steps, calendar |
| `ios/Core` | counting, streaks, medals and storage, without any screen |
| `ios/AlarmUI`, `ios/Intents`, `ios/Shared` | the widgets, the alarm on the lock screen and its buttons |
| `ios/UITests` | the app, tapped through |
| `tools` | tests, screenshots, colours, icon, the build for the App Store |

## Licence

Copyright © 2026 Symon Baikov.

The code is free software under the [GNU General Public License, version 3 only](LICENSE): you may use, read, change and share it, and whoever shares
a changed version has to share its code under the same licence. It comes without any warranty.

**The name Untilup, the bolt icon, the drawing of the boar, the sound of the pigs and the sounds of a new medal and a hard set are not part of that.** See [ARTWORK.md](ARTWORK.md).

Others' work in the app: [GRDB](https://github.com/groue/GRDB.swift) by Gwendal Roué (MIT) and the font
[Manrope](https://fonts.google.com/specimen/Manrope) ([Open Font License](licenses/Manrope-OFL.txt)).
