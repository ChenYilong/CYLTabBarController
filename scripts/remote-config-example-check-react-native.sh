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

if [[ -n "${CYL_EXPECT_SOURCE:-}" ]]; then
  case "$line" in *"source=$CYL_EXPECT_SOURCE remote=true"*) ;; *) echo "error: expected source=$CYL_EXPECT_SOURCE remote=true" >&2; exit 1 ;; esac
fi
