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
flutter_bumped=0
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
  if [ "$rc" -eq 0 ]; then mv "$f.tmp" "$f"; changed=$((changed + 1)); echo "  $f: $old -> $new"; case "$f" in *.yaml) flutter_bumped=1 ;; esac; else rm -f "$f.tmp"; fi
done
# [EN] `flutter pub publish --dry-run` exits 65 when CHANGELOG.md does not name the version, which stops publish-platforms.sh.
#      The entry is written only when pubspec.yaml was bumped (a package with its own number keeps its CHANGELOG), only when the
#      new version is above the top heading (sort -V), and a dated heading such as `## 1.101.3 (2026-12-17)` counts as present.
#      The text is a placeholder: `release.sh check-tag` stops while it is still there.
# [CN] CHANGELOG.md 未提及该版本时 `flutter pub publish --dry-run` 退出码为 65，会使 publish-platforms.sh 停止。
#      仅当 pubspec.yaml 已升级时才写入条目（有独立版本号的包不改其 CHANGELOG）；仅当新版本高于最上面的标题时写入（sort -V）；
#      带日期的标题（如 `## 1.101.3 (2026-12-17)`）视为已存在。条目文字是占位符：仍是占位符时 `release.sh check-tag` 会停止。
log="$root/CrossPlatform/flutter_cyltabbar/CHANGELOG.md"
if [ "$flutter_bumped" = 1 ]; then
  if [ ! -f "$log" ]; then
    echo "  warning: $log not found, Flutter CHANGELOG not updated (pub.dev dry run will fail with exit 65)" >&2
  elif ! grep -q -E "^## $new( |\$)" "$log"; then
    top=$(sed -n 's/^## \([0-9][0-9.]*\).*/\1/p' "$log" | head -n 1)
    if [ -n "$top" ] && [ "$(printf '%s\n%s\n' "$top" "$new" | sort -V | tail -n 1)" != "$new" ]; then
      echo "  warning: $log starts with ## $top, which is above $new: no entry added, put ## $new in order by hand" >&2
    elif grep -q -E '^## Unreleased[[:space:]]*$' "$log"; then
      # [EN] The notes collected under `## Unreleased` are the notes of this release. An empty section gets the placeholder.
      # [CN] `## Unreleased` 下积累的说明就是本次发布的说明；空的一节写入占位文字。
      awk -v n="$new" -v note="* Released with CYLTabBarController $new. (placeholder: describe the release)" '
        function flush() { if (open && !noted) { print ""; print note; print "" } else printf "%s", held; open = 0 }
        !done && /^## Unreleased[[:space:]]*$/ { print "## " n; open = 1; done = 1; next }
        open && /^## / { flush() }
        open { held = held $0 "\n"; if ($0 !~ /^[[:space:]]*$/) noted = 1; next }
        { print }
        END { if (open) flush() }
      ' "$log" > "$log.tmp"
      mv "$log.tmp" "$log"
      echo "  $log: ## Unreleased is now ## $new"
    else
      { printf '## %s\n\n* Released with CYLTabBarController %s. (placeholder: describe the release)\n\n' "$new" "$new"; cat "$log"; } > "$log.tmp"
      mv "$log.tmp" "$log"
      echo "  $log: added ## $new"
      echo "  reminder: edit the Flutter CHANGELOG entry for $new before the release (release.sh check-tag stops on the placeholder)" >&2
    fi
  fi
fi
echo "Packages: $changed file(s) now at $new"
