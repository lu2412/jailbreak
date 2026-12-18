#!/bin/bash
set -e
cd "$(dirname "$0")"
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
xcodebuild -version
echo "SDK: $SDK"
case "$SDK" in
  *27*) ;;
  *) echo "需要 iOS 27 SDK（RunSystemShortcutIntent），workflow runs-on 改 xcode-27"; exit 1 ;;
esac
rm -rf Payload
mkdir -p Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex
# 主 App：ObjC main.m + Swift helper（WidgetCenter 是 Swift-only，
# reloadAllTimelines/查桌面小组件种类必须经 Swift，v1.9 修实时刷新）
xcrun -sdk iphoneos clang -target arm64-apple-ios14.0 -isysroot $SDK -fobjc-arc -O2 \
  -c src/main.m -o /tmp/pinwidget-main.o
xcrun -sdk iphoneos swiftc -target arm64-apple-ios14.0 -sdk $SDK -O -parse-as-library \
  src/WidgetReloader.swift src/DirectIntent.swift /tmp/pinwidget-main.o -o Payload/PinWidget.app/PinWidget \
  -framework UIKit -framework Foundation -framework WidgetKit -framework QuartzCore -Xlinker -weak_framework -Xlinker AppIntents \
  -Xlinker -rpath -Xlinker /usr/lib/swift
CONST_DIR=$(mktemp -d /tmp/pinwidget-const.XXXXXX)
xcrun -sdk iphoneos swiftc -target arm64-apple-ios14.0 -sdk $SDK -O -wmo -parse-as-library -application-extension -module-name PinWidgetExtension \
  -Xlinker -e -Xlinker _NSExtensionMain \
  src/Shared.swift src/DirectIntent.swift widget/Widget.swift -o Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension
# const values 收割照 flowflow 配方（scripts/gen-appintents-metadata.sh，源
# CodexBar PR #783 / Bazel rules_apple）：手写 swiftc -emit-const-values
# -const-gather-protocols-file 出来只有 2 字节空数组（v1.6 实证，processor
# 提取不到符号）；必须把同模块源码装进 SPM 包用 xcodebuild 编一遍，从
# DerivedData 收割 Xcode 自己生成的 .swiftconstvalues。
mkdir -p "$CONST_DIR/pkg/Sources/PinWidgetExtension"
cp src/Shared.swift src/DirectIntent.swift widget/Widget.swift "$CONST_DIR/pkg/Sources/PinWidgetExtension/"
cat > "$CONST_DIR/pkg/Package.swift" <<'EOF'
// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "PinWidgetExtension",
    platforms: [.iOS("14.0")],
    products: [.library(name: "PinWidgetExtension", targets: ["PinWidgetExtension"])],
    targets: [.target(name: "PinWidgetExtension", path: "Sources/PinWidgetExtension")]
)
EOF
(cd "$CONST_DIR/pkg" && xcodebuild -quiet \
  -scheme PinWidgetExtension \
  -configuration Release \
  -destination generic/platform=iOS \
  -derivedDataPath "$CONST_DIR/derived" \
  CODE_SIGNING_ALLOWED=NO \
  build)
find "$CONST_DIR/derived/Build/Intermediates.noindex" -name '*.swiftconstvalues' \
  -path '*PinWidgetExtension*' > "$CONST_DIR/constvals.txt"
echo "swiftconstvalues:"; cat "$CONST_DIR/constvals.txt"
test -s "$CONST_DIR/constvals.txt"
# 空数组只有 2 字节：逐个验大小并确认配置意图在里面，空了当场定责不往下走。
while IFS= read -r f; do ls -la "$f"; test "$(wc -c < "$f")" -gt 2; done < "$CONST_DIR/constvals.txt"
grep -a -q DirectWidgetConfigurationIntent $(cat "$CONST_DIR/constvals.txt")

