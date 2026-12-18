#!/bin/bash
set -e
cd "$(dirname "$0")"
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
rm -rf Payload
mkdir -p Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex
xcrun -sdk iphoneos clang -target arm64-apple-ios14.0 -isysroot $SDK -fobjc-arc -O2 \
  src/main.m -o Payload/PinWidget.app/PinWidget \
  -framework UIKit -framework Foundation -framework WidgetKit -framework QuartzCore
xcrun -sdk iphoneos swiftc -target arm64-apple-ios14.0 -sdk $SDK -O -parse-as-library -application-extension -module-name PinWidgetExtension \
  -Xlinker -e -Xlinker _NSExtensionMain \
  src/Shared.swift widget/Widget.swift -o Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension

# AppIntents 元数据（Xcode 平时自动生成，手写 swiftc 要自己跑处理器；失败不拖垮打包）
APPEX=Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex
PROTO=$(find "$(xcode-select -p)" -name "*const-gather-protocols*" 2>/dev/null | head -1)
mkdir -p /tmp/pinwidget-const
if [ -n "$PROTO" ]; then
  xcrun -sdk iphoneos swiftc -target arm64-apple-ios14.0 -sdk $SDK -parse-as-library -application-extension \
    -module-name PinWidgetExtension -wmo -emit-object -o /tmp/pinwidget-const/widget.o \
    -Xfrontend -const-gather-protocols-file -Xfrontend "$PROTO" \
    -emit-const-values -emit-const-values-path /tmp/pinwidget-const/PinWidgetExtension.swiftconstvalues \
    src/Shared.swift widget/Widget.swift || echo "const-values 生成失败，跳过元数据"
fi
if [ -f /tmp/pinwidget-const/PinWidgetExtension.swiftconstvalues ]; then
  xcrun appintentsmetadataprocessor --output "$APPEX" \
    --target-triple arm64-apple-ios17.0 --module-name PinWidgetExtension \
    --toolchain-dir "$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain" \
    --sdk-root "$SDK" --platform-family iOS --deployment-target 14.0 \
    --xcode-version "$(xcodebuild -version | head -1 | awk '{print $2}')" \
    --binary-file "$APPEX/PinWidgetExtension" \
    --source-files src/Shared.swift widget/Widget.swift \
    --swift-const-vals /tmp/pinwidget-const/PinWidgetExtension.swiftconstvalues \
    || echo "appintentsmetadataprocessor 失败，跳过元数据"
  ls -R "$APPEX" || true
fi
cp src/Info.plist Payload/PinWidget.app/Info.plist
python3 tools/make_icon.py Payload/PinWidget.app
cp widget/Info.plist Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Info.plist
printf 'APPL????' > Payload/PinWidget.app/PkgInfo
chmod +x Payload/PinWidget.app/PinWidget Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension
rm -f PinWidget.ipa
zip -qr PinWidget.ipa Payload
ls -lh PinWidget.ipa
