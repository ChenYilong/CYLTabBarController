#!/bin/bash
# Run: CYL_SCREENSHOT_UDID=<your simulator> scripts/ci-example-screenshot.sh <demo folder> [udid]
#
# [EN] CI helper (docs/instructions/ci-cd.md, "Example screenshots as one pull request comment"): launches the demo that
#      `scripts/ci-build-example.sh <demo>` just built on an iOS simulator and saves one screenshot, build/screenshots/<demo>.png (the first
#      screen: tab bar and plus button). It builds nothing. The launch follows `scripts/theme-screenshots.sh`: the FlatDesign demo starts with
#      `-CYLScrollHideSelfTestFlatDesign YES`.
#      Simulator rules of this repository: only YOUR simulator, by UDID (CYL_SCREENSHOT_UDID or the second argument), and shut down only what
#      this script booted. Without a UDID: on the GitHub runner (CI=true) the first iPhone of the newest iOS runtime is used (a fresh machine);
#      anywhere else the script exits 2.
#      Every simctl call is bounded (CYL_SIMCTL_TIMEOUT seconds, default 120; the launch check and the screenshot 30): a hung call ends the script
#      with a failure instead of holding the macOS machine. Exit 1: no screenshot. Exit 2: no simulator given.
# [CN] CI 辅助脚本（docs/instructions/ci-cd.md，“Example screenshots as one pull request comment”）：在 iOS 模拟器上启动
#      `scripts/ci-build-example.sh <demo>` 刚编译好的 Demo，保存一张截图 build/screenshots/<demo>.png（首屏：TabBar 与 PlusButton）。
#      本脚本不编译。启动方式沿用 `scripts/theme-screenshots.sh`：FlatDesign Demo 以 `-CYLScrollHideSelfTestFlatDesign YES` 启动。
#      本仓库的模拟器规则：只用你自己的模拟器（UDID，来自 CYL_SCREENSHOT_UDID 或第二个参数），只关闭本脚本自己启动的模拟器。
#      没有 UDID 时：在 GitHub runner（CI=true）上使用最新 iOS 运行时的第一台 iPhone（全新的机器）；其他环境退出码为 2。
#      每个 simctl 调用都有时间上限（CYL_SIMCTL_TIMEOUT 秒，默认 120；检查是否在运行和截图为 30）：卡住的调用使脚本失败退出，而不是占住 macOS 机器。
#      退出码 1：没有截图。退出码 2：没有指定模拟器。
set -euo pipefail

DEMO="${1:?the demo folder is missing}"
UDID="${2:-${CYL_SCREENSHOT_UDID:-}}"
cd "$(dirname "$0")/.."
OUT=build/screenshots
SIMCTL_TIMEOUT=${CYL_SIMCTL_TIMEOUT:-120}
PLISTBUDDY=${CYL_PLISTBUDDY:-/usr/libexec/PlistBuddy}

if [[ -z "$UDID" && "${CI:-}" != "true" ]]; then
    echo "error: give your own simulator: CYL_SCREENSHOT_UDID=<udid> $0 $DEMO (only the GitHub runner may pick one)" >&2
    exit 2
fi

# [EN] Runs a command and ends it after N seconds (macOS has no `timeout`). Returns 124 when it was cut. [CN] 运行命令，N 秒后结束它（macOS 没有 `timeout`）。被截断时返回 124。
with_timeout() {
    local seconds=$1 pid watcher status=0
    shift
    "$@" &
    pid=$!
    ( sleep "$seconds"; kill -TERM "$pid" 2> /dev/null; pkill -TERM -P "$pid" 2> /dev/null ) > /dev/null 2>&1 &
    watcher=$!
    wait "$pid" 2> /dev/null || status=$?
    if kill -0 "$watcher" 2> /dev/null; then
        pkill -TERM -P "$watcher" 2> /dev/null || true
        kill -TERM "$watcher" 2> /dev/null || true
    elif [[ "$status" -ne 0 ]]; then
        status=124
    fi
    wait "$watcher" 2> /dev/null || true
    return "$status"
}

