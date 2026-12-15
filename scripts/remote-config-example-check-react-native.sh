#!/usr/bin/env bash
# [EN] Installs the React Native example (CrossPlatform/react-native-cyltabbar/example, a release APK: its JavaScript is inside, no Metro) on a
#      started emulator, opens the Remote Config demo with MainActivity's extras (cylMainComponent=CYLRemoteConfigDemo, cylRemoteConfigMode=live:
#      fetch once at launch), and waits for the fetch's result line (`CYLRemoteConfigDemo: source=<name> remote=<true|false> ... applied=<...>`
#      in logcat, tag ReactNativeJS). CYL_EXPECT_SOURCE=FirebaseSdk requires the Firebase SDK source and remote=true.
#      Usage: scripts/remote-config-example-check-react-native.sh <apk>. Needs adb.
# [CN] 在已启动的模拟器上安装 React Native 示例（release APK：内含 JavaScript，无需 Metro），用 MainActivity 的 extra
#      （cylMainComponent=CYLRemoteConfigDemo、cylRemoteConfigMode=live：启动时拉取一次）打开 Remote Config 演示，等待拉取的结果行（logcat tag
#      ReactNativeJS 中的 `CYLRemoteConfigDemo: source=<名称> remote=<true|false> ... applied=<...>`）。CYL_EXPECT_SOURCE=FirebaseSdk 要求 Firebase SDK
#      来源且 remote=true。用法：scripts/remote-config-example-check-react-native.sh <apk>。需要 adb。
set -euo pipefail

APK="${1:?usage: $0 <apk>}"
PACKAGE="cyltabbar.example"
LOG="build/remote-config-example-react-native-logcat.txt"
mkdir -p build

adb wait-for-device
adb install -r "$APK" >/dev/null
adb logcat -c
adb shell am start -n "$PACKAGE/.MainActivity" --es cylMainComponent CYLRemoteConfigDemo --es cylRemoteConfigMode live >/dev/null

line=""
for _ in $(seq 1 90); do
  # [EN] The whole log (any tag): the artifact shows a crash too. [CN] 完整日志（所有 tag）：崩溃时制品中也能看到。
  adb logcat -d > "$LOG" || true
  # [EN] The fetch's line, not the launch report ("applied=launch"). [CN] 拉取的结果行，而不是启动报告（"applied=launch"）。
  line="$(grep -o 'CYLRemoteConfigDemo: source=.*' "$LOG" | grep -v 'applied=launch' | tail -1 || true)"
  [[ -n "$line" ]] && break
  sleep 2
done
grep -o 'CYLRemoteConfigDemo: .*' "$LOG" || true
if [[ -z "$line" ]]; then
  echo "app process: $(adb shell pidof "$PACKAGE" || echo none)" >&2
  grep -E "FATAL EXCEPTION|AndroidRuntime|ReactNativeJS" "$LOG" | tail -40 >&2 || true
  echo "error: no fetch result line in logcat" >&2
  exit 1
fi
echo "result: $line"
# [EN] The screen with the result, for the documents (an artifact next to the logcat; failed checks keep it too). [CN] 显示结果的屏幕，供文档使用（与 logcat 一起作为制品；检查失败时也保留）。
sleep 2
adb exec-out screencap -p > "${LOG%-logcat.txt}-screen.png" || true
# [EN] The app must still run after applying the values: the Flutter example once crashed right after its result line (a badge resource
#      removed by resource shrinking), and the check passed with a screenshot of the launcher.
# [CN] 应用这些值之后 App 必须仍在运行：Flutter 示例曾在打印结果行后立即崩溃（角标资源被资源压缩删除），检查却通过了，截图是桌面。
if ! adb shell pidof "$PACKAGE" >/dev/null; then
  adb logcat -d > "$LOG" || true
  grep -A20 "FATAL EXCEPTION" "$LOG" | head -30 >&2 || true
  echo "error: $PACKAGE stopped after the fetch" >&2
  exit 1
fi

# [EN] Always, as scripts/remote-config-example-check.sh does: without CYL_EXPECT_SOURCE (a pull request from a fork, or the settings step failed) a
#      broken fake-server fetch (`remote=false`) must not pass. [CN] 始终检查，与 scripts/remote-config-example-check.sh 相同：没有 CYL_EXPECT_SOURCE 时
#      （来自 fork 的 PR，或写入设置的步骤失败），fake 服务器拉取失败（`remote=false`）不能通过。
case "$line" in *"remote=true"*) ;; *) echo "error: the tab bar was not built from remote values: $line" >&2; exit 1 ;; esac

if [[ -n "${CYL_EXPECT_SOURCE:-}" ]]; then
  case "$line" in *"source=$CYL_EXPECT_SOURCE remote=true"*) ;; *) echo "error: expected source=$CYL_EXPECT_SOURCE remote=true" >&2; exit 1 ;; esac
fi
