# iOS alternatives for a Linux developer

Date: 2026-12-07. Status: **research and one container trial of isim. No Mac or iPhone was available. On 2026-12-08 isim was added as an optional simulator (below); nothing else is adopted.** Tool facts are the projects' own claims, read at the versions named. Prices come from web search results, mostly third-party pages, and must be rechecked before spending.

## Apple's own flow (the baseline)

macOS with Xcode gives the only official iOS simulator and the supported device and App Store path; `flutter build ios` needs it. Costs and limits:

| Way to get macOS | Cost found | Limits |
| --- | --- | --- |
| Own Mac | Hardware price, not researched | — |
| [GitHub-hosted macOS runner](https://docs.github.com/en/billing/reference/actions-runner-pricing) | 0.062 USD per minute for the standard runner (private repositories), about ten times a Linux minute | CI only: builds and simulator tests, no interactive use; no physical device |
| AWS EC2 Mac Dedicated Host | [About 0.65 to 1.23 USD per hour](https://macrun.dev/ec2-mac-alternative) (third-party figures that disagree on the cheapest model) | 24-hour minimum per allocation; billed until the host is released; no phone attached |
| Apple signing | 99 USD per year for the developer program; a free account can test on one's own devices with [7-day profiles and small limits](https://betadrop.app/free-apple-developer-account/) (third-party summary) | TestFlight and App Store need the paid program |

Xcode's current macOS requirement was not looked up, and no generated app was built for iOS.

## isim 0.36.0 (simulator on Linux)

[`kolabs-dev/isim`](https://github.com/kolabs-dev/isim): Apache-2.0, organization created 2026-10, 3 contributors, 79 stars, releases every few days (0.36.0 on 2026-11-10). Its `NOTICE` says it is not affiliated with Apple and includes swift-foundation sources; the release carries licenses for bundled libraries.

- It builds Objective-C and Swift apps from Xcode projects against **its own reimplementation** of the frameworks and runs them on a simulated device. Its table marks device build, signing and `.ipa` as blocked.
- Neither the README lines read here nor its feature list mention Flutter. A launched simulator would not validate a Flutter app: the Flutter engine would have to run against these reimplemented frameworks, which was not investigated.
- Installer (read, not run): `curl … main/install.sh | bash` takes the script from `main` and the latest release; it checks a `.sha256` published beside the archive, continues with a warning if none exists, needs no `sudo`, writes to `~/.local` and adds a desktop launcher. A trial should download `v0.36.0` by hand, check it and unpack it in a disposable container.
- Needs Linux x86_64, glibc 2.35+, `python3`, `curl`, fontconfig; Swift 6.2.4 for Swift apps.

### Trial (2026-12-07, authorized by the maintainer)

The `v0.36.0` archive matched its published `.sha256`; the release has no GitHub build attestation (`gh attestation verify`: 404), so only the download was checked, not its origin. It was unpacked (567 MB) in a throwaway container of the test image with no network, no host home and a non-root user.

- `isim version` ran; the bundled `HelloCounter` (Objective-C), `HelloCounterSwift` and `HelloSwiftUI` apps ran headless, exited 0 and wrote 786×1704 screenshots; the SwiftUI one was looked at and showed its form. Nothing was tapped or typed, and no app was built from source.
- **Flutter engine, static check only:** the simulator engine of the box's Flutter (revision `243fd89`, from Google's `flutter_infra_release`) targets `iossimulator`, SDK 26.2, and links 20 system frameworks. isim's SDK has no `IOKit`, `IOSurface` or `CoreServices` framework, and provides SwiftUI as `libswiftSwiftUI.dylib` rather than at the framework path the engine names; its coverage index lists `IOKit` as impossible off Apple hardware. Whether its loader would resolve these anyway, and which symbols are missing, was not tested: no Flutter app was built or launched, so the notes flow was not tried.

So the simulator itself works for its own examples, and there is no evidence it can run a Flutter app.

### Optional in the box (2026-12-08, maintainer request)

`saasdevbox-ios-setup` installs the pinned `0.36.0` archive into the box home on request, and `saasdevbox-emulator start|stop|status --ios` drives it. It is not in the image. Alternative: bake it into the image, which would add about 570 MB for everyone; not done.

Run on one host in a throwaway box: the real download passed the checksum, the device booted headless and in a window (Hyprland), a bundled example was installed, and it was stopped. This does not change the finding above: no Flutter app was built or run on it. Revisit the pin when a release claims Flutter support.

## xcross 2.2.2 (Flutter to a physical iPhone)

[`arxdeus/xcross`](https://github.com/arxdeus/xcross): **AGPL-3.0**, a personal account, 10 contributors, 196 stars, created 2026-07; three releases on 2026-12-07 alone.

- Says it builds Flutter (with SwiftPM plugins) and Compose apps, signs, installs and hot reloads on an iPhone with iOS 17+, with debug (JIT), profile and release (AOT) modes. Simulator builds are build-only. It is not `flutter build ios` or `xcodebuild`.
- Needs Swift 6.4+, clang and `ld64.lld`, Python with `pymobiledevice3`, and a complete `Xcode.xip`. Apple's terms for using that SDK off macOS were not reviewed.
- Credentials (its `docs/security.md`): Apple ID sign-in goes through a **third-party anisette server** by default (`mac-ani.jkcoxson.com`), which the page warns sees the login and signing traffic; an App Store Connect API key avoids it. Session files are encrypted with a key that any code running as the same user can read.
- Installer (read in part, not run): downloads the latest release and may use `sudo` for the install directories. Releases carry checksums and a SLSA provenance attestation that `gh attestation verify` can check.
- Compatibility with the box's Flutter version and plugins was not checked.

If tried: pin a release and verify its attestation, use an API key or a throwaway Apple ID, a disposable container with USB access only to the test phone, and keep debug and release results apart.

## xtool 1.24.0 (SwiftPM apps to a device)

[`xtool-org/xtool`](https://github.com/xtool-org/xtool), MIT; README and [Linux installation guide](https://github.com/xtool-org/xtool/blob/1.24.0/Documentation/xtool.docc/Installation-Linux.md).

### What it says it does

- Builds a **SwiftPM package** into an iOS app on Linux, Windows (through WSL) and macOS.
- Signs and installs apps on a **device**, lists devices, uninstalls and launches (`install`, `devices`, `uninstall`, `launch`).
- Talks to Apple Developer Services.

### What it needs on Linux

- A Swift 6.4 toolchain and `usbmuxd` to reach the phone over USB.
- `Xcode.xip` (the guide names Xcode 27.1), downloaded with an Apple ID after accepting Apple's license; xtool extracts the SDK from it.
- An Apple login: an App Store Connect API key (paid developer program) or Apple ID and password, which the guide says uses private Apple APIs.
- An AppImage. The guide's command downloads `latest`; a trial must pin a release and a checksum instead.

### Limits for this project

- **No iOS simulator:** the README and guide read here describe none.
- **No validated Flutter build:** it builds SwiftPM packages. Support for Flutter, React Native and Compose Multiplatform is an open request ([issue 28](https://github.com/xtool-org/xtool/issues/28), open on 2026-12-07). Choosing Swift for the Flutter iOS runner does not change this.
- A 2.0 beta announces hot reloading, Xcode projects and macOS apps. It was not evaluated.
- Apple's license terms for using the SDK outside macOS were not reviewed.

So xtool is not a way to build or run the generated Flutter app today. Revisit if issue 28 is resolved or a Swift-only client is wanted.

### Optional in the box: xcross (2026-12-09, maintainer request)

`saasdevbox-xcross-setup` (`saasdevbox-host xcross`) unpacks the pinned `v2.2.2` Linux x86_64 archive into the box home on request. It is not in the image and it is not xcross's own installer, which takes the latest release from `main`. The archive's sha256 (`69633e5d...`) matched the project's published `.sha256` and `SHA256SUMS.txt`; it holds `bin/xcross`, `bin/xcrun`, two shared libraries and third-party license texts. `gh attestation verify` returned no result, so only the download was checked, not its origin. The script runs nothing from the archive and does not run `xcross setup`, install Swift 6.4, or touch an Xcode SDK or Apple credentials; the AGPL-3.0, the anisette default and Apple's terms are printed before the download.

`test/xcross_test.sh` covers the script with local archives (wrong checksum, no `bin/xcross`, a second run, a failed download); it never runs the real xcross. Not done: running xcross at all, SDK terms review, Flutter 3.50.2 compatibility, a physical iPhone. Nothing here shows it works.

### Smoke test in the real box (2026-12-09, maintainer request, no iPhone, no Xcode)

One run on one host, in the existing box, which `saasdevbox-host doctor` reported as older than the checkout (so the generator used was the box's own, not this commit's). The repository's two setup scripts were run from the shared home; both finished. A project was generated (`saasdevbox new`, 1 min 28 s) and `flutter build linux` of its app took 42 s. Then:

- **isim 0.36.0:** `saasdevbox-emulator start --ios --headless` reached "Ready", `status` saw it, `stop` stopped it. No app was installed on it and no Flutter app was tried. Nothing new about Flutter support.
- **xcross 2.2.2:** it runs in the box (`--version`, `--help`). Its commands are `auth`, `flutter`, `setup`, `sdk` and others; the names I first guessed (`doctor`, `build`, `run`) are subcommands of `xcross flutter`. `xcross flutter doctor` in the generated app, with the iOS platform added by `flutter create --platforms=ios`, passed the project checks (Flutter SDK 3.50.2 at `/opt/flutter` found, packages resolved, release and profile AOT compilers published) and failed five iOS checks, all prerequisites: no `swift`, no Darwin SDK (needs `xcross sdk install Xcode.xip`, so the iOS clang and linker also fail) and no `pymobiledevice3`. It stopped there by design: no build, signing or device step was reached.
- **`xcross setup`** was not run. Its help describes a cached remote setup script that it runs after confirmation (`--yes` skips the confirmation). That is a download-and-run step the pinned checksum does not cover; read the script before running it.
- Plain `flutter build ios` does not exist on Linux (the subcommand is absent), as expected.
- Side effect: my script ran `flutter precache --ios`, which added iOS engine artifacts to the box's Flutter SDK under `/opt/flutter`. The generated project's databases were dropped; the project directory stayed in a scratch folder.

Still open: Swift 6.4, the Darwin SDK from an `Xcode.xip`, an iPhone, and anything past `xcross flutter doctor`; Flutter on isim.

