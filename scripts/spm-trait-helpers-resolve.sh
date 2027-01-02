#!/usr/bin/env bash
# Usage: scripts/spm-trait-helpers-resolve.sh [helper folder ...]     (default: every CrossPlatform/*/example*/ios/CYLTabBarTraits)
#
# [EN] Resolves the Swift package graph of the Flutter and React Native iOS examples with `swift package resolve` (no build, so it runs on Linux
#      too). Each example asks for CYLTabBarController-Swift twice: the component without traits, the local package CYLTabBarTraits with the
#      engine traits. Swift 6.3 then left the engine's package out and failed with "exhausted attempts to resolve the dependencies graph"
#      (2026-12-10; the same failure as the CI runner's Xcode 26.6, whose own Swift version was not read), so CYLTabBarTraits names the
#      engine packages itself. The component is a stand-in, but its dependency line and tools version are read from the real manifest
#      (CrossPlatform/flutter_cyltabbar/ios/cyl_tab_bar_controller/Package.swift or CrossPlatform/react-native-cyltabbar/Package.swift). The control is the first helper without those lines: it
#      shows whether this Swift version has the problem, and its result never fails the script.
#      Two graphs: a helper that names the library by a path into this checkout (the React Native examples) is resolved as written and again
#      with that path replaced by the component's mirror URL, which is what a user who copies the helper gets. A helper that already names the
#      mirror (the Flutter examples, published inside the pub.dev package) has the second graph only. The control uses the mirror graph.
# [CN] 用 `swift package resolve` 解析 Flutter 与 React Native iOS 示例的 Swift 包依赖图（不构建，所以也能在 Linux 上运行）。每个示例会两次依赖
#      CYLTabBarController-Swift：组件不带 trait，本地包 CYLTabBarTraits 带引擎 trait。Swift 6.3 因此漏掉引擎包，并报错
#      "exhausted attempts to resolve the dependencies graph"（2026-12-10；与 CI runner 的 Xcode 26.6 相同的失败，未读取其 Swift 版本），所以
#      CYLTabBarTraits 自己也声明引擎包。组件是替身，但其依赖行与 tools 版本取自真实的清单。对照组是去掉这些行的第一个
#      helper：用来说明当前 Swift 版本是否有此问题，其结果不会让脚本失败。
#      两种依赖图：用指向本仓库的路径引用库的 helper（React Native 示例）先按原样解析，再把该路径换成组件使用的镜像 URL 解析一次，
#      后者就是复制 helper 的用户得到的依赖图。已经写镜像的 helper（随 pub.dev 包发布的 Flutter 示例）只有后一种。对照组使用镜像依赖图。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
helpers=("$@")
if [[ ${#helpers[@]} -eq 0 ]]; then helpers=("$ROOT"/CrossPlatform/*/example*/ios/CYLTabBarTraits); fi
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-trait-helpers.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
swift --version 2>&1 | head -2

# [EN] Whether a helper folder names the library by a path into this checkout. [CN] helper 是否用指向本仓库的路径引用库。
uses_local_library() {
  local helper="$1"
  grep -q '\.package(path: "[./]*/Example-Swift/LocalPackages/' "$helper/Package.swift"
}

# [EN] The relative path does not survive the copy to $WORK: point the copy at this checkout.
# [CN] 相对路径复制到 $WORK 后失效：让副本指向当前仓库。
use_checkout() {
  local file="$1"
  sed "s|\"[./]*/Example-Swift/LocalPackages/|\"$ROOT/Example-Swift/LocalPackages/|" "$file" > "$file.tmp"
  mv "$file.tmp" "$file"
}

# [EN] use_mirror <file> <dependency>: replace the local path by the component's mirror line, keeping the helper's traits.
# [CN] use_mirror <文件> <依赖行>：把本地路径换成组件的镜像依赖行，保留 helper 的 trait。
use_mirror() {
  local file="$1" dependency="$2"
  sed "s|\.package(path: \"[./]*/Example-Swift/LocalPackages/CYLTabBarController-Swift\"|${dependency%)}|" "$file" > "$file.tmp"
  mv "$file.tmp" "$file"
}

# [EN] resolve <name> <helper folder> <the component's real Package.swift> <local|mirror>: an app with the component and the helper.
# [CN] resolve <名称> <helper 目录> <组件真实的 Package.swift> <local|mirror>：一个同时使用组件与 helper 的 App。
resolve() {
  local dir="$WORK/$1" helper="$2" manifest="$3" graph="$4" rc=0 tools dependency
  tools="$(head -1 "$manifest")"
  dependency="$(grep -o '\.package(url: "[^"]*CYLTabBarController-Swift\.git"[^)]*)' "$manifest" | head -1)"
  if [[ "$tools" != "// swift-tools-version"* || -z "$dependency" ]]; then echo "  error: no CYLTabBarController-Swift dependency in ${manifest#"$ROOT"/}" >&2; return 1; fi
  # [EN] The local graph asks for the component by the same local path as the helper, as the component's manifest does when the example pins it.
  # [CN] 本地依赖图中组件与 helper 使用同一本地路径引用库，与组件清单在示例固定本地路径时的选择一致。
  if [[ "$graph" == local ]]; then dependency=".package(path: \"$ROOT/Example-Swift/LocalPackages/CYLTabBarController-Swift\")"; fi
  echo "    component: $dependency"
  mkdir -p "$dir/App/Sources/App" "$dir/Component/Sources/Component"
  cp -R "$helper" "$dir/CYLTabBarTraits"
  if [[ "$graph" == local ]]; then use_checkout "$dir/CYLTabBarTraits/Package.swift"; else use_mirror "$dir/CYLTabBarTraits/Package.swift" "$dependency"; fi
  touch "$dir/App/Sources/App/App.swift" "$dir/Component/Sources/Component/Component.swift"
  cat > "$dir/Component/Package.swift" <<EOP
$tools
import PackageDescription
let package = Package(
    name: "Component", platforms: [.iOS("15.0")],
    products: [.library(name: "Component", targets: ["Component"])],
    dependencies: [$dependency],
    targets: [.target(name: "Component", dependencies: [
        .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
        .product(name: "CYLAnimatedItem", package: "CYLTabBarController-Swift"),
    ])]
)
EOP
  cat > "$dir/App/Package.swift" <<EOP
// swift-tools-version:6.1
import PackageDescription
let package = Package(
    name: "App", platforms: [.iOS("15.1")],
    products: [.library(name: "App", targets: ["App"])],
    dependencies: [.package(path: "../CYLTabBarTraits"), .package(path: "../Component")],
    targets: [.target(name: "App", dependencies: ["CYLTabBarTraits", "Component"])]
)
EOP
  (cd "$dir/App" && swift package --cache-path "$WORK/cache" resolve) > "$dir/resolve.log" 2>&1 || rc=$?
  grep -E '^error|^\* |^Computed|could not be mapped|Conflicting identity' "$dir/resolve.log" | sed 's/^/    /' || true
  # [EN] A graph with two packages of one identity is a failure even when SwiftPM exits 0.
  # [CN] 两个同标识包的依赖图即使 SwiftPM 退出码为 0 也算失败。
  if grep -qi 'Conflicting identity' "$dir/resolve.log"; then echo "  error: Conflicting identity in the graph" >&2; rc=1; fi
  rm -rf "$dir/App/.build"
  return "$rc"
}

control="$WORK/control-helper"
cp -R "${helpers[0]}" "$control"
grep -v -E 'rive-ios|pag-ios|SVGAPlayer-Lite' "$control/Package.swift" > "$control/Package.tmp"
mv "$control/Package.tmp" "$control/Package.swift"
# [EN] The component's manifest of a helper: the Flutter plugin's or the React Native package's. [CN] helper 对应的组件清单：Flutter 插件的或 React Native 包的。
component_of() {
  case "$1" in
    */flutter_cyltabbar/*) echo "$ROOT/CrossPlatform/flutter_cyltabbar/ios/cyl_tab_bar_controller/Package.swift" ;;
    *) echo "$ROOT/CrossPlatform/react-native-cyltabbar/Package.swift" ;;
  esac
}

echo "control (mirror URL, the engine packages not named): ${helpers[0]#"$ROOT"/}"
if resolve control "$control" "$(component_of "${helpers[0]}")" mirror; then echo "  resolves: this Swift version does not have the problem"; else echo "  fails, as expected on Swift 6.3"; fi

# [EN] check <name> <helper folder> <local|mirror> <label>: resolve one graph and record a failure.
# [CN] check <名称> <helper 目录> <local|mirror> <说明>：解析一个依赖图并记录失败。
failed=0
check() {
  local name="$1" helper="$2" graph="$3" label="$4"
  echo "${helper#"$ROOT"/} [$label]"
  if resolve "$name" "$helper" "$(component_of "$helper")" "$graph"; then echo "  resolves"; else echo "  error: does not resolve" >&2; failed=1; fi
}

for index in "${!helpers[@]}"; do
  helper="${helpers[$index]}"
  if uses_local_library "$helper"; then
    check "helper-$index-local" "$helper" local "local path, as written"
    check "helper-$index-mirror" "$helper" mirror "mirror URL, what a copy of the helper uses"
  else
    check "helper-$index-mirror" "$helper" mirror "mirror URL, as written"
  fi
done
exit "$failed"
