#!/bin/bash
set -e
cd "$(dirname "$0")"
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
xcodebuild -version
echo "SDK: $SDK"
rm -rf Payload
mkdir -p Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex Payload/PinWidget.app/PlugIns/PinTodayExtension.appex Payload/PinWidget.app/PlugIns/PinDirectExtension.appex
# 主 App：ObjC main.m + Swift helper（WidgetCenter 是 Swift-only，
# reloadAllTimelines/查桌面小组件种类必须经 Swift，v1.9 修实时刷新）
xcrun -sdk iphoneos clang -target arm64-apple-ios14.0 -isysroot $SDK -fobjc-arc -O2 \
  -c src/main.m -o /tmp/pinwidget-main.o
xcrun -sdk iphoneos swiftc -target arm64-apple-ios14.0 -sdk $SDK -O -parse-as-library \
  src/WidgetReloader.swift /tmp/pinwidget-main.o -o Payload/PinWidget.app/PinWidget \
  -framework UIKit -framework Foundation -framework WidgetKit -framework QuartzCore \
  -Xlinker -rpath -Xlinker /usr/lib/swift
# v3.2 恢复 URL 小组件：扩展部署目标回 14，无 App Intents，
# 不再生成 Metadata.appintents（直跳整段删除）
xcrun -sdk iphoneos swiftc -target arm64-apple-ios14.0 -sdk $SDK -O -wmo -parse-as-library -application-extension -module-name PinWidgetExtension \
  -Xlinker -e -Xlinker _NSExtensionMain \
  src/Shared.swift widget/Widget.swift -o Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension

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

# v3.7 iOS 27 直跳单独 appex（部署目标 27，与 URL 网格 appex 的 14 分开）：
# 官方原形单个非可选 SystemShortcut 参数，entry.configuration 直透传。
# 编译同时 emit const values，再用 appintentsmetadataprocessor 生成
# Metadata.appintents 进本 appex——系统从元数据解析配置意图，
# 缺了/错了就选了传不进（v2.7-v3.1 无内容）。参数照 Xcode 真实调用：
# 带 --bundle-identifier、部署目标 27、deployment-aware。
# 生成后校验提取到 DirectWidgetConfigurationIntent 与 shortcut 参数，
# 缺了当场构建失败、不发空包。
DIRECT_APPEX=Payload/PinWidget.app/PlugIns/PinDirectExtension.appex
xcrun -sdk iphoneos swiftc -target arm64-apple-ios27.0 -sdk $SDK -O -wmo -parse-as-library -application-extension -module-name PinDirectExtension \
  -emit-const-values -emit-const-values-path /tmp/pindirect.swiftconstvalues \
  -Xfrontend -const-gather-protocols-file -Xfrontend tools/const-protocols.json \
  -Xlinker -e -Xlinker _NSExtensionMain \
  direct/DirectWidget.swift -o $DIRECT_APPEX/PinDirectExtension
cp direct/Info.plist $DIRECT_APPEX/Info.plist
printf '%s\n' "$PWD/direct/DirectWidget.swift" > /tmp/pindirect-sources.txt
printf '%s\n' "/tmp/pindirect.swiftconstvalues" > /tmp/pindirect-constvals.txt
TOOLCHAIN_DIR="$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain"
XCODE_BUILD=$(xcodebuild -version | awk '/Build version/ {print $3}')
xcrun appintentsmetadataprocessor \
  --toolchain-dir "$TOOLCHAIN_DIR" \
  --module-name PinDirectExtension \
  --sdk-root "$SDK" \
  --xcode-version "$XCODE_BUILD" \
  --platform-family iOS \
  --deployment-target 27.0 \
  --bundle-identifier com.donk.pinwidget.direct \
  --output "$DIRECT_APPEX/Metadata.appintents" \
  --target-triple arm64-apple-ios27.0 \
  --binary-file "$DIRECT_APPEX/PinDirectExtension" \
  --source-file-list /tmp/pindirect-sources.txt \
  --swift-const-vals-list /tmp/pindirect-constvals.txt \
  --force --compile-time-extraction --deployment-aware-processing --no-app-shortcuts-localization
test -f "$DIRECT_APPEX/Metadata.appintents/extract.actionsdata"
grep -q DirectWidgetConfigurationIntent "$DIRECT_APPEX/Metadata.appintents/extract.actionsdata"
grep -q shortcut "$DIRECT_APPEX/Metadata.appintents/extract.actionsdata"
echo "Direct widget App Intents metadata extracted (intent + shortcut parameter)"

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
