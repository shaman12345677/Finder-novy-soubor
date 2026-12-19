#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="/private/tmp/NewFileMenuBuild"
APP="$BUILD_DIR/Build/Products/Release/Nový soubor ve Finderu.app"

xcodebuild -quiet \
  -project "$ROOT/NewFileMenu.xcodeproj" \
  -scheme "Nový soubor ve Finderu" \
  -configuration Release \
  -derivedDataPath "$BUILD_DIR" \
  CODE_SIGN_IDENTITY=- \
  build

mkdir -p "$APP/Contents/Resources"
cp "$ROOT/Resources/launcher-uninstall.sh" "$APP/Contents/Resources/launcher-uninstall.sh"
chmod 755 "$APP/Contents/Resources/launcher-uninstall.sh"
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict "$APP"
echo "$APP"
