#!/usr/bin/env bash
# [EN] Builds one checkout of the library, runs scripts/capture-ios-previous-release.swift on a booted simulator and writes the
#      rows. Run it once on the previous release and once on the change, then compare the two files. Every simulator call is cut
#      at 60 s; exit 142 means stop.
# [CN] 编译库的一份检出，在已启动的模拟器上运行 scripts/capture-ios-previous-release.swift 并写出各行。对上一个版本与本改动各运行一次，
#      再比较两个文件。每个模拟器调用 60 秒后终止；退出码 142 表示应停止。
#
# usage: capture-ios-previous-release.sh <library checkout> <booted simulator udid> <output.tsv> <work folder>
set -euo pipefail

if [[ "$#" -ne 4 ]]; then
  echo "usage: $0 <library checkout> <udid> <output.tsv> <work folder>" >&2
  exit 2
fi
checkout=$1 udid=$2 output=$3 work=$4
source=$(cd "$(dirname "$0")" && pwd)/capture-ios-previous-release.swift
bundle=cyl.capture.previousrelease

limit() {
  perl -e 'alarm 60; exec @ARGV' "$@"
}

mkdir -p "$work"
xcodebuild build -project "$checkout/CYLTabBarController.xcodeproj" -scheme CYLTabBarController-Framework \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$work/derived" ARCHS=arm64 CODE_SIGNING_ALLOWED=NO \
  >"$work/build.log" 2>&1

found=$(find "$work/derived/Build/Products" -type d -name CYLTabBarController.framework -not -path '*/PackageFrameworks/*' | head -1)
products=$(dirname "$found")
app=$work/Capture.app
rm -rf "$app"
mkdir -p "$app/Frameworks"
flags=(-F "$products")
while IFS= read -r framework; do
  cp -R "$framework" "$app/Frameworks/"
  name=$(basename "$framework" .framework)
  flags+=(-F "$(dirname "$framework")" -framework "$name")
  if [[ -d "$framework/Headers" ]]; then flags+=(-Xcc "-I$framework/Headers"); fi
done < <(find "$work/derived/Build/Products" -type d -name '*.framework' -not -path '*.xctest/*' -not -path '*.framework/*')

xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios15.0-simulator "${flags[@]}" \
  -Xlinker -rpath -Xlinker @executable_path/Frameworks "$source" -o "$app/Capture"
cat >"$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>$bundle</string>
<key>CFBundleExecutable</key><string>Capture</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>MinimumOSVersion</key><string>15.0</string>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict><key>UIApplicationSupportsMultipleScenes</key><false/></dict>
</dict></plist>
PLIST
codesign -f -s - "$app"/Frameworks/*.framework "$app" >/dev/null 2>&1

limit xcrun simctl install "$udid" "$app"
data=$(limit xcrun simctl get_app_container "$udid" "$bundle" data)
rm -f "$data/Documents/capture.tsv"
limit xcrun simctl launch "$udid" "$bundle" >/dev/null
for _ in $(seq 1 180); do
  if grep -q '^END ' "$data/Documents/capture.tsv" 2>/dev/null; then break; fi
  sleep 1
done
if ! grep -q '^END ' "$data/Documents/capture.tsv" 2>/dev/null; then
  echo "no complete capture after 180 s" >&2
  exit 1
fi
grep -v '^END ' "$data/Documents/capture.tsv" >"$output"
# [EN] The app may already be gone; a call over 60 s still stops the script. [CN] App 可能已退出；超过 60 秒仍停止脚本。
limit xcrun simctl terminate "$udid" "$bundle" || { code=$?; [[ "$code" -ne 142 ]] || exit 142; }
limit xcrun simctl uninstall "$udid" "$bundle"
echo "wrote $(wc -l <"$output" | tr -d ' ') rows to $output"
