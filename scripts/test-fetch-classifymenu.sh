#!/bin/sh
# Offline test of scripts/fetch-classifymenu.sh: a cache folder that is no repository, and one that lost its objects, are rebuilt.
# Needs git only (a local bare repository stands in for GitHub). Run: sh scripts/test-fetch-classifymenu.sh
# [CN] 离线测试 scripts/fetch-classifymenu.sh：缓存目录不是仓库、或丢失对象时会重建。只需要 git（用本地裸仓库代替 GitHub）。
cd "$(dirname "$0")/.." || exit 1
real=$(pwd)
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
pass=0
fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1"; }

# [EN] The source repository: one commit holding harmony/classifymenu/x.txt. [CN] 源仓库：一个提交，含 harmony/classifymenu/x.txt。
src="$tmp/src"
mkdir -p "$src/harmony/classifymenu"
echo hi > "$src/harmony/classifymenu/x.txt"
git -C "$src" init -q
git -C "$src" -c user.name=t -c user.email=t@t add -A
git -C "$src" -c user.name=t -c user.email=t@t commit -q -m one
sha=$(git -C "$src" rev-parse HEAD)
git init -q --bare "$tmp/remote.git"
git -C "$src" push -q "$tmp/remote.git" HEAD:refs/heads/main

# [EN] A copy of the script's tree: the pin file and the script only. [CN] 脚本所需目录树的副本：只有 pin 文件和脚本。
tree="$tmp/tree"
mkdir -p "$tree/scripts" "$tree/CrossPlatform/harmonyos-cyltabbar"
cp "$real/scripts/fetch-classifymenu.sh" "$tree/scripts/"
echo "$sha" > "$tree/CrossPlatform/harmonyos-cyltabbar/classifymenu.pin"
run() { CYL_CLASSIFYMENU_REPO="file://$tmp/remote.git" CYL_CLASSIFYMENU_CACHE="$tmp/cache.git" bash "$tree/scripts/fetch-classifymenu.sh" harmony > /dev/null 2>&1; }
dest="$tree/CrossPlatform/harmonyos-cyltabbar/cylclassifymenu"

mkdir -p "$tmp/cache.git"
if run && [ "$(cat "$dest/.pinned-sha")" = "$sha" ] && [ -f "$dest/x.txt" ]; then ok; else bad "a cache folder that is no repository"; fi

rm -rf "$dest"
rm -rf "$tmp/cache.git/objects"/*
if run && [ "$(cat "$dest/.pinned-sha")" = "$sha" ]; then ok; else bad "a cache that lost its objects"; fi

rm -rf "$dest"
if run && [ -f "$dest/x.txt" ]; then ok; else bad "a good cache"; fi

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