# App Intents 元数据：系统从 Metadata.appintents 解析配置意图，不看二进制；
# 缺了它编辑小组件选不了、点按静默没反应。appex 与主 App 各一份。
TOOLCHAIN="$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain"
XCODE_BUILD=$(xcodebuild -version | awk '/Build version/ {print $3}')
printf '%s\n' "$PWD/src/Shared.swift" "$PWD/src/DirectIntent.swift" "$PWD/widget/Widget.swift" > "$CONST_DIR/sources.txt"
OUT=$(xcrun appintentsmetadataprocessor \
  --output Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex \
  --toolchain-dir "$TOOLCHAIN" \
  --module-name PinWidgetExtension \
  --sdk-root "$SDK" \
  --xcode-version "$XCODE_BUILD" \
  --platform-family iOS \
  --deployment-target 14.0 \
  --target-triple arm64-apple-ios14.0 \
  --source-file-list "$CONST_DIR/sources.txt" \
  --swift-const-vals-list "$CONST_DIR/constvals.txt" \
  --compile-time-extraction 2>&1) || { echo "$OUT"; exit 1; }
echo "$OUT"
if echo "$OUT" | grep -qE "error:|skipping writing output"; then
  echo "processor 未提取到意图"; exit 1
fi
test -f Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Metadata.appintents/extract.actionsdata
grep -a -q DirectWidgetConfigurationIntent Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Metadata.appintents/extract.actionsdata
# v3.0 数组列表参数：验元数据里 shortcuts 参数在，缺了编辑页选了也传不进视图
grep -a -q shortcuts Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Metadata.appintents/extract.actionsdata
# v3.0 定责修复：配置意图已双编进主 App+扩展（src/DirectIntent.swift），
# 元数据两边各一份（Xcode 双 target 成员的等价物；flowflow 实证缺主 App
# 那份系统静默拒绝解析）。v2.0 删主 App 份的前提是意图只在扩展，现已不成立。
cp -R Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Metadata.appintents Payload/PinWidget.app/
test -f Payload/PinWidget.app/Metadata.appintents/extract.actionsdata
echo "Metadata.appintents OK (app + appex)"

cp src/Info.plist Payload/PinWidget.app/Info.plist
xcrun actool src/Assets.xcassets --compile Payload/PinWidget.app --platform iphoneos --minimum-deployment-target 14.0 --output-partial-info-plist /tmp/pinwidget-asset-info.plist
python3 tools/make_icon.py Payload/PinWidget.app
cp widget/Info.plist Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Info.plist
# v2.3 entitlements 随包：签名工具若不读包内已签权限，用户可从 .app 里取出
# 这两份文件，在签名工具里选「自定义 entitlements」导入（主 App 用
# PinWidget.entitlements，小组件用 PinWidgetExtension.entitlements）。
cp PinWidget.entitlements Payload/PinWidget.app/PinWidget.entitlements
cp widget/PinWidgetExtension.entitlements Payload/PinWidget.app/PinWidgetExtension.entitlements
cp 签名说明.txt Payload/PinWidget.app/签名说明.txt
printf 'APPL????' > Payload/PinWidget.app/PkgInfo
chmod +x Payload/PinWidget.app/PinWidget Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension
# v2.1 App Group：旧构建从没把 entitlements 签进包，IPA 里根本没有权限，
# 签名工具无从保留（用户有证书权限也被去掉）。现在 ad-hoc 签名把
# group.com.donk.pinwidget 分别签进主 App 与小组件扩展，签名工具保留
# entitlements 重签即可生效；签完回读校验，丢了当场失败不发包。
codesign --force --sign - --entitlements widget/PinWidgetExtension.entitlements Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex
codesign --force --sign - --entitlements PinWidget.entitlements Payload/PinWidget.app
codesign -d --entitlements :- Payload/PinWidget.app 2>/dev/null | grep -q group.com.donk.pinwidget
codesign -d --entitlements :- Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex 2>/dev/null | grep -q group.com.donk.pinwidget
echo "App Group entitlements embedded (app + appex)" 
rm -f PinWidget.ipa
zip -qr PinWidget.ipa Payload
ls -lh PinWidget.ipa
