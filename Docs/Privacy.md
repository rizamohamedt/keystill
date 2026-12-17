# Keyboard access and privacy

KeyStill needs Accessibility permission to stop keyboard events from reaching other apps. It uses this access only after you click **Start**. The app can work offline. It has no network calls, analytics, or keystroke history.

## During a session

The [event filter](../Sources/KeyStill/KeyboardFilter.swift) discards key presses, releases, modifier changes and any media controls that reach it. The animated key responds to a press without reading the character or key code. Only the timer preference and floating bar position are saved by KeyStill.

Built-in and external keyboards are affected, including navigation shortcuts. The mouse and trackpad keep working. Power, Touch ID and special lock keys can still trigger system actions.

## When input returns

Click **Stop**, quit KeyStill, or let the timer finish. The [countdown](../Sources/KeyStill/CleaningSession.swift) and the filter both check elapsed time so the two-minute limit holds even if a screen update is delayed. Sleep, user switching and a detected interruption end the session. If Secure Input prevents filtering, KeyStill asks you to leave the protected field.

## Removing access

Turn off KeyStill in **System Settings → Privacy & Security → Accessibility**. You can also [remove the app from the list](https://support.apple.com/guide/mac-help/allow-accessibility-apps-to-access-your-mac-mh43185/mac). To uninstall, quit from the menu bar and move KeyStill to the Trash.

[Back to KeyStill](../README.md)
