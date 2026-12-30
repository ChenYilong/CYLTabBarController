#!/bin/bash
# Run: scripts/ci-android-example-screenshots.sh     (Linux with KVM; ANDROID_HOME set; the debug APKs already built)
#
# [EN] CI helper of the job `screenshots` in .github/workflows/android.yml. It boots an emulator with the runner's own Android SDK (API 34, x86_64,
#      Pixel 6), installs each Android example and saves build/screenshots/<example>/NN.png: the launch screen (the first tab), then one per further
#      tab from left to right, then one after a tap on the plus button (that shows the plus button's page where the example gives it one). The entry
#      list `ENTRIES` holds the expected PNG count of each example; the counts go to the step summary. It builds nothing and publishes nothing.
#      A failed example, or one with another count than expected, is a warning and the others still run; the exit code is then 1.
# [CN] .github/workflows/android.yml 中 `screenshots` job 的辅助脚本。用 runner 自带的 Android SDK 启动模拟器（API 34、x86_64、Pixel 6），安装每个
#      Android 示例并保存 build/screenshots/<示例>/NN.png：启动页（第 1 个 Tab）、其余每个 Tab 从左到右各一张、点击 PlusButton 后一张（示例给
#      PlusButton 配了页面时显示该页面）。`ENTRIES` 列表给出每个示例应有的 PNG 数量，实际数量写入 step summary。本脚本不编译、不发布任何东西。
#      某个示例失败或数量与应有数量不同时只给出警告，其他示例继续；此时退出码为 1。
set -euo pipefail

cd "$(dirname "$0")/.."
[[ -n "${ANDROID_HOME:-}" ]] || { echo "::warning::ANDROID_HOME is not set."; exit 1; }
SDK="$ANDROID_HOME"
IMAGE="system-images;android-34;default;x86_64"
WORK="${RUNNER_TEMP:-$(mktemp -d)}"
export RUNNER_TEMP="$WORK"
OUT=build/screenshots
ADB="$SDK/platform-tools/adb"
SELF=scripts/ci-android-example-screenshots.sh
SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/null}"
# [EN] example:package:expected PNG count (one per tab, and one after the plus button). [CN] 示例:包名:应有的 PNG 数量（每个 Tab 一张，点击 PlusButton 后一张）。
ENTRIES=(app:com.cyl.tabbar.demo:5 example-gif:com.cyl.tabbar.example.gif:5 example-pag:com.cyl.tabbar.example.pag:5
    example-rive:com.cyl.tabbar.example.rive:5 example-remoteconfig:com.cyl.tabbar.example.remoteconfig:4)

# [EN] Every adb call is bounded, so a hung call fails instead of using up the step. [CN] 每个 adb 调用都有时限，挂起的调用会失败，而不是耗尽整个步骤的时间。
adb() {
    timeout -k 5 60 "$ADB" "$@"
}

# [EN] The points to tap, one "tab x y" or "plus x y" per line: the tab buttons from the second on, left to right, then the plus button. Read from the view
#      hierarchy (`dumpsys activity top`).
# [CN] 要点击的位置，每行一个 "tab x y" 或 "plus x y"：从第 2 个起的 Tab 按钮（从左到右），然后是 PlusButton。从视图层级（`dumpsys activity top`）读取。
tap_points() {
    local package="$1"
    adb shell dumpsys activity top > "$WORK/activity.txt" || return 1
    python3 - "$package" "$WORK/activity.txt" <<'PYTHON'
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
for x, y in sorted(tabs)[1:]:
    print("tab", x, y)
for x, y in plus[:1]:
    print("plus", x, y)
PYTHON
}

# [EN] One screenshot, only while the app still runs; a file without the PNG signature is removed; `report` warns about small ones.
#      Neither check can tell the example from a launcher or a lock screen.
# [CN] 仅当应用仍在运行时截图；没有 PNG 文件头的文件会被删除；过小的文件由 `report` 给出警告。这两项检查都无法区分示例界面与桌面或锁屏界面。
shot() {
    local package="$1" file="$2"
    adb shell pidof "$package" > /dev/null || { echo "$package is not running: crashed?" >&2; return 1; }
    if adb exec-out screencap -p > "$file" && [[ -s "$file" && "$(head -c 8 "$file" | od -An -tx1 | tr -d ' \n')" == 89504e470d0a1a0a ]]; then
        echo "Saved $file"
    else
        rm -f "$file"
        echo "screencap failed for $file" >&2
        return 1
    fi
}

