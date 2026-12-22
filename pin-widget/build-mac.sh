#!/bin/bash
set -e
cd "$(dirname "$0")"
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
xcodebuild -version
echo "SDK: $SDK"
rm -rf Payload
mkdir -p Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex Payload/PinWidget.app/PlugIns/PinTodayExtension.appex Payload/PinWidget.app/PlugIns/PinDirectExtension.appex
# 主 App：纯 ObjC（v3.17 去 Swift 瘦身启动）。WidgetCenter 刷新改
# main.m 里 dlopen WidgetKit 直调 Swift ABI 符号，只在 reload 时加载；
# 主二进制只链 UIKit/Foundation，冷启动不加载 Swift 运行时。
xcrun -sdk iphoneos clang -target arm64-apple-ios14.0 -isysroot $SDK -fobjc-arc -O2 \
  -Wl,-dead_strip \
  src/main.m -o Payload/PinWidget.app/PinWidget \
  -framework UIKit -framework Foundation
echo "main binary libs:"; otool -L Payload/PinWidget.app/PinWidget
if otool -L Payload/PinWidget.app/PinWidget | grep -q libswift; then
  echo "主二进制仍链 Swift，构建失败"; exit 1
fi
ls -l Payload/PinWidget.app/PinWidget
# v3.34 修直跳配置绑不上（v3.33 真机实证：透明生效、7 格无一绿点、
# 点按仍跳主 App，即 configuration 的 app1…app11 运行时全 nil）。
# 根因判断：元数据按 iOS 27 收割生成，但 appex 二进制部署 14 +
# AppIntents 弱链接 + 默认 Swift 6 语言模式，与 plain（整工程部署 27、
# Xcode 同源生成元数据、强链接、SWIFT_VERSION 5.0）三处不一致，
# 系统读元数据认配置界面能选，运行时参数却送不进格子。
# 修法照 plain 对齐：本 appex 整体部署升 27、AppIntents 强链接、
# -swift-version 5，元数据与二进制同源。
# v3.35 全面删除 URL 小组件（用户令，疑与直跳冲突；v3.34 真机编辑
# 选了备忘录/拼多多桌面仍占位、删重加也不行）：本 appex 只剩直跳
# 网格一个小组件，widget/Widget.swift 与 src/Shared.swift 删除、
# 不再编进扩展与元数据收割包，与 plain 单 widget 形态一致；
# 桌面旧 URL 网格装新版后消失/失效。Today 与主 App 不动。
# 配置存放核查：plain 的 intent 也只在扩展一份、主 App 无元数据，
# 选择由系统按小组件实例存、经 configuration 送进扩展，主 App
# 不带 intent 不是病因，不给主 App 加。
# v3.33 直跳网格透明背景：TransparentDirect.m（照 sennnen/plain 方法改写，
# MIT）编进同一扩展，constructor 里 swizzle CHSWidgetDescriptor 编码
# 改背景样式（v3.35 起无差别全透明）。先 clang 编 .o 再喂 swiftc 链接。
xcrun -sdk iphoneos clang -target arm64-apple-ios27.0 -isysroot $SDK -fobjc-arc -O2 \
  -fapplication-extension -c widget/TransparentDirect.m \
  -o Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/TransparentDirect.o
xcrun -sdk iphoneos swiftc -target arm64-apple-ios27.0 -swift-version 5 -sdk $SDK -O -wmo -parse-as-library -application-extension -module-name PinWidgetExtension \
  -Xlinker -e -Xlinker _NSExtensionMain \
  widget/DirectGridWidget.swift \
  Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/TransparentDirect.o \
  -o Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension \
  -framework AppIntents -framework WidgetKit -framework SwiftUI
rm Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/TransparentDirect.o
# 透明钩子别被链接器当无用代码剥掉：类名/kind 字符串必须在扩展二进制里
strings Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension | grep -q CHSWidgetDescriptor
strings Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension | grep -q _preferredBackgroundStyle
echo "transparent hook embedded in widget extension"

