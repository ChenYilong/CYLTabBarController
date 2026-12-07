#!/bin/sh
# [EN] The release helper CI calls: version checks, Carthage and Swift Package Manager versions, the XCFramework. No CocoaPods command is
#      run (owner, 2026-12-04); the code is shared with scripts/pod-lint.sh, which stays for local CocoaPods checks.
# [CN] CI 调用的发布工具：版本检查、Carthage 与 Swift Package Manager 版本号、XCFramework。不执行任何 CocoaPods 命令（owner，2026-12-04）；
#      代码与 scripts/pod-lint.sh 共用，后者保留用于本地 CocoaPods 检查。
case "${1:-}" in
  tag) shift; exec "$(dirname "$0")/release-tag.sh" "$@" ;;
  check-tag|version|versions|bump|carthage|spm|xcframework) exec "$(dirname "$0")/pod-lint.sh" "$@" ;;
  *) echo "usage: $0 check-tag <tag> | version | versions | bump <x.y.z> | carthage | spm | xcframework | tag <x.y.z> (both repositories)" >&2; exit 2 ;;
esac
