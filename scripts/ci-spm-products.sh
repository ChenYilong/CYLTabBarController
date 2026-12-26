#!/bin/bash
# Usage: scripts/ci-spm-products.sh
#
# [EN] CI helper (docs/Swift-Package-On-Demand-Engines.md): checks that every library product of Package.swift can be
#      depended on alone, and that the tab bar builds without Lottie. It writes throwaway packages in a temporary folder whose
#      targets each depend on one product (CYLUtilsKit, CYLBadge, CYLAnimatedItem, CYLTabBarController) through a local path,
#      import the product's module and are built for the iOS Simulator, without code signing. The second package asks for
#      `traits: []` (no Lottie): lottie-spm must then not be downloaded. Exits with the first failing step's status.
# [CN] CI 辅助脚本（docs/Swift-Package-On-Demand-Engines.md）：检查 Package.swift 的每个库产品都能被单独依赖，且 TabBar 不带 Lottie 也能编译。
#      它在临时目录写一次性的包，每个 target 通过本地路径只依赖一个产品（CYLUtilsKit、CYLBadge、CYLAnimatedItem、CYLTabBarController），
#      导入该产品的模块，并为 iOS 模拟器编译，不签名。第二个包使用 `traits: []`（不要 Lottie）：此时不得下载 lottie-spm。
#      以第一个失败步骤的状态码退出。
set -euo pipefail

# [EN] `CYL_SPM_ROOT`: the folder with Package.swift to test (default: this repository); the SPM mirror is tested through it.
# [CN] `CYL_SPM_ROOT`：要测试的、含 Package.swift 的目录（默认是本仓库）；SPM 镜像通过它测试。
ROOT="${CYL_SPM_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-spm-products.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

# [EN] name:product:module:expression. [CN] 名称:产品:模块:表达式。
ALL_CASES=(
    "OnlyUtils:CYLUtilsKit:CYLUtilsKit:CYLUtils.isLiquidGlassActive()"
    "OnlyBadge:CYLBadge:CYLBadge:CYLTabBarBadgeView() as UIView"
    "OnlyItem:CYLAnimatedItem:CYLAnimatedItemViews:CYLAnimatedItemView() as UIView"
    "Full:CYLTabBarController:CYLTabBarController:CYLTabBarController() as UIViewController"
)
NO_LOTTIE_CASES=(
    "NoLottieBadge:CYLBadge:CYLBadge:CYLTabBarBadgeView() as UIView"
    "NoLottieFull:CYLTabBarController:CYLTabBarController:CYLTabBarController() as UIViewController"
    "NoRiveKeyControl:CYLAnimatedItem:CYLAnimatedItem:CYLTabBarAnimationOption.riveArtboard"
    "NoPagKeyControl:CYLAnimatedItem:CYLAnimatedItem:CYLTabBarPAGURL"
    "NoSvgaKeyControl:CYLAnimatedItem:CYLAnimatedItem:CYLTabBarSVGAURL"
)

# [EN] Writes the package of `dir` (traits argument, then the cases) and builds each target. [CN] 写入 `dir` 的包（traits 参数，然后是各个用例）并逐个编译 target。
run_package() {
    local dir="$1" traits="$2" key
    key="$(basename "$dir")"
    shift 2
    mkdir -p "$dir"
    {
        echo '// swift-tools-version:6.1'
        echo 'import PackageDescription'
        echo 'let package = Package(name: "Consumer", platforms: [.iOS(.v15)], products: ['
        local entry name product module expression
        for entry in "$@"; do
            echo "    .library(name: \"${entry%%:*}\", targets: [\"${entry%%:*}\"]),"
        done
        echo '], dependencies: [.package(name: "CYLTabBarController", path: "'"$ROOT"'"'"$traits"')], targets: ['
        for entry in "$@"; do
            IFS=: read -r name product module expression <<<"$entry"
            local settings=""
            if [[ "$name" == *Strict ]]; then settings=', swiftSettings: [.unsafeFlags(["-warnings-as-errors"])]'; fi
            echo "    .target(name: \"$name\", dependencies: [.product(name: \"$product\", package: \"CYLTabBarController\")]$settings),"
        done
        echo '])'
    } > "$dir/Package.swift"
    for entry in "$@"; do
        IFS=: read -r name product module expression <<<"$entry"
        mkdir -p "$dir/Sources/$name"
        printf 'import UIKit\nimport %s\npublic func make() { _ = %s }\n' "$module" "$expression" > "$dir/Sources/$name/Make.swift"
    done
    for entry in "$@"; do
        name="${entry%%:*}"
        echo "=== $name (traits:${traits:- default})"
        local status=0
        (cd "$dir" && xcodebuild build -scheme "$name" -destination 'generic/platform=iOS Simulator' \
            -derivedDataPath "$WORK/dd-$name" -clonedSourcePackagesDirPath "$WORK/sp-$key" CODE_SIGNING_ALLOWED=NO \
            COMPILER_INDEX_STORE_ENABLE=NO 2>&1 | tee "$WORK/$key-$name.log" | tail -n 5) || status=$?
        if [[ "$status" -ne 0 ]]; then
            grep -E 'error:' "$WORK/$key-$name.log" | sort -u | head -n 10 >&2 || true
            echo "error: $name does not build" >&2
            exit "$status"
        fi
        if [[ "$name" == *Strict ]]; then
            local flagged warned
            flagged="$(grep -c -e '-warnings-as-errors' "$WORK/$key-$name.log" || true)"
            warned="$(grep -c 'is not part of this build' "$WORK/$key-$name.log" || true)"
            echo "$name: log lines with -warnings-as-errors: $flagged, with 'is not part of this build': $warned"
            if [[ "$flagged" -eq 0 ]]; then
                echo "error: $name was not built with -warnings-as-errors" >&2
                exit 1
            fi
        fi
    done
}

