#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ "$(uname -s)" == Darwin ]] || { echo '需要 macOS'; exit 1; }
for tool in qmake make macdeployqt codesign hdiutil lipo ditto; do command -v "$tool" >/dev/null; done
[[ "$(qmake -query QT_VERSION)" = 6.5.3 ]] || { echo '请将 Qt 6.5.3 的 macos/bin 加入 PATH'; exit 1; }
base="$PWD"
mkdir -p out
temp=$(mktemp -d "$base/out/build.XXXXXXXX")
cd "$temp"
qmake "$base/DrCOM_JLU_Qt.pro" CONFIG-=debug CONFIG+=release QMAKE_MACOSX_DEPLOYMENT_TARGET=12.0 QMAKE_APPLE_DEVICE_ARCHS=arm64
make -j4
macdeployqt DrCOM_JLU_Qt.app -always-overwrite -no-codesign
mkdir image
app='image/JLU Campus.app'
mv DrCOM_JLU_Qt.app "$app"
r="$app/Contents/Resources"
mkdir -p "$r"
cp "$base"/{Campus.png,Campus.icns,NOTICE.md,AGPL-3.txt,LGPL-3.txt,BUILD-MAC.txt} "$r/"
cp "$base/LICENSE" "$r/LICENSE.txt"
cp "$base/singleinstance/LICENSE" "$r/SingleApplication-MIT.txt"
cp "$base/Bundle.plist" "$app/Contents/Info.plist"
mkdir src
while IFS= read -r file; do
    mkdir -p "src/$(dirname "$file")"
    cp "$base/$file" "src/$file"
done < "$base/SOURCE-FILES.txt"
ditto -c -k --keepParent src "$r/Source.zip"
while IFS= read -r -d '' f; do
    if file -b "$f" | grep -q 'Mach-O universal'; then
        lipo "$f" -thin arm64 -output "$f.thin"
        chmod 755 "$f.thin"
        mv "$f.thin" "$f"
    fi
done < <(find "$app/Contents/Frameworks" "$app/Contents/PlugIns" -type f -print0)
codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"
ln -s /Applications image/Applications
hdiutil create -volname 'JLU Campus' -srcfolder image -format UDZO JLU-Campus-1.2.0-arm64.dmg
hdiutil verify JLU-Campus-1.2.0-arm64.dmg
echo "$temp/JLU-Campus-1.2.0-arm64.dmg"
