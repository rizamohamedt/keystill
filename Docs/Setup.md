# How to disable your Mac keyboard for cleaning

KeyStill temporarily blocks typing on your MacBook and any connected keyboards. Your mouse and trackpad keep working, so you can stop the timer with one click. You can leave your Mac on and your apps open.

[Download KeyStill.dmg](https://github.com/rizamohamedt/keystill/releases/latest/download/KeyStill.dmg) for macOS 14 or later. The same download works on Apple silicon and Intel Macs.

## 1. Install the app

Open **KeyStill.dmg** from Downloads. Drag the blue **K** onto **Applications**. Eject the disk image and open **KeyStill** from Applications.

**If macOS says it can’t verify the developer**, the public build is ad hoc signed and unnotarized. Review [Apple’s guide](https://support.apple.com/en-us/102445) before proceeding. If you trust this copy, dismiss the alert and open **System Settings → Privacy & Security**. Scroll to Security, find the message for KeyStill, and click **Open Anyway**. Confirm when prompted. This exception applies to KeyStill alone.

## 2. Enable Accessibility once

Click **Start**, then **Open Settings**. If macOS asks whether to open System Settings, accept. In **Privacy & Security → Accessibility**, turn on **KeyStill**. If the app is missing, click **+**, choose **Applications → KeyStill**, and click **Open**.

<img src="Access.png" width="408" alt="The first-run KeyStill panel showing Open Settings and Back.">

KeyStill needs its own permission to pause keyboard input. Giving Terminal permission won’t cover the app. KeyStill never asks you for your password. macOS may ask you to confirm changes to System Settings.

## 3. Try a short clean

Look for the keyboard icon at the top of the screen. Click it if the controls are hidden. Select **30s** and click **Start**. Wait for **Keyboard paused** and the countdown.

<img src="Cleaning.png" width="408" alt="Keyboard paused with a countdown and Stop button.">

Click **Stop** with the mouse or trackpad to restore typing immediately. Otherwise, the timer restores it for you. Even during cleaning, avoid the power button, the lock key and Touch ID.

## Common questions

**Can I disable just the built-in MacBook keyboard?**<br>
KeyStill pauses all keyboards in your current macOS session. You can’t use an external keyboard to type while the built-in keyboard is paused.

**Will cleaning the keyboard lock my screen?**<br>
Ordinary shortcuts are blocked, but the power button, Touch ID and dedicated lock keys can still lock the screen. Avoid pressing them.

**How do I unlock the keyboard without typing?**<br>
Click **Stop** on the floating bar or right-click the menu bar lock and choose **Stop Cleaning**. If you can’t reach either control, the timer expires within two minutes.

## Troubleshooting

| What you see | What to do |
| --- | --- |
| The download won’t start | Open [Releases](https://github.com/rizamohamedt/keystill/releases/latest) and select **KeyStill.dmg** under Assets. |
| No Dock icon | KeyStill lives in the menu bar. Reopen it from Applications to bring the controls back. |
| The permission message keeps coming back | Quit KeyStill from the menu bar. Remove the old KeyStill entry from Accessibility with **–**, add the copy in Applications with **+**, then reopen KeyStill. |
| Secure Input is active | Leave the password field or app using Secure Input, then try again. |

## Menu bar controls

Drag the blue key to the top left, center, or right of a display. KeyStill remembers the position and timer. Hover to reveal the close button, or click the menu bar keyboard to hide the idle controls. Right-click the menu bar icon for positioning and quit options.

The bar uses native Liquid Glass on macOS 26 and standard system materials on macOS 14 and 15. It follows Light and Dark appearances, Reduce Motion, and Reduce Transparency. VoiceOver announces session changes. Choose a short timer if you rely on keyboard navigation.

[Watch the demo](KeyStill.gif) · [Keyboard access and privacy](Privacy.md) · [Back to KeyStill](../README.md)
