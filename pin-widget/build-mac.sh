#!/bin/bash
# v3.36 直接使用 sennnen/plain 整套源码（MIT，见 LICENSE-plain.txt）：
# App/ Shared/ Widgets/ Config/ project.yml 原样搬入，只改中文界面与
# 标识（bundle com.donk.pinwidget、App Group group.com.donk.pinwidget、
# 名称快捷跳转、scheme pinwidget、版本 3.39/60）。主 App 旧 URL 动作
# 列表设置删净（src/main.m 只剩兼容 workflow 检查的桩，不编译）。
# 构建照 plain 的 Xcode 工程整编（xcodegen + xcodebuild），元数据由
# Xcode 同源生成，不再手工收割——v3.31-v3.35 配置选得上绑不上的
# 手工元数据嫌疑就此绕开。整工程部署 iOS 27（plain 原样）：16.5
# 测试机装不了主 App，Today 随包也用不上；主力机 27 无影响。
# Today 负一屏与旧单个快捷直跳 appex 是我们独有的，Xcode 编完后
# 手工编注入 PlugIns，Today 数据仍读旧动作存档、plain 主 App 不再
# 写它，负一屏内容冻结在旧数据（16.5 机本就装不了，仅保留结构）。
set -e
cd "$(dirname "$0")"
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
xcodebuild -version
echo "SDK: $SDK"
if ! command -v xcodegen >/dev/null; then
  brew install xcodegen
fi
# App 图标是二进制，不进推送（推送工具只收文本），编译时现生成
# 1024x1024 universal，满足 AppIcon.appiconset/Contents.json 要求
python3 tools/make_icon.py App/Assets.xcassets/AppIcon.appiconset/icon.png
test -s App/Assets.xcassets/AppIcon.appiconset/icon.png
xcodegen generate
rm -rf Payload /tmp/pinwidget-dd
xcodebuild -project PinWidget.xcodeproj -scheme PinWidget -configuration Release \
  -sdk iphoneos -derivedDataPath /tmp/pinwidget-dd \
  CODE_SIGNING_ALLOWED=NO build
APP_SRC=/tmp/pinwidget-dd/Build/Products/Release-iphoneos/PinWidget.app
test -d "$APP_SRC"
mkdir -p Payload
cp -R "$APP_SRC" Payload/
APP=Payload/PinWidget.app
ls "$APP/PlugIns"
WIDGET_APPEX="$APP/PlugIns/PinWidgetExtension.appex"
test -d "$WIDGET_APPEX"
# Xcode 同源元数据必须在小组件 appex 里，且含配置意图与逐格参数
test -f "$WIDGET_APPEX/Metadata.appintents/extract.actionsdata"
grep -a -q LauncherConfig "$WIDGET_APPEX/Metadata.appintents/extract.actionsdata"
grep -a -q app1 "$WIDGET_APPEX/Metadata.appintents/extract.actionsdata"
grep -a -q app11 "$WIDGET_APPEX/Metadata.appintents/extract.actionsdata"
strings "$WIDGET_APPEX/PinWidgetExtension" | grep -q CHSWidgetDescriptor
echo "plain widget metadata + transparent hook embedded"
python3 - "$APP/Info.plist" <<'EOF'
import plistlib, sys
d = plistlib.load(open(sys.argv[1], 'rb'))
assert d['CFBundleIdentifier'] == 'com.donk.pinwidget', d['CFBundleIdentifier']
assert d['CFBundleShortVersionString'] == '3.41', d['CFBundleShortVersionString']
assert d['CFBundleVersion'] == '62', d['CFBundleVersion']
print('app id/version ok', d['CFBundleIdentifier'], d['CFBundleShortVersionString'], d['CFBundleVersion'])
EOF

# Today 负一屏（我们独有，部署 14，结构保留）
mkdir -p "$APP/PlugIns/PinTodayExtension.appex" "$APP/PlugIns/PinDirectExtension.appex"
xcrun -sdk iphoneos clang -target arm64-apple-ios14.0 -isysroot $SDK -fobjc-arc -O2 \
  -fapplication-extension \
  today/TodayViewController.m -o "$APP/PlugIns/PinTodayExtension.appex/PinTodayExtension" \
  -framework UIKit -framework Foundation -weak_framework NotificationCenter \
  -Xlinker -e -Xlinker _NSExtensionMain
cp today/Info.plist "$APP/PlugIns/PinTodayExtension.appex/Info.plist"

# 旧单个快捷直跳 appex（我们独有，部署 27，元数据收割配方不变）
DIRECT_APPEX="$APP/PlugIns/PinDirectExtension.appex"
xcrun -sdk iphoneos swiftc -target arm64-apple-ios27.0 -sdk $SDK -O -wmo -parse-as-library -application-extension -module-name PinDirectExtension \
  -Xlinker -e -Xlinker _NSExtensionMain \
  direct/DirectWidget.swift -o $DIRECT_APPEX/PinDirectExtension \
  -framework AppIntents -framework WidgetKit -framework SwiftUI
