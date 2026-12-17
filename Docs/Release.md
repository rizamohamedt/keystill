# Release checks

Run these commands from a clean checkout of the revision you plan to publish. The packaging script uses the version in `Resources/Info.plist`. Install `dmgbuild` 1.6.5 for the drag-to-Applications layout.

```sh
swift test -Xswiftc -warnings-as-errors
./Scripts/package.sh
```

The build mounts the image read-only and checks the Applications shortcut, launch executable, app identifier, icon assets, menu bar setting, signature and both CPU architectures.

For a manual check on a test Mac, install the app from the image. Confirm that enabling Accessibility leaves the keyboard active until you click Start. In a blank TextEdit document, try a short session and check that typing is suppressed, the mouse still moves, and Stop restores typing. Repeat with the timer running to completion. Avoid power and lock keys.

## Publish and verify

Attach both `dist/KeyStill.dmg` and `dist/KeyStill.dmg.sha256` to the same public GitHub release. Keep those filenames unchanged and mark that release as latest. Include the signing and notarization status in the release notes.

```sh
./Scripts/check-download.sh dist/KeyStill.dmg
```

This exercises the README download URL over HTTPS without GitHub credentials. It checks the public checksum, compares the bytes with the original image and checks the mounted app again. To inspect an existing release without a local copy, omit the argument. A matching checksum confirms file integrity. It does not establish the publisher’s identity.
