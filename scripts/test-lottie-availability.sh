#!/bin/sh
# [EN] Offline test of CYL_LOTTIE_AVAILABLE in CYLAnimatedItemMacros.h: preprocesses the header against fake Lottie headers, so no
#      Lottie, SDK or simulator is needed. Run: sh scripts/test-lottie-availability.sh
# [CN] 离线测试 CYLAnimatedItemMacros.h 中的 CYL_LOTTIE_AVAILABLE：用伪造的 Lottie 头文件预处理该头文件，无需 Lottie、SDK 或模拟器。
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
fail=0

check() { # name, expected "available swift", headers to fake under Lottie/...
  name=$1
  expected=$2
  shift 2
  rm -rf "$tmp/inc"
  mkdir -p "$tmp/inc/UIKit" "$tmp/inc/Lottie"
  : > "$tmp/inc/UIKit/UIKit.h"
  : > "$tmp/inc/CYLUtilsMacros.h"
  for h in "$@"; do : > "$tmp/inc/Lottie/$h"; done
  printf '#include "CYLTabBarController/CYLAnimatedItem/CYLAnimatedItemMacros.h"\nRESULT CYL_LOTTIE_AVAILABLE CYL_LOTTIE_SWIFT_AVAILABLE\n' > "$tmp/probe.m"
  got=$(clang -E -P -x objective-c -nostdinc -I "$tmp/inc" -I . "$tmp/probe.m" | sed -n 's/^ *RESULT *//p')
  if [ "$got" != "$expected" ]; then
    echo "FAIL: $name: expected '$expected', got '$got'"
    fail=1
  else
    echo "ok: $name"
  fi
}

check "no Lottie" "0 0"
check "lottie-ios 4.x with its Swift header" "1 1" Lottie-Swift.h
check "lottie-ios 4.x, Objective-C umbrella only" "1 0" Lottie.h
check "lottie-ios 2.x is not supported" "0 0" Lottie.h LOTAnimationView.h
exit "$fail"
