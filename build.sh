#!/bin/bash

# Configuration
APP_NAME="FloatMe"
APP_DIR="$APP_NAME.app"
BIN_DIR="$APP_DIR/Contents/MacOS"
RES_DIR="$APP_DIR/Contents/Resources"
INFO_PLIST="$APP_DIR/Contents/Info.plist"

# Clean previous build
rm -rf "$APP_DIR"

# Create directories
mkdir -p "$BIN_DIR"
mkdir -p "$RES_DIR"

# Create Info.plist
cat > "$INFO_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.example.floatme</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSCameraUsageDescription</key>
    <string>We need camera access to display your beautiful face while screen recording.</string>
</dict>
</plist>
EOF

# Copy Resources
if [ -f "AppIcon.icns" ]; then
    cp AppIcon.icns "$RES_DIR/"
fi

# Compile
swiftc app.swift -parse-as-library -o "$BIN_DIR/$APP_NAME"
if [ $? -eq 0 ]; then
    echo "Successfully built $APP_NAME.app"
else
    echo "Compilation failed"
    exit 1
fi
