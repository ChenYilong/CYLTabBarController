#!/bin/bash
# Run: scripts/ci-example-screenshot.sh <demo folder>     e.g. scripts/ci-example-screenshot.sh Example-Swift-SwiftManager
#
# [EN] CI helper (docs/instructions/ci-cd.md, rule 25): launches the demo that `scripts/ci-build-example.sh <demo>` just built on an iOS
#      simulator and saves one screenshot, build/screenshots/<demo>.png (the first screen: tab bar and plus button). It builds nothing.
#      The launch follows `scripts/theme-screenshots.sh`: the FlatDesign demo starts with `-CYLScrollHideSelfTestFlatDesign YES`.
#      The simulator is shut down at the end. Exits 1 without a screenshot. The workflow marks the step `continue-on-error`.
# [CN] CI 辅助脚本（docs/instructions/ci-cd.md，规则 25）：在 iOS 模拟器上启动 `scripts/ci-build-example.sh <demo>` 刚编译好的 Demo，
#      保存一张截图 build/screenshots/<demo>.png（首屏：TabBar 与 PlusButton）。本脚本不编译任何东西。
#      启动方式沿用 `scripts/theme-screenshots.sh`：FlatDesign Demo 以 `-CYLScrollHideSelfTestFlatDesign YES` 启动。
#      结束时关闭模拟器。没有截图时退出码为 1。workflow 中该步骤带 `continue-on-error`。
set -euo pipefail

DEMO="${1:?the demo folder is missing}"
cd "$(dirname "$0")/.."
OUT=build/screenshots
mkdir -p "$OUT"

APP=$(find "build/DerivedData/$DEMO/Build/Products" -maxdepth 2 -name '*.app' -not -name '*Runner*' 2> /dev/null | head -n 1)
if [[ -z "$APP" || ! -d "$APP" ]]; then
    echo "error: no .app under build/DerivedData/$DEMO/Build/Products; build the demo first" >&2
    exit 1
fi
BUNDLE_ID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")

# [EN] The first iPhone of the newest iOS runtime. [CN] 最新 iOS 运行时的第一台 iPhone。
DEVICE_ID=$(xcrun simctl list devices available -j | /usr/bin/python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
for runtime in sorted(devices, reverse=True):
    if "iOS" not in runtime:
        continue
    for device in devices[runtime]:
        if device["name"].startswith("iPhone"):
            print(device["udid"]); sys.exit(0)
sys.exit(1)') || { echo "error: no iPhone simulator" >&2; exit 1; }
echo "Simulator $DEVICE_ID, app $BUNDLE_ID ($APP)"

# [EN] Shut the simulator down on every exit, also on a local run (no simulator is left booted).
# [CN] 任何退出方式都关闭模拟器，本机运行也一样（不留下已启动的模拟器）。
# shellcheck disable=SC2329  # [EN] Called by the trap. [CN] 由 trap 调用。
cleanup() {
    xcrun simctl terminate "$DEVICE_ID" "$BUNDLE_ID" > /dev/null 2>&1 || true
    xcrun simctl shutdown "$DEVICE_ID" > /dev/null 2>&1 || true
}
trap cleanup EXIT

xcrun simctl boot "$DEVICE_ID" 2> /dev/null || true
xcrun simctl bootstatus "$DEVICE_ID" -b
# [EN] A clean status bar, as in App Store screenshots. [CN] 干净的状态栏，与 App Store 截图一致。
xcrun simctl status_bar "$DEVICE_ID" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 || true
xcrun simctl install "$DEVICE_ID" "$APP"

LAUNCH_ARGUMENTS=()
case "$DEMO" in
    *FlatDesign*) LAUNCH_ARGUMENTS=(-CYLScrollHideSelfTestFlatDesign YES) ;;
    *) ;;  # [EN] The default style. [CN] 默认样式。
esac

FILE="$OUT/$DEMO.png"
for ATTEMPT in 1 2; do
    xcrun simctl launch --terminate-running-process "$DEVICE_ID" "$BUNDLE_ID" ${LAUNCH_ARGUMENTS[@]+"${LAUNCH_ARGUMENTS[@]}"}
    sleep 10
    # [EN] Still running? A crash leaves a black screen behind: report it and launch once more. [CN] 仍在运行？崩溃后屏幕为黑色：报告并重新启动一次。
    if xcrun simctl spawn "$DEVICE_ID" launchctl list | grep -q "UIKitApplication:$BUNDLE_ID"; then
        sleep 2
        xcrun simctl io "$DEVICE_ID" screenshot "$FILE"
        echo "Saved $FILE"
        exit 0
    fi
    echo "The app is not running after the launch (attempt $ATTEMPT): crashed?" >&2
done
echo "error: no screenshot of $DEMO" >&2
exit 1
