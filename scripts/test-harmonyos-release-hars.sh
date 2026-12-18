#!/bin/sh
# Offline test of scripts/harmonyos-release-hars.js: `file:` dependencies in a built HAR become module versions in the copy, and the
# source tree is untouched. Run: sh scripts/test-harmonyos-release-hars.sh
# [CN] 离线测试 scripts/harmonyos-release-hars.js：已构建 HAR 中的 `file:` 依赖在副本中变为模块版本，源码不变。
cd "$(dirname "$0")/.." || exit 1
root=$PWD
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1"; }
mod() { # folder name version deps-json
  mkdir -p "$tmp/m/$1/build/default/outputs/default" "$tmp/h/package"
  printf '{"name":"%s","version":"%s","dependencies":%s}' "$2" "$3" "$4" > "$tmp/m/$1/oh-package.json5"
  cp "$tmp/m/$1/oh-package.json5" "$tmp/h/package/oh-package.json5"
  (cd "$tmp/h" && tar -czf "$tmp/m/$1/build/default/outputs/default/$1.har" package)
}
mod low cyl-low 2.0.0 '{}'
mod top cyl-top 2.0.0 '{"cyl-low":"file:../low"}'
before=$(cat "$tmp/m/top/oh-package.json5")
(cd "$tmp" && CYL_EXPECTED_VERSION=2.0.0 node "$root/scripts/harmonyos-release-hars.js" m out top > list 2>&1) || bad "run succeeds"
if [ "$(sed -n 1p "$tmp/list" | cut -d' ' -f1)" = "cyl-low@2.0.0" ] && [ "$(sed -n 2p "$tmp/list" | cut -d' ' -f1)" = "cyl-top@2.0.0" ]; then ok; else bad "lowest layer first"; fi
if tar -xzOf "$tmp/out/top.har" package/oh-package.json5 | grep -q '"cyl-low":"2.0.0"'; then ok; else bad "file: rewritten to the version"; fi
if tar -xzOf "$tmp/out/top.har" package/oh-package.json5 | grep -q 'file:'; then bad "no file: left"; else ok; fi
if [ "$before" = "$(cat "$tmp/m/top/oh-package.json5")" ]; then ok; else bad "source untouched"; fi
if (cd "$tmp" && CYL_EXPECTED_VERSION=3.0.0 node "$root/scripts/harmonyos-release-hars.js" m out2 top > /dev/null 2>&1); then bad "wrong version is refused"; else ok; fi
mod wrong cyl-wrong 2.0.0 '{"cyl-other":"file:../low","@ohos/x":"^1.0.0"}'
if (cd "$tmp" && node "$root/scripts/harmonyos-release-hars.js" m out4 wrong 2>&1 | grep -q 'package name'); then ok; else bad "a dependency name that differs from the target is refused"; fi
printf '{"name":"cyl-low","version":"1.0.0","dependencies":{}}' > "$tmp/m/low/oh-package.json5"
if (cd "$tmp" && node "$root/scripts/harmonyos-release-hars.js" m out5 low 2>&1 | grep -q 'stale'); then ok; else bad "a stale HAR is refused"; fi
printf '{"name":"cyl-low","version":"2.0.0","dependencies":{}}' > "$tmp/m/low/oh-package.json5"
rm "$tmp/m/low/build/default/outputs/default/low.har"
if (cd "$tmp" && node "$root/scripts/harmonyos-release-hars.js" m out3 top 2>&1 | grep -q 'build the HARs first'); then ok; else bad "missing HAR names the fix"; fi
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
