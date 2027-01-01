#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
target="$(uname -m)-apple-macosx13.0"
# Only the disposable CI user, never the app or an installed user's preferences.
defaults write com.apple.universalaccess reduceTransparency -bool false || true
git show b9147bb6ca5eb7e776c788385331dd3112d8ffde:Native/Panel.swift > "$tmp/PreviousPanel.swift"
# Attach identical non-sizing probes to both SwiftUI views in disposable copies.
python3 - "$tmp" <<'PY'
from pathlib import Path
import sys
out=Path(sys.argv[1])
for old in (True,False):
    path=out/('PreviousPanel.swift' if old else 'Panel.swift')
    src=path.read_text() if old else Path('Native/Panel.swift').read_text()
    if old:
        src=src.replace('card()', 'previousCard()').replace('struct Panel: View','struct PreviousPanel: View')
    else:
        # On virtual displays AppKit may still force Reduce Transparency.
        # Exercise the default card fill independently of the host fallback.
        src=src.replace('if reduceTransparency { return Color(nsColor: .textBackgroundColor) }',
            'if reduceTransparency && !CommandLine.arguments.contains("standard") { return Color(nsColor: .textBackgroundColor) }')
    target='Text(page.rawValue).font(.system(size: 15, weight: .semibold))'
    assert src.count(target)==1
    src=src.replace(target,target+'.background(Measurement(title: page.rawValue))')
    src=src.replace('Banner(model: model)', 'Banner(model: model).onAppear { Measurement.content = "吉大校园网" }')
    src=src.replace('option("sunrise", "唤醒后自动重连", $model.reconnect)', 'option("sunrise", "唤醒后自动重连", $model.reconnect).onAppear { Measurement.content = "偏好设置" }')
    hook='.onReceive(NotificationCenter.default.publisher(for: NSPopover.didCloseNotification))'
    assert src.count(hook)==1
    path.write_text(src.replace(hook,''' .onReceive(NotificationCenter.default.publisher(for: Notification.Name("PanelTest.navigate"))) { event in
            switch event.object as? String {
            case "settings": go(.settings)
            case "back": go(previous)
            case "done": go(.home)
            default: break
            }
        }
        '''+hook))
src=Path('Native/Connection.swift').read_text().replace('private(set) var phase','var phase')
(out/'Connection.swift').write_text(src)
PY
for src in Native/Core/*.cpp encrypt/{md4,md5,sha1}.cpp MacPower.mm; do
    flags=(-std=c++17 -fblocks -target "$target" -I.)
    if [[ "$src" == *.mm ]]; then flags+=(-fobjc-arc); fi
    xcrun --sdk macosx clang++ "${flags[@]}" -c "$src" -o "$tmp/$(basename "$src").o"
done
xcrun --sdk macosx swiftc -swift-version 5 -parse-as-library -target "$target" \
    -module-name PanelTest -import-objc-header Native/Bridge.h qa/PanelTest.swift \
    Native/{Recovery,Details,Skyline,Vault}.swift "$tmp"/*.swift "$tmp"/*.o \
    -lc++ -framework IOKit -framework ServiceManagement -framework SystemConfiguration \
    -framework Security -framework AppKit -framework SwiftUI -o "$tmp/PanelTest"
cp Native/Dingxin.jpg "$tmp/"
mkdir -p panels
xcrun vtool -show-build "$tmp/PanelTest"
failed=0
for mode in offline online; do
  "$tmp/PanelTest" old "$mode" || failed=1
  "$tmp/PanelTest" new "$mode" standard || failed=1
  "$tmp/PanelTest" new "$mode" standard notice || failed=1
  "$tmp/PanelTest" new "$mode" standard dark || failed=1
  "$tmp/PanelTest" new "$mode" standard dark notice || failed=1
done
exit "$failed"
