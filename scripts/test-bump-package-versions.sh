#!/bin/sh
# Offline test of scripts/bump-package-versions.sh against a temporary tree. Run: sh scripts/test-bump-package-versions.sh
# [CN] 在临时目录树上离线测试 scripts/bump-package-versions.sh。
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1"; }

mkdir -p "$tmp/CrossPlatform/rn" "$tmp/CrossPlatform/flutter_cyltabbar" "$tmp/CrossPlatform/harmonyos-cyltabbar/cyltabbar" \
  "$tmp/CrossPlatform/harmonyos-cyltabbar/cyldeallocblockexecutor" "$tmp/CrossPlatform/other"
printf '{\n  "name": "rn",\n  "version": "1.101.2",\n  "dependencies": { "x": "1.101.2" }\n}\n' > "$tmp/CrossPlatform/rn/package.json"
printf 'name: f\ndescription: d\nversion: 1.101.2\n' > "$tmp/CrossPlatform/flutter_cyltabbar/pubspec.yaml"
printf '{\n  name: "a",\n  "version": "1.101.2",\n}\n' > "$tmp/CrossPlatform/harmonyos-cyltabbar/cyltabbar/oh-package.json5"
printf '{\n  "name": "d",\n  "version": "1.4.0",\n}\n' > "$tmp/CrossPlatform/harmonyos-cyltabbar/cyldeallocblockexecutor/oh-package.json5"
printf '{\n  "name": "o",\n  "version": "0.1.0"\n}\n' > "$tmp/CrossPlatform/other/package.json"

printf '## 1.101.2\n\n* old\n' > "$tmp/CrossPlatform/flutter_cyltabbar/CHANGELOG.md"
sh scripts/bump-package-versions.sh 1.101.2 1.101.3 "$tmp" > /dev/null || bad "bump exits 0"
if [ "$(head -n 1 "$tmp/CrossPlatform/flutter_cyltabbar/CHANGELOG.md")" = "## 1.101.3" ]; then ok; else bad "changelog entry on top"; fi
sh scripts/bump-package-versions.sh 1.101.2 1.101.3 "$tmp" > /dev/null
if [ "$(grep -c -x '## 1.101.3' "$tmp/CrossPlatform/flutter_cyltabbar/CHANGELOG.md")" = 1 ]; then ok; else bad "changelog entry added once"; fi
if grep -q '"version": "1.101.3"' "$tmp/CrossPlatform/rn/package.json"; then ok; else bad "package.json version"; fi
if grep -q '"x": "1.101.2"' "$tmp/CrossPlatform/rn/package.json"; then ok; else bad "dependency with the same number untouched"; fi
if grep -q '^version: 1.101.3$' "$tmp/CrossPlatform/flutter_cyltabbar/pubspec.yaml"; then ok; else bad "pubspec version"; fi
if grep -q '"version": "1.101.3"' "$tmp/CrossPlatform/harmonyos-cyltabbar/cyltabbar/oh-package.json5"; then ok; else bad "oh-package version"; fi
if grep -q '"version": "1.4.0"' "$tmp/CrossPlatform/harmonyos-cyltabbar/cyldeallocblockexecutor/oh-package.json5"; then ok; else bad "own version kept (1.4.0)"; fi
if grep -q '"version": "0.1.0"' "$tmp/CrossPlatform/other/package.json"; then ok; else bad "own version kept (0.1.0)"; fi
if [ ! -e "$tmp/CrossPlatform/rn/package.json.tmp" ]; then ok; else bad "no temp file left"; fi
if sh scripts/bump-package-versions.sh 1.101.3 1.x.y "$tmp" > /dev/null 2>&1; then bad "malformed version rejected"; else ok; fi
if sh scripts/bump-package-versions.sh 1.101.3 1.102.0 "$tmp" > /dev/null && grep -q '"version": "1.102.0"' "$tmp/CrossPlatform/rn/package.json"; then ok; else bad "second bump"; fi

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
