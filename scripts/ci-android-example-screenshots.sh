#!/bin/bash
# Run: scripts/ci-android-example-screenshots.sh     (Linux with KVM; ANDROID_HOME set; the debug APKs already built)
#
# [EN] CI helper of the job `screenshots` in .github/workflows/android.yml. It boots an emulator with the runner's own Android SDK (API 34, x86_64,
#      Pixel 6, as the remote-config-example.yml emulator), installs each Android example and saves build/screenshots/<example>/NN.png: the launch
#      screen (the first tab), then one per further tab, then one after a tap on the plus button. It builds nothing and publishes nothing.
#      A failed example is a warning and the others still run; the exit code is then 1.
# [CN] .github/workflows/android.yml 中 `screenshots` job 的辅助脚本。用 runner 自带的 Android SDK 启动模拟器（API 34、x86_64、Pixel 6，与
#      remote-config-example.yml 的模拟器一致），安装每个 Android 示例并保存 build/screenshots/<示例>/NN.png：启动页（第 1 个 Tab）、其余每个 Tab
#      各一张、点击 PlusButton 后一张。本脚本不编译、不发布任何东西。某个示例失败只给出警告，其他示例继续；此时退出码为 1。
set -euo pipefail

cd "$(dirname "$0")/.."
SDK="${ANDROID_HOME:?ANDROID_HOME is not set}"
IMAGE="system-images;android-34;default;x86_64"
WORK="${RUNNER_TEMP:-$(mktemp -d)}"
OUT=build/screenshots
ADB="$SDK/platform-tools/adb"
# [EN] avdmanager and the emulator do not agree on the default AVD folder on every runner image. [CN] 不同 runner 镜像上 avdmanager 与模拟器的默认 AVD 目录不一定一致。
export ANDROID_AVD_HOME="$WORK/avd"
mkdir -p "$ANDROID_AVD_HOME" "$OUT"

# [EN] Process substitution, not a pipe: `yes` ends with SIGPIPE, which `pipefail` would report. [CN] 用进程替换而不是管道：`yes` 以 SIGPIPE 结束，`pipefail` 会把它当作失败。
"$SDK/cmdline-tools/latest/bin/sdkmanager" --install platform-tools emulator "$IMAGE" < <(yes) > /dev/null
echo no | "$SDK/cmdline-tools/latest/bin/avdmanager" create avd --force --name cyl --package "$IMAGE" --device pixel_6

"$SDK/emulator/emulator" -avd cyl -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect > "$WORK/emulator.log" 2>&1 &
EMULATOR=$!
# shellcheck disable=SC2329  # [EN] Called by the trap. [CN] 由 trap 调用。
cleanup() {
    "$ADB" emu kill > /dev/null 2>&1 || true
    kill "$EMULATOR" > /dev/null 2>&1 || true
}
trap cleanup EXIT

# shellcheck disable=SC2016  # [EN] The command substitution runs on the device. [CN] 命令替换在设备上执行。
if ! timeout 300 "$ADB" wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done'; then
    echo "error: the emulator did not boot" >&2
    tail -n 50 "$WORK/emulator.log" >&2
    exit 1
fi
# [EN] A "System UI isn't responding" dialog of a slow first boot would cover the screenshots. [CN] 首次启动较慢时的“系统界面无响应”对话框会挡住截图。
"$ADB" shell settings put global hide_error_dialogs 1
"$ADB" shell input keyevent 82

# [EN] The points to tap, one "x y" per line: the tab buttons from the second on, left to right, then the plus button. Read from the view
#      hierarchy (`dumpsys activity top`), which, unlike `uiautomator dump`, does not wait for the looping tab icon animations to stop.
# [CN] 要点击的位置，每行一个 "x y"：从第 2 个起的 Tab 按钮（从左到右），然后是 PlusButton。从视图层级（`dumpsys activity top`）读取；
#      与 `uiautomator dump` 不同，它不需要等循环播放的 Tab 图标动画停止。
tap_points() {
    "$ADB" shell dumpsys activity top > "$WORK/activity.txt"
    python3 - "$1" "$WORK/activity.txt" <<'PYTHON'
import re, sys
package, path = sys.argv[1], sys.argv[2]
view = re.compile(r"^(\s*)([\w.$]+)\{\w+ ([VIG])\S* \S+ (-?\d+),(-?\d+)-(-?\d+),(-?\d+)")
ours, stack, tabs, plus = False, [], [], []
for line in open(path, encoding="utf-8", errors="replace"):
    if line.lstrip().startswith("ACTIVITY "):
        ours, stack = line.split()[1].startswith(package + "/"), []
    match = view.match(line) if ours else None
    if not match:
        continue
    indent, name = len(match[1]), match[2]
    left, top, right, bottom = (int(match[i]) for i in range(4, 8))
    while stack and stack[-1][0] >= indent:
        stack.pop()
    x, y, shown, parent = stack[-1][1:] if stack else (0, 0, True, "")
    x, y, shown = x + left, y + top, shown and match[3] == "V"
    stack.append((indent, x, y, shown, name))
    point = (x + (right - left) // 2, y + (bottom - top) // 2)
    if shown and name.endswith(".CYLTabBarItemButton"):
        tabs.append(point)
    elif shown and parent.endswith(".CYLTabBar") and "PlusButton" in name:
        plus.append(point)
if not tabs:
    sys.exit("no tab button found in the view hierarchy of " + package)
for x, y in sorted(tabs)[1:] + plus[:1]:
    print(x, y)
PYTHON
}

# [EN] One screenshot, only while the app still runs (a crash leaves the launcher on screen). [CN] 仅当应用仍在运行时截图（崩溃后屏幕上是桌面）。
shot() {
    "$ADB" shell pidof "$1" > /dev/null || { echo "$1 is not running: crashed?" >&2; return 1; }
    "$ADB" exec-out screencap -p > "$2"
    echo "Saved $2"
}

# [EN] Every step returns on failure: `set -e` does not apply in a function called with `||`. [CN] 每一步失败即返回：以 `||` 调用的函数中 `set -e` 不生效。
capture() {
    local example="$1" package="$2" number=1 x y
    mkdir -p "$OUT/$example"
    "$ADB" install -r -g "Example-Android/$example/build/outputs/apk/debug/$example-debug.apk" || return 1
    "$ADB" logcat -c || return 1
    "$ADB" shell am start -W -n "$package/.MainActivity" || return 1
    # [EN] The PAG example's first launch shows a guide that closes after 5 s. [CN] PAG 示例首次启动有 5 秒后关闭的引导页。
    sleep 15
    shot "$package" "$OUT/$example/01.png" || return 1
    tap_points "$package" > "$WORK/points.txt" || return 1
    while read -r x y <&3; do
        number=$((number + 1))
        "$ADB" shell input tap "$x" "$y" || return 1
        sleep 4
        shot "$package" "$OUT/$example/$(printf '%02d' "$number").png" || return 1
    done 3< "$WORK/points.txt"
}

FAILED=0
for entry in app:com.cyl.tabbar.demo example-gif:com.cyl.tabbar.example.gif example-pag:com.cyl.tabbar.example.pag \
    example-rive:com.cyl.tabbar.example.rive example-remoteconfig:com.cyl.tabbar.example.remoteconfig; do
    if ! capture "${entry%%:*}" "${entry#*:}"; then
        echo "::warning::Screenshots of ${entry%%:*} are incomplete."
        "$ADB" logcat -d -s AndroidRuntime:E DEBUG:F || true
        FAILED=1
    fi
    "$ADB" shell am force-stop "${entry#*:}" || true
done
exit "$FAILED"
