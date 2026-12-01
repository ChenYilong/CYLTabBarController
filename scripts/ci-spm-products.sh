#!/bin/bash
# Usage: scripts/ci-spm-products.sh
#
# [EN] CI helper (docs/Swift-Package-On-Demand-Engines.md): checks that every library product of Package.swift can be
#      depended on alone. It writes a throwaway package in a temporary folder whose targets each depend on one product
#      (CYLUtilsKit, CYLBadge, CYLAnimatedItem, CYLTabBarController) through a local path, imports the product's module and
#      builds each one for the iOS Simulator, without code signing. Exits with the first failing build's status.
# [CN] CI 辅助脚本（docs/Swift-Package-On-Demand-Engines.md）：检查 Package.swift 的每个库产品都能被单独依赖。它在临时目录写一个
#      一次性的包，每个 target 通过本地路径只依赖一个产品（CYLUtilsKit、CYLBadge、CYLAnimatedItem、CYLTabBarController），导入该产品的
#      模块，并为 iOS 模拟器逐个编译，不签名。以第一个失败的编译的状态码退出。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-spm-products.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

# [EN] name:product:module:expression. [CN] 名称:产品:模块:表达式。
CASES=(
    "OnlyUtils:CYLUtilsKit:CYLUtilsKit:CYLUtils.isLiquidGlassActive()"
    "OnlyBadge:CYLBadge:CYLBadge:CYLTabBarBadgeView() as UIView"
    "OnlyItem:CYLAnimatedItem:CYLAnimatedItemViews:CYLAnimatedItemView() as UIView"
    "Full:CYLTabBarController:CYLTabBarController:CYLTabBarController() as UIViewController"
)

{
    echo '// swift-tools-version:5.9'
    echo 'import PackageDescription'
    echo 'let package = Package(name: "Consumer", platforms: [.iOS(.v15)], products: ['
    for entry in "${CASES[@]}"; do
        name="${entry%%:*}"
        echo "    .library(name: \"$name\", targets: [\"$name\"]),"
    done
    echo '], dependencies: [.package(name: "CYLTabBarController", path: "'"$ROOT"'")], targets: ['
    for entry in "${CASES[@]}"; do
        IFS=: read -r name product module expression <<<"$entry"
        echo "    .target(name: \"$name\", dependencies: [.product(name: \"$product\", package: \"CYLTabBarController\")]),"
    done
    echo '])'
} > Package.swift

for entry in "${CASES[@]}"; do
    IFS=: read -r name product module expression <<<"$entry"
    mkdir -p "Sources/$name"
    printf 'import UIKit\nimport %s\npublic func make() { _ = %s }\n' "$module" "$expression" > "Sources/$name/Make.swift"
done

for entry in "${CASES[@]}"; do
    name="${entry%%:*}"
    echo "=== product of target $name"
    xcodebuild build -scheme "$name" -destination 'generic/platform=iOS Simulator' \
        -derivedDataPath "$WORK/dd-$name" CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO 2>&1 | tail -n 5
    status=${PIPESTATUS[0]}
    if [[ "$status" -ne 0 ]]; then
        echo "error: the product of $name does not build alone" >&2
        exit "$status"
    fi
done
echo "All products build alone."
