#!/bin/bash
# Run: CYL_SCREENSHOT_UDID=<your simulator> scripts/ci-example-screenshot.sh <demo folder> [udid]
#
# [EN] CI helper (docs/instructions/ci-cd.md, "Example screenshots as one pull request comment"): launches the demo that
#      `scripts/ci-build-example.sh <demo>` just built on an iOS simulator and saves one screenshot of its first screen,
#      build/screenshots/<demo>.png. It builds nothing. The launch is the one of `scripts/theme-screenshots.sh` without that script's theme
#      arguments (-CYLDemoThemeIdentifier and the others): `simctl launch --terminate-running-process`, and for the FlatDesign demo
#      `-CYLScrollHideSelfTestFlatDesign YES`; no other argument is passed.
#      Simulator rules of this repository: only YOUR simulator, by UDID (CYL_SCREENSHOT_UDID or the second argument), and shut down only what
#      this script booted. Without a UDID: on the GitHub runner (CI=true) the first iPhone of the newest iOS runtime is used (a fresh machine);
#      anywhere else the script exits 2.
#      Every simctl call goes through `with_timeout`, which ends the call and the processes it started (its process group) after the limit and
#      returns 124. The limits: CYL_SIMCTL_TIMEOUT seconds (default 120) for boot, bootstatus, install and launch;
#      CYL_SIMCTL_SHORT_TIMEOUT (default 30) for the device list, the launch check, the status bar and the screenshot;
#      CYL_SIMCTL_TRAP_TIMEOUT (default 20) for the terminate and shutdown of the exit trap. A call that hangs ends the script with exit code
#      124 after about that time (a hang in the exit trap does not change the exit code). A screenshot that is not a complete PNG is deleted.
#      The PNG is then scaled down with `sips -Z` (macOS) so that its longer edge is at most CYL_SCREENSHOT_MAX_EDGE pixels (default 1000): the
#      pictures go into the image repository, where size counts. When that fails the original is kept with a warning (the publish script leaves
#      a file over its size limit as a link). The size after scaling has not been measured on a real screenshot.
#      Exit 1: no screenshot. Exit 2: no simulator given. Exit 124: a simctl call was cut. Not verified on a real simulator.
# [CN] CI 辅助脚本（docs/instructions/ci-cd.md，“Example screenshots as one pull request comment”）：在 iOS 模拟器上启动
#      `scripts/ci-build-example.sh <demo>` 刚编译好的 Demo，保存首屏的一张截图 build/screenshots/<demo>.png。本脚本不编译。
#      启动方式是 `scripts/theme-screenshots.sh` 的启动去掉主题参数（-CYLDemoThemeIdentifier 等）：`simctl launch --terminate-running-process`，
#      FlatDesign Demo 再加 `-CYLScrollHideSelfTestFlatDesign YES`；不传其他参数。
#      本仓库的模拟器规则：只用你自己的模拟器（UDID，来自 CYL_SCREENSHOT_UDID 或第二个参数），只关闭本脚本自己启动的模拟器。
#      没有 UDID 时：在 GitHub runner（CI=true）上使用最新 iOS 运行时的第一台 iPhone（全新的机器）；其他环境退出码为 2。
#      每个 simctl 调用都经过 `with_timeout`：超过时间上限后结束该调用及它启动的进程（整个进程组）并返回 124。上限：启动、bootstatus、安装、运行用
#      CYL_SIMCTL_TIMEOUT 秒（默认 120）；设备列表、检查是否在运行、状态栏、截图用 CYL_SIMCTL_SHORT_TIMEOUT 秒（默认 30）；退出 trap 中的
#      terminate 与 shutdown 用 CYL_SIMCTL_TRAP_TIMEOUT（默认 20）。卡住的调用约在该时间后使脚本以退出码 124 结束（退出 trap 中的卡住不改变退出码）。
#      不是完整 PNG 的截图会被删除。之后用 `sips -Z`（macOS）缩小 PNG，使较长的边不超过 CYL_SCREENSHOT_MAX_EDGE 像素（默认 1000）：图片会进入图片仓库，
#      体积很重要。缩小失败时保留原图并给出警告（超过大小上限的文件在发布脚本中只保留链接）。缩小后的大小尚未在真实截图上测量。
#      退出码 1：没有截图。退出码 2：没有指定模拟器。退出码 124：某个 simctl 调用被截断。尚未在真实模拟器上验证。
set -euo pipefail

