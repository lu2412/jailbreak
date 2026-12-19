#!/bin/bash
set -e
cd "$(dirname "$0")"
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
xcodebuild -version
echo "SDK: $SDK"
rm -rf Payload
mkdir -p Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex Payload/PinWidget.app/PlugIns/PinTodayExtension.appex
# v3.30 直跳去除（用户令，v3.29 仍不行）：主 App 与扩展部署恢复 14，
# 16.5 可装，桌面图标网格+负一屏 Today 照旧，只留图标网格。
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
# v3.2 恢复 URL 小组件：扩展部署目标回 14，无 App Intents，
# 不再生成 Metadata.appintents（直跳整段删除）
xcrun -sdk iphoneos swiftc -target arm64-apple-ios14.0 -sdk $SDK -O -wmo -parse-as-library -application-extension -module-name PinWidgetExtension \
  -Xlinker -e -Xlinker _NSExtensionMain \
  src/Shared.swift widget/Widget.swift -o Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension \
  -framework WidgetKit -framework SwiftUI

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

# v3.30 直跳去除：无 App Intents 元数据生成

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
# v3.30 结构核查：只留图标网格，无直跳 kind/元数据/单独 appex
test ! -d Payload/PinWidget.app/PlugIns/PinDirectExtension.appex
if strings Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension | grep -qE 'PinWidgetDirect|DirectGrid'; then echo "直跳残留"; exit 1; fi
test ! -e Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Metadata.appintents
grep -q com.apple.widgetkit-extension Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Info.plist
grep -q com.donk.pinwidget.widget Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Info.plist
echo "appex structure ok: icon grid only"
rm -f PinWidget.ipa
zip -qr PinWidget.ipa Payload
ls -lh PinWidget.ipa
