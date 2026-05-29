#!/bin/bash
set -e

BUILD_DIR=".build/app"
APP_NAME="SpriteSplit"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"

echo "🔨 Building SpriteSplit..."
swift build -c release

echo "📦 Creating app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

# Copy executable
cp ".build/release/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/"

# Copy Info.plist (from template)
cp "Sources/$APP_NAME/Resources/Info.template.plist" "$APP_BUNDLE/Contents/Info.plist"

# Create PkgInfo
echo "APPL????" > "$APP_BUNDLE/Contents/PkgInfo"

echo "✅ App bundle created at $APP_BUNDLE"
echo "Run: open $APP_BUNDLE"
