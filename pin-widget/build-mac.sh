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
xcrun -sdk iphoneos clang -target arm64-apple-ios14.0 -isysroot $SDK -fobjc-arc -O2 \
  src/main.m -o Payload/PinWidget.app/PinWidget \
  -framework UIKit -framework Foundation -framework WidgetKit -framework QuartzCore
# const values 必须整模块编译才落到单个文件：非 WMO 多文件时 swiftc 按源文件
# 分别命名（Shared/Widget.swiftconstvalues），写死模块名路径 processor 就找不到。
CONST_DIR=$(mktemp -d /tmp/pinwidget-const.XXXXXX)
xcrun -sdk iphoneos swiftc -target arm64-apple-ios14.0 -sdk $SDK -O -wmo -parse-as-library -application-extension -module-name PinWidgetExtension \
  -emit-const-values -emit-const-values-path "$CONST_DIR/PinWidgetExtension.swiftconstvalues" \
  -Xfrontend -const-gather-protocols-file -Xfrontend "$PWD/tools/const-protocols.json" \
  -Xlinker -e -Xlinker _NSExtensionMain \
  src/Shared.swift widget/Widget.swift -o Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension
# 不写死文件名：以实际生成的文件为准，找不到就把目录清单打出来定责。
find "$CONST_DIR" -name '*.swiftconstvalues' > "$CONST_DIR/constvals.txt"
echo "swiftconstvalues:"; cat "$CONST_DIR/constvals.txt"; ls -la "$CONST_DIR"
test -s "$CONST_DIR/constvals.txt"

# App Intents 元数据：系统从 Metadata.appintents 解析配置意图，不看二进制；
# 缺了它编辑小组件选不了、点按静默没反应。appex 与主 App 各一份。
TOOLCHAIN="$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain"
XCODE_BUILD=$(xcodebuild -version | awk '/Build version/ {print $3}')
printf '%s\n' "$PWD/src/Shared.swift" "$PWD/widget/Widget.swift" > "$CONST_DIR/sources.txt"
xcrun appintentsmetadataprocessor \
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
  --compile-time-extraction
test -f Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Metadata.appintents/extract.actionsdata
grep -a -q DirectWidgetConfigurationIntent Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Metadata.appintents/extract.actionsdata
cp -R Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Metadata.appintents Payload/PinWidget.app/Metadata.appintents
echo "Metadata.appintents OK"

cp src/Info.plist Payload/PinWidget.app/Info.plist
xcrun actool src/Assets.xcassets --compile Payload/PinWidget.app --platform iphoneos --minimum-deployment-target 14.0 --output-partial-info-plist /tmp/pinwidget-asset-info.plist
python3 tools/make_icon.py Payload/PinWidget.app
cp widget/Info.plist Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Info.plist
printf 'APPL????' > Payload/PinWidget.app/PkgInfo
chmod +x Payload/PinWidget.app/PinWidget Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension
rm -f PinWidget.ipa
zip -qr PinWidget.ipa Payload
ls -lh PinWidget.ipa