# [EN] Every step returns on failure: `set -e` does not apply in a function called with `||`. [CN] 每一步失败即返回：以 `||` 调用的函数中 `set -e` 不生效。
capture() {
    local example="$1" package="$2" number=1 x y
    local apk="Example-Android/$example/build/outputs/apk/debug/$example-debug.apk"
    if ! adb install -r -g "$apk"; then
        adb install -r -g "$apk" || return 1
        echo "::warning::$example: adb install needed a second try."
    fi
    adb logcat -c || echo "::warning::$example: adb logcat -c failed, the example run continues."
    adb shell am start -W -n "$package/.MainActivity" || return 1
    # [EN] Lets the first screen settle; the PAG example's guide counts down 5 s (GuideActivity.kt). [CN] 等首屏稳定；PAG 示例的引导页倒计时 5 秒（GuideActivity.kt）。
    sleep 15
    shot "$package" "$OUT/$example/01.png" || return 1
    tap_points "$package" > "$WORK/points.txt" || return 1
    grep -q '^tab ' "$WORK/points.txt" || echo "::warning::$example: only one tab button found."
    grep -q '^plus ' "$WORK/points.txt" || echo "::warning::$example: plus button not found."
    while read -r _ x y <&3; do
        number=$((number + 1))
        adb shell input tap "$x" "$y" || return 1
        sleep 4
        shot "$package" "$OUT/$example/$(printf '%02d' "$number").png" || return 1
    done 3< "$WORK/points.txt"
}

# [EN] One summary row per example, and a warning when its PNG count differs from the expected one. [CN] 每个示例在 summary 中写一行，PNG 数量与应有数量不同时给出警告。
report() {
    local entry="$1" status="$2" example package expected count small how
    how="$status"
    [[ ! "$status" =~ ^[0-9]+$ ]] || how="exit code $status"
    IFS=: read -r example package expected <<< "$entry"
    count=$(find "$OUT/$example" -name '*.png' 2> /dev/null | wc -l | tr -d ' ')
    echo "| $example | $count | $expected |" >> "$SUMMARY"
    REPORTED=$((REPORTED + 1))
    # [EN] One warning per example, not one per PNG: GitHub shows only 10 warnings of a step. [CN] 每个示例只给一条警告，而不是每个 PNG 一条：GitHub 每个步骤只显示 10 条。
    small=$(find "$OUT/$example" -name '*.png' -size -20000c 2> /dev/null | wc -l | tr -d ' ')
    ((small == 0)) || echo "::warning::$example: $small of $count PNGs are smaller than 20000 bytes: probably blank screens."
    if ((count != expected)); then
        echo "::warning::Screenshots of $example differ from the expected count: $count PNGs, expected $expected, $how."
        return 1
    fi
    [[ "$how" != "exit code"* || "$status" == 0 ]] || echo "::warning::Capture of $example failed with $how, although it has all $count PNGs."
}

