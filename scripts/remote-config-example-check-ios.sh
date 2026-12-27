#!/usr/bin/env bash
# Twin of scripts/remote-config-example-check.sh. RAN 2026-12-08 on macOS (Xcode 27.2, iPhone 17 Pro Max simulator), see docs/Remote-Config-Example.md.
# [EN] Builds Example-Swift for a simulator, starts it as the Remote Config demo (CYL_REMOTE_CONFIG_DEMO=1) and fails unless the app prints
#      `CYLRemoteConfigDemo: source=... remote=true`. The launch arguments `-CYLFakePublish campaign -CYLRemoteConfigMode live` publish the
#      remote-only skin to the fake server and fetch at once (the app does not fetch at launch); with a template URL or Firebase the publish
#      is unused and the fetch reads that source. The first line (`applied=launch`) is skipped: the fetch's line is the result.
#      Needs macOS with Xcode and a booted simulator (or SIM_NAME to boot one). Optional:
#      CYL_REMOTE_CONFIG_TEMPLATE_URL (https template), CYL_FIREBASE_PROJECT_ID + CYL_FIREBASE_API_KEY + CYL_FIREBASE_APP_ID_IOS
#      (Firebase REST; CYL_FIREBASE_BUNDLE_ID if the iOS app's bundle ID is not the example's), CYL_EXPECT_SOURCE to require one source.
# [CN] 为模拟器构建 Example-Swift，以 Remote Config 演示启动（CYL_REMOTE_CONFIG_DEMO=1），除非应用输出
#      `CYLRemoteConfigDemo: source=... remote=true` 否则失败。需要装有 Xcode 的 macOS 和已启动的模拟器（或用 SIM_NAME 启动一个）。可选变量见上。
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED="$ROOT/build/remote-config-ios"
LOG="$ROOT/build/remote-config-example-ios.txt"
SIM_NAME="${SIM_NAME:-iPhone 16}"
mkdir -p "$ROOT/build"
# [EN] The demo bundle's ID (WeMadeCode.CYLTabBarController-Swift) must be the bundle ID of the iOS app behind CYL_FIREBASE_APP_ID_IOS.
# [CN] 示例的 bundle ID（WeMadeCode.CYLTabBarController-Swift）必须是 CYL_FIREBASE_APP_ID_IOS 所属 iOS 应用的 bundle ID。
BUNDLE_ID="WeMadeCode.CYLTabBarController-Swift"
# [EN] Signed ad hoc ("-"), not unsigned: the Firebase SDK source writes to the keychain, which an unsigned simulator app cannot
#      (SecItemCopyMatching -34018, seen 2026-12-09). [CN] 使用临时签名（"-"）而不是不签名：Firebase SDK 来源会写钥匙串，未签名的模拟器
#      App 做不到（SecItemCopyMatching -34018，2026-12-09 观察到）。

if ! xcrun simctl list devices booted | grep -q Booted; then
  xcrun simctl boot "$SIM_NAME"
fi
DEVICE="$(xcrun simctl list devices booted | grep Booted | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')"

xcodebuild build \
  -project "$ROOT/Example-Swift/CYLTabBarController-Swift.xcodeproj" \
  -scheme CYLTabBarController-Swift \
  -destination "id=$DEVICE" \
  -derivedDataPath "$DERIVED" \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER=
APP="$(find "$DERIVED/Build/Products" -name '*.app' -maxdepth 2 | head -1)"
xcrun simctl install "$DEVICE" "$APP"

# [EN] The console log ($LOG) holds only what the app prints, so the simulator's system log of the app and of `trustd` goes to a second file,
#      over all launches. `trustd` is the simulator process that answers certificate checks: in the TLS failures (-9816) the app's check was
#      never answered (docs/Remote-Config-Example.md). Any Google API key in the file is replaced when the script ends.
# [CN] 控制台日志（$LOG）只有 App 打印的内容，因此把 App 与 `trustd` 的模拟器系统日志写入第二个文件，覆盖所有启动次数。`trustd` 是模拟器中回答
#      证书校验的进程：在 TLS 失败（-9816）中 App 的校验一直没有得到回答（docs/Remote-Config-Example.md）。脚本结束时替换文件中的 Google API key。
SYSTEM_LOG="${LOG%.txt}-system.txt"
xcrun simctl spawn "$DEVICE" log stream --style compact --predicate 'process == "CYLTabBarController-Swift" || process == "trustd"' > "$SYSTEM_LOG" 2>&1 &
STREAM=$!
stop_stream() {
  kill "$STREAM" 2>/dev/null || true
  sed -i.bak -E 's/AIza[0-9A-Za-z_-]{35}/AIza<redacted>/g' "$SYSTEM_LOG" && rm -f "$SYSTEM_LOG.bak"
}
trap stop_stream EXIT
sleep 2

