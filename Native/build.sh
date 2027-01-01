#!/bin/bash
# Build from the repository or the source archive bundled with the app.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Only the archive and About screen carry a version. Keep the installed path stable.
readonly product='JLU Campus'
for field in CFBundleName CFBundleDisplayName; do
    if [[ "$(plutil -extract "$field" raw Native/Info.plist)" != "$product" ]]; then
        echo "Expected $field to be $product" >&2
        exit 1
    fi
done
version="$(plutil -extract CFBundleShortVersionString raw Native/Info.plist)"
app="$tmp/disk/$product.app"
resources="$app/Contents/Resources"
mkdir -p "$resources" "$app/Contents/MacOS" build
target=arm64-apple-macosx13.0
for src in Native/Core/*.cpp encrypt/{md4,md5,sha1}.cpp MacPower.mm; do
    flags=(-std=c++17 -O2 -fblocks -target "$target" -I.)
    if [[ "$src" == *.mm ]]; then flags+=(-fobjc-arc); fi
    xcrun --sdk macosx clang++ "${flags[@]}" -c "$src" -o "$tmp/$(basename "${src%.*}").o"
done
xcrun --sdk macosx swiftc -swift-version 5 -parse-as-library -target "$target" \
    -module-name JLUCampus -import-objc-header Native/Bridge.h -O -whole-module-optimization \
    Native/*.swift "$tmp"/*.o -lc++ -framework IOKit -framework ServiceManagement \
    -framework SystemConfiguration -framework Security -framework AppKit -framework SwiftUI -o "$app/Contents/MacOS/JLUCampus"
cp Native/Info.plist "$app/Contents/"
cp Native/Dingxin.jpg Campus.icns LICENSE AGPL-3.txt NOTICE.md "$resources/"
cp Native/README.md "$resources/Native.md"
zip -q "$resources/Source.zip" Native/*.{swift,h,sh,plist,md,jpg} Native/Core/*.{cpp,h} \
    Native/Tests/*.{swift,cpp} Campus.icns LICENSE AGPL-3.txt NOTICE.md DogcomSocket.h \
    MacPower.{hpp,mm} encrypt/{md4,md5,sha1}.{cpp,h}
codesign --force --sign - "$app"
codesign --verify --strict --verbose=2 "$app"
ln -s /Applications "$tmp/disk/Applications"
out="build/JLU-Campus-$version-arm64.dmg"
hdiutil create -ov -format UDZO -volname "$product" -srcfolder "$tmp/disk" "$out"
hdiutil verify "$out"
echo "$out"
