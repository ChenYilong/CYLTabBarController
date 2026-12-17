#!/bin/sh
# Usage: scripts/check-flutter-changelog.sh <x.y.z> [root]
#
# [EN] Exit 1 while the Flutter CHANGELOG entry of <x.y.z> is still the placeholder that `release.sh bump` writes
#      ("* Released with CYLTabBarController <x.y.z>. (placeholder: ...)"): that text goes to pub.dev as the release note.
#      Used by `release.sh check-tag`. CYL_ALLOW_PLACEHOLDER_CHANGELOG=1 lets it pass: `publish-platforms.sh` sets it for a dry run,
#      which must work right after `bump` (the dry run only needs the entry to exist), but never for --publish.
# [CN] 只要 Flutter CHANGELOG 中 <x.y.z> 的条目仍是 `release.sh bump` 写入的占位文本就退出 1（该文本会成为 pub.dev 的发布说明）。
#      由 `release.sh check-tag` 调用。CYL_ALLOW_PLACEHOLDER_CHANGELOG=1 可放行：`publish-platforms.sh` 在演练时设置（bump 之后
#      演练必须能跑，它只要求条目存在），--publish 时从不设置。
set -e
ver="${1:?usage: $0 <x.y.z> [root]}"
root="${2:-$(dirname "$0")/..}"
log="$root/CrossPlatform/flutter_cyltabbar/CHANGELOG.md"
[ "${CYL_ALLOW_PLACEHOLDER_CHANGELOG:-0}" = 1 ] && exit 0
[ -f "$log" ] || exit 0
if grep -q "^\* Released with CYLTabBarController ${ver}[.] (placeholder" "$log"; then
  echo "error: the Flutter CHANGELOG entry for $ver is still the placeholder written by bump; describe the release in $log first (it is the release note on pub.dev)." >&2
  exit 1
fi
