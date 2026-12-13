# TapInstead

![TapInstead logo](Resources/logo.png)

TapInstead adds tap-to-click, dragging, and Finder Quick Look gestures to the Apple Magic Mouse on macOS 12 or later.

## Features

- **Tap to click** — Left-click or right-click without pressing the mouse button.
- **Double-tap to drag** — Select text, move windows, and drag files.
- **Customizable two-finger taps** — Preview files in Finder, right-click, or turn the gesture off.
- **Adjustable right-click area** — Set the size of the right-click zone with a visual preview.

## Installation

1. Download and open `TapInstead.dmg` from [Releases](https://github.com/iamvineeth23/TapInstead/releases).
2. Drag **TapInstead** to **Applications** and open it.

3. Grant Accessibility access when prompted so TapInstead can send mouse events.

### Build from source

Requires Xcode Command Line Tools.

```bash
git clone https://github.com/iamvineeth23/TapInstead.git
cd TapInstead
./build.sh
```

Move `build/TapInstead.app` to **Applications**, open it, and grant Accessibility access.


## Usage

- **Click** — Tap the left side to left-click or the right side to right-click.
- **Drag** — With **Double-tap to drag** enabled, tap the left side once, then touch and hold it within 300 ms. Move the mouse to drag and lift your finger to release.
- **Quick Look** — Select a file in Finder and tap with two fingers to open or close its preview.

Use the menu bar icon to toggle tap-to-click or customize gestures in **Settings**.


## Troubleshooting

### Taps do not register

- Confirm under **Menu → Troubleshoot** if all checks are passed.
- Check the app's permission in **Privacy & Security**. Remove the app from **Device Control and Data Access** and add it back again.

## Privacy and compatibility

TapInstead processes touch and pointer events locally. It contacts GitHub only when you choose **Check for Updates…**. No input data is sent. During a drag, TapInstead converts mouse movement into drag events. A physical click or scroll releases the synthetic button before continuing.

TapInstead uses Apple's private `MultitouchSupport` framework to read touch events. Changes to that framework in future macOS releases may affect compatibility.


## License

Forked from [MouseToucher by slopcore](https://github.com/slopcore/mousetoucher). Licensed under the [MIT License](LICENSE).
