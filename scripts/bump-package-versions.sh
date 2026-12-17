#!/bin/sh
# Usage: scripts/bump-package-versions.sh <old> <new> [root]
#
# [EN] Sets the version of every non-iOS package that ships with the release tag, so that `scripts/publish-platforms.sh` finds the tag in
#      each one: CrossPlatform/*/package.json (React Native, Mini Programs), CrossPlatform/flutter_cyltabbar/pubspec.yaml (Flutter) and
#      CrossPlatform/harmonyos-cyltabbar/*/oh-package.json5 (HarmonyOS). Only a file whose own version equals <old> changes, so packages
#      with their own numbers (cyldeallocblockexecutor, entry, flutter_cyltabbar_ohos) stay as they are. Called by `release.sh bump`.
# [CN] 把随发布 tag 发布的所有非 iOS 包的版本改为新版本，使 `scripts/publish-platforms.sh` 在每个包里都能找到该 tag：
#      CrossPlatform/*/package.json（React Native、小程序）、CrossPlatform/flutter_cyltabbar/pubspec.yaml（Flutter）、
#      CrossPlatform/harmonyos-cyltabbar/*/oh-package.json5（HarmonyOS）。只有自身版本等于 <old> 的文件才会改动，
#      因此有独立版本号的包（cyldeallocblockexecutor、entry、flutter_cyltabbar_ohos）保持不变。由 `release.sh bump` 调用。
set -e
old="${1:?usage: $0 <old> <new> [root]}"
new="${2:?usage: $0 <old> <new> [root]}"
root="${3:-$(dirname "$0")/..}"
for v in "$old" "$new"; do
  case "$v" in
    [0-9]*.[0-9]*.[0-9]*) ;;
    *) echo "error: '$v' is not a version like 1.99.73" >&2; exit 1 ;;
  esac
  if printf '%s' "$v" | grep -q '[^0-9.]'; then echo "error: '$v' is not a version like 1.99.73" >&2; exit 1; fi
done
changed=0
for f in "$root"/CrossPlatform/*/package.json "$root"/CrossPlatform/harmonyos-cyltabbar/*/oh-package.json5 "$root"/CrossPlatform/flutter_cyltabbar/pubspec.yaml; do
  [ -f "$f" ] || continue
  case "$f" in
    *.yaml) key='^version:[[:space:]]*' ;;
    *) key='^[[:space:]]*"version":[[:space:]]*"' ;;
  esac
  # [EN] Replace the first version line only, and only when it holds <old>. [CN] 只替换第一处版本行，且仅当它等于 <old>。
  awk -v key="$key" -v o="$old" -v n="$new" '
    !done && $0 ~ key && index($0, o) {
      pos = index($0, o)
      $0 = substr($0, 1, pos - 1) n substr($0, pos + length(o))
      done = 1; hit = 1
    }
    { print }
    END { exit hit ? 0 : 3 }
  ' "$f" > "$f.tmp" && rc=0 || rc=$?
  if [ "$rc" -eq 0 ]; then mv "$f.tmp" "$f"; changed=$((changed + 1)); echo "  $f: $old -> $new"; else rm -f "$f.tmp"; fi
done
# [EN] `flutter pub publish --dry-run` exits 65 when CHANGELOG.md does not name the version, which stops publish-platforms.sh.
# [CN] CHANGELOG.md 未提及该版本时 `flutter pub publish --dry-run` 退出码为 65，会使 publish-platforms.sh 停止。
log="$root/CrossPlatform/flutter_cyltabbar/CHANGELOG.md"
if [ -f "$log" ] && ! grep -q -x -F "## $new" "$log"; then
  { printf '## %s\n\n* Released with CYLTabBarController %s.\n\n' "$new" "$new"; cat "$log"; } > "$log.tmp"
  mv "$log.tmp" "$log"
  echo "  $log: added ## $new"
fi
echo "Packages: $changed file(s) now at $new"
