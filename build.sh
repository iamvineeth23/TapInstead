#!/bin/bash

# Build script for TapInstead app (Production)

if [ "$#" -gt 1 ] || { [ "$#" -eq 1 ] && [ "$1" != "--dmg" ]; }; then
    echo "Usage: $0 [--dmg]" >&2
    exit 2
fi

if [ "${1:-}" = "--dmg" ] && ! command -v dmgbuild >/dev/null; then
    echo "Install the DMG builder with: python3 -m pip install dmgbuild==1.6.5" >&2
    exit 1
fi

if [[ -n "${SIGNING_IDENTITY:-}" && ! "$SIGNING_IDENTITY" =~ ^[[:xdigit:]]{40}$ ]]; then
    echo "SIGNING_IDENTITY must be a 40-character SHA-1 fingerprint." >&2
    exit 1
fi

APP_NAME="TapInstead"
APP_SOURCES="Sources/TapInstead"
GESTURE_SOURCES="Sources/TapInsteadLib"
RESOURCE_DIR="Resources"
BUILD_DIR="build"
APP_PATH="$BUILD_DIR/$APP_NAME.app"

echo "=========================================="
echo "Building TapInstead (Universal Binary)"
echo "=========================================="

# Clean previous build
rm -rf "$APP_PATH"
mkdir -p "$BUILD_DIR"

# Create app bundle structure
mkdir -p "$APP_PATH/Contents/MacOS"
mkdir -p "$APP_PATH/Contents/Resources"

# Compile for Apple Silicon (arm64)
echo "📦 Compiling for Apple Silicon (arm64)..."
swiftc -O -o "$BUILD_DIR/${APP_NAME}_arm64" \
    -target arm64-apple-macos12.0 \
    -import-objc-header "$APP_SOURCES/MultitouchBridge.h" \
    -framework Cocoa \
    -framework ApplicationServices \
    -F /System/Library/PrivateFrameworks \
    -framework MultitouchSupport \
    -Xlinker -rpath -Xlinker /System/Library/PrivateFrameworks \
    "$APP_SOURCES"/*.swift "$GESTURE_SOURCES"/*.swift

if [ $? -ne 0 ]; then
    echo "❌ arm64 compilation failed!"
    exit 1
fi

# Compile for Intel (x86_64)
echo "📦 Compiling for Intel (x86_64)..."
swiftc -O -o "$BUILD_DIR/${APP_NAME}_x86_64" \
    -target x86_64-apple-macos12.0 \
    -import-objc-header "$APP_SOURCES/MultitouchBridge.h" \
    -framework Cocoa \
    -framework ApplicationServices \
    -F /System/Library/PrivateFrameworks \
    -framework MultitouchSupport \
    -Xlinker -rpath -Xlinker /System/Library/PrivateFrameworks \
    "$APP_SOURCES"/*.swift "$GESTURE_SOURCES"/*.swift

if [ $? -ne 0 ]; then
    echo "❌ x86_64 compilation failed!"
    exit 1
fi

# Create universal binary
echo "🔗 Creating universal binary..."
lipo -create \
    "$BUILD_DIR/${APP_NAME}_arm64" \
    "$BUILD_DIR/${APP_NAME}_x86_64" \
    -output "$APP_PATH/Contents/MacOS/$APP_NAME"

if [ $? -ne 0 ]; then
    echo "❌ Failed to create universal binary!"
    exit 1
fi

# Clean up temporary files
rm "$BUILD_DIR/${APP_NAME}_arm64" "$BUILD_DIR/${APP_NAME}_x86_64"

# Copy Info.plist
cp "$RESOURCE_DIR/Info.plist" "$APP_PATH/Contents/"

# Package the rounded icon artwork aligned to the macOS icon grid.
echo "🎨 Creating app icon..."
if ! sips -z 512 512 -s format icns "$RESOURCE_DIR/AppIcon.png" \
    --out "$APP_PATH/Contents/Resources/AppIcon.icns" >/dev/null; then
    echo "❌ Failed to create the app icon from AppIcon.png!"
    exit 1
fi

echo "Signing app bundle..."
sign_args=(--force --sign "${SIGNING_IDENTITY:--}")
if [[ -n "${SIGNING_KEYCHAIN:-}" ]]; then
    sign_args+=(--keychain "$SIGNING_KEYCHAIN")
fi
codesign "${sign_args[@]}" "$APP_PATH" || exit 1
codesign --verify --strict --all-architectures "$APP_PATH" || exit 1

echo ""
echo "=========================================="
echo "✅ UNIVERSAL BINARY BUILD COMPLETE!"
echo "=========================================="
echo ""
echo "App location: $APP_PATH"
echo "Architectures: arm64 (Apple Silicon) + x86_64 (Intel)"
echo ""
if [ "${1:-}" = "--dmg" ]; then
    DMG_PATH="$BUILD_DIR/$APP_NAME.dmg"
    DMG_WORK_DIR=$(mktemp -d "$BUILD_DIR/.dmg.XXXXXX") || exit 1
    trap 'rm -rf "$DMG_WORK_DIR"' EXIT

    echo "Creating disk image..."
    if ! dmgbuild -s "$RESOURCE_DIR/dmg-settings.py" -D "app=$APP_PATH" \
        "$APP_NAME" "$DMG_WORK_DIR/$APP_NAME.dmg" ||
        ! mv -f "$DMG_WORK_DIR/$APP_NAME.dmg" "$DMG_PATH"; then
        echo "Failed to create $DMG_PATH" >&2
        exit 1
    fi

    echo "DMG location: $DMG_PATH"
    echo ""
fi

echo "To run the app:"
echo "  open $APP_PATH"
echo ""
echo "To install the app (copy to Applications):"
echo "  cp -r $APP_PATH /Applications/"
echo ""
