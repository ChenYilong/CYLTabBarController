#!/bin/bash
# Usage: scripts/ci-spm-runtime.sh        (optional: CYL_SPM_ROOT=<folder with Package.swift>, CYL_SIM_UDID=<simulator id>)
#
# [EN] Runtime test of the SwiftPM traits (docs/Swift-Package-Slimming.md, rows 1c and 2b/2c): for each trait choice it runs a test on an iOS
#      simulator that reads the engine registry (`CYLTabBarItemAnimatorRegistry`) and checks (1) which animators are registered, (2) that a file URL
#      of an engine that is not enabled never resolves to that engine's animator (the Lottie animator may claim any URL as a fallback), and (3) that `CYLTabBarController()` can be made.
#      Use your OWN simulator (CYL_SIM_UDID); never shut simulators down from here. Not run by GitHub CI (a simulator test is slow); run it locally.
# [CN] SwiftPM trait 的运行时测试（评分行 1c、2b/2c）：每种 trait 选择都在 iOS 模拟器上读取引擎注册表，检查（1）注册了哪些动画器，
#      （2）未开启的引擎的文件 URL 不会解析到该引擎的动画器（Lottie 动画器可能作为兜底认领任何 URL），（3）能创建 `CYLTabBarController()`。
#      请使用你自己的模拟器（CYL_SIM_UDID）；本脚本不会关闭任何模拟器。GitHub CI 不运行它（模拟器测试较慢），请在本地运行。
set -u
export LANG=en_US.UTF-8
ROOT="${CYL_SPM_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
UDID="${CYL_SIM_UDID:?set CYL_SIM_UDID to your own simulator}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-spm-runtime.XXXXXX")"
# [EN] A real .pag sample, not committed: CYL_PAG_SAMPLE. [CN] 真实的 .pag 示例文件（不入库）：CYL_PAG_SAMPLE。
PAG_SAMPLE="${CYL_PAG_SAMPLE:?set CYL_PAG_SAMPLE to a .pag file}"
# [EN] "directory|traits argument|expected animator identifiers, sorted". [CN] "目录|traits 参数|期望的动画器标识（排序后）"。
CASES=(
    'default||GIF,Lottie'
    'none|, traits: []|GIF'
    'rive|, traits: [.trait(name: "Rive")]|GIF,Rive'
    'both|, traits: [.trait(name: "Lottie"), .trait(name: "Rive")]|GIF,Lottie,Rive'
    'pag|, traits: [.trait(name: "PAG")]|GIF,PAG'
    'svga|, traits: [.trait(name: "SVGA")]|GIF,SVGA'
    'all|, traits: [.trait(name: "Lottie"), .trait(name: "Rive"), .trait(name: "PAG"), .trait(name: "SVGA")]|GIF,Lottie,PAG,Rive,SVGA'
)
status=0
for entry in "${CASES[@]}"; do
    IFS='|' read -r name traits expected <<< "$entry"
    dir="$WORK/$name"; mkdir -p "$dir/Sources/Full" "$dir/Tests/RuntimeTests"
    cat > "$dir/Package.swift" <<EOP
