#!/bin/bash
# Builds a signed, notarized release into dist/: the zip, the Sparkle appcast,
# and the Homebrew cask with the real version and sha256. Uploads nothing.
#
# One-time setup: xcrun notarytool store-credentials whysoslow-notary \
#   --apple-id <apple id> --team-id P75UY3M282
set -euo pipefail
cd "$(dirname "$0")/.."

PROFILE=whysoslow-notary
VERSION=$(sed -n 's/.*MARKETING_VERSION: "\(.*\)"/\1/p' App/project.yml)
ZIP="WhySoSlow-$VERSION.zip"
DIST=dist
SPARKLE_BIN=App/build/SourcePackages/artifacts/sparkle/Sparkle/bin

swift test
rm -rf "$DIST" && mkdir -p "$DIST"

# Archive, then export for Developer ID: the export re-signs Sparkle's helpers with our
# certificate and a timestamp, and drops the debugging entitlement. Notarization needs both.
ARCHIVE=App/build/WhySoSlow.xcarchive
(cd App && xcodegen generate -q && xcodebuild -project WhySoSlow.xcodeproj -scheme WhySoSlow \
  -configuration Release -destination "generic/platform=macOS" -derivedDataPath build \
  -archivePath build/WhySoSlow.xcarchive archive -quiet)
rm -rf App/build/export
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportPath App/build/export \
  -exportOptionsPlist scripts/ExportOptions.plist -quiet
APP=App/build/export/WhySoSlow.app

ditto -c -k --keepParent "$APP" "$DIST/$ZIP"
xcrun notarytool submit "$DIST/$ZIP" --keychain-profile "$PROFILE" --wait
xcrun stapler staple "$APP"
rm "$DIST/$ZIP" && ditto -c -k --keepParent "$APP" "$DIST/$ZIP"
spctl -a -vv "$APP"

"$SPARKLE_BIN/generate_appcast" "$DIST" \
  --download-url-prefix "https://github.com/danielamram/whysoslow/releases/download/v$VERSION/"

# A DMG for people (open it, drag the app to Applications), made after the appcast so Sparkle
# keeps using the zip. Its name has no version, so .../releases/latest/download/WhySoSlow.dmg
# always works as a download link.
DMG="$DIST/WhySoSlow.dmg"
STAGE=$(mktemp -d)
cp -R "$APP" "$STAGE/" && ln -s /Applications "$STAGE/Applications"
hdiutil create -volname WhySoSlow -srcfolder "$STAGE" -ov -format UDZO "$DMG" -quiet
rm -rf "$STAGE"
codesign --sign "Developer ID Application" --timestamp "$DMG"
xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait
xcrun stapler staple "$DMG"
spctl -a -vv -t open --context context:primary-signature "$DMG"

SHA=$(shasum -a 256 "$DIST/$ZIP" | cut -d' ' -f1)
sed -e "s/^  version \".*\"/  version \"$VERSION\"/" -e "s/^  sha256 \".*\"/  sha256 \"$SHA\"/" \
  packaging/homebrew/whysoslow.rb > "$DIST/whysoslow.rb"

cat <<MSG

Ready in $DIST/: $ZIP, WhySoSlow.dmg, appcast.xml, whysoslow.rb
To publish (only after Daniel says go):
  gh release create v$VERSION $DIST/$ZIP $DMG $DIST/appcast.xml --title "WhySoSlow $VERSION"
  copy $DIST/whysoslow.rb to Casks/whysoslow.rb in danielamram/homebrew-tap and push
MSG
