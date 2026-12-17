<p align="center">
  <img src="Docs/Logo.png" width="116" height="116" alt="keystill app icon">
</p>

<h1 align="center">keystill</h1>

<p align="center">
  a free mac keyboard cleaner that lives in your menu bar.<br>
  pause typing for 30 seconds, 1 minute, or 2 minutes. your mouse and trackpad stay active.
</p>

<p align="center">
  <a href="https://github.com/rizamohamedt/keystill/releases/latest/download/KeyStill.dmg"><img src="Docs/Download.svg" width="230" alt="download keystill for macos"></a>
  <br>
  <sub>macos 14+ &nbsp; · &nbsp; apple silicon and intel &nbsp; · &nbsp; <a href="https://rizamohamedt.github.io/keystill/">website</a> &nbsp; · &nbsp; <a href="https://github.com/rizamohamedt/keystill/releases/latest">release notes</a></sub>
</p>

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="Docs/Ready.png">
    <img src="Docs/KeyStill.gif" width="408" alt="choosing a 30-second timer, watching the countdown, and restoring the keyboard early">
  </picture>
</p>

### quick start

1. open the disk image, drag keystill to applications, and launch it from there.
2. click **start** → **open settings** and enable keystill under **accessibility**.
3. choose a timer and click **start** again. wait for **keyboard paused** before cleaning.

click **stop** to type again, or let the timer run out. avoid touch id, power, and lock keys. they can still lock your mac.

> the download isn’t notarized by apple. if macos blocks it, see the [illustrated setup guide](Docs/Setup.md).

### how it works

a [core graphics event tap](Sources/KeyStill/KeyboardFilter.swift) blocks key presses, releases, and modifier changes on built-in and external keyboards. it checks the deadline on every event, so a delayed countdown can’t extend the pause. keystill never logs keystrokes or sends data over the network.

the [swiftui controls](Sources/KeyStill/Controls.swift) use liquid glass on macos 26 and system materials on earlier versions. the keycap reacts to a press without knowing which key you touched.

### build your own

use xcode 26 with swift 6.2 or later. no third-party dependencies are required.

```sh
git clone https://github.com/rizamohamedt/keystill.git
cd keystill
swift test
./Scripts/package.sh --app-only
open dist/KeyStill.app
```

to build the universal app and a disk image, run `./Scripts/package.sh` without the flag.

---

<p align="center">
  <a href="Docs/Setup.md">setup &amp; troubleshooting</a> &nbsp; · &nbsp;
  <a href="Docs/Privacy.md">privacy</a> &nbsp; · &nbsp;
  <a href="Docs/Development.md">development</a> &nbsp; · &nbsp;
  <a href="https://github.com/rizamohamedt/keystill/issues/new?template=bug.yml">report a bug</a> &nbsp; · &nbsp;
  <a href="LICENSE">mit license</a>
</p>