// swift-tools-version:6.1
import PackageDescription
let package = Package(
    name: "Consumer", platforms: [.iOS(.v15)],
    products: [.library(name: "Full", targets: ["Full"])],
    dependencies: [.package(name: "CYLTabBarController", path: "$ROOT"$traits)],
    targets: [
        .target(name: "Full", dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController"), .product(name: "CYLAnimatedItem", package: "CYLTabBarController")]),
        .testTarget(name: "RuntimeTests", dependencies: ["Full"]),
    ]
)
EOP
    cat > "$dir/Sources/Full/A.swift" <<'EOS'
import UIKit
@_exported import CYLTabBarController
@_exported import CYLAnimatedItem
public func registeredEngines() -> [String] { CYLTabBarItemAnimatorRegistry.animators().map { $0.identifier }.sorted() }
public func animatorIdentifier(forExtension ext: String) -> String? {
    CYLTabBarItemAnimatorRegistry.animator(for: URL(string: "https://example.com/a.\(ext)"))?.identifier
}
@MainActor public func makeTabBarController() -> UIViewController { CYLTabBarController() }
EOS
    cat > "$dir/Tests/RuntimeTests/T.swift" <<EOS
import XCTest
import Full
final class T: XCTestCase {
    func testRegisteredAnimators() {
        XCTAssertEqual(registeredEngines().joined(separator: ","), "$expected")
    }
    func testEveryEngineFileResolvesToItsAnimatorOrToNone() {
        let table = ["json": "Lottie", "riv": "Rive", "pag": "PAG", "svga": "SVGA", "gif": "GIF"]
        let enabled = Set("$expected".split(separator: ",").map(String.init))
        for (ext, engine) in table {
            let found = animatorIdentifier(forExtension: ext)
            if enabled.contains(engine) { XCTAssertEqual(found, engine, ext) } else { XCTAssertNotEqual(found, engine, "\\(ext) must not resolve to \\(engine), which is not enabled") }
        }
    }
    // [EN] Rows 1c and 2b: an enabled engine makes an animation view and a player for its own sample file; an engine that is not enabled makes
    //      no view (nil), so the tab keeps its static image. CYL_ASSETS is the repository root (passed as TEST_RUNNER_CYL_ASSETS).
    // [CN] 1c 与 2b：开启的引擎能为自己的示例文件创建动画视图与播放器；未开启的引擎不创建视图（nil），Tab 保持静态图片。
    @MainActor func testEnabledEnginesPlayAndTheOthersLeaveTheStaticImage() {
        let root = ProcessInfo.processInfo.environment["CYL_ASSETS"] ?? ""
        XCTAssertFalse(root.isEmpty, "CYL_ASSETS is not set")
        let enabled = Set("$expected".split(separator: ",").map(String.init))
        let files = [
            "GIF": "CYLTabBarController/Resources/CYLTabBarController.bundle/cyl_tab_sample_animated.gif",
            "Lottie": "CYLTabBarControllerTests/Fixtures/multicolor-green_lottie_tab_mine.json",
            "Rive": "CrossPlatform/harmonyos-cyltabbar/entry/src/main/resources/rawfile/rive/house.riv",
            "SVGA": "CrossPlatform/harmonyos-cyltabbar/entry/src/main/resources/rawfile/svga/tab_home.svga",
            "PAG": "$PAG_SAMPLE",
        ]
        for (engine, relative) in files.sorted(by: { \$0.key < \$1.key }) {
            let url = URL(fileURLWithPath: relative.hasPrefix("/") ? relative : root + "/" + relative)
            XCTAssertTrue(FileManager.default.fileExists(atPath: url.path), "missing sample file \\(relative)")
            let view = CYLTabBarItemAnimationFactory.animationView(url: url, size: CGSize(width: 30, height: 30), contentMode: .scaleAspectFit)
            if enabled.contains(engine) {
                XCTAssertNotNil(view, "\\(engine) is enabled and must make a view")
                if let view = view {
                    XCTAssertTrue(CYLTabBarItemAnimationFactory.isAnimationView(view), "\\(engine): not recognized as an animation view")
                    XCTAssertNotNil(CYLTabBarItemAnimationFactory.player(for: view), "\\(engine): no player")
                    print("VIEWCLASS \\(engine) \\(type(of: view))")
                }
            } else {
                XCTAssertNil(view, "\\(engine) is not enabled and must leave the static image")
            }
        }
    }
    // [EN] Rows 2b and 1c on a real tab bar: five tabs configured with keys for all five engines (CYLTabBarAnimationURL). Every tab keeps its static
    //      image and nothing crashes; the animation views in the tab bar are those of the enabled engines only (PAG with trait PAG).
    // [CN] 真实 TabBar 上的 2b 与 1c：五个 Tab 配置了全部五种引擎的键（CYLTabBarAnimationURL）。每个 Tab 保留静态图片且不崩溃；TabBar 里的
    //      动画视图只来自已开启的引擎（PAG 需开启 trait PAG）。
    @MainActor func testFiveEngineConfigurationShowsStaticImagesAndOnlyEnabledViews() {
        let root = ProcessInfo.processInfo.environment["CYL_ASSETS"] ?? ""
        let enabled = Set("$expected".split(separator: ",").map(String.init))
        let files: [(String, String)] = [
            ("GIF", "CYLTabBarController/Resources/CYLTabBarController.bundle/cyl_tab_sample_animated.gif"),
            ("Lottie", "CYLTabBarControllerTests/Fixtures/multicolor-green_lottie_tab_mine.json"),
            ("Rive", "CrossPlatform/harmonyos-cyltabbar/entry/src/main/resources/rawfile/rive/house.riv"),
            ("SVGA", "CrossPlatform/harmonyos-cyltabbar/entry/src/main/resources/rawfile/svga/tab_home.svga"),
            ("PAG", "$PAG_SAMPLE"),
        ]
        let image = UIImage(systemName: "house")!
        let controllers = files.map { _ in UIViewController() }
        let attributes: [[AnyHashable: Any]] = files.map { entry in
            ["CYLTabBarItemTitle": entry.0, "CYLTabBarItemImage": image, "CYLTabBarItemSelectedImage": image,
             "CYLTabBarAnimationURL": URL(fileURLWithPath: entry.1.hasPrefix("/") ? entry.1 : root + "/" + entry.1)]
        }
        let tabs = CYLTabBarController(viewControllers: controllers, tabBarItemsAttributes: attributes)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        window.rootViewController = tabs
        window.makeKeyAndVisible()
        for index in files.indices {
            tabs.selectedIndex = index
            window.layoutIfNeeded()
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 1.0))
        }
        // [EN] Per tab button, so a view cannot be credited to another tab. [CN] 按每个 Tab 按钮分别收集，避免把某个视图算到别的 Tab 上。
        for index in files.indices {
            let engine = files[index].0
            tabs.selectedIndex = index
            window.layoutIfNeeded()
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 1.0))
            guard let button = controllers[index].cyl_tabButton ?? tabs.viewControllers![index].cyl_tabButton else {
                XCTFail("\\(engine): no tab button")
                continue
            }
            var classes = [String]()
            var visibleImages = 0
            func collect(_ view: UIView, hidden: Bool) {
                let isHidden = hidden || view.isHidden || view.alpha < 0.01
                if CYLTabBarItemAnimationFactory.isAnimationView(view) {
                    classes.append(String(describing: type(of: view)))
                    return
                }
                if !isHidden, let imageView = view as? UIImageView, imageView.image != nil { visibleImages += 1 }
                view.subviews.forEach { collect(\$0, hidden: isHidden) }
            }
            collect(button, hidden: false)
            print("TABCLASSES \\(engine) views=[\\(classes.joined(separator: ","))] visibleStaticImages=\\(visibleImages)")
            if enabled.contains(engine) {
                // [EN] The Lottie view's class is CYLCompatibleLOTAnimationView. [CN] Lottie 视图的类名是 CYLCompatibleLOTAnimationView。
                let marker = engine == "Lottie" ? "LOTAnimationView" : engine
                XCTAssertTrue(classes.contains { \$0.localizedCaseInsensitiveContains(marker) }, "\\(engine): its view is not on its own tab: \\(classes)")
            } else {
                XCTAssertTrue(classes.isEmpty, "\\(engine) is off, but its tab has \\(classes)")
                XCTAssertGreaterThan(visibleImages, 0, "\\(engine) is off and its tab shows no static image")
            }
        }
        window.isHidden = true
    }
    // [EN] styleType = .flatDesign really installs the flat design tab bar and does not fall back silently. [CN] .flatDesign 确实装上扁平样式 TabBar，而不是静默退回默认样式。
    @MainActor func testFlatDesignStyleInstallsItsTabBar() {
        let image = UIImage(systemName: "house")!
        let controllers = [UIViewController(), UIViewController()]
        let attributes: [[AnyHashable: Any]] = controllers.map { _ in ["CYLTabBarItemTitle": "t", "CYLTabBarItemImage": image, "CYLTabBarItemSelectedImage": image] }
        let tabs = CYLTabBarController(viewControllers: controllers, tabBarItemsAttributes: attributes, imageInsets: .zero,
                                       titlePositionAdjustment: .zero, styleType: .flatDesign, context: "flat")
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        window.rootViewController = tabs
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 1.0))
        var found = [String]()
        func collect(_ view: UIView) {
            let name = NSStringFromClass(type(of: view))
            if name.contains("FlatDesign") { found.append(name) }
            view.subviews.forEach(collect)
        }
        collect(window)
        print("FLATDESIGN [\(found.joined(separator: ","))]")
        XCTAssertEqual(tabs.tabBarStyleType, .flatDesign)
        XCTAssertTrue(found.contains { \$0.hasSuffix("CYLFlatDesignTabBar") }, "no flat design tab bar in the window: \(found)")
        window.isHidden = true
    }
    @MainActor func testTabBarControllerCanBeMade() {
        XCTAssertNotNil(makeTabBarController())
    }
}
EOS
    ( cd "$dir" && TEST_RUNNER_CYL_ASSETS="$ROOT" xcodebuild test -scheme Consumer -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$dir/dd" \
        -clonedSourcePackagesDirPath "$WORK/sp-$name" -packageCachePath "$WORK/cache-$name" > test.log 2>&1 )
    rc=$?
    grep -hE "VIEWCLASS|TABCLASSES|FLATDESIGN" "$dir/test.log" | sort -u | sed 's/^/    /'
    echo "=== $name (traits:${traits:- default}) expected [$expected]: rc $rc, $(grep -o 'Executed [0-9]* tests\?, with [0-9]* failures' "$dir/test.log" | tail -1)"
    # [EN] A run that did not execute exactly the 5 tests with 0 failures is a failure (an earlier version printed "Executed 0 tests" and still exited 0). [CN] 没有执行任何测试的运行视为失败。
    if [[ "$rc" -eq 0 ]] && ! grep -Eq 'Executed 6 tests, with 0 failures' "$dir/test.log"; then echo "error: no test was executed in $name" >&2; rc=1; fi
    [[ "$rc" -eq 0 ]] || { grep -E ': error:|failed' "$dir/test.log" | sort -u | head -5; status=1; }
done
echo "Work folder (delete when done): $WORK"
exit $status