# [EN] Bounds: SDK install 300 s, AVD 60 s, boot 300 s, then 240 s for each of the five examples. With the `-k` graces, the two adb calls after the
#      boot, and the logcat and force-stop of each example, the worst case is about 37 minutes, inside the step limit of 40 minutes.
# [CN] 时限：安装 SDK 300 秒、创建 AVD 60 秒、启动 300 秒，之后五个示例各 240 秒。加上 `-k` 宽限时间、启动后的两次 adb 调用，以及每个示例的
#      logcat 和 force-stop，最坏情况约 37 分钟，在步骤的 40 分钟时限之内。
main() {
    REPORTED=0
    EMULATOR=""
    trap cleanup EXIT
    # [EN] Names every failed command in main after the setup (the capture child names the example and the exit code): whatever else makes `set -e`
    #      leave (an unset variable under `set -u` does not fire it).
    # [CN] 指明准备工作之后 main 中每个失败的命令（截图子进程给出示例名和退出码）：其他导致 `set -e` 退出的情况（`set -u` 下的未定义变量不会触发它）。
    set -E
    trap 'echo "::warning::Command failed with exit code $?: $BASH_COMMAND"' ERR
    printf '| Example | PNGs | Expected |\n|:---|---:|---:|\n' >> "$SUMMARY"
    rm -rf "${OUT:?}"

    # [EN] The AVD is kept in the work folder. [CN] AVD 放在工作目录中。
    export ANDROID_AVD_HOME="$WORK/avd"
    mkdir -p "$ANDROID_AVD_HOME" "$OUT"

    local status
    # [EN] Process substitution, not a pipe: `yes` ends with a write error (EPIPE, "Broken pipe" in the log), which `pipefail` would report. [CN] 用进程替换而不是管道：`yes` 以写入错误结束（EPIPE，日志中为 "Broken pipe"），`pipefail` 会把它当作失败。
    timeout -k 5 300 "$SDK/cmdline-tools/latest/bin/sdkmanager" --install platform-tools emulator "$IMAGE" < <(trap - ERR; yes) > /dev/null \
        || { status=$?; echo "::warning::Step 'SDK install' failed with exit code $status."; exit "$status"; }
    echo no | timeout -k 5 60 "$SDK/cmdline-tools/latest/bin/avdmanager" create avd --force --name cyl --package "$IMAGE" --device pixel_6 \
        || { status=$?; echo "::warning::Step 'AVD create' failed with exit code $status."; exit "$status"; }

    "$SDK/emulator/emulator" -avd cyl -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect > "$WORK/emulator.log" 2>&1 &
    EMULATOR=$!

    local deadline=$((SECONDS + 300))
    until [[ "$(timeout -k 5 10 "$ADB" shell getprop sys.boot_completed 2> /dev/null | tr -d '\r')" == 1 ]]; do
        # [EN] A dead emulator fails at once. [CN] 模拟器进程已退出时立即失败。
        if ! kill -0 "$EMULATOR" 2> /dev/null && ! pgrep -f qemu-system > /dev/null 2>&1; then
            echo "::warning::Step 'emulator boot' failed with exit code 1: the emulator process exited before it booted."
            tail -n 50 "$WORK/emulator.log" >&2
            exit 1
        fi
        if ((SECONDS >= deadline)); then
            echo "::warning::Step 'emulator boot' failed with exit code 1: the emulator did not boot in 300 s."
            tail -n 50 "$WORK/emulator.log" >&2
            exit 1
        fi
        sleep 2
    done
    # [EN] Turns error dialogs off and unlocks the screen. [CN] 关闭错误对话框并解锁屏幕。
    adb shell settings put global hide_error_dialogs 1 || echo '::warning::adb shell settings put failed, the example run continues.'
    adb shell input keyevent 82 || echo '::warning::adb shell input keyevent failed, the example run continues.'

    local entry example package failed=0
    for entry in "${ENTRIES[@]}"; do
        IFS=: read -r example package _ <<< "$entry"
        mkdir -p "$OUT/$example"
        status=0
        timeout -k 10 240 bash "$SELF" --capture "$example" "$package" || status=$?
        if ! report "$entry" "$status" || ((status != 0)); then
            timeout -k 5 10 "$ADB" logcat -d -s AndroidRuntime:E DEBUG:F || true
            failed=1
        fi
        timeout -k 5 10 "$ADB" shell am force-stop "$package" || true
    done
    exit "$failed"
}

# [EN] Also reports the examples never reached (SDK install or boot failed). [CN] 同时报告没有运行到的示例（SDK 安装或启动失败时）。
# shellcheck disable=SC2329  # [EN] Called by the trap. [CN] 由 trap 调用。
cleanup() {
    local entry
    for entry in "${ENTRIES[@]:$REPORTED}"; do
        report "$entry" "its capture did not finish" || true
    done
    if [[ -n "$EMULATOR" ]]; then
        timeout -k 5 10 "$ADB" emu kill > /dev/null 2>&1 || true
        kill "$EMULATOR" > /dev/null 2>&1 || true
    fi
}

if [[ "${1:-}" == --capture ]]; then
    capture "$2" "$3" || exit 1
else
    main
fi
