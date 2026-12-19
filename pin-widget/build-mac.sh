#!/bin/bash
set -e
cd "$(dirname "$0")"
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
xcodebuild -version
echo "SDK: $SDK"
rm -rf Payload
mkdir -p Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex Payload/PinWidget.app/PlugIns/PinTodayExtension.appex
# v3.29 主 App 部署升 27 对齐 hmatt1（主 App+扩展均 27）；代价 16.5 整包
# 装不了（Today 代码保留但随包不可装）。WidgetBundle 三款保留，图标网格不丢。
# 主 App：纯 ObjC（v3.17 去 Swift 瘦身启动）。WidgetCenter 刷新改
# main.m 里 dlopen WidgetKit 直调 Swift ABI 符号，只在 reload 时加载；
# 主二进制只链 UIKit/Foundation，冷启动不加载 Swift 运行时。
xcrun -sdk iphoneos clang -target arm64-apple-ios27.0 -isysroot $SDK -fobjc-arc -O2 \
  -Wl,-dead_strip \
  src/main.m -o Payload/PinWidget.app/PinWidget \
  -framework UIKit -framework Foundation
echo "main binary libs:"; otool -L Payload/PinWidget.app/PinWidget
if otool -L Payload/PinWidget.app/PinWidget | grep -q libswift; then
  echo "主二进制仍链 Swift，构建失败"; exit 1
fi
ls -l Payload/PinWidget.app/PinWidget
# v3.2 恢复 URL 小组件：扩展部署目标回 14，无 App Intents，
# 不再生成 Metadata.appintents（直跳整段删除）
# v3.28 对齐 hmatt1/ios-shortcut-launcher-widget：其主 App 与小组件扩展
# 部署目标均为 27.0、AppIntents 强链接、Xcode 生成元数据 deployment 27。
# 我们 v3.25-v3.27 扩展二进制 minos14+AppIntents 弱链接，元数据却按
# deployment27/triple ios27 生成——编辑页能选抖音（元数据被读到）但
# 配置传不进 timeline（桌面空），部署目标不一致是真因。扩展升 27
# 强链接与元数据一致；URL 网格代码不动（iOS27 照常，16.5 桌面小组件
# 不再加载、负一屏 Today 照旧）。主 App 保持 14 可装。
xcrun -sdk iphoneos swiftc -target arm64-apple-ios27.0 -sdk $SDK -O -wmo -parse-as-library -application-extension -module-name PinWidgetExtension \
  -Xlinker -e -Xlinker _NSExtensionMain \
  src/Shared.swift widget/Widget.swift direct/DirectWidget.swift -o Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension \
  -framework AppIntents -framework WidgetKit -framework SwiftUI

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
# v3.25 直跳并入 URL 小组件扩展：单独 iOS 27 appex（部署 27 > 主 App 14）
# 自 v3.7 起从未在小组件库出现（用户照片实证只有图标网格），签名工具
# 还易去掉不在描述文件里的 appex。直跳源码编进 PinWidgetExtension
# （部署 14、@available iOS 27 守卫、AppIntents 弱链接），元数据生成进
# 同一 appex，bundle id 用小组件的 com.donk.pinwidget.widget。
DIRECT_APPEX=Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex
CONST_DIR=$(mktemp -d /tmp/pindirect-const.XXXXXX)
mkdir -p "$CONST_DIR/pkg/Sources/PinWidgetExtension"
cp direct/DirectWidget.swift "$CONST_DIR/pkg/Sources/PinWidgetExtension/"
cat > "$CONST_DIR/pkg/Package.swift" <<'EOF'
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
(cd "$CONST_DIR/pkg" && xcodebuild -quiet \
  -scheme PinWidgetExtension \
  -configuration Release \
  -destination generic/platform=iOS \
  -derivedDataPath "$CONST_DIR/derived" \
  CODE_SIGNING_ALLOWED=NO \
  IPHONEOS_DEPLOYMENT_TARGET=27.0 \
  SWIFT_VERSION=5.0 \
  build)
find "$CONST_DIR/derived/Build/Intermediates.noindex" -name '*.swiftconstvalues' \
  -path '*PinWidgetExtension*' > "$CONST_DIR/constvals.txt"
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
  --module-name PinWidgetExtension \
  --bundle-identifier com.donk.pinwidget.widget \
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
grep -a -q DirectGridConfigurationIntent "$DIRECT_APPEX/Metadata.appintents/extract.actionsdata"
grep -a -q shortcuts "$DIRECT_APPEX/Metadata.appintents/extract.actionsdata"
echo "Direct widget App Intents metadata extracted (single + grid array intents)"

cp src/Info.plist Payload/PinWidget.app/Info.plist
xcrun actool src/Assets.xcassets --compile Payload/PinWidget.app --platform iphoneos --minimum-deployment-target 27.0 --output-partial-info-plist /tmp/pinwidget-asset-info.plist
python3 tools/make_icon.py Payload/PinWidget.app
cp widget/Info.plist Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Info.plist
# v2.3 entitlements 随包：签名工具若不读包内已签权限，用户可从 .app 里取出
# 这两份文件，在签名工具里选「自定义 entitlements」导入（主 App 用
# PinWidget.entitlements，小组件用 PinWidgetExtension.entitlements）。
cp PinWidget.entitlements Payload/PinWidget.app/PinWidget.entitlements
cp widget/PinWidgetExtension.entitlements Payload/PinWidget.app/PinWidgetExtension.entitlements
cp 签名说明.txt Payload/PinWidget.app/签名说明.txt
printf 'APPL????' > Payload/PinWidget.app/PkgInfo
chmod +x Payload/PinWidget.app/PinWidget Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension Payload/PinWidget.app/PlugIns/PinTodayExtension.appex/PinTodayExtension
# v2.1 App Group：旧构建从没把 entitlements 签进包，IPA 里根本没有权限，
# 签名工具无从保留（用户有证书权限也被去掉）。现在 ad-hoc 签名把
# group.com.donk.pinwidget 分别签进主 App 与小组件扩展，签名工具保留
# entitlements 重签即可生效；签完回读校验，丢了当场失败不发包。
codesign --force --sign - --entitlements widget/PinWidgetExtension.entitlements Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex
codesign --force --sign - --entitlements widget/PinWidgetExtension.entitlements Payload/PinWidget.app/PlugIns/PinTodayExtension.appex
codesign --force --sign - --entitlements PinWidget.entitlements Payload/PinWidget.app
codesign -d --entitlements :- Payload/PinWidget.app 2>/dev/null | grep -q group.com.donk.pinwidget
codesign -d --entitlements :- Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex 2>/dev/null | grep -q group.com.donk.pinwidget
codesign -d --entitlements :- Payload/PinWidget.app/PlugIns/PinTodayExtension.appex 2>/dev/null | grep -q group.com.donk.pinwidget
echo "App Group entitlements embedded (app + widget appex + today appex)"
# v3.25 appex 结构核查：小组件扩展须含直跳两款 kind+元数据、无单独直跳 appex
test ! -d Payload/PinWidget.app/PlugIns/PinDirectExtension.appex
strings Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension | grep -q PinWidgetDirectGridV329
strings Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension | grep -q PinWidgetDirectV37
test -f Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Metadata.appintents/extract.actionsdata
grep -q com.apple.widgetkit-extension Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Info.plist
grep -q com.donk.pinwidget.widget Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Info.plist
echo "appex structure ok: direct kinds in widget extension"
rm -f PinWidget.ipa
zip -qr PinWidget.ipa Payload
ls -lh PinWidget.ipa
