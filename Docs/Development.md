# Building KeyStill

Use Xcode 26 with the macOS 26 SDK and Swift 6.2 or later. The app has no third-party dependencies.

```sh
git clone https://github.com/rizamohamedt/keystill.git
cd keystill
swift test
./Scripts/package.sh --app-only
open dist/KeyStill.app
```

The tests exercise the filtering rules and simulate sessions without disabling your keyboard or requesting permissions. The app-only build includes both Apple silicon and Intel binaries, bundles the icons and verifies the ad hoc signature. It leaves existing disk images and checksums untouched.

To keep using your build, move the app to Applications before granting [Accessibility access](Setup.md#2-enable-accessibility-once). After rebuilding, macOS may ask you to grant access again.

## Build a disk image

Run `./Scripts/package.sh` to build the app and verify `dist/KeyStill.dmg`. Install `dmgbuild` 1.6.5 for the illustrated installer layout. Without it, the script uses macOS’s built-in disk image tools.

## App icon

The layered [Icon Composer file](../Resources/KeyStill.icon) ships with the project. Run `swift Scripts/DrawIcon.swift` from the repository root to regenerate the artwork.

## Website

The [KeyStill website](https://rizamohamedt.github.io/keystill/) lives in [site](../site). Preview it with `python3 -m http.server 8080 --bind 127.0.0.1 --directory site` and open [localhost](http://127.0.0.1:8080/).

Run `python3 Scripts/check-site.py` and `node --check site/demo.js` from the repository root. The [Website workflow](../.github/workflows/pages.yml) runs these checks on pull requests that touch the site and publishes changes from `main` to GitHub Pages.

## Contributing

[Report a bug](https://github.com/rizamohamedt/keystill/issues/new?template=bug.yml) with your macOS version, Mac model, keyboard type, and the steps to reproduce it. For filter changes, include a test that covers when keyboard input resumes.

[Release checks](Release.md) · [MIT license](../LICENSE)
