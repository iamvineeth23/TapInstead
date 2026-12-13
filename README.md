# TapInstead

![TapInstead logo](Resources/logo.png)

TapInstead is a macOS menu bar utility that adds tap-to-click and drag lock to the Apple Magic Mouse. Tap the left side for a primary click, tap the right side for a secondary click, or tap and then touch again to drag. The physical mouse button remains available.

## Requirements

- macOS 11 (Big Sur) or later
- A first- or second-generation Apple Magic Mouse connected via Bluetooth
- Accessibility permission for TapInstead to send mouse events

## Installation

### Download a release

Download `TapInstead.dmg` from [TapInstead Releases](https://github.com/iamvineeth23/TapInstead/releases), open it, and drag `TapInstead.app` onto the **Applications** shortcut. The release also includes a source archive, `TapInstead-macOS.zip`.

### Build from source

The build requires the macOS command-line developer tools. It produces a universal app for Apple Silicon and Intel Macs with ad hoc signing by default.

```bash
git clone https://github.com/iamvineeth23/TapInstead.git
cd TapInstead
./build.sh
cp -r build/TapInstead.app /Applications/
```

To sign with a certificate and private key in your keychain, use the SHA-1 fingerprint from `security find-identity -v -p codesigning`.

```bash
SIGNING_IDENTITY="YOUR_CERTIFICATE_SHA1" ./build.sh
```

To preview the GitHub release disk image locally, install the DMG builder in a virtual environment and build the image.

```bash
python3 -m venv build/dmg-tools
source build/dmg-tools/bin/activate
python -m pip install dmgbuild==1.6.5
./build.sh --dmg
open build/TapInstead.dmg
```

See the [testing guide](docs/TESTING.md) to run the test suite.

### Grant permission

1. Open **TapInstead** from **Applications** and follow the macOS permission prompt.
2. In **System Settings → Privacy & Security**, enable **TapInstead** under **Device Control and Data Access** or **Accessibility**, depending on your macOS version.
3. If TapInstead is missing from the list, click **+** and select `/Applications/TapInstead.app`.

If you are upgrading from an earlier release, grant Accessibility permission to TapInstead and update its Login Items entry if you used one.

The app appears as a mouse icon in the menu bar and starts handling taps when permission is granted.

## Usage

Use the menu bar icon to enable or disable TapInstead. Open **Settings…** to customize gestures. Changes apply immediately and persist between launches.

### Two-finger tap

With **Quick Look in Finder** (the default), select a file in Finder and tap the Magic Mouse with two fingers to preview it. Tap again with two fingers to close the preview, just like pressing Space.

Choose **Right-click** to use two fingers for a secondary click anywhere. One finger then clicks normally across the whole surface unless you enable **Keep the one-finger right-click zone**.

### Drag lock

With **Double-tap to drag** enabled, point at the text or window title bar and tap once on the primary-click side. Touch the primary-click side again within 300 ms, keep your finger on the surface, and move the mouse. Dragging starts after the cursor moves more than five screen points. Lift your finger to release. Turning off tap-to-click or quitting TapInstead also releases the button.

### Right-click zone

The right-click zone starts 60% of the way across the mouse by default. Choose a starting point from 40% to 90% in **Settings…**.

For a value between the menu presets, set the preference directly and restart TapInstead. Values are clamped to 0.1–0.95.

```bash
defaults write de.bharadwaj.tapinstead rightClickThreshold 0.75
```

### Launch at login

In **System Settings → General → Login Items**, add `TapInstead.app` from **Applications**.

## Privacy and compatibility

TapInstead processes touch and pointer events locally. It contacts GitHub only when you choose **Check for Updates…**. No input data is sent. During a drag, TapInstead converts mouse movement into drag events. A physical click or scroll releases the synthetic button before continuing.

TapInstead uses Apple's private `MultitouchSupport` framework to read touch events. Changes to that framework in future macOS releases may affect compatibility.

## Troubleshooting

### Taps do not register

- Confirm that the Magic Mouse is connected in **System Settings → Bluetooth** and that the pointer responds.
- Check that **Tap to Click** is enabled in the TapInstead menu.
- Check the app's permission in **Privacy & Security**. If it stopped working after a rebuild, remove the old entry and add the current `TapInstead.app` again.

### macOS reports that the app is damaged

Download a fresh copy from [TapInstead Releases](https://github.com/iamvineeth23/TapInstead/releases) or build from source. 

### TapInstead disappears from the menu bar

Check **Console → Crash Reports** for a TapInstead report. When reporting the issue, include whether the Mac went to sleep or the Magic Mouse disconnected.

### Adjusting tap sensitivity in source

In [MultitouchManager.swift](Sources/TapInstead/MultitouchManager.swift), adjust `tapTimeThreshold` for tap duration (default 0.25 seconds) or pass `tapMovementThreshold` for cursor movement (default 5 screen points). The separate `surfaceMovementThreshold` limits finger displacement on the mouse surface (default 0.045 on a normalized 0–1 scale). Smaller values make detection stricter. Run `./build.sh` after changing the thresholds.

## Uninstallation

Quit TapInstead and move it from **Applications** to the Trash. If you added it to **Login Items**, remove that entry. You can also remove its permission in **Privacy & Security**.

## Support and contributions

[Open an issue](https://github.com/iamvineeth23/TapInstead/issues) to report a bug or suggest a feature. For bug reports, include your macOS version, Magic Mouse generation, and steps to reproduce the issue.

[Submit a pull request](https://github.com/iamvineeth23/TapInstead/pulls) to contribute changes.

## Credits and license

TapInstead was forked from [MouseToucher by slopcore](https://github.com/slopcore/mousetoucher). It is distributed under the [MIT License](LICENSE).
