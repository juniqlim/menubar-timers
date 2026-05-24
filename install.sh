#!/bin/sh
# Build MenuBarTimersApp in release mode, package it as a .app bundle,
# and install it into /Applications.
set -eu

APP_NAME="MenuBarTimers"
EXECUTABLE="MenuBarTimersApp"
BUNDLE_ID="com.juniqlim.menubartimers"
INSTALL_DIR="/Applications"

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

echo "==> Building release..."
swift build -c release --product "$EXECUTABLE"

BIN="$(swift build -c release --product "$EXECUTABLE" --show-bin-path)/$EXECUTABLE"

APP_DIR="$INSTALL_DIR/$APP_NAME.app"
echo "==> Packaging $APP_DIR ..."
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"

cp "$BIN" "$APP_DIR/Contents/MacOS/$EXECUTABLE"

cat > "$APP_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundleExecutable</key>
    <string>$EXECUTABLE</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
PLIST

echo "==> Signing (ad-hoc)..."
codesign --force --deep --sign - "$APP_DIR"

echo "==> Installed: $APP_DIR"
echo "    Launch with: open \"$APP_DIR\""
