#!/bin/sh
# Offline test of the three iOS Remote Config demo checks with fake `xcrun`, `xcodebuild`, `flutter` and `sleep`: the simulator log of
# each run also records `trustd` (the simulator process that answers certificate checks), and the pass / fail result is what it was.
# Run: sh scripts/test-remote-config-demo-logs.sh
# [CN] 用假的 `xcrun`、`xcodebuild`、`flutter` 与 `sleep` 离线测试三个 iOS Remote Config 演示检查：每次运行的模拟器日志同时记录 `trustd`
#      （模拟器中回答证书校验的进程），通过 / 失败的结果与原来一致。
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
pass=0
failed=0
ok() { pass=$((pass + 1)); }
bad() { failed=$((failed + 1)); echo "FAIL: $1"; }

mkdir -p "$tmp/bin"
# [EN] The fake log stream prints a line of a process only when the predicate names that process, as `log stream` does.
# [CN] 假的日志流只在谓词指明某进程时才输出该进程的行，与 `log stream` 一致。
cat > "$tmp/bin/xcrun" <<'EOF'
#!/bin/sh
line="CYLRemoteConfigDemo: source=FirebaseSdk remote=$REMOTE skin=campaign version=1 applied=live"
key="AIza$(printf '%035d' 0)"
case "$*" in
  "simctl list devices booted") echo "    iPhone (11111111-2222-3333-4444-555555555555) (Booted)" ;;
  *"log stream"*)
    echo "$*" >> "$PREDICATES"
    case "$*" in *'process == "trustd"'*) echo "2026-01-01 00:00:00.000 Df trustd[9:9] error: trustd fixture line" ;; esac
    case "$*" in *'process == "Runner"'* | *'process == "CyltabbarExample"'*)
      if [ "$REMOTE" != none ]; then echo "2026-01-01 00:00:01.000 Df App[1:1] $line"; fi ;;
    esac
    case "$*" in *'process == "CYLTabBarController-Swift"'*) echo "2026-01-01 00:00:01.000 Df CYLTabBarController-Swift[1:1] key=$key" ;; esac
    : > "$PREDICATES.printed"
    exec /bin/sleep 20 ;;
  *"--console-pty"*) if [ "$REMOTE" != none ]; then echo "$line"; fi ;;
esac
EOF
cat > "$tmp/bin/xcodebuild" <<'EOF'
#!/bin/sh
while [ $# -gt 0 ]; do
  if [ "$1" = -derivedDataPath ]; then mkdir -p "$2/Build/Products/Release-iphonesimulator/CyltabbarExample.app"; fi
  shift
done
EOF
cat > "$tmp/bin/flutter" <<'EOF'
#!/bin/sh
if [ "$1" = build ]; then mkdir -p build/ios/iphonesimulator/Runner.app; fi
EOF
# [EN] The checks run `sleep 2` right after they start the log stream: the fake `sleep` then waits until the stream has written, so the
#      test does not depend on the machine's speed. [CN] 检查脚本启动日志流后立即 `sleep 2`：假的 `sleep` 此时等到日志流写完，测试不依赖机器速度。
cat > "$tmp/bin/sleep" <<'EOT'
#!/bin/sh
if [ "$1" = 2 ]; then
  i=0
  while [ ! -e "$PREDICATES.printed" ] && [ "$i" -lt 100 ]; do /bin/sleep 0.1; i=$((i + 1)); done
fi
exec /bin/sleep 0.1
EOT
chmod +x "$tmp/bin/"*

# [EN] A copy of the scripts in an empty tree: they write under the tree's own build/. [CN] 把脚本复制到空目录树中：它们只写该目录树的 build/。
repo="$tmp/repo"
mkdir -p "$repo/scripts" "$repo/CrossPlatform/flutter_cyltabbar/example"
cp scripts/remote-config-example-check-ios.sh scripts/remote-config-example-check-flutter-ios.sh \
  scripts/remote-config-example-check-react-native-ios.sh "$repo/scripts/" || exit 1

run() { # script, remote=true|false|none
  rm -rf "$repo/build"
  rm -f "$tmp/predicates" "$tmp/predicates.printed"
  REMOTE="$2" PREDICATES="$tmp/predicates" PATH="$tmp/bin:$PATH" DEVICE="" CYL_EXPECT_SOURCE="" \
    bash "$repo/scripts/$1" > "$tmp/out" 2>&1
}
has() { grep -q "$1" "$2" 2>/dev/null; }

# [EN] script | log with the system lines | app process in the predicate. [CN] 脚本 | 含系统日志行的文件 | 谓词中的 App 进程。
for entry in \
  "remote-config-example-check-ios.sh|remote-config-example-ios-system.txt|CYLTabBarController-Swift" \
  "remote-config-example-check-flutter-ios.sh|remote-config-example-flutter-ios.txt|Runner" \
  "remote-config-example-check-react-native-ios.sh|remote-config-example-react-native-ios.txt|CyltabbarExample"; do
  script=${entry%%|*}
  rest=${entry#*|}
  log="$repo/build/${rest%%|*}"
  app=${rest#*|}
  if run "$script" true; then ok; else bad "$script: remote=true passes"; tail -5 "$tmp/out"; fi
  if has 'trustd fixture line' "$log"; then ok; else bad "$script: the log of a pass holds the trustd lines"; fi
  if has "process == \"$app\"" "$tmp/predicates"; then ok; else bad "$script: the app process $app is still recorded"; fi
  if run "$script" false; then bad "$script: remote=false still fails"; else ok; fi
  if has 'trustd fixture line' "$log"; then ok; else bad "$script: the log of a failure holds the trustd lines"; fi
  if run "$script" none; then bad "$script: no result line still fails"; else ok; fi
  if has 'trustd fixture line' "$tmp/out"; then bad "$script: trustd lines stay out of the printed output"; else ok; fi
done

# [EN] The native demo: the app's console log stays as it was, and an API key in the system log is replaced (it is an artifact).
# [CN] 原生演示：App 的控制台日志保持原样；系统日志中的 API key 会被替换（它会作为制品上传）。
run remote-config-example-check-ios.sh true
if has 'trustd' "$repo/build/remote-config-example-ios.txt"; then bad "native: the console log has no system lines"; else ok; fi
if has 'AIza<redacted>' "$repo/build/remote-config-example-ios-system.txt" &&
  ! has 'AIza000' "$repo/build/remote-config-example-ios-system.txt"; then ok; else bad "native: the API key is replaced in the system log"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
