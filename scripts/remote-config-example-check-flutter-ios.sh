#!/usr/bin/env bash
# iOS twin of scripts/remote-config-example-check-flutter.sh. RAN 2026-12-09 on macOS (Xcode 27.2, Flutter 3.47.9), see docs/Remote-Config-Example.md.
# [EN] Builds the Flutter example's Remote Config demo (lib/remote_config_demo.dart, one fetch right after launch) for a simulator, starts it
#      and fails unless the app prints `CYLRemoteConfigDemo: source=... remote=true`. The first line (`applied=launch`) is skipped: the
#      fetch's line is the result. With ios/Runner/GoogleService-Info.plist (scripts/write-firebase-settings.py flutter) the source is
#      the Firebase SDK (`FirebaseSdk`); without it, the fake server. Needs macOS with Xcode, Flutter and CocoaPods. Optional: DEVICE (a
#      simulator UDID; default: the first booted one, or SIM_NAME booted), CYL_EXPECT_SOURCE to require one source.
# [CN] 为模拟器构建 Flutter 示例的 Remote Config 演示（lib/remote_config_demo.dart，启动后立即拉取一次）并启动，除非应用输出
#      `CYLRemoteConfigDemo: source=... remote=true` 否则失败。第一行（`applied=launch`）跳过：拉取的那一行才是结果。有
#      ios/Runner/GoogleService-Info.plist（scripts/write-firebase-settings.py flutter）时来源为 Firebase SDK（`FirebaseSdk`），没有时为
#      fake 服务器。需要装有 Xcode、Flutter 与 CocoaPods 的 macOS。可选：DEVICE（模拟器 UDID；默认为第一个已启动的，或启动 SIM_NAME），
#      CYL_EXPECT_SOURCE 要求某个来源。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
EXAMPLE="$ROOT/CrossPlatform/flutter_cyltabbar/example"
LOG="$ROOT/build/remote-config-example-flutter-ios.txt"
BUNDLE_ID="com.cyl.tabbar.flutterCyltabbarExample"
SIM_NAME="${SIM_NAME:-iPhone 16}"
mkdir -p "$ROOT/build"

DEVICE="${DEVICE:-}"
if [[ -z "$DEVICE" ]]; then
  if ! xcrun simctl list devices booted | grep -q Booted; then xcrun simctl boot "$SIM_NAME"; fi
  DEVICE="$(xcrun simctl list devices booted | grep Booted | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')"
fi
xcrun simctl bootstatus "$DEVICE" -b >/dev/null
echo "Simulator: $DEVICE"

if [[ -f "$EXAMPLE/ios/Runner/GoogleService-Info.plist" ]]; then echo "GoogleService-Info.plist: present"; else echo "GoogleService-Info.plist: absent (fake server)"; fi
cd "$EXAMPLE"
flutter pub get >/dev/null  # NOSONAR githubactions:S8550 (lock files are never committed)
# [EN] Debug, the only mode Flutter builds for a simulator; it runs without the flutter tool attached.
# [CN] Debug 是 Flutter 唯一能为模拟器构建的模式；不连接 flutter 工具也能运行。
# [EN] A clean app bundle: the Runner phase only copies the plist when it exists, so an older build's copy would stay.
# [CN] 干净的 App 包：Runner 的构建阶段只在 plist 存在时复制，旧构建里的副本会留下来。
rm -rf "$EXAMPLE/build/ios/iphonesimulator/Runner.app"
build_app() {
  flutter build ios --simulator --debug -t lib/remote_config_demo.dart --dart-define=CYL_REMOTE_CONFIG_MODE=live 2>&1 | tee "$BUILD_LOG"
  return "${PIPESTATUS[0]}"
}
BUILD_LOG="$(mktemp)"
if ! build_app; then
  # [EN] One retry when SwiftPM could not resolve the packages or map their binary artifacts (Firebase, gRPC, abseil, Lottie); the partial
  #      downloads are cleared first. It helps only with a failed download: the failures of 2026-12-10 were the resolver's
  #      ("exhausted attempts", fixed in ios/CYLTabBarTraits/Package.swift), and the retry failed the same way.
  # [CN] SwiftPM 无法解析依赖包或无法对应其二进制产物（Firebase、gRPC、abseil、Lottie）时重试一次，先清掉下了一半的文件。它只对下载失败有用：
  #      2026-12-10 的失败出在解析器（"exhausted attempts"，已在 ios/CYLTabBarTraits/Package.swift 中修复），重试时同样失败。
  grep -qE "could not be mapped to an artifact|Could not resolve package dependencies" "$BUILD_LOG" || exit 1
  echo "SwiftPM artifact download failed; clearing partial artifacts and retrying in 30 s"
  rm -rf "$HOME"/Library/Developer/Xcode/DerivedData/Runner-*/SourcePackages/artifacts
  [[ "${CI:-}" == "true" ]] && rm -rf "$HOME/Library/Caches/org.swift.swiftpm/artifacts"
  sleep 30
  build_app
