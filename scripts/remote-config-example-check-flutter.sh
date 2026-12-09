#!/usr/bin/env bash
# [EN] Installs the Flutter Remote Config demo (CrossPlatform/flutter_cyltabbar/example, built with -t lib/remote_config_demo.dart and
#      --dart-define=CYL_REMOTE_CONFIG_MODE=live) on a started emulator, launches it, and waits for the result line of its launch fetch
#      (`CYLRemoteConfigDemo: source=<name> remote=<true|false> ... applied=<...>` in logcat, tag flutter). CYL_EXPECT_SOURCE=FirebaseSdk requires
#      the Firebase SDK source and remote=true. Usage: scripts/remote-config-example-check-flutter.sh <apk>. Needs adb.
# [CN] 在已启动的模拟器上安装 Flutter Remote Config 演示（CrossPlatform/flutter_cyltabbar/example，用 -t lib/remote_config_demo.dart 与
#      --dart-define=CYL_REMOTE_CONFIG_MODE=live 构建），启动后等待其启动拉取的结果行（logcat tag flutter 中的
#      `CYLRemoteConfigDemo: source=<名称> remote=<true|false> ... applied=<...>`）。CYL_EXPECT_SOURCE=FirebaseSdk 要求 Firebase SDK 来源且 remote=true。
#      用法：scripts/remote-config-example-check-flutter.sh <apk>。需要 adb。
set -euo pipefail

APK="${1:?usage: $0 <apk>}"
PACKAGE="com.cyl.tabbar.flutter_cyltabbar_example"
LOG="build/remote-config-example-flutter-logcat.txt"
mkdir -p build

adb wait-for-device
adb install -r "$APK" >/dev/null
adb logcat -c
adb shell monkey -p "$PACKAGE" -c android.intent.category.LAUNCHER 1 >/dev/null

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
  grep -E "FATAL EXCEPTION|AndroidRuntime|flutter" "$LOG" | tail -40 >&2 || true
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
