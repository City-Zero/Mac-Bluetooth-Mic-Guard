#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Mac Bluetooth Mic Guard"
APP_DIR="$ROOT_DIR/build/$APP_NAME.app"
CONTENTS="$APP_DIR/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"

cd "$ROOT_DIR"
swift build -c release

rm -rf "$APP_DIR"
mkdir -p "$MACOS" "$RESOURCES/en.lproj" "$RESOURCES/zh-Hans.lproj"
cp "$ROOT_DIR/.build/release/MacBluetoothMicGuard" "$MACOS/$APP_NAME"

cat > "$CONTENTS/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>Mac Bluetooth Mic Guard</string>
    <key>CFBundleIdentifier</key>
    <string>local.mac-bluetooth-mic-guard</string>
    <key>CFBundleName</key>
    <string>Mac Bluetooth Mic Guard</string>
    <key>CFBundleDisplayName</key>
    <string>Mac Bluetooth Mic Guard</string>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleLocalizations</key>
    <array>
        <string>en</string>
        <string>zh-Hans</string>
    </array>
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
    <key>NSAppleEventsUsageDescription</key>
    <string>Mac Bluetooth Mic Guard reads playback state from the selected player so it can switch the system input microphone while that player is playing.</string>
</dict>
</plist>
PLIST

cat > "$RESOURCES/en.lproj/InfoPlist.strings" <<'STRINGS'
NSAppleEventsUsageDescription = "Mac Bluetooth Mic Guard reads playback state from the selected player so it can switch the system input microphone while that player is playing.";
STRINGS

cat > "$RESOURCES/zh-Hans.lproj/InfoPlist.strings" <<'STRINGS'
NSAppleEventsUsageDescription = "Mac Bluetooth Mic Guard 会读取所选播放器的播放状态，以便在该播放器播放时切换系统输入麦克风。";
STRINGS

codesign --force --deep --sign - "$APP_DIR" >/dev/null
echo "$APP_DIR"
