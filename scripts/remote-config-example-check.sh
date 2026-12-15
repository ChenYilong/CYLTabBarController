#!/usr/bin/env bash
# [EN] Installs the Remote Config demo on the running emulator, starts it, and fails unless logcat shows that its tab bar was built from remote
#      values (`remote=true`, tag CYLRemoteConfigDemo). Which source ran is in the same line (FakeServer, TemplateUrl, FirebaseSdk or FirebaseRest).
#      Set CYL_EXPECT_SOURCE to require one. Run on 2026-12-08 against the emulator (fresh install, source=FakeServer skin=campaign). Needs adb and a started emulator.
# [CN] 把 Remote Config 演示安装到正在运行的模拟器上并启动，除非 logcat 显示其 TabBar 由远程值构建（`remote=true`，tag CYLRemoteConfigDemo）否则失败。
#      同一行显示实际使用的来源（FakeServer、TemplateUrl、FirebaseSdk 或 FirebaseRest）；设置 CYL_EXPECT_SOURCE 可要求特定来源。
#      已于 2026-12-08 在模拟器上运行（全新安装，source=FakeServer skin=campaign）。需要 adb 与已启动的模拟器。
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APK="$(find "$ROOT/Example-Android/example-remoteconfig/build/outputs/apk/debug" -name '*.apk' | head -1)"
PACKAGE=com.cyl.tabbar.example.remoteconfig
LOG="$ROOT/build/remote-config-example-logcat.txt"
mkdir -p "$ROOT/build"
adb install -r "$APK"
line=""
# [EN] The emulator's network is not always up when the app starts ("Unable to resolve host", or the SDK's "failed to get installation
#      auth token" right after boot while the runner itself reached Firebase Installations): up to 3 launches, a pause between them.
# [CN] 应用启动时模拟器的网络不一定已经可用（“Unable to resolve host”，或刚启动时 SDK 报 “failed to get installation auth token”，
#      而 runner 本身已能访问 Firebase Installations）：最多启动 3 次，每次之间暂停。
for attempt in 1 2 3; do
  adb shell am force-stop "$PACKAGE"
  adb logcat -c
  adb shell am start -n "$PACKAGE/.MainActivity" ${CYL_TEMPLATE_URL:+--es CYLRemoteConfigTemplateURL "$CYL_TEMPLATE_URL"} --es CYLRemoteConfigMode live
  line=""
  for _ in $(seq 1 60); do
    adb logcat -d -s CYLRemoteConfigDemo:I > "$LOG" || true
    line="$(grep "applied=live\|applied=none" "$LOG" | tail -1 || true)"
    [[ -n "$line" ]] && break
    sleep 1
  done
  echo "attempt $attempt: ${line:-no result line}"
  case "$line" in
    *"remote=true"*) break ;;
    *"Unable to resolve host"* | *"failed to get installation auth token"* | *"timeout"* | *"timed out"* | "") sleep 20 ;;
    *) break ;;
  esac
done
adb logcat -d > "$LOG" || true
echo "result: ${line:-no result line}"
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
case "$line" in
  *"remote=true"*) ;;
  *) echo "error: the tab bar was not built from remote values" >&2; exit 1 ;;
esac
# [EN] The skin of the result line, e.g. CYL_EXPECT_SKIN=campaign (the skin the published template names). [CN] 结果行中的皮肤，例如 CYL_EXPECT_SKIN=campaign（已发布模板指定的皮肤）。
if [[ -n "${CYL_EXPECT_SKIN:-}" ]]; then
  case "$line" in *"skin=$CYL_EXPECT_SKIN "*) ;; *) echo "error: expected skin $CYL_EXPECT_SKIN" >&2; exit 1 ;; esac
fi
# [EN] The tab badges the remote values gave (the line after the apply), e.g. CYL_EXPECT_BADGES="message:NEW me:dot" (the bundled template's).
# [CN] 远程值给出的 Tab 角标（应用后的那一行），例如 CYL_EXPECT_BADGES="message:NEW me:dot"（内置模板的角标）。
if [[ -n "${CYL_EXPECT_BADGES:-}" ]]; then
  badges="$(grep -o 'CYLRemoteConfigDemo: badges=.*' "$LOG" | tail -1 | sed 's/^CYLRemoteConfigDemo: badges=//' | tr -d '\r' || true)"
  echo "badges: ${badges:-no badges line}"
  [[ "$badges" == "$CYL_EXPECT_BADGES" ]] || { echo "error: expected badges $CYL_EXPECT_BADGES" >&2; exit 1; }
fi
if [[ -n "${CYL_EXPECT_SOURCE:-}" ]]; then
  case "$line" in *"source=$CYL_EXPECT_SOURCE"*) ;; *) echo "error: expected source $CYL_EXPECT_SOURCE" >&2; exit 1 ;; esac
fi