# v3.3 老式 Today 小组件（PIN 同款）：负一屏活视图，点按 extensionContext
# 直接 openURL 跳别的 App 不回主 App；iOS 18+ 系统已移除老式 Today，
# 27 机不出现（桌面仍 WidgetKit 版）。不 import NotificationCenter 头，
# weak link 之，selector 认方法，新 SDK 删头也不怕。
xcrun -sdk iphoneos clang -target arm64-apple-ios14.0 -isysroot $SDK -fobjc-arc -O2 \
  -fapplication-extension \
  today/TodayViewController.m -o Payload/PinWidget.app/PlugIns/PinTodayExtension.appex/PinTodayExtension \
  -framework UIKit -framework Foundation -weak_framework NotificationCenter \
  -Xlinker -e -Xlinker _NSExtensionMain
cp today/Info.plist Payload/PinWidget.app/PlugIns/PinTodayExtension.appex/Info.plist

# v3.9 修 v3.8 AppIntent unresolved：显式 -framework AppIntents 链接、
# SPM linkerSettings 声明框架、IPHONEOS_DEPLOYMENT_TARGET=27.0 写死、
# processor 带 --bundle-identifier。
# v3.8 iOS 27 直跳单独 appex（部署目标 27，与 URL 网格 appex 的 14 分开）：
# 单个可选 SystemShortcut? 参数（编译器要求可选），解包后原样透传。
# 元数据生成照 v1.6-v3.1 实证的 flowflow 配方：手写 swiftc
# -emit-const-values -const-gather-protocols-file 出来只有 2 字节空数组，
# processor 报 Extracted no relevant symbols（v3.7 就栽在这，v1.6 已实证）；
# 必须把同模块源码装进 SPM 包用 xcodebuild 编一遍，从 DerivedData 收割
# Xcode 自己生成的 .swiftconstvalues，再喂 appintentsmetadataprocessor。
# 生成后校验提取到 DirectWidgetConfigurationIntent 与 shortcut 参数，
# 缺了当场构建失败、不发空包。
DIRECT_APPEX=Payload/PinWidget.app/PlugIns/PinDirectExtension.appex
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
echo "swiftconstvalues:"; cat "$CONST_DIR/constvals.txt"
test -s "$CONST_DIR/constvals.txt"
while IFS= read -r f; do ls -la "$f"; test "$(wc -c < "$f")" -gt 2; done < "$CONST_DIR/constvals.txt"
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
grep -a -q shortcut "$DIRECT_APPEX/Metadata.appintents/extract.actionsdata"
echo "Direct widget App Intents metadata extracted (intent + shortcut parameter)"

# v3.31 逐格选直跳网格元数据：网格编进 PinWidgetExtension（已被系统认，
# 单独 iOS 27 appex 自 v3.7 起从未在小组件库出现，v3.25 实证），元数据
# 同样生成进这个 appex，bundle id 用小组件的 com.donk.pinwidget.widget。
# 收割配方同上：只 DirectGridWidget 装 SPM 包 xcodebuild 编一遍
# （v3.35 起不再混 Shared，收割包与 appex 二进制同为单文件单 widget），
# 取 .swiftconstvalues 喂 processor；校验提取到网格意图与 app1/app11
# 逐格参数，缺了当场构建失败、不发空包。
GRID_APPEX=Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex
GRID_CONST_DIR=$(mktemp -d /tmp/pingrid-const.XXXXXX)
mkdir -p "$GRID_CONST_DIR/pkg/Sources/PinWidgetExtension"
cp widget/DirectGridWidget.swift "$GRID_CONST_DIR/pkg/Sources/PinWidgetExtension/"
cat > "$GRID_CONST_DIR/pkg/Package.swift" <<'EOF'
// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "PinWidgetExtension",
    platforms: [.iOS("27.0")],
    products: [.library(name: "PinWidgetExtension", targets: ["PinWidgetExtension"])],
    targets: [.target(name: "PinWidgetExtension", path: "Sources/PinWidgetExtension",
        linkerSettings: [.linkedFramework("AppIntents"), .linkedFramework("WidgetKit"), .linkedFramework("SwiftUI")])]
)
EOF
(cd "$GRID_CONST_DIR/pkg" && xcodebuild -quiet \
  -scheme PinWidgetExtension \
  -configuration Release \
  -destination generic/platform=iOS \
  -derivedDataPath "$GRID_CONST_DIR/derived" \
  CODE_SIGNING_ALLOWED=NO \
  IPHONEOS_DEPLOYMENT_TARGET=27.0 \
  SWIFT_VERSION=5.0 \
  build)
