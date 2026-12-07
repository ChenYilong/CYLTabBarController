#!/bin/bash
# Usage: scripts/ci-spm-item-only.sh        (CYL_SIM_UDID=<your own simulator id>; optional CYL_SPM_ROOT=<folder with Package.swift>)
#
# [EN] UNVERIFIED (written without a compiler, docs/Swift-Package-Slimming.md, row 13). A consumer that links ONLY the product `CYLAnimatedItem`
#      (no tab bar) must have the animators of the enabled engines registered, and a file URL of an engine that is not enabled must not
#      resolve to that engine's animator. Pass: every case prints `rc 0` and `Executed 2 tests, with 0 failures`. Use your OWN simulator.
# [CN] 未验证（没有编译器，第 13 行）。只链接产品 `CYLAnimatedItem`（没有 TabBar）的使用方，必须注册了已开启引擎的 animator；
#      未开启的引擎的文件 URL 不能解析到该引擎的 animator。通过标准：每个用例都打印 `rc 0` 与 `Executed 2 tests, with 0 failures`。请使用自己的模拟器。
set -u
export LANG=en_US.UTF-8
ROOT="${CYL_SPM_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
UDID="${CYL_SIM_UDID:?set CYL_SIM_UDID to your own simulator}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-spm-item-only.XXXXXX")"
# [EN] "name|traits argument|expected animator identifiers, sorted". [CN] "名称|traits 参数|期望的动画器标识（排序后）"。
CASES=(
    'default||GIF,Lottie'
    'none|, traits: []|GIF'
    'rive|, traits: [.trait(name: "Rive")]|GIF,Rive'
)
status=0
for entry in "${CASES[@]}"; do
    IFS='|' read -r name traits expected <<< "$entry"
    dir="$WORK/$name"; mkdir -p "$dir/Sources/ItemOnly" "$dir/Tests/ItemOnlyTests"
    cat > "$dir/Package.swift" <<EOP
// swift-tools-version:6.1
import PackageDescription
let package = Package(
    name: "Consumer", platforms: [.iOS(.v15)],
    products: [.library(name: "ItemOnly", targets: ["ItemOnly"])],
    dependencies: [.package(name: "CYLTabBarController", path: "$ROOT"$traits)],
    targets: [
        .target(name: "ItemOnly", dependencies: [.product(name: "CYLAnimatedItem", package: "CYLTabBarController")]),
        .testTarget(name: "ItemOnlyTests", dependencies: ["ItemOnly"]),
    ]
)
EOP
    cat > "$dir/Sources/ItemOnly/A.swift" <<'EOS'
import UIKit
@_exported import CYLAnimatedItem
public func registeredEngines() -> [String] { CYLTabBarItemAnimatorRegistry.animators().map { $0.identifier }.sorted() }
public func animatorIdentifier(forExtension ext: String) -> String? {
    CYLTabBarItemAnimatorRegistry.animator(for: URL(string: "https://example.com/a.\(ext)"))?.identifier
}
EOS
    cat > "$dir/Tests/ItemOnlyTests/T.swift" <<EOS
import XCTest
import ItemOnly
final class T: XCTestCase {
    func testRegisteredAnimators() {
        XCTAssertEqual(registeredEngines().joined(separator: ","), "$expected")
    }
    func testEveryEngineFileResolvesToItsAnimatorOrToNone() {
        let table = ["json": "Lottie", "riv": "Rive", "gif": "GIF"]
        let enabled = Set("$expected".split(separator: ",").map(String.init))
        for (ext, engine) in table {
            let found = animatorIdentifier(forExtension: ext)
            if enabled.contains(engine) { XCTAssertEqual(found, engine, ext) } else { XCTAssertNotEqual(found, engine, "\\(ext) must not resolve to \\(engine), which is not enabled") }
        }
    }
}
EOS
    ( cd "$dir" && xcodebuild test -scheme Consumer -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$dir/dd" \
        -clonedSourcePackagesDirPath "$WORK/sp-$name" -packageCachePath "$WORK/cache-$name" > test.log 2>&1 )
    rc=$?
    echo "=== $name (traits:${traits:- default}) expected [$expected]: rc $rc, $(grep -o 'Executed [0-9]* tests\?, with [0-9]* failures' "$dir/test.log" | tail -1)"
    if [[ "$rc" -eq 0 ]] && ! grep -Eq 'Executed 2 tests, with 0 failures' "$dir/test.log"; then echo "error: not exactly 2 tests ran in $name" >&2; rc=1; fi
    [[ "$rc" -eq 0 ]] || { grep -E ': error:|failed' "$dir/test.log" | sort -u | head -5; status=1; }
done
echo "Work folder (delete when done): $WORK"
exit $status
