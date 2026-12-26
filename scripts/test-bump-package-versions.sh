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

# [EN] The entry text, a dated heading, a missing file, a package with its own number and a newer top entry. [CN] 条目文字、带日期的标题、缺少文件、有独立版本号的包、以及更新的顶部条目。
log="$tmp/CrossPlatform/flutter_cyltabbar/CHANGELOG.md"
if sed -n 3p "$log" | grep -q '^\* Released with CYLTabBarController 1.102.0. (placeholder'; then ok; else bad "entry text"; fi
printf '## 1.103.0 (2026-12-17)

* dated
' > "$log"
sh scripts/bump-package-versions.sh 1.102.0 1.103.0 "$tmp" > /dev/null
if [ "$(grep -c '^## 1.103.0' "$log")" = 1 ]; then ok; else bad "dated heading counts as present"; fi
rm -f "$log"
if sh scripts/bump-package-versions.sh 1.103.0 1.104.0 "$tmp" > /dev/null 2> "$tmp/err" && [ ! -e "$log" ] && grep -q 'not found' "$tmp/err"; then ok; else bad "missing CHANGELOG: exit 0, no new file, warning"; fi
printf '## 1.109.0

* newer
' > "$log"
sh scripts/bump-package-versions.sh 1.104.0 1.105.0 "$tmp" > /dev/null 2> "$tmp/err"
if [ "$(head -n 1 "$log")" = "## 1.109.0" ] && ! grep -q '^## 1.105.0' "$log" && grep -q 'above' "$tmp/err"; then ok; else bad "newer top entry: nothing added, warning"; fi
printf 'name: f
version: 0.3.0
' > "$tmp/CrossPlatform/flutter_cyltabbar/pubspec.yaml"
printf '## 0.3.0

* own
' > "$log"
sh scripts/bump-package-versions.sh 1.105.0 1.106.0 "$tmp" > /dev/null 2>&1
if [ "$(cat "$log")" = "$(printf '## 0.3.0

* own
')" ]; then ok; else bad "Flutter pubspec not at <old>: CHANGELOG untouched"; fi

# [EN] A `## Unreleased` section becomes the entry of the release, with its notes and without a placeholder. [CN] `## Unreleased` 一节成为该版本的条目。
printf 'name: f\nversion: 1.106.0\n' > "$tmp/CrossPlatform/flutter_cyltabbar/pubspec.yaml"
printf '## Unreleased\n\n* New: a key.\n\n## 1.106.0\n\n* old\n' > "$log"
sh scripts/bump-package-versions.sh 1.106.0 1.107.0 "$tmp" > /dev/null 2>&1
if [ "$(cat "$log")" = "$(printf '## 1.107.0\n\n* New: a key.\n\n## 1.106.0\n\n* old\n')" ]; then ok; else bad "Unreleased becomes the release entry"; fi
# An empty one gets the placeholder, so check-tag still stops.
printf '## Unreleased\n\n## 1.107.0\n\n* old\n' > "$log"
sh scripts/bump-package-versions.sh 1.107.0 1.108.0 "$tmp" > /dev/null 2>&1
if [ "$(grep -c '^## Unreleased' "$log")" = 0 ] && [ "$(head -n 1 "$log")" = "## 1.108.0" ] && grep -q '^\* Released with CYLTabBarController 1.108.0. (placeholder' "$log"; then ok; else bad "empty Unreleased: placeholder entry"; fi

# --- scripts/check-flutter-changelog.sh: the placeholder stops a real release, a dry run and a written note pass.
mkdir -p "$tmp/g/CrossPlatform/flutter_cyltabbar"
glog="$tmp/g/CrossPlatform/flutter_cyltabbar/CHANGELOG.md"
printf '## 1.103.0

* Released with CYLTabBarController 1.103.0. (placeholder: describe the release)
' > "$glog"
if sh scripts/check-flutter-changelog.sh 1.103.0 "$tmp/g" > /dev/null 2>&1; then bad "placeholder must stop the release"; else ok; fi
if CYL_ALLOW_PLACEHOLDER_CHANGELOG=1 sh scripts/check-flutter-changelog.sh 1.103.0 "$tmp/g" > /dev/null 2>&1; then ok; else bad "placeholder passes in a dry run"; fi
printf '## 1.103.0

* Fixes the tab bar badge.
' > "$glog"
if sh scripts/check-flutter-changelog.sh 1.103.0 "$tmp/g" > /dev/null 2>&1; then ok; else bad "a written note passes"; fi
# publish-platforms.sh must set the dry-run switch (and only for a dry run), or a dry run right after `bump` stops at check-tag.
if grep -q 'if ! .PUBLISH; then export CYL_ALLOW_PLACEHOLDER_CHANGELOG=1; fi' scripts/publish-platforms.sh; then ok; else bad "publish-platforms.sh allows the placeholder in a dry run only"; fi

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
