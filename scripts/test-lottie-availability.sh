#!/bin/sh
# [EN] Offline test of CYL_LOTTIE_AVAILABLE, CYL_LOTTIE_SWIFT_AVAILABLE and CYL_LOTTIE_REQUIRED in CYLAnimatedItemMacros.h: preprocesses
#      the header against fake Lottie headers, so no Lottie, SDK or simulator is needed. It needs `clang` (the Linux job installs
#      nothing: ubuntu-latest has it). Run: sh scripts/test-lottie-availability.sh
# [CN] 离线测试 CYLAnimatedItemMacros.h 中的 CYL_LOTTIE_AVAILABLE、CYL_LOTTIE_SWIFT_AVAILABLE 与 CYL_LOTTIE_REQUIRED：用伪造的 Lottie 头文件预处理该头文件，
#      无需 Lottie、SDK 或模拟器。需要 `clang`（Linux job 不安装任何东西：ubuntu-latest 自带）。
set -u
cd "$(dirname "$0")/.." || exit 1
command -v clang >/dev/null 2>&1 || { echo "FAIL: clang is not installed; this test preprocesses the header with clang -E"; exit 2; }
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
fail=0

# check <name> <expected "available swift"> <expected warning: warn|none> [Lottie header...]
# CHECK_FLAGS adds compiler flags (for example the define of the LottieSwift subspec); it is never quoted on purpose.
check() {
  name=$1
  expected=$2
  warn=$3
  shift 3
  [ -n "$expected" ] && [ -n "$warn" ] || { echo "FAIL: $name: the test itself has no expectation"; exit 2; }
  rm -rf "$tmp/inc"
  mkdir -p "$tmp/inc/UIKit" "$tmp/inc/Lottie"
  : > "$tmp/inc/UIKit/UIKit.h"
  : > "$tmp/inc/CYLUtilsMacros.h"
  for h in "$@"; do : > "$tmp/inc/Lottie/$h"; done
  # [EN] Line RESULT: the two switches. Line WARN: what a released Lottie key expands to (empty, or the deprecated attribute).
  # [CN] RESULT 行：两个开关。WARN 行：已发布的 Lottie key 展开成什么（空，或 deprecated 属性）。
  printf '#include "CYLTabBarController/CYLAnimatedItem/CYLAnimatedItemMacros.h"\nRESULT CYL_LOTTIE_AVAILABLE CYL_LOTTIE_SWIFT_AVAILABLE\nWARN CYL_LOTTIE_REQUIRED\n' > "$tmp/probe.m"
  # shellcheck disable=SC2086
  out=$(clang -E -P -x objective-c -nostdinc ${CHECK_FLAGS:-} -I "$tmp/inc" -I . "$tmp/probe.m" 2>&1)
  got=$(printf '%s\n' "$out" | sed -n 's/^ *RESULT *//p')
  warned=none
  case $(printf '%s\n' "$out" | sed -n 's/^ *WARN *//p') in *deprecated*) warned=warn ;; esac
  if [ "$got" != "$expected" ] || [ "$warned" != "$warn" ]; then
    echo "FAIL: $name: expected switches '$expected' and '$warn', got '$got' and '$warned'"
    echo "--- preprocessor output ---"
    printf '%s\n' "$out"
    echo "---------------------------"
    fail=1
  else
    echo "ok: $name"
  fi
}

check "no Lottie" "0 0" warn
check "lottie-ios 4.x with its Swift header" "1 1" none Lottie-Swift.h
check "lottie-ios 2.x (Objective-C headers) is not supported, so its keys warn" "0 0" warn Lottie.h LOTAnimationView.h
check "lottie-ios 4.x with stale 2.x headers also installed" "1 1" none Lottie.h LOTAnimationView.h Lottie-Swift.h
CHECK_FLAGS=-DCYL_LOTTIE_SUBSPEC=1 check "LottieSwift subspec, static library (no header visible)" "1 1" none
CHECK_FLAGS=-DCYL_LOTTIE_SUBSPEC=1 check "LottieSwift subspec with stale 2.x headers" "1 1" none Lottie.h LOTAnimationView.h
exit "$fail"