DEMO="${1:?the demo folder is missing}"
UDID="${2:-${CYL_SCREENSHOT_UDID:-}}"
cd "$(dirname "$0")/.."
OUT=build/screenshots
SIMCTL_TIMEOUT=${CYL_SIMCTL_TIMEOUT:-120}
TRAP_TIMEOUT=${CYL_SIMCTL_TRAP_TIMEOUT:-20}
SHORT_TIMEOUT=${CYL_SIMCTL_SHORT_TIMEOUT:-30}
MAX_EDGE=${CYL_SCREENSHOT_MAX_EDGE:-1000}
SIPS=${CYL_SIPS:-sips}
PLISTBUDDY=${CYL_PLISTBUDDY:-/usr/libexec/PlistBuddy}

if [[ -z "$UDID" && "${CI:-}" != "true" ]]; then
    echo "error: give your own simulator: CYL_SCREENSHOT_UDID=<udid> $0 $DEMO (only the GitHub runner may pick one)" >&2
    exit 2
fi

# [EN] Runs a command and ends it, and every process it started, after N seconds (macOS has no `timeout`). The command runs in its own process
#      group (`set -m`); the watcher kills the whole group, so a child that holds a pipe open dies with it and `$(...)` returns. Returns 124 when the
#      command was cut. [CN] 运行命令，N 秒后结束它及它启动的所有进程（macOS 没有 `timeout`）。命令在自己的进程组中运行（`set -m`），监视进程杀掉整个进程组，
#      所以占着管道的子进程也一起结束，`$(...)` 能返回。命令被截断时返回 124。
with_timeout() {
    local seconds=$1 pid watcher dir status=0
    shift
    dir=$(mktemp -d)
    set -m
    "$@" &
    pid=$!
    set +m
    ( sleep "$seconds"; [ -e "$dir/done" ] && exit 0; : > "$dir/cut"; kill -TERM -- "-$pid"; sleep 1; kill -KILL -- "-$pid" ) > /dev/null 2>&1 &
    watcher=$!
    wait "$pid" 2> /dev/null || status=$?
    : > "$dir/done"
    pkill -TERM -P "$watcher" 2> /dev/null || true
    kill -TERM "$watcher" 2> /dev/null || true
    wait "$watcher" 2> /dev/null || true
    if [[ "$status" -ne 0 && -e "$dir/cut" ]]; then
        status=124
    fi
    rm -rf "$dir"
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
    LIST=$(with_timeout "$SHORT_TIMEOUT" xcrun simctl list devices available -j) || { STATUS=$?; echo "error: the device list failed or timed out (exit $STATUS)" >&2; exit "$STATUS"; }
    UDID=$(python3 -c '
import json, sys
devices = json.loads(sys.argv[1])["devices"]
for runtime in sorted(devices, reverse=True):
    if "iOS" not in runtime:
        continue
    for device in devices[runtime]:
        if device["name"].startswith("iPhone"):
            print(device["udid"]); sys.exit(0)
sys.exit(1)' "$LIST") || { echo "error: no iPhone simulator" >&2; exit 1; }
fi
echo "Simulator $UDID, app $BUNDLE_ID ($APP)"

# [EN] Shut down only a simulator this script booted, and on every exit. [CN] 只关闭本脚本启动的模拟器，任何退出方式都关闭。
BOOTED_BY_US=0
trap 'if [ "$BOOTED_BY_US" = 1 ]; then with_timeout "$TRAP_TIMEOUT" xcrun simctl terminate "$UDID" "$BUNDLE_ID" > /dev/null 2>&1 || true; with_timeout "$TRAP_TIMEOUT" xcrun simctl shutdown "$UDID" > /dev/null 2>&1 || true; fi' EXIT

LIST=$(with_timeout "$SHORT_TIMEOUT" xcrun simctl list devices -j) || { STATUS=$?; echo "error: the device list failed or timed out (exit $STATUS)" >&2; exit "$STATUS"; }
STATE=$(python3 -c '
import json, sys
udid = sys.argv[2]
for devices in json.loads(sys.argv[1])["devices"].values():
    for device in devices:
        if device["udid"] == udid:
            print(device["state"]); sys.exit(0)
print("Unknown")' "$LIST" "$UDID") || STATE=Unknown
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
with_timeout "$SHORT_TIMEOUT" xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 || true
with_timeout "$SIMCTL_TIMEOUT" xcrun simctl install "$UDID" "$APP"

LAUNCH_ARGUMENTS=()
case "$DEMO" in
    *FlatDesign*) LAUNCH_ARGUMENTS=(-CYLScrollHideSelfTestFlatDesign YES) ;;
    *) ;;  # [EN] The default style. [CN] 默认样式。
esac

# [EN] A complete PNG: the 8-byte signature first, the 8 bytes of the IEND chunk last. [CN] 完整的 PNG：开头是 8 字节签名，结尾是 IEND 块的 8 个字节。
png_complete() {
    [[ "$(head -c 8 "$1" | od -An -tx1 | tr -d ' \n')" == 89504e470d0a1a0a ]] || return 1
    [[ "$(tail -c 8 "$1" | od -An -tx1 | tr -d ' \n')" == 49454e44ae426082 ]]
}

# [EN] Scales the PNG down (longer edge at most MAX_EDGE); on any failure the original stays. [CN] 缩小 PNG（较长的边不超过 MAX_EDGE）；任何失败都保留原图。
shrink_png() {
    local small="$1.small"
    if with_timeout "$SHORT_TIMEOUT" "$SIPS" -Z "$MAX_EDGE" "$1" --out "$small" > /dev/null 2>&1 && png_complete "$small"; then
        mv "$small" "$1"
    else
        rm -f "$small"
        echo "warning: could not scale $1 down with sips -Z $MAX_EDGE; the original stays" >&2
    fi
}

mkdir -p "$OUT"
FILE="$OUT/$DEMO.png"
for ATTEMPT in 1 2; do
    with_timeout "$SIMCTL_TIMEOUT" xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE_ID" ${LAUNCH_ARGUMENTS[@]+"${LAUNCH_ARGUMENTS[@]}"}
    sleep "${CYL_SCREENSHOT_SETTLE:-10}"
    # [EN] Still running? The output goes into a variable first: `launchctl list | grep -q` can end with SIGPIPE and report a running app as
    #      crashed. A crash leaves a black screen behind: report it and launch once more.
    # [CN] 仍在运行？先把输出读入变量：`launchctl list | grep -q` 可能因 SIGPIPE 结束，把运行中的 App 误报为崩溃。崩溃后屏幕为黑色：报告并重新启动一次。
    RUNNING=$(with_timeout "$SHORT_TIMEOUT" xcrun simctl spawn "$UDID" launchctl list 2> /dev/null) || RUNNING=""
    if [[ "$RUNNING" == *"UIKitApplication:$BUNDLE_ID"* ]]; then
        sleep 2
        # [EN] A killed or failed screenshot can leave an empty or partial file: only a complete PNG (signature first, IEND chunk last) is kept.
        # [CN] 被杀掉或失败的截图可能留下空文件或不完整的文件：只保留完整的 PNG（开头是签名，结尾是 IEND 块）。
        if with_timeout "$SHORT_TIMEOUT" xcrun simctl io "$UDID" screenshot "$FILE" && png_complete "$FILE"; then
            shrink_png "$FILE"
            echo "Saved $FILE"
            exit 0
        fi
        rm -f "$FILE"
        echo "error: the screenshot of $DEMO failed or is not a complete PNG; removed" >&2
        exit 1
    fi
    echo "The app is not running after the launch (attempt $ATTEMPT): crashed?" >&2
done
echo "error: no screenshot of $DEMO" >&2
exit 1
