<p align="center">
  <img src="Docs/Logo.png" alt="" width="108">
</p>

<h1 align="center">KeyStill</h1>

<p align="center"><strong>Pause your keyboard for a quick clean.</strong><br>
Your mouse and trackpad keep working. The keys come back automatically.</p>

<p align="center">
  <a href="https://github.com/rizamohamedt/keystill/releases/latest/download/KeyStill.dmg"><strong>Download for Mac</strong></a> &nbsp; · &nbsp;
  <a href="https://github.com/rizamohamedt/keystill/releases">Release notes</a> &nbsp; · &nbsp;
  <a href="#build-from-source">Build from source</a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="Docs/Ready.png">
    <img src="Docs/KeyStill.gif" width="530" alt="KeyStill switches to 30 seconds, shows a live countdown and Stop button, then confirms that the keyboard is restored.">
  </picture>
</p>

<p align="center">macOS 14+ &nbsp; · &nbsp; Apple silicon and Intel &nbsp; · &nbsp; MIT license</p>

## First clean

1. Open the [disk image](https://github.com/rizamohamedt/keystill/releases/latest/download/KeyStill.dmg), drag **KeyStill** to **Applications**, and open it from there.
2. Click the keyboard in the menu bar. Choose **30s**, **1m**, or **2m**, then click **Start**.
3. On first use, choose **Open Settings** and enable **KeyStill** in **Privacy & Security → Accessibility**. If it’s missing, use **+** to add KeyStill from Applications. Return to the bar and click **Start** again.
4. Wait for **Keyboard paused** before cleaning. Click **Stop** with your mouse or trackpad to finish early, or let the timer run out.

**Keep clear of Touch ID, power, and dedicated lock keys.** macOS can handle those outside the keyboard filter. KeyStill pauses ordinary keyboard input across the current session, including external keyboards and keyboard shortcuts. Choose a short timer if you rely on keyboard navigation.

### Opening the download

The public build is ad hoc signed and has not been notarized by Apple. If macOS blocks launch because it cannot verify the developer, review [Apple’s guidance on opening apps](https://support.apple.com/en-us/102445). Only if you trust the download, use **Open Anyway** in **System Settings → Privacy & Security**. You can also build your own copy below.

## At a glance

| Choose a timer | Clean | Resume typing |
|:---:|:---:|:---:|
| ![A blue K key beside three duration options and Start](Docs/Ready.png) | ![Keyboard paused with 28 seconds remaining and a Stop button](Docs/Cleaning.png) | ![A checkmark and Keyboard restored](Docs/Restored.png) |

Drag the blue key to the top left, center, or right of a display. KeyStill remembers the position and your last timer. Hover to reveal the close button, or click the menu bar keyboard to hide the idle controls. Right-click the menu bar icon for positioning, **Stop Cleaning**, or **Quit KeyStill**.

The floating bar uses SwiftUI and native Liquid Glass on macOS 26, with standard system materials on macOS 14 and 15. Controls have VoiceOver labels, and session changes are announced. The bar follows Light and Dark appearances, Reduce Motion, and Reduce Transparency.

## What happens to my input?

[KeyboardFilter.swift](Sources/KeyStill/KeyboardFilter.swift) uses a Core Graphics session event tap while cleaning. It discards key presses, releases, modifier changes, and media controls that reach the tap. A press animates the keycap without identifying which key you pressed. KeyStill has no network calls, analytics, or keystroke history.

The countdown and event filter check a monotonic deadline. The filter stops after at most two minutes, even if a display update is delayed. Quitting releases the tap. The app also ends a session on sleep, user switching, or a detected interruption. If Secure Input is active, leave the password field or application using it and try again.

You can [revoke Accessibility permission](https://support.apple.com/guide/mac-help/allow-accessibility-apps-to-access-your-mac-mh43185/mac) at any time. After changing builds, you may need to remove the previous entry and add the new copy. To uninstall, quit KeyStill, remove its permission, and move it to the Trash.

## Build from source

Use Xcode 26 with the macOS 26 SDK and Swift 6.2 or later. The app has no third-party dependencies.

```sh
git clone https://github.com/rizamohamedt/keystill.git
cd keystill
swift test
./Scripts/package.sh
```

The tests exercise the real filtering rules and simulate sessions without disabling your keyboard or asking for permissions. The script builds a universal app in `dist/KeyStill.app` and verifies `dist/KeyStill.dmg`. Install `dmgbuild` 1.6.5 if you want the illustrated installer layout. Without it the script uses macOS’s built-in disk image tools.

The layered [Icon Composer file](Resources/KeyStill.icon) ships with the project. Run `swift Scripts/DrawIcon.swift` from the repository root to regenerate the artwork.

## Contributing

[Report a bug](https://github.com/rizamohamedt/keystill/issues/new) with your macOS version, Mac model, keyboard type, and the steps to reproduce it. For filter changes, include a test that covers when keyboard input resumes.

[MIT license](LICENSE)
