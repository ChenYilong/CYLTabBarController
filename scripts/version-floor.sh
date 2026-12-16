#!/bin/sh
# Release version floor: a release version must be greater than or equal to the s.version of CYLTabBarController's master podspec.
#
#   scripts/version-floor.sh floor            print the floor (line 3 of master's CYLTabBarController.podspec)
#   scripts/version-floor.sh check <x.y.z>    exit 0 when <x.y.z> >= the floor; exit 1 when it is lower or the floor cannot be read
#
# [EN] The reference is https://github.com/ChenYilong/CYLTabBarController/blob/master/CYLTabBarController.podspec#L3 (the raw file is read).
#      Every platform of this family of projects (iOS, Android, HarmonyOS, WeChat Mini Program, Flutter, React Native) takes its
#      release version from there, so no project can release below it. Example: a sibling project at 1.0 whose floor line reads
#      `s.version = "1.101.2"` must release 1.101.2 or higher. A floor that cannot be read is a failure, never a pass (UNKNOWN is not green).
#      VERSION_FLOOR_FILE (a local file) and VERSION_FLOOR_URL override the source, for tests and for a mirror.
# [CN] 参照为上面的 master podspec 第 3 行（读取 raw 文件）。本系列项目的所有平台（iOS、Android、鸿蒙、微信小程序、Flutter、React Native）
#      的发布版本都以它为准，任何项目不得低于它。例：某个兄弟项目当前为 1.0，第 3 行为 `s.version = "1.101.2"`，则新版本必须是 1.101.2 或更高。
#      读不到下限算失败，不算通过（UNKNOWN 不是绿）。VERSION_FLOOR_FILE（本地文件）与 VERSION_FLOOR_URL 可覆盖来源，用于测试与镜像。
set -eu

FLOOR_URL="${VERSION_FLOOR_URL:-https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/master/CYLTabBarController.podspec}"

fail() { echo "error: $*" >&2; exit 1; }

read_floor() {
  if [ -n "${VERSION_FLOOR_FILE:-}" ]; then
    [ -r "$VERSION_FLOOR_FILE" ] || fail "cannot read VERSION_FLOOR_FILE $VERSION_FLOOR_FILE"
    line="$(sed -n 3p "$VERSION_FLOOR_FILE")"
  else
    body="$(curl -fsSL --retry 3 --retry-delay 2 --max-time 30 "$FLOOR_URL")" || fail "cannot fetch the version floor from $FLOOR_URL (a floor that cannot be read is a failure)"
    line="$(printf '%s\n' "$body" | sed -n 3p)"
  fi
  floor="$(printf '%s' "$line" | sed -n 's/^[[:space:]]*s\.version[[:space:]]*=[[:space:]]*["'"'"']\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)["'"'"'][[:space:]]*$/\1/p')"
  [ -n "$floor" ] || fail "line 3 of the floor podspec is not 's.version = \"x.y.z\"': $line"
}

# Succeeds when $1 >= $2 (both x.y.z, compared number by number: 1.99.100 < 1.100.0).
at_least() {
  a1=${1%%.*}; r=${1#*.}; a2=${r%%.*}; a3=${r#*.}
  b1=${2%%.*}; r=${2#*.}; b2=${r%%.*}; b3=${r#*.}
  [ "$a1" -gt "$b1" ] && return 0; [ "$a1" -lt "$b1" ] && return 1
  [ "$a2" -gt "$b2" ] && return 0; [ "$a2" -lt "$b2" ] && return 1
  [ "$a3" -ge "$b3" ]
}

case "${1:-}" in
  floor) read_floor; echo "$floor" ;;
  check)
    version="${2:-}"
    printf '%s' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || fail "usage: $0 check <x.y.z> (got '$version')"
    read_floor
    if at_least "$version" "$floor"; then
      echo "Version $version >= the floor $floor (master podspec, line 3)"
    else
      fail "version $version is lower than the floor $floor (s.version on line 3 of master's CYLTabBarController.podspec). Release $floor or higher."
    fi ;;
  *) echo "usage: $0 floor | check <x.y.z>" >&2; exit 2 ;;
esac
