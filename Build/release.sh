#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="/tmp/FinderNovySoubor-dist"
DERIVED="$DIST/DerivedData"
APP_NAME="Nový soubor ve Finderu"
APP="$DIST/$APP_NAME.app"
DMG="$DIST/$APP_NAME.dmg"
IDENTITY="F9C9720F7D55FE9E462E7BA31C988CC7F4AA72E1"
API_KEY="/Users/samekt/Documents/programovani/Podpis/AuthKey_248C9LR3S4.p8"
API_KEY_ID="248C9LR3S4"
API_ISSUER="64ad6492-e2fe-4973-9b41-79217eaaa6c5"
ICONSET="$DIST/AppIcon.iconset"
ICON_PNG="$ROOT/Resources/AppIcon-1024.png"

rm -rf "$DIST"
mkdir -p "$DIST" "$ICONSET"

for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$ICON_PNG" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" "$ICON_PNG" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$ROOT/Resources/AppIcon.icns"

xcodebuild \
  -project "$ROOT/NewFileMenu.xcodeproj" \
  -scheme "$APP_NAME" \
  -configuration Release \
  -derivedDataPath "$DERIVED" \
  -destination "generic/platform=macOS" \
  ARCHS="arm64 x86_64" \
  ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_IDENTITY="Developer ID Application" \
  CODE_SIGN_STYLE=Manual \
  DEVELOPMENT_TEAM=5VL45NGMHA \
  ENABLE_HARDENED_RUNTIME=YES \
  OTHER_CODE_SIGN_FLAGS="--timestamp" \
  build

BUILT_APP="$DERIVED/Build/Products/Release/$APP_NAME.app"
ditto "$BUILT_APP" "$APP"
xattr -cr "$APP"
mkdir -p "$APP/Contents/Resources"
cp "$ROOT/Resources/launcher-uninstall.sh" "$APP/Contents/Resources/launcher-uninstall.sh"
chmod 755 "$APP/Contents/Resources/launcher-uninstall.sh"

codesign --force --options runtime --timestamp --entitlements "$ROOT/Resources/FinderSync.entitlements" --sign "$IDENTITY" "$APP/Contents/PlugIns/NewFileMenuFinderSync.appex"
codesign --force --options runtime --timestamp --entitlements "$ROOT/Resources/Host.entitlements" --sign "$IDENTITY" "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")"
ZIP="$DIST/NovySouborFinder-${VERSION}-mac.zip"
SUBMIT_ZIP="$DIST/submit.zip"
ditto -c -k --keepParent "$APP" "$SUBMIT_ZIP"

xcrun notarytool submit "$SUBMIT_ZIP" \
  --key "$API_KEY" \
  --key-id "$API_KEY_ID" \
  --issuer "$API_ISSUER" \
  --wait

xcrun stapler staple "$APP"
xcrun stapler validate "$APP"
ditto -c -k --keepParent "$APP" "$ZIP"

STAGE="$DIST/dmg"
rm -rf "$STAGE"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/$APP_NAME.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
codesign --force --timestamp --sign "$IDENTITY" "$DMG"

xcrun notarytool submit "$DMG" \
  --key "$API_KEY" \
  --key-id "$API_KEY_ID" \
  --issuer "$API_ISSUER" \
  --wait

xcrun stapler staple "$DMG"
xcrun stapler validate "$DMG"
RELEASE_DMG="$DIST/NovySouborFinder-${VERSION}-mac.dmg"
cp "$DMG" "$RELEASE_DMG"
xcrun stapler validate "$RELEASE_DMG"
spctl --assess --verbose=4 --type execute "$APP"
spctl --assess --verbose=4 --type open --context context:primary-signature "$DMG"

mkdir -p "$ROOT/Dist"
cp "$DMG" "$ROOT/Dist/$APP_NAME.dmg"
cp "$RELEASE_DMG" "$ROOT/Dist/NovySouborFinder-${VERSION}-mac.dmg"
cp "$ZIP" "$ROOT/Dist/NovySouborFinder-${VERSION}-mac.zip"

LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
pluginkit -r "$BUILT_APP/Contents/PlugIns/NewFileMenuFinderSync.appex" >/dev/null 2>&1 || true
pluginkit -r "$APP/Contents/PlugIns/NewFileMenuFinderSync.appex" >/dev/null 2>&1 || true
"$LSREGISTER" -u "$BUILT_APP" >/dev/null 2>&1 || true
"$LSREGISTER" -u "$APP" >/dev/null 2>&1 || true
killall NewFileMenuHost >/dev/null 2>&1 || true
killall NewFileMenuFinderSync >/dev/null 2>&1 || true

echo "$ROOT/Dist/$APP_NAME.dmg"
