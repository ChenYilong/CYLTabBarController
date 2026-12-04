#!/usr/bin/env bash
# Usage: scripts/spm-trait-resolve.sh [cell ...]     cells: none default rive pag svga all (default: none default rive pag svga)
#
# [EN] Resolves this package's dependencies cold for each trait cell, with `swift package resolve` only (no build, so it runs on Linux too, with
#      any Swift 6.1 toolchain), and prints which repositories and binary artifacts each cell downloads and their sizes (docs/Swift-Package-Slimming.md,
#      rows 1a, 1b, 2a, 3c). A new scratch and cache folder per cell; no Package.resolved. It proves resolution, not that the code builds.
# [CN] 对每个 trait 组合冷解析本包的依赖，只用 `swift package resolve`（不构建，所以任何 Swift 6.1 工具链都能在 Linux 上运行），输出每个组合下载了哪些
#      仓库与二进制构件及其大小（docs/Swift-Package-Slimming.md 第 1a、1b、2a、3c 行）。每个组合用新的 scratch 与缓存目录，没有 Package.resolved。
#      它只证明能解析，不证明代码能构建。
set -u
ROOT_PKG="$(cd "$(dirname "$0")/.." && pwd)"
cells=("$@"); [ ${#cells[@]} -eq 0 ] && cells=(none default rive pag svga)
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-trait-resolve.XXXXXX")"
for cell in "${cells[@]}"; do
    case "$cell" in
        none) traits=", traits: []" ;;
        default) traits="" ;;
        all) traits=', traits: [.defaults, "Rive", "PAG", "SVGA"]' ;;
        rive) traits=', traits: ["Rive"]' ;;
        pag) traits=', traits: ["PAG"]' ;;
        svga) traits=', traits: ["SVGA"]' ;;
        *) echo "unknown cell $cell" >&2; exit 2 ;;
    esac
    W="$WORK/$cell"; mkdir -p "$W/Sources/Full"
    cat > "$W/Package.swift" <<EOP
// swift-tools-version:6.1
import PackageDescription
let package = Package(
    name: "Consumer", platforms: [.iOS(.v15)],
    products: [.library(name: "Full", targets: ["Full"])],
    dependencies: [.package(name: "CYLTabBarController", path: "$ROOT_PKG"$traits)],
    targets: [.target(name: "Full", dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController")])]
)
EOP
    echo "" > "$W/Sources/Full/A.swift"
    s=$(date +%s)
    ( cd "$W" && swift package --scratch-path "$W/sp" --cache-path "$W/cache" resolve > resolve.log 2>&1 ); rc=$?
    echo "$cell: resolve rc $rc in $(( $(date +%s) - s )) s"
    echo "  repositories: $(du -sk "$W/sp/repositories" 2> /dev/null | cut -f1) KB; checkouts: $(du -sk "$W/sp/checkouts" 2> /dev/null | cut -f1) KB; artifacts: $(du -sk "$W/sp/artifacts" 2> /dev/null | cut -f1) KB"
    for r in "$W"/sp/repositories/*; do [ -d "$r" ] && echo "  repository: $(basename "$r") $(du -sk "$r" | cut -f1) KB"; done
    for a in "$W"/sp/artifacts/*/*; do [ -e "$a" ] && echo "  artifact: ${a#"$W"/sp/artifacts/} $(du -sk "$a" | cut -f1) KB"; done
    rm -rf "$W/cache"
done
echo "Work folder (delete when done): $WORK"