run_package "$WORK/default" "" "${ALL_CASES[@]}"
run_package "$WORK/nolottie" ", traits: []" "${NO_LOTTIE_CASES[@]}"
# [EN] Controls for `RiveItemStrict`, `PagItemStrict` and `SvgaItemStrict` below: without its trait the same engine's key must warn, so a log
#      with no warning means something.
# [CN] 下面 `RiveItemStrict`、`PagItemStrict`、`SvgaItemStrict` 的对照：不开对应 trait 时同一引擎的 key 必须警告，这样“日志里没有警告”才有意义。
for control in NoRiveKeyControl:Rive NoPagKeyControl:PAG NoSvgaKeyControl:SVGA; do
    name="${control%%:*}" engine="${control##*:}"
    if ! grep -q "$engine is not part of this build" "$WORK/nolottie-$name.log"; then
        echo "error: $name did not warn '$engine is not part of this build'" >&2
        exit 1
    fi
    echo "$name: warns '$engine is not part of this build', as it must"
done
# [EN] Trait `Rive` alone: rive-ios (RiveRuntime) is downloaded and the Rive animator and views are built. [CN] 只开 trait `Rive`：下载 rive-ios（RiveRuntime），并编译 Rive 动画器与视图。
# [EN] More than one case: a package with one product has one scheme, "Consumer". `RiveItemStrict` is an app with the CYLAnimatedItem product
#      alone, warnings as errors: a key of an engine that is in the build (Rive, GIF) must not warn "… is not part of this build".
# [CN] 需要多于一个用例：只有一个 product 的包只有一个 scheme，名为 "Consumer"。`RiveItemStrict` 是只依赖 CYLAnimatedItem product 的 App，警告视为错误：
#      构建中已有的引擎（Rive、GIF）的 key 不得警告 "… is not part of this build"。
run_package "$WORK/rive" ', traits: [.trait(name: "Rive")]' \
    "RiveBadge:CYLBadge:CYLBadge:CYLTabBarBadgeView() as UIView" \
    "RiveItemStrict:CYLAnimatedItem:CYLAnimatedItem:(CYLTabBarAnimationOption.riveArtboard, CYLTabBarGIFURL)" \
    "RiveFull:CYLTabBarController:CYLTabBarController:CYLTabBarController() as UIViewController"
# [EN] The pair `Lottie` + `Rive` (naming a trait replaces the default one, so both are named): both packages are downloaded and the tab bar builds. Row 5b of docs/Swift-Package-Slimming.md.
# [CN] `Lottie` 加 `Rive` 两个 trait 一起开（写了 trait 就会替换默认的 trait，所以两个都要写）：两个包都下载，TabBar 能编译。docs/Swift-Package-Slimming.md 的 5b 行。
run_package "$WORK/pair" ', traits: [.trait(name: "Lottie"), .trait(name: "Rive")]' \
    "PairBadge:CYLBadge:CYLBadge:CYLTabBarBadgeView() as UIView" \
    "PairFull:CYLTabBarController:CYLTabBarController:CYLTabBarController() as UIViewController"

# [EN] Traits `PAG` and `SVGA`, each alone, and all four together (owner, 2026-12-04). `PagItemStrict` and `SvgaItemStrict` are as `RiveItemStrict`.
# [CN] `PAG` 与 `SVGA` 各自单开，以及四个全开。`PagItemStrict`、`SvgaItemStrict` 与 `RiveItemStrict` 相同。
run_package "$WORK/pag" ', traits: [.trait(name: "PAG")]' \
    "PagBadge:CYLBadge:CYLBadge:CYLTabBarBadgeView() as UIView" \
    "PagItemStrict:CYLAnimatedItem:CYLAnimatedItem:(CYLTabBarPAGURL, CYLTabBarGIFURL)" \
    "PagFull:CYLTabBarController:CYLTabBarController:CYLTabBarController() as UIViewController"
