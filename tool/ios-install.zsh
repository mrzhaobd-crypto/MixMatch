#!/bin/zsh
# Only run for your own phone. Xcode may register its identifier and this app.
set -eu
cd "$(dirname "$0")/.."
if [[ -d "$HOME/Downloads/Xcode.app" ]]; then export DEVELOPER_DIR="$HOME/Downloads/Xcode.app/Contents/Developer"; fi
export PATH="$PATH:/Applications/Codex.app/Contents/Resources:/opt/homebrew/bin:/usr/local/bin:$HOME/flutter/flutter/bin"
if [[ $# -ne 1 ]]; then echo 'Usage: tool/ios-install.zsh <paired-device-identifier>';exit 2;fi
device="$1"
team=${DEVELOPMENT_TEAM:-$(security find-certificate -c "Apple Development" -p |openssl x509 -noout -subject -nameopt sep_multiline |awk -F= '/OU=/ {print $2;exit}')}
[[ ${#team} -eq 10 ]] || { echo "Choose a development team in Xcode.";exit 1; }
api=$(node server/native.cjs --endpoint)
flutter build ios --no-pub --release --no-codesign --config-only --dart-define="API_BASE=$api"
product=dev.mixmatch.gai3008.mixmatch2026
out="$PWD/build/ios-phone"
xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -configuration Release -destination "id=$device" -allowProvisioningUpdates -allowProvisioningDeviceRegistration -jobs 2 DEVELOPMENT_TEAM="$team" CODE_SIGN_STYLE=Automatic PRODUCT_BUNDLE_IDENTIFIER="$product" FLUTTER_BUILD_MODE=release COMPILER_INDEX_STORE_ENABLE=NO -derivedDataPath "$out" -quiet build
app="$out/Build/Products/Release-iphoneos/Runner.app"
codesign --verify --deep --strict "$app"
xcrun devicectl device install app --device "$device" "$app" --timeout 120
echo "Open MixMatch-Native.command on the Mac and launch MixMatch on the iPhone."
