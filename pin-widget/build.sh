#!/bin/bash
# 已废弃（v3.35 起）：引用已删的 Shared/Widget.swift，现行构建走 GitHub Actions build-mac.sh，勿跑本脚本。
# Build unsigned PinWidget.ipa (SwiftUI app + WidgetKit extension), arm64, iOS 14+.
# Swift 6.1 Linux toolchain cross-compile against iPhoneOS 18.5 SDK.
set -e
cd "$(dirname "$0")"
SW=$HOME/workspace/toolchain-swift/swift-6.1-RELEASE-ubuntu24.04/usr/bin/swiftc
SDK=$HOME/theos/sdks/iPhoneOS18.5.sdk
rm -rf Payload
mkdir -p Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex
$SW -target arm64-apple-ios14.0 -sdk $SDK -resource-dir $SDK/usr/lib/swift \
  -O -parse-as-library src/Shared.swift src/App.swift \
  -o Payload/PinWidget.app/PinWidget
$SW -target arm64-apple-ios14.0 -sdk $SDK -resource-dir $SDK/usr/lib/swift \
  -O -parse-as-library -application-extension \
  src/Shared.swift widget/Widget.swift \
  -o Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension
cp src/Info.plist Payload/PinWidget.app/Info.plist
cp widget/Info.plist Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/Info.plist
printf 'APPL????' > Payload/PinWidget.app/PkgInfo
chmod +x Payload/PinWidget.app/PinWidget Payload/PinWidget.app/PlugIns/PinWidgetExtension.appex/PinWidgetExtension
rm -f PinWidget.ipa
zip -qr PinWidget.ipa Payload
ls -lh PinWidget.ipa; md5sum PinWidget.ipa