# [EN] The app: a missing folder must reach our own message (a failing `find` in a pipe ends the script under pipefail). [CN] App：文件夹不存在时要走到我们自己的提示（pipefail 下管道里失败的 `find` 会直接结束脚本）。
APP=$( { find "build/DerivedData/$DEMO/Build/Products" -maxdepth 2 -name '*.app' -not -name '*Runner*' 2> /dev/null || true; } | head -n 1)
if [[ -z "$APP" || ! -d "$APP" ]]; then
    echo "error: no .app under build/DerivedData/$DEMO/Build/Products; build the demo first" >&2
    exit 1
fi
BUNDLE_ID=$("$PLISTBUDDY" -c 'Print :CFBundleIdentifier' "$APP/Info.plist")

if [[ -z "$UDID" ]]; then
    # [EN] The runner only: the first iPhone of the newest iOS runtime. [CN] 仅 runner：最新 iOS 运行时的第一台 iPhone。
    UDID=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
for runtime in sorted(devices, reverse=True):
    if "iOS" not in runtime:
        continue
    for device in devices[runtime]:
        if device["name"].startswith("iPhone"):
            print(device["udid"]); sys.exit(0)
sys.exit(1)') || { echo "error: no iPhone simulator" >&2; exit 1; }
fi
echo "Simulator $UDID, app $BUNDLE_ID ($APP)"

# [EN] Shut down only a simulator this script booted, and on every exit. [CN] 只关闭本脚本启动的模拟器，任何退出方式都关闭。
BOOTED_BY_US=0
trap 'if [ "$BOOTED_BY_US" = 1 ]; then xcrun simctl terminate "$UDID" "$BUNDLE_ID" > /dev/null 2>&1 || true; xcrun simctl shutdown "$UDID" > /dev/null 2>&1 || true; fi' EXIT

STATE=$(with_timeout 30 xcrun simctl list devices -j | python3 -c '
import json, sys
udid = sys.argv[1]
for devices in json.load(sys.stdin)["devices"].values():
    for device in devices:
        if device["udid"] == udid:
            print(device["state"]); sys.exit(0)
print("Unknown")' "$UDID") || STATE=Unknown
if [[ "$STATE" == "Unknown" ]]; then
    echo "error: the simulator $UDID does not exist" >&2
    exit 1
fi
if [[ "$STATE" != "Booted" ]]; then
    BOOTED_BY_US=1
    with_timeout "$SIMCTL_TIMEOUT" xcrun simctl boot "$UDID"
fi
with_timeout "$SIMCTL_TIMEOUT" xcrun simctl bootstatus "$UDID" -b
# [EN] A clean status bar, as in App Store screenshots. [CN] 干净的状态栏，与 App Store 截图一致。
with_timeout 30 xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 || true
with_timeout "$SIMCTL_TIMEOUT" xcrun simctl install "$UDID" "$APP"

LAUNCH_ARGUMENTS=()
case "$DEMO" in
    *FlatDesign*) LAUNCH_ARGUMENTS=(-CYLScrollHideSelfTestFlatDesign YES) ;;
    *) ;;  # [EN] The default style. [CN] 默认样式。
esac

mkdir -p "$OUT"
FILE="$OUT/$DEMO.png"
for ATTEMPT in 1 2; do
    with_timeout "$SIMCTL_TIMEOUT" xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE_ID" ${LAUNCH_ARGUMENTS[@]+"${LAUNCH_ARGUMENTS[@]}"}
    sleep "${CYL_SCREENSHOT_SETTLE:-10}"
    # [EN] Still running? The output goes into a variable first: `launchctl list | grep -q` can end with SIGPIPE and report a running app as
    #      crashed. A crash leaves a black screen behind: report it and launch once more.
    # [CN] 仍在运行？先把输出读入变量：`launchctl list | grep -q` 可能因 SIGPIPE 结束，把运行中的 App 误报为崩溃。崩溃后屏幕为黑色：报告并重新启动一次。
    RUNNING=$(with_timeout 30 xcrun simctl spawn "$UDID" launchctl list 2> /dev/null) || RUNNING=""
    if [[ "$RUNNING" == *"UIKitApplication:$BUNDLE_ID"* ]]; then
        sleep 2
        with_timeout 30 xcrun simctl io "$UDID" screenshot "$FILE"
        echo "Saved $FILE"
        exit 0
    fi
    echo "The app is not running after the launch (attempt $ATTEMPT): crashed?" >&2
done
echo "error: no screenshot of $DEMO" >&2
exit 1
