#!/usr/bin/env bash
# Usage: scripts/spm-trait-helpers-resolve.sh [helper folder ...]     (default: every CrossPlatform/*/example*/ios/CYLTabBarTraits)
#
# [EN] Resolves the Swift package graph of the Flutter and React Native iOS examples with `swift package resolve` (no build, so it runs on Linux
#      too). Each example asks for CYLTabBarController-Swift twice: the component without traits, the local package CYLTabBarTraits with the
#      engine traits. Swift 6.3 (Xcode 26) then left the engine's package out and failed with "exhausted attempts to resolve the dependencies
#      graph" (2026-12-10), so CYLTabBarTraits names the engine packages itself. The control is the first helper without those lines: it
#      shows whether this Swift version has the problem, and its result never fails the script.
# [CN] 用 `swift package resolve` 解析 Flutter 与 React Native iOS 示例的 Swift 包依赖图（不构建，所以也能在 Linux 上运行）。每个示例会两次依赖
#      CYLTabBarController-Swift：组件不带 trait，本地包 CYLTabBarTraits 带引擎 trait。Swift 6.3（Xcode 26）因此漏掉引擎包，并报错
#      "exhausted attempts to resolve the dependencies graph"（2026-12-10），所以 CYLTabBarTraits 自己也声明引擎包。对照组是去掉这些行的第一个
#      helper：用来说明当前 Swift 版本是否有此问题，其结果不会让脚本失败。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MIRROR="https://github.com/ChenYilong/CYLTabBarController-Swift.git"
helpers=("$@")
if [[ ${#helpers[@]} -eq 0 ]]; then helpers=("$ROOT"/CrossPlatform/*/example*/ios/CYLTabBarTraits); fi
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-trait-helpers.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
swift --version 2>&1 | head -2

# [EN] resolve <name> <helper folder>: an app with the component (no traits) and the helper. [CN] 一个同时使用组件（不带 trait）与 helper 的 App。
resolve() {
  local dir="$WORK/$1" rc=0
  mkdir -p "$dir/App/Sources/App" "$dir/Component/Sources/Component"
  cp -R "$2" "$dir/CYLTabBarTraits"
  touch "$dir/App/Sources/App/App.swift" "$dir/Component/Sources/Component/Component.swift"
  cat > "$dir/Component/Package.swift" <<EOP
// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "Component", platforms: [.iOS("15.0")],
    products: [.library(name: "Component", targets: ["Component"])],
    dependencies: [.package(url: "$MIRROR", from: "1.100.6")],
    targets: [.target(name: "Component", dependencies: [
        .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
        .product(name: "CYLAnimatedItem", package: "CYLTabBarController-Swift"),
    ])]
)
EOP
  cat > "$dir/App/Package.swift" <<EOP
// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "App", platforms: [.iOS("15.1")],
    products: [.library(name: "App", targets: ["App"])],
    dependencies: [.package(path: "../CYLTabBarTraits"), .package(path: "../Component")],
    targets: [.target(name: "App", dependencies: ["CYLTabBarTraits", "Component"])]
)
EOP
  (cd "$dir/App" && swift package --cache-path "$WORK/cache" resolve) > "$dir/resolve.log" 2>&1 || rc=$?
  grep -E '^error|^\* |^Computed|could not be mapped' "$dir/resolve.log" | sed 's/^/    /' || true
  rm -rf "$dir/App/.build"
  return "$rc"
}

control="$WORK/control-helper"
cp -R "${helpers[0]}" "$control"
grep -v -E 'rive-ios|pag-ios|SVGAPlayer-Lite' "$control/Package.swift" > "$control/Package.tmp"
mv "$control/Package.tmp" "$control/Package.swift"
echo "control (the engine packages not named): ${helpers[0]#"$ROOT"/}"
if resolve control "$control"; then echo "  resolves: this Swift version does not have the problem"; else echo "  fails, as expected on Swift 6.3"; fi

failed=0
for index in "${!helpers[@]}"; do
  helper="${helpers[$index]}"
  echo "${helper#"$ROOT"/}"
  if resolve "helper-$index" "$helper"; then echo "  resolves"; else echo "  error: does not resolve" >&2; failed=1; fi
done
exit "$failed"
