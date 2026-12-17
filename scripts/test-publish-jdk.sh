#!/bin/sh
# Offline test of the JDK 17 preflight of scripts/publish-platforms.sh android, with a fake `java`. Run: sh scripts/test-publish-jdk.sh
# [CN] 用假的 `java` 离线测试 scripts/publish-platforms.sh android 的 JDK 17 预检。
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1"; }
fake() { # version text
  mkdir -p "$tmp/bin"
  printf '#!/bin/sh\necho "openjdk version \\"%s\\" 2024-01-01" >&2\n' "$1" > "$tmp/bin/java"
  chmod +x "$tmp/bin/java"
}
ver=$(sh scripts/release.sh version)
for v in 11.0.20 1.8.0_392; do
  fake "$v"
  if PATH="$tmp/bin:$PATH" bash scripts/publish-platforms.sh android "$ver" > "$tmp/out" 2>&1; then bad "java $v is refused"; elif grep -q 'JDK 17' "$tmp/out" && grep -q 'JAVA_HOME' "$tmp/out"; then ok; else bad "java $v: message names JDK 17 and JAVA_HOME"; fi
done
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
