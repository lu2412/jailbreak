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

cp src/Info.plist Payload/PinWidget.app/Info.plist
xcrun actool src/Assets.xcassets --compile Payload/PinWidget.app --platform iphoneos --minimum-deployment-target 14.0 --output-partial-info-plist /tmp/pinwidget-asset-info.plist
python3 tools/make_icon.py Payload/PinWidget.app
cp widget/Info.plist Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Info.plist
printf 'APPL????' > Payload/PinWidget.app/PkgInfo
chmod +x Payload/PinWidget.app/PinWidget Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension
rm -f PinWidget.ipa
zip -qr PinWidget.ipa Payload
ls -lh PinWidget.ipa