# [EN] `simctl launch` hands variables prefixed with SIMCTL_CHILD_ to the app, without the prefix.
# [CN] `simctl launch` 会把带 SIMCTL_CHILD_ 前缀的变量去掉前缀后传给应用。
export SIMCTL_CHILD_CYL_REMOTE_CONFIG_DEMO=1
for name in CYL_REMOTE_CONFIG_TEMPLATE_URL CYL_FIREBASE_PROJECT_ID CYL_FIREBASE_API_KEY CYL_FIREBASE_APP_ID_IOS CYL_FIREBASE_BUNDLE_ID CYL_FIREBASE_TRANSPORT; do
  value="$(printenv "$name" || true)"
  [[ -n "$value" ]] && export "SIMCTL_CHILD_$name=$value"
done

line=""
# [EN] The simulator's network is not always ready at the first launch: up to 3 launches, a pause between them. A TLS failure counts as
#      a network error too (run 48301435951: NSURLErrorDomain -1200 on firebaseinstallations.googleapis.com at the first launch).
# [CN] 第一次启动时模拟器网络不一定就绪：最多启动 3 次，每次之间暂停。TLS 失败也算网络错误（run 48301435951：第一次启动时
#      firebaseinstallations.googleapis.com 返回 NSURLErrorDomain -1200）。
for attempt in 1 2 3; do
  xcrun simctl terminate "$DEVICE" "$BUNDLE_ID" 2>/dev/null || true
  : > "$LOG"
  xcrun simctl launch --console-pty "$DEVICE" "$BUNDLE_ID" -CYLFakePublish campaign -CYLRemoteConfigMode live > "$LOG" 2>&1 &
  launcher=$!
  line=""
  for _ in $(seq 1 60); do
    line="$(grep "CYLRemoteConfigDemo: source=" "$LOG" | grep -v "applied=launch" | tail -1 || true)"
    [[ -n "$line" ]] && break
    sleep 1
  done
  # [EN] The screen with the result, for the documents (an artifact next to the log; failed checks keep it too). [CN] 显示结果的屏幕，供文档使用（与日志一起作为制品；检查失败时也保留）。
  sleep 2
  xcrun simctl io "$DEVICE" screenshot "${LOG%.txt}-screen.png" >/dev/null 2>&1 || true
  kill "$launcher" 2>/dev/null || true
  # [EN] The log is uploaded as a CI artifact: any Google API key in it (an SDK error can quote one) is replaced first.
  # [CN] 日志会作为 CI 产物上传：先替换其中的 Google API key（SDK 的错误信息可能包含它）。
  sed -i.bak -E 's/AIza[0-9A-Za-z_-]{35}/AIza<redacted>/g' "$LOG" && rm -f "$LOG.bak"
  line="$(printf '%s' "$line" | sed -E 's/AIza[0-9A-Za-z_-]{35}/AIza<redacted>/g')"
  echo "attempt $attempt: ${line:-no result line}"
  case "$line" in
    *"remote=true"*) break ;;
    *"offline"* | *"timed out"* | *"hostname could not be found"* | *"network connection was lost"* | *"TLS error"* | *"secure connection"* | "") sleep 20 ;;
    *) break ;;
  esac
done
echo "result: ${line:-no result line}"
case "$line" in
  *"remote=true"*) ;;
  *) echo "error: the tab bar was not built from remote values" >&2; exit 1 ;;
esac
if [[ -n "${CYL_EXPECT_SOURCE:-}" ]]; then
  case "$line" in *"source=$CYL_EXPECT_SOURCE"*) ;; *) echo "error: expected source $CYL_EXPECT_SOURCE" >&2; exit 1 ;; esac
fi
