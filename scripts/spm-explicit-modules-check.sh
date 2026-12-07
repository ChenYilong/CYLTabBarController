#!/bin/bash
# Usage: scripts/spm-explicit-modules-check.sh <product> [runs] [source]     e.g. scripts/spm-explicit-modules-check.sh CYLAnimatedItem 3
#        source: a local checkout path (default: this repository) or a mirror URL followed by a version, as "<url>@<version>"
#
# [EN] Builds a consumer package that depends on <product> of this package, `traits: []`, for the iOS Simulator with explicit module
#      builds (`SWIFT_ENABLE_EXPLICIT_MODULES=YES`, the mode of the macos-26 runner), <runs> times, each time cold: a new
#      `-derivedDataPath` and `-clonedSourcePackagesDirPath`, no Package.resolved. Prints one result line per run and exits 1 when any run
#      fails. It catches a Swift source that imports (or `#if canImport(...)`s) a module of this package that its target does not declare,
#      which fails only when the build order makes the module available ("Unable to resolve module dependency").
# [CN] 构建一个依赖本包 <product>（`traits: []`）的消费者包，面向 iOS 模拟器，使用显式模块构建（`SWIFT_ENABLE_EXPLICIT_MODULES=YES`，
#      即 macos-26 runner 的模式），共 <runs> 次，每次都是冷构建：新的 `-derivedDataPath` 与 `-clonedSourcePackagesDirPath`，没有
#      Package.resolved。每次输出一行结果，任何一次失败即退出 1。用于发现这样的 Swift 源码：导入（或 `#if canImport(...)`）本包中其 target
#      没有声明依赖的模块；只有构建顺序恰好使该模块可用时才会失败（"Unable to resolve module dependency"）。
set -u
PRODUCT="${1:?usage: $0 <product> [runs] [source]}"; RUNS="${2:-3}"
cd "$(dirname "$0")/.." || exit 1
SOURCE="${3:-$PWD}"; ROOT="${CYL_CHECK_DIR:-${TMPDIR:-/tmp}/cyl-explicit-modules}"; STATUS=0
if [[ "$SOURCE" == *@* && "$SOURCE" == http* ]]; then
    DEP=".package(url: \"${SOURCE%@*}\", from: \"${SOURCE##*@}\", traits: [])"; PKG="CYLTabBarController-Swift"
else
    DEP=".package(name: \"CYLTabBarController\", path: \"$SOURCE\", traits: [])"; PKG="CYLTabBarController"
fi
for run in $(seq 1 "$RUNS"); do
    W="$ROOT/$PRODUCT-$run"; rm -rf "$W"; mkdir -p "$W/Sources/Consumer"
    cat > "$W/Package.swift" <<EOP
// swift-tools-version:6.1
import PackageDescription
let package = Package(
    name: "Consumer", platforms: [.iOS(.v15)],
    products: [.library(name: "Consumer", targets: ["Consumer"])],
    dependencies: [$DEP],
    targets: [.target(name: "Consumer", dependencies: [.product(name: "$PRODUCT", package: "$PKG")])]
)
EOP
    echo "import $PRODUCT" > "$W/Sources/Consumer/Consumer.swift"
    START=$(date +%s)
    (cd "$W" && xcodebuild build -scheme Consumer -destination 'generic/platform=iOS Simulator' -derivedDataPath "$W/DD" \
        -clonedSourcePackagesDirPath "$W/SP" CODE_SIGNING_ALLOWED=NO SWIFT_ENABLE_EXPLICIT_MODULES=YES COMPILER_INDEX_STORE_ENABLE=NO > "$W/build.log" 2>&1)
    CODE=$?
    echo "$PRODUCT run $run/$RUNS: exit=$CODE $(grep -E 'BUILD (SUCCEEDED|FAILED)' "$W/build.log" | tail -1) $(( $(date +%s) - START )) s $(grep -m1 'Unable to resolve module dependency' "$W/build.log" | cut -c1-200)"
    [[ "$CODE" -eq 0 ]] || STATUS=1
done
exit "$STATUS"
