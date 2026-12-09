# MagicTap

![MagicTap logo](Resources/logo.png)

MagicTap is a macOS menu bar utility that adds tap-to-click and drag lock to the Apple Magic Mouse. Tap the left side for a primary click, tap the right side for a secondary click, or tap with two fingers to toggle drag lock. The physical mouse button remains available.

## Requirements

- macOS 11 (Big Sur) or later
- A first- or second-generation Apple Magic Mouse connected via Bluetooth
- Accessibility permission for MagicTap to send mouse events

## Installation

### Download a release

Download `MagicTap.dmg` from [MagicTap Releases](https://github.com/iamvineeth23/MagicTap/releases), open it, and move `MagicTap.app` to **Applications**. The release also includes a source archive, `MagicTap-macOS.zip`.

### Build from source

The build requires the macOS command-line developer tools. It produces an ad-hoc-signed universal app for Apple Silicon and Intel Macs.

```bash
git clone https://github.com/iamvineeth23/MagicTap.git
cd MagicTap
./build.sh
cp -r build/MagicTap.app /Applications/
```

See the [testing guide](docs/TESTING.md) to run the test suite.

### Grant permission

1. Open **MagicTap** from **Applications** and follow the macOS permission prompt.
2. In **System Settings → Privacy & Security**, enable **MagicTap** under **Device Control and Data Access** or **Accessibility**, depending on your macOS version.
3. If MagicTap is missing from the list, click **+** and select `/Applications/MagicTap.app`.

The app appears as a mouse icon in the menu bar and starts handling taps when permission is granted.

## Usage

Use the menu bar icon to toggle **Tap to Click**, view the drag-lock status, adjust the **Right Click Zone**, or quit the app.

### Drag lock

Tap with two fingers to hold down the primary mouse button, then move the mouse to drag. Tap with two fingers again to release. A one-finger tap also releases an active drag lock without sending another click. Turning off tap-to-click or quitting MagicTap releases the button as well.

### Right-click zone

The right-click zone starts 60% of the way across the mouse by default. Choose a starting point from 40% to 90% in the **Right Click Zone** menu. MagicTap remembers the setting between launches.

For a value between the menu presets, set the preference directly and restart MagicTap. Values are clamped to 0.1–0.95.

```bash
defaults write io.github.iamvineeth23.magictap rightClickThreshold 0.75
```

### Launch at login

In **System Settings → General → Login Items**, add `MagicTap.app` from **Applications**.

## Privacy and compatibility

MagicTap processes touch and pointer events locally and makes no network requests. Drag lock modifies mouse movement events only while a drag is active.

MagicTap uses Apple's private `MultitouchSupport` framework to read touch events. Changes to that framework in future macOS releases may affect compatibility.

## Troubleshooting

### Taps do not register

- Confirm that the Magic Mouse is connected in **System Settings → Bluetooth** and that the pointer responds.
- Check that **Tap to Click** is enabled in the MagicTap menu.
- Check the app's permission in **Privacy & Security**. If it stopped working after a rebuild, remove the old entry and add the current `MagicTap.app` again.

### macOS reports that the app is damaged

Download a fresh copy from [MagicTap Releases](https://github.com/iamvineeth23/MagicTap/releases) or build from source. If the error persists, [open an issue](https://github.com/iamvineeth23/MagicTap/issues) with the exact message and your macOS version.

### Adjusting tap sensitivity in source

In [MultitouchManager.swift](Sources/MagicTap/MultitouchManager.swift), adjust `tapTimeThreshold` for tap duration (default 0.25 seconds) or pass `tapMovementThreshold` for cursor movement (default 5 screen points). The separate `surfaceMovementThreshold` limits finger displacement on the mouse surface (default 0.045 on a normalized 0–1 scale). Smaller values make detection stricter. Run `./build.sh` after changing the thresholds.

## Uninstallation

Quit MagicTap and move it from **Applications** to the Trash. If you added it to **Login Items**, remove that entry. You can also remove its permission in **Privacy & Security**.

## Support and contributions

[Open an issue](https://github.com/iamvineeth23/MagicTap/issues) to report a bug or suggest a feature. For bug reports, include your macOS version, Magic Mouse generation, and steps to reproduce the issue.

[Submit a pull request](https://github.com/iamvineeth23/MagicTap/pulls) to contribute changes.

## Credits and license

MagicTap was forked from [MouseToucher by slopcore](https://github.com/slopcore/mousetoucher). It is distributed under the [MIT License](LICENSE).
