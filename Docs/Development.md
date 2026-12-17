# Building KeyStill

Use Xcode 26 with the macOS 26 SDK and Swift 6.2 or later. The app has no third-party dependencies.

```sh
git clone https://github.com/rizamohamedt/keystill.git
cd keystill
swift test
./Scripts/package.sh
```

The tests exercise the real filtering rules and simulate sessions without disabling your keyboard or asking for permissions. The script builds a universal app in `dist/KeyStill.app` and verifies `dist/KeyStill.dmg`. Install `dmgbuild` 1.6.5 if you want the illustrated installer layout. Without it the script uses macOS’s built-in disk image tools.

The layered [Icon Composer file](../Resources/KeyStill.icon) ships with the project. Run `swift Scripts/DrawIcon.swift` from the repository root to regenerate the artwork.

## Contributing

[Report a bug](https://github.com/rizamohamedt/keystill/issues/new?template=bug.yml) with your macOS version, Mac model, keyboard type, and the steps to reproduce it. For filter changes, include a test that covers when keyboard input resumes.

[Release checks](Release.md) · [MIT license](../LICENSE)
