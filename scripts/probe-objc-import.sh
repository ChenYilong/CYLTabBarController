#!/bin/bash
# Usage: scripts/probe-objc-import.sh        (optional: CYL_SPM_ROOT=<folder with Package.swift>)
#
# [EN] (docs/Swift-Package-Slimming.md, row 15). Builds a temporary Swift package for the iOS Simulator with
#      one Objective-C target: file A.m uses `@import CYLTabBarController;`, file B.m uses `#import <CYLTabBarController/CYLTabBarController.h>`.
#      Both files are expected to print `ok`: B.m works through the forwarding header in CYLTabBarController/Package/ObjC/include/CYLTabBarController/ (2026-12-05). Prints one line per file, `ok` or the error.
# [CN] 未验证（没有编译器，第 15 行）。为 iOS 模拟器构建一个临时 Swift 包，含一个 Objective-C target：A.m 用 `@import CYLTabBarController;`，
#      B.m 用 `#import <CYLTabBarController/CYLTabBarController.h>`。两个文件都应输出 `ok`：B.m 依靠 CYLTabBarController/Package/ObjC/include/CYLTabBarController/ 中的转发头文件（2026-12-05）。
set -u
ROOT="${CYL_SPM_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-objc-probe.XXXXXX")"
for file in A B; do
    dir="$WORK/$file"; mkdir -p "$dir/Sources/Probe/include"
    cat > "$dir/Package.swift" <<EOP
// swift-tools-version:6.1
import PackageDescription
let package = Package(
    name: "Probe", platforms: [.iOS(.v15)],
    products: [.library(name: "Probe", targets: ["Probe"])],
    dependencies: [.package(name: "CYLTabBarController", path: "$ROOT", traits: [])],
    targets: [.target(name: "Probe", dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController")], publicHeadersPath: "include")]
)
EOP
    echo '#import <Foundation/Foundation.h>' > "$dir/Sources/Probe/include/Probe.h"
    if [[ "$file" = A ]]; then
        printf '#import "Probe.h"\n@import CYLTabBarController;\nvoid CYLProbe(void) { (void)[CYLTabBarController class]; }\n' > "$dir/Sources/Probe/Probe.m"
    else
        printf '#import "Probe.h"\n#import <CYLTabBarController/CYLTabBarController.h>\nvoid CYLProbe(void) { (void)[CYLTabBarController class]; }\n' > "$dir/Sources/Probe/Probe.m"
    fi
    if ( cd "$dir" && xcodebuild build -scheme Probe -destination 'generic/platform=iOS Simulator' -derivedDataPath "$dir/dd" \
            -clonedSourcePackagesDirPath "$WORK/sp-$file" > build.log 2>&1 ); then
        echo "$file ($( [[ "$file" = A ]] && echo '@import' || echo 'angle-bracket #import')): ok"
    else
        echo "$file ($( [[ "$file" = A ]] && echo '@import' || echo 'angle-bracket #import')): FAILED"; grep -E ': error:' "$dir/build.log" | sort -u | head -5
    fi
done
echo "Work folder (delete when done): $WORK"