fi
rm -f "$BUILD_LOG"
APP="$EXAMPLE/build/ios/iphonesimulator/Runner.app"
[[ -f "$APP/GoogleService-Info.plist" ]] && echo "app bundle: has GoogleService-Info.plist" || echo "app bundle: no GoogleService-Info.plist"

xcrun simctl terminate "$DEVICE" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl install "$DEVICE" "$APP"
: > "$LOG"
# [EN] Flutter writes Dart's print to the unified log ("flutter: ..."), not to stdout, so the log of the Runner process is streamed.
# [CN] Flutter 把 Dart 的 print 写入统一日志（"flutter: ..."），而不是 stdout，因此读取 Runner 进程的日志流。
# [EN] With the lines of `trustd`, the simulator process that answers certificate checks: in the TLS failures (-9816) the app's check was
#      never answered, and the app's own lines cannot show why (docs/Remote-Config-Example.md).
# [CN] 同时记录 `trustd`（模拟器中回答证书校验的进程）的行：在 TLS 失败（-9816）中 App 的校验一直没有得到回答，仅凭 App 自己的行看不出原因
#      （docs/Remote-Config-Example.md）。
xcrun simctl spawn "$DEVICE" log stream --style compact --predicate 'process == "Runner" || process == "trustd"' > "$LOG" 2>&1 &
STREAM=$!
trap 'kill "$STREAM" 2>/dev/null || true' EXIT
sleep 2
xcrun simctl launch --terminate-running-process "$DEVICE" "$BUNDLE_ID" >/dev/null

line=""
for _ in $(seq 1 60); do
  line="$(grep -o 'CYLRemoteConfigDemo: source=.*' "$LOG" | grep -v 'applied=launch' | tail -1 || true)"
  [[ -n "$line" ]] && break
  sleep 2
done
# [EN] The screen with the result, for the documents (an artifact next to the log; failed checks keep it too). [CN] 显示结果的屏幕，供文档使用（与日志一起作为制品；检查失败时也保留）。
sleep 2
xcrun simctl io "$DEVICE" screenshot "${LOG%.txt}-screen.png" >/dev/null 2>&1 || true
xcrun simctl terminate "$DEVICE" "$BUNDLE_ID" 2>/dev/null || true
kill "$STREAM" 2>/dev/null || true
# [EN] The log is printed and uploaded as a CI artifact: any Google API key in it (an SDK error can quote one) is replaced first.
#      GitHub masks the base64 secret, not the key inside the plist.
# [CN] 日志会被输出并作为 CI 产物上传：先替换其中的 Google API key（SDK 的错误信息可能包含它）。GitHub 只遮盖 base64 的 secret，
#      不遮盖 plist 里的 key。
sed -i.bak -E 's/AIza[0-9A-Za-z_-]{35}/AIza<redacted>/g' "$LOG" && rm -f "$LOG.bak"
line="$(printf '%s' "$line" | sed -E 's/AIza[0-9A-Za-z_-]{35}/AIza<redacted>/g')"
grep -o 'CYLRemoteConfigDemo: .*' "$LOG" || true
if [[ -z "$line" ]]; then
  grep -v ' trustd\[' "$LOG" | tail -40 >&2 || true
  echo "error: no fetch result line in the app's output" >&2
  exit 1
fi
echo "result: $line"
case "$line" in *"remote=true"*) ;; *) echo "error: the fetch did not reach a source (remote=false)" >&2; exit 1 ;; esac
if [[ -n "${CYL_EXPECT_SOURCE:-}" ]]; then
  case "$line" in *"source=$CYL_EXPECT_SOURCE remote=true"*) ;; *) echo "error: expected source=$CYL_EXPECT_SOURCE remote=true" >&2; exit 1 ;; esac
fi
