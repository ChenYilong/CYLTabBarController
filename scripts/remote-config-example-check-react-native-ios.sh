#!/usr/bin/env bash
# iOS twin of scripts/remote-config-example-check-react-native.sh. RAN 2026-12-09 on macOS (Xcode 27.2, React Native 0.88), see docs/Remote-Config-Example.md.
# [EN] Builds the React Native example for a simulator (Release: the JavaScript bundle is inside the app, no Metro), starts it with the
#      launch arguments `-cylMainComponent CYLRemoteConfigDemo -cylRemoteConfigMode live` (SceneDelegate.swift: the Remote Config demo,
#      one fetch right after launch) and fails unless the app prints `CYLRemoteConfigDemo: source=... remote=true`. The first line
#      (`applied=launch`) is skipped. With ios/CyltabbarExample/GoogleService-Info.plist (scripts/write-firebase-settings.py react-native)
#      the source is the Firebase SDK (`FirebaseSdk`); without it, the fake server. Needs macOS with Xcode, the workspace's JavaScript
#      dependencies installed and `npx react-native spm update` run in example (README there; no CocoaPods). Optional: DEVICE (a simulator UDID; default: the first booted one,
#      or SIM_NAME booted), CYL_EXPECT_SOURCE to require one source.
# [CN] 为模拟器构建 React Native 示例（Release：JavaScript 包在 App 内，无需 Metro），以启动参数
#      `-cylMainComponent CYLRemoteConfigDemo -cylRemoteConfigMode live` 启动（SceneDelegate.swift：Remote Config 演示，启动后立即拉取一次），
#      除非应用输出 `CYLRemoteConfigDemo: source=... remote=true` 否则失败。第一行（`applied=launch`）跳过。有
#      ios/CyltabbarExample/GoogleService-Info.plist（scripts/write-firebase-settings.py react-native）时来源为 Firebase SDK（`FirebaseSdk`），
#      没有时为 fake 服务器。需要装有 Xcode 的 macOS、已安装工作区的 JavaScript 依赖并在 example 中执行过 `npx react-native spm update`（见该目录 README；不使用 CocoaPods）。
#      可选：DEVICE（模拟器 UDID；默认为第一个已启动的，或启动 SIM_NAME），CYL_EXPECT_SOURCE 要求某个来源。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IOS="$ROOT/CrossPlatform/react-native-cyltabbar/example/ios"
DERIVED="$ROOT/build/remote-config-react-native-ios"
LOG="$ROOT/build/remote-config-example-react-native-ios.txt"
BUNDLE_ID="cyltabbar.example"
SIM_NAME="${SIM_NAME:-iPhone 16}"
mkdir -p "$ROOT/build"

DEVICE="${DEVICE:-}"
if [[ -z "$DEVICE" ]]; then
  if ! xcrun simctl list devices booted | grep -q Booted; then xcrun simctl boot "$SIM_NAME"; fi
  DEVICE="$(xcrun simctl list devices booted | grep Booted | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')"
fi
xcrun simctl bootstatus "$DEVICE" -b >/dev/null
echo "Simulator: $DEVICE"

if [[ -f "$IOS/CyltabbarExample/GoogleService-Info.plist" ]]; then echo "GoogleService-Info.plist: present"; else echo "GoogleService-Info.plist: absent (fake server)"; fi
# [EN] Signed ad hoc ("-"): the Firebase SDK writes to the keychain, which an unsigned simulator app cannot (-34018), as in the native demo.
# [CN] 临时签名（"-"）：Firebase SDK 会写钥匙串，未签名的模拟器 App 做不到（-34018），与原生演示相同。
rm -rf "$DERIVED"
if ! xcodebuild build \
  -project "$IOS/CyltabbarExample.xcodeproj" \
  -scheme CyltabbarExample \
  -configuration Release \
  -destination "id=$DEVICE" \
  -derivedDataPath "$DERIVED" \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= \
  > "$ROOT/build/remote-config-react-native-ios-build.log" 2>&1; then
  grep -E 'error:|BUILD FAILED' "$ROOT/build/remote-config-react-native-ios-build.log" | sort -u | tail -20 >&2
  # [EN] The reason of a package error is on the lines after it. [CN] 包解析错误的原因在其后的几行。
  grep -A 20 'Could not resolve package dependencies' "$ROOT/build/remote-config-react-native-ios-build.log" | head -40 >&2 || true
  echo "error: the build failed (build/remote-config-react-native-ios-build.log)" >&2
  exit 1
fi
APP="$DERIVED/Build/Products/Release-iphonesimulator/CyltabbarExample.app"
[[ -f "$APP/GoogleService-Info.plist" ]] && echo "app bundle: has GoogleService-Info.plist" || echo "app bundle: no GoogleService-Info.plist"

xcrun simctl terminate "$DEVICE" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl install "$DEVICE" "$APP"
: > "$LOG"
# [EN] console.info reaches the unified log of the app process at level Info (RCTDefaultLogFunction), which `log stream` shows only with
#      --level info. [CN] console.info 以 Info 级别写入 App 进程的统一日志（RCTDefaultLogFunction），`log stream` 只有加 --level info 才显示。
# [EN] With the lines of `trustd`, the simulator process that answers certificate checks: in the TLS failures (-9816) the app's check was
#      never answered, and the app's own lines cannot show why (docs/Remote-Config-Example.md).
# [CN] 同时记录 `trustd`（模拟器中回答证书校验的进程）的行：在 TLS 失败（-9816）中 App 的校验一直没有得到回答，仅凭 App 自己的行看不出原因
#      （docs/Remote-Config-Example.md）。
xcrun simctl spawn "$DEVICE" log stream --level info --style compact --predicate 'process == "CyltabbarExample" || process == "trustd"' > "$LOG" 2>&1 &
STREAM=$!
trap 'kill "$STREAM" 2>/dev/null || true' EXIT
sleep 2
xcrun simctl launch --terminate-running-process "$DEVICE" "$BUNDLE_ID" -cylMainComponent CYLRemoteConfigDemo -cylRemoteConfigMode live >/dev/null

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
  grep -iE 'error|exception|fatal' "$LOG" | grep -v ' trustd\[' | tail -30 >&2 || true
  echo "error: no fetch result line in the app's log" >&2
  exit 1
fi
echo "result: $line"
case "$line" in *"remote=true"*) ;; *) echo "error: the fetch did not reach a source (remote=false)" >&2; exit 1 ;; esac
if [[ -n "${CYL_EXPECT_SOURCE:-}" ]]; then
  case "$line" in *"source=$CYL_EXPECT_SOURCE remote=true"*) ;; *) echo "error: expected source=$CYL_EXPECT_SOURCE remote=true" >&2; exit 1 ;; esac
fi