find "$GRID_CONST_DIR/derived/Build/Intermediates.noindex" -name '*.swiftconstvalues' \
  -path '*PinWidgetExtension*' > "$GRID_CONST_DIR/constvals.txt"
echo "grid swiftconstvalues:"; cat "$GRID_CONST_DIR/constvals.txt"
test -s "$GRID_CONST_DIR/constvals.txt"
while IFS= read -r f; do ls -la "$f"; test "$(wc -c < "$f")" -gt 2; done < "$GRID_CONST_DIR/constvals.txt"
grep -a -q DirectGridConfigurationIntent $(cat "$GRID_CONST_DIR/constvals.txt")
printf '%s\n' "$PWD/widget/DirectGridWidget.swift" > "$GRID_CONST_DIR/sources.txt"
GRID_OUT=$(xcrun appintentsmetadataprocessor \
  --output "$GRID_APPEX" \
  --toolchain-dir "$TOOLCHAIN_DIR" \
  --module-name PinWidgetExtension \
  --bundle-identifier com.donk.pinwidget.widget \
  --sdk-root "$SDK" \
  --xcode-version "$XCODE_BUILD" \
  --platform-family iOS \
  --deployment-target 27.0 \
  --target-triple arm64-apple-ios27.0 \
  --source-file-list "$GRID_CONST_DIR/sources.txt" \
  --swift-const-vals-list "$GRID_CONST_DIR/constvals.txt" \
  --compile-time-extraction 2>&1) || { echo "$GRID_OUT"; exit 1; }
echo "$GRID_OUT"
if echo "$GRID_OUT" | grep -qE "error:|skipping writing output|Extracted no relevant"; then
  echo "processor 未提取到网格意图"; exit 1
fi
test -f "$GRID_APPEX/Metadata.appintents/extract.actionsdata"
grep -a -q DirectGridConfigurationIntent "$GRID_APPEX/Metadata.appintents/extract.actionsdata"
grep -a -q app1 "$GRID_APPEX/Metadata.appintents/extract.actionsdata"
grep -a -q app11 "$GRID_APPEX/Metadata.appintents/extract.actionsdata"
strings "$GRID_APPEX/PinWidgetExtension" | grep -q PinWidgetDirectGridV331
echo "Direct grid App Intents metadata extracted (intent + app1/app11 parameters)"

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
chmod +x Payload/PinWidget.app/PinWidget Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension Payload/PinWidget.app/PlugIns/PinTodayExtension.appex/PinTodayExtension Payload/PinWidget.app/PlugIns/PinDirectExtension.appex/PinDirectExtension
# v2.1 App Group：旧构建从没把 entitlements 签进包，IPA 里根本没有权限，
# 签名工具无从保留（用户有证书权限也被去掉）。现在 ad-hoc 签名把
# group.com.donk.pinwidget 分别签进主 App 与小组件扩展，签名工具保留
# entitlements 重签即可生效；签完回读校验，丢了当场失败不发包。
codesign --force --sign - --entitlements widget/PinWidgetExtension.entitlements Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex
codesign --force --sign - --entitlements widget/PinWidgetExtension.entitlements Payload/PinWidget.app/PlugIns/PinTodayExtension.appex
codesign --force --sign - --entitlements widget/PinWidgetExtension.entitlements Payload/PinWidget.app/PlugIns/PinDirectExtension.appex
codesign --force --sign - --entitlements PinWidget.entitlements Payload/PinWidget.app
codesign -d --entitlements :- Payload/PinWidget.app 2>/dev/null | grep -q group.com.donk.pinwidget
codesign -d --entitlements :- Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex 2>/dev/null | grep -q group.com.donk.pinwidget
codesign -d --entitlements :- Payload/PinWidget.app/PlugIns/PinTodayExtension.appex 2>/dev/null | grep -q group.com.donk.pinwidget
codesign -d --entitlements :- Payload/PinWidget.app/PlugIns/PinDirectExtension.appex 2>/dev/null | grep -q group.com.donk.pinwidget
echo "App Group entitlements embedded (app + widget appex + today appex + direct appex)" 
rm -f PinWidget.ipa
zip -qr PinWidget.ipa Payload
ls -lh PinWidget.ipa