run_package "$WORK/svga" ', traits: [.trait(name: "SVGA")]' \
    "SvgaBadge:CYLBadge:CYLBadge:CYLTabBarBadgeView() as UIView" \
    "SvgaItemStrict:CYLAnimatedItem:CYLAnimatedItem:(CYLTabBarSVGAURL, CYLTabBarGIFURL)" \
    "SvgaFull:CYLTabBarController:CYLTabBarController:CYLTabBarController() as UIViewController"
run_package "$WORK/all" ', traits: [.trait(name: "Lottie"), .trait(name: "Rive"), .trait(name: "PAG"), .trait(name: "SVGA")]' \
    "AllBadge:CYLBadge:CYLBadge:CYLTabBarBadgeView() as UIView" \
    "AllFull:CYLTabBarController:CYLTabBarController:CYLTabBarController() as UIViewController"
for key in default nolottie rive pair pag svga all; do
    echo "repositories ($key): $(du -sk "$WORK/sp-$key/repositories" | cut -f1) KB, artifacts: $( [[ -d "$WORK/sp-$key/artifacts" ]] && du -sk "$WORK/sp-$key/artifacts" | cut -f1 || echo 0) KB: $(find "$WORK/sp-$key/repositories" -mindepth 1 -maxdepth 1 -exec basename {} \; | sed 's/-[0-9a-f]*$//' | tr '\n' ' ')"
done
# [EN] A PAG or SVGA package only with its trait. [CN] 只有开启对应 trait 才下载 PAG、SVGA 的包。
for key in default nolottie rive pair; do
    if compgen -G "$WORK/sp-$key/repositories/pag-ios*" > /dev/null || compgen -G "$WORK/sp-$key/repositories/SVGAPlayer*" > /dev/null || compgen -G "$WORK/sp-$key/repositories/ZipArchive*" > /dev/null; then
        echo "error: $key downloaded a PAG or SVGA package without its trait" >&2
        exit 1
    fi
done
if ! compgen -G "$WORK/sp-pag/repositories/pag-ios*" > /dev/null || ! compgen -G "$WORK/sp-svga/repositories/SVGAPlayer*" > /dev/null; then
    echo "error: a trait did not download its package" >&2
    exit 1
fi

# [EN] With `traits: []` lottie-spm must not be downloaded. [CN] 使用 `traits: []` 时不得下载 lottie-spm。
if compgen -G "$WORK/sp-nolottie/repositories/lottie-spm*" > /dev/null; then
    echo "error: traits: [] still downloaded lottie-spm" >&2
    exit 1
fi
# [EN] Without the trait `Rive` (default and `traits: []`) rive-ios must not be downloaded. [CN] 没有 trait `Rive` 时（默认与 `traits: []`）不得下载 rive-ios。
if compgen -G "$WORK/sp-default/repositories/rive-ios*" > /dev/null || compgen -G "$WORK/sp-nolottie/repositories/rive-ios*" > /dev/null; then
    echo "error: rive-ios was downloaded without the trait Rive" >&2
    exit 1
fi
if ! compgen -G "$WORK/sp-rive/repositories/rive-ios*" > /dev/null; then
    echo "error: the trait Rive did not download rive-ios" >&2
    exit 1
fi
if ! compgen -G "$WORK/sp-pair/repositories/lottie-spm*" > /dev/null || ! compgen -G "$WORK/sp-pair/repositories/rive-ios*" > /dev/null; then
    echo "error: the traits Lottie and Rive together did not download both packages" >&2
    exit 1
fi
# [EN] Size limit of row 3a for what a no-engine consumer clones (the dependency repositories; the mirror itself is measured by scripts/spm-mirror-cold.sh): at most 10 MB, and only CYLDeallocBlockExecutor-Swift.
# [CN] 3a 行的大小上限，针对不带引擎的使用方克隆的依赖仓库（镜像本身由 scripts/spm-mirror-cold.sh 测量）：不超过 10 MB，且只有 CYLDeallocBlockExecutor-Swift。
NOENGINE_KB="$(du -sk "$WORK/sp-nolottie/repositories" | cut -f1)"
echo "traits: [] dependency repositories: ${NOENGINE_KB} KB: $(find "$WORK/sp-nolottie/repositories" -mindepth 1 -maxdepth 1 -exec basename {} \; | tr '\n' ' ')"
if [[ "$NOENGINE_KB" -gt 10240 ]]; then
    echo "error: traits: [] cloned more than 10 MB of dependency repositories" >&2
    exit 1
fi
if [[ "$(find "$WORK/sp-nolottie/repositories" -mindepth 1 -maxdepth 1 | wc -l | tr -d ' ')" -ne 1 ]]; then
    echo "error: traits: [] cloned more than CYLDeallocBlockExecutor-Swift" >&2
    exit 1
fi
echo "All products build alone, and the tab bar builds without Lottie, with Rive and with both."