cp direct/Info.plist $DIRECT_APPEX/Info.plist
CONST_DIR=$(mktemp -d /tmp/pindirect-const.XXXXXX)
mkdir -p "$CONST_DIR/pkg/Sources/PinDirectExtension"
cp direct/DirectWidget.swift "$CONST_DIR/pkg/Sources/PinDirectExtension/"
cat > "$CONST_DIR/pkg/Package.swift" <<'EOF'
// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "PinDirectExtension",
    platforms: [.iOS("27.0")],
    products: [.library(name: "PinDirectExtension", targets: ["PinDirectExtension"])],
    targets: [.target(name: "PinDirectExtension", path: "Sources/PinDirectExtension",
        linkerSettings: [.linkedFramework("AppIntents"), .linkedFramework("WidgetKit"), .linkedFramework("SwiftUI")])]
)
EOF
(cd "$CONST_DIR/pkg" && xcodebuild -quiet \
  -scheme PinDirectExtension \
  -configuration Release \
  -destination generic/platform=iOS \
  -derivedDataPath "$CONST_DIR/derived" \
  CODE_SIGNING_ALLOWED=NO \
  IPHONEOS_DEPLOYMENT_TARGET=27.0 \
  SWIFT_VERSION=5.0 \
  build)
find "$CONST_DIR/derived/Build/Intermediates.noindex" -name '*.swiftconstvalues' \
  -path '*PinDirectExtension*' > "$CONST_DIR/constvals.txt"
test -s "$CONST_DIR/constvals.txt"
grep -a -q DirectWidgetConfigurationIntent $(cat "$CONST_DIR/constvals.txt")
TOOLCHAIN_DIR="$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain"
XCODE_BUILD=$(xcodebuild -version | awk '/Build version/ {print $3}')
printf '%s\n' "$PWD/direct/DirectWidget.swift" > "$CONST_DIR/sources.txt"
OUT=$(xcrun appintentsmetadataprocessor \
  --output "$DIRECT_APPEX" \
  --toolchain-dir "$TOOLCHAIN_DIR" \
  --module-name PinDirectExtension \
  --bundle-identifier com.donk.pinwidget.direct \
  --sdk-root "$SDK" \
  --xcode-version "$XCODE_BUILD" \
  --platform-family iOS \
  --deployment-target 27.0 \
  --target-triple arm64-apple-ios27.0 \
  --source-file-list "$CONST_DIR/sources.txt" \
  --swift-const-vals-list "$CONST_DIR/constvals.txt" \
  --compile-time-extraction 2>&1) || { echo "$OUT"; exit 1; }
echo "$OUT"
if echo "$OUT" | grep -qE "error:|skipping writing output|Extracted no relevant"; then
  echo "processor 未提取到意图"; exit 1
fi
test -f "$DIRECT_APPEX/Metadata.appintents/extract.actionsdata"
grep -a -q DirectWidgetConfigurationIntent "$DIRECT_APPEX/Metadata.appintents/extract.actionsdata"
echo "Direct widget App Intents metadata extracted"

cp PinWidget.entitlements "$APP/PinWidget.entitlements"
cp Widgets/PlainWidgets.entitlements "$APP/PinWidgetExtension.entitlements"
cp 签名说明.txt "$APP/签名说明.txt"
cp LICENSE-plain.txt "$APP/LICENSE-plain.txt"
chmod +x "$APP/PinWidget" "$WIDGET_APPEX/PinWidgetExtension" \
  "$APP/PlugIns/PinTodayExtension.appex/PinTodayExtension" "$DIRECT_APPEX/PinDirectExtension"
# App Group ad-hoc 签进主 App 与全部扩展，签完回读校验（老规矩）
ENT=/tmp/pinwidget-group.entitlements
cat > "$ENT" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>group.com.donk.pinwidget</string>
	</array>
</dict>
</plist>
EOF
for appex in "$APP"/PlugIns/*.appex; do
  codesign --force --sign - --entitlements "$ENT" "$appex"
done
codesign --force --sign - --entitlements "$ENT" "$APP"
codesign -d --entitlements :- "$APP" 2>/dev/null | grep -q group.com.donk.pinwidget
codesign -d --entitlements :- "$WIDGET_APPEX" 2>/dev/null | grep -q group.com.donk.pinwidget
echo "App Group entitlements embedded (app + all appex)"
rm -f PinWidget.ipa
zip -qr PinWidget.ipa Payload
ls -lh PinWidget.ipa
