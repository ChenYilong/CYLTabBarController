//
//  CYLSystemBarsTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import XCTest
import UIKit
import CYLTabBarController

/// [EN] A page with a fixed status bar style. [CN] 状态栏样式固定的页面。
private final class CYLStatusBarStylePage: UIViewController {
    private let style: UIStatusBarStyle

    init(style: UIStatusBarStyle) {
        self.style = style
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { style }
}

/**
 [EN] The status bar follows the tab on screen (docs/Swift-Migration.md, step 129 and its follow-up). Before the first selection `selectedViewController`
      is nil and `selectedIndex` is -1 while the first tab is shown, so the first tab decides, not the last one.
 [CN] 状态栏跟随屏幕上显示的 Tab（docs/Swift-Migration.md 第 129 步及其后续）。首次选中之前 `selectedViewController` 为 nil、`selectedIndex` 为 -1，
      而此时显示的是第一个 Tab，因此由第一个 Tab 决定，而不是最后一个。
 */
@MainActor
final class CYLSystemBarsTests: XCTestCase {

    private func makeTabBarController() -> (CYLTabBarController, [CYLStatusBarStylePage]) {
        let pages = [CYLStatusBarStylePage(style: .darkContent), CYLStatusBarStylePage(style: .lightContent)]
        let controller = CYLTabBarController(viewControllers: pages,
                                             tabBarItemsAttributes: [[CYLTabBarItemTitle: "First"], [CYLTabBarItemTitle: "Second"]])
        // [EN] The view is not loaded: loading it selects the first tab, and the bug is the state before that.
        // [CN] 不加载视图：加载视图会选中第一个 Tab，而该缺陷出现在此之前的状态。
        return (controller, pages)
    }

    func testStatusBarChildAtLaunchIsTheFirstTab() {
        let (controller, pages) = makeTabBarController()
        XCTAssertNil(controller.selectedViewController, "no tab was selected yet")
        XCTAssertTrue(controller.childForStatusBarStyle === pages[0], "the first tab is on screen, not the last one")
        XCTAssertEqual(controller.childForStatusBarStyle?.preferredStatusBarStyle, .darkContent)
        XCTAssertTrue(controller.childForStatusBarHidden === pages[0])
        XCTAssertTrue(controller.childForHomeIndicatorAutoHidden === pages[0])
        XCTAssertTrue(controller.childForScreenEdgesDeferringSystemGestures === pages[0])
    }

    func testStatusBarChildFollowsTheSelectedTab() {
        let (controller, pages) = makeTabBarController()
        controller.selectedViewController = pages[1]
        XCTAssertTrue(controller.childForStatusBarStyle === pages[1])
        XCTAssertEqual(controller.childForStatusBarStyle?.preferredStatusBarStyle, .lightContent)
    }
}

/**
 [EN] The deprecated `cyl_hideNavigationBarSeparator` does nothing with Liquid Glass; a flat design tab bar and systems without
      Liquid Glass keep the old behavior (it also makes the navigation bar opaque).
 [CN] 已废弃的 `cyl_hideNavigationBarSeparator` 在液态玻璃下不起任何作用；扁平样式 TabBar 与无液态玻璃的系统保持原行为（同时使导航栏不透明）。
 */
@MainActor
final class CYLNavigationBarSeparatorTests: XCTestCase {

    override func tearDown() {
        CYLUtils.liquidGlassActiveOverride = nil
        super.tearDown()
    }

    /// [EN] The navigation bar after the deprecated call on a tab's root page. [CN] 对 Tab 根页面调用废弃方法后的导航栏。
    @available(*, deprecated)
    private func navigationBar(glass: Bool, style: CYLTabBarStyleType, throughAllInOne: Bool = false) -> UINavigationBar {
        CYLUtils.liquidGlassActiveOverride = glass
        let page = UIViewController()
        let navigation = UINavigationController(rootViewController: page)
        let controller = CYLTabBarController(viewControllers: [navigation, UIViewController()],
                                             tabBarItemsAttributes: [[CYLTabBarItemTitle: "First"], [CYLTabBarItemTitle: "Second"]],
                                             styleType: style, context: "separator-\(UUID().uuidString)")
        XCTAssertTrue(page.tabBarController === controller, "the page is in the tab bar controller")
        page.cyl_hideNavigationBarSeparator = true
        if throughAllInOne {
            page.cylViewWillAppearNavigationSetting(false)
        } else {
            page.cylHideNavigationBarSeparatorIfNeeded()
        }
        return navigation.navigationBar
    }

    @available(*, deprecated)
    func testItDoesNothingWithLiquidGlass() {
        for throughAllInOne in [false, true] {
            let bar = navigationBar(glass: true, style: .default, throughAllInOne: throughAllInOne)
            XCTAssertTrue(bar.isTranslucent, "the glass bar stays translucent")
            XCTAssertNil(bar.shadowImage)
        }
    }

    @available(*, deprecated)
    func testAFlatDesignTabBarKeepsTheOldBehaviorWithLiquidGlass() {
        let bar = navigationBar(glass: true, style: .flatDesign)
        XCTAssertFalse(bar.isTranslucent)
        XCTAssertNotNil(bar.shadowImage)
    }

    @available(*, deprecated)
    func testWithoutLiquidGlassTheOldBehaviorStays() {
        for style in [CYLTabBarStyleType.default, .flatDesign] {
            let bar = navigationBar(glass: false, style: style)
            XCTAssertFalse(bar.isTranslucent)
            XCTAssertNotNil(bar.shadowImage)
        }
    }
}

// MARK: - A cover on the first tab follows the appearance 第一个 Tab 的封面随外观切换

/// [EN] The examples' cover is two image buttons, one over the normal and one over the selected content; both must
///      redraw when the appearance changes while they are on screen.
/// [CN] 示例的封面是两个图片按钮，分别盖在常态内容与选中内容上；显示期间外观切换时两个都必须重绘。
@MainActor
final class CYLTabCoverAppearanceTests: XCTestCase {

    private func spin(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func disc(_ color: UIColor) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 37, height: 37)).image { context in
            color.setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 37, height: 37))
        }.withRenderingMode(.alwaysOriginal)
    }

    /// [EN] The red and green of the center pixel as the view draws it now; green tells red from white.
    /// [CN] 视图当前绘制结果中心像素的红、绿分量；绿色分量用于区分红色与白色。
    private func centerRedGreen(_ view: UIView) -> (Int, Int) {
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.translateBy(x: -view.bounds.midX, y: -view.bounds.midY)
        view.layer.render(in: context)
        return (Int(pixel[0]), Int(pixel[1]))
    }

    private func check(_ makeCover: () -> UIButton, file: StaticString = #filePath, line: UInt = #line) {
        let pages = (0..<3).map { _ in UINavigationController(rootViewController: UIViewController()) }
        let attributes = (0..<3).map { [CYLTabBarItemTitle: "Tab \($0)", CYLTabBarItemImage: disc(.gray),
                                        CYLTabBarItemSelectedImage: disc(.gray)] as [String: Any] }
        let controller = CYLTabBarController(viewControllers: pages, tabBarItemsAttributes: attributes,
                                             styleType: .default, context: "cover-\(UUID().uuidString)")
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.overrideUserInterfaceStyle = .light
        window.rootViewController = controller
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        spin(0.5)
        guard let button = pages[0].cyl_tabButton else {
            return XCTFail("no first tab button", file: file, line: line)
        }
        let covers = [makeCover(), makeCover()]
        button.cylCoverVisiableTabImageViewOrTabButton(true, contentNewView: covers[0], seclectContentNewView: covers[1],
                                                       offset: .zero, show: true, delayIfNeededForSeconds: 0.1,
                                                       completion: nil)
        spin(0.8)
        // [EN] The classic bar has one button for both states, so the library hides the first cover under the second;
        //      Liquid Glass has a selected-state twin and shows both.
        // [CN] 经典 TabBar 的两种状态共用一个按钮，核心将第一个封面隐藏在第二个之下；液态玻璃有选中态副本，两个都显示。
        let visible = covers.filter { !$0.isHidden && !$0.layer.isHidden && $0.alpha > 0 }
        XCTAssertEqual(visible.count, CYLUtils.isLiquidGlassActive() ? 2 : 1, "visible covers", file: file, line: line)
        XCTAssertTrue(visible.contains(covers[1]), "the selected-state cover is visible", file: file, line: line)
        for cover in visible {
            XCTAssertTrue(cover.window === window, "a visible cover is on screen", file: file, line: line)
            XCTAssertEqual(cover.bounds.size, CGSize(width: 37, height: 37), file: file, line: line)
        }
        for (style, expected) in [(UIUserInterfaceStyle.light, 255), (.dark, 100), (.light, 255)] {
            window.overrideUserInterfaceStyle = style
            spin(0.5)
            for (index, cover) in visible.enumerated() {
                let (red, green) = centerRedGreen(cover)
                XCTAssertEqual(red, expected, accuracy: 12, "red, cover \(index) in style \(style.rawValue)",
                               file: file, line: line)
                XCTAssertEqual(green, 0, accuracy: 12, "green, cover \(index) in style \(style.rawValue)",
                               file: file, line: line)
            }
        }
    }

    private func cover(_ image: UIImage?) -> UIButton {
        let cover = UIButton(type: .custom)
        cover.setImage(image, for: .normal)
        cover.frame.size = CGSize(width: 37, height: 37)
        return cover
    }

    private var lightRed: UIColor { UIColor(red: 1, green: 0, blue: 0, alpha: 1) }
    private var darkRed: UIColor { UIColor(red: 100.0 / 255, green: 0, blue: 0, alpha: 1) }

    func testALightAndDarkImagePairFollowsTheAppearance() {
        let pair = UIImage.cylImage(withLight: disc(lightRed), dark: disc(darkRed))
        check { cover(pair) }
    }

    /// [EN] An image whose asset only knows the appearance it was made in, as the original-mode copy of an asset
    ///      catalog image does in an app: asking it for the other appearance returns nothing.
    /// [CN] 资源中只包含创建时外观的图片（应用中资源目录图片的原图渲染副本即如此）：按另一种外观取图得不到结果。
    private func singleAppearance(_ color: UIColor) -> UIImage {
        let asset = UIImageAsset()
        let light = UITraitCollection(userInterfaceStyle: .light)
        asset.register(disc(color), with: light)
        return asset.image(with: light).withRenderingMode(.alwaysOriginal)
    }

    /// [EN] The red of a bitmap's center pixel, -1 without a bitmap. [CN] 位图中心像素的红色分量，没有位图时为 -1。
    private func centerRed(of image: CGImage?) -> Int {
        guard let image, let center = image.cropping(to: CGRect(x: image.width / 2, y: image.height / 2, width: 1, height: 1)) else {
            return -1
        }
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(center, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return Int(pixel[0])
    }

    func testAPairKeepsBothImagesWhenASourceKnowsOnlyOneAppearance() {
        let pair = UIImage.cylImage(withLight: singleAppearance(lightRed), dark: singleAppearance(darkRed))
        guard let asset = pair?.imageAsset else {
            return XCTFail("the pair has an asset")
        }
        for (style, expected) in [(UIUserInterfaceStyle.light, 255), (.dark, 100)] {
            let found: UIImage? = asset.image(with: UITraitCollection(userInterfaceStyle: style))
            guard let found else {
                XCTFail("no image for style \(style.rawValue)")
                continue
            }
            // [EN] The stored bitmap: a view would ask the asset again with its own traits.
            // [CN] 直接读取位图：视图会按自身特征重新向资源取图。
            XCTAssertEqual(centerRed(of: found.cgImage), expected, accuracy: 12, "style \(style.rawValue)")
        }
    }

    /// [EN] A view's tint is not enough: on iOS 27.2 a template image inside the tab button is drawn white.
    /// [CN] 仅设置视图着色不够：iOS 27.2 上 Tab 按钮内的模板图片被绘制成白色。
    func testOneTemplateImageWithADynamicTintFollowsTheAppearance() {
        let template = disc(.black).withRenderingMode(.alwaysTemplate)
        let tinted = UIImage.cylImage(withTemplate: template, tintColor: .cylColor(withLight: lightRed, dark: darkRed))
        XCTAssertEqual(tinted?.renderingMode, .alwaysOriginal)
        check { cover(tinted) }
    }
}

/// [EN] Records what `viewControllers` answers. UIKit reads the property while it takes a list of tabs.
/// [CN] 记录 `viewControllers` 的返回值。UIKit 接收 Tab 列表时会读取该属性。
final class CYLTabListReads: CYLTabBarController {
    var reads: [[UIViewController]?]?

    override var viewControllers: [UIViewController]? {
        get {
            let value = super.viewControllers
            reads?.append(value)
            return value
        }
        set { super.viewControllers = newValue }
    }
}

/**
 [EN] With more than five tabs they are handed to UIKit's own setter. While that runs `viewControllers` must not answer
      nil: UIKit built an empty list from it, and refusing a tab tap then crashed with "Attempt to select tab ... that is
      not in the current tabs" (iOS 26).
 [CN] 超过五个 Tab 时，Tab 交给 UIKit 自身的 setter。期间 `viewControllers` 不能返回 nil：UIKit 会据此生成空列表，之后拒绝
      一次 Tab 点击就以 "Attempt to select tab ... that is not in the current tabs" 崩溃（iOS 26）。
 */
@MainActor
final class CYLTabHandOverTests: XCTestCase {

    func testViewControllersIsNotNilWhileUIKitTakesTheTabs() {
        let pages = { (count: Int) in (0..<count).map { _ in UIViewController() } }
        let attributes = (0..<8).map { [cylTabBarItemTitle: "T\($0)"] as [String: Any] }
        for (before, after) in [(3, 8), (8, 8), (8, 6)] {
            let controller = CYLTabListReads(viewControllers: pages(before),
                                             tabBarItemsAttributes: Array(attributes.prefix(before)))
            controller.tabBarItemsAttributes = Array(attributes.prefix(after))
            controller.reads = []
            controller.viewControllers = pages(after)
            XCTAssertFalse(controller.reads?.contains { $0 == nil } ?? true, "\(before) to \(after)")
            XCTAssertEqual(controller.viewControllers?.count, after, "\(before) to \(after)")
        }
    }
}

/**
 [EN] Tabs that replace earlier ones are on the bar, the selected page is on screen and a tap changes it. With five tabs or
      fewer the bar had no items and, when it was on screen, the page was blank (issue #608 cleared UIKit's list).
 [CN] 替换后的 Tab 显示在 TabBar 上，选中的页面在屏幕上，点击可以切换。此前不超过五个 Tab 时 TabBar 没有 item，若已显示在屏幕上
      页面也是空白的（issue #608 清空了 UIKit 的列表）。
 */
@MainActor
final class CYLReplacedTabsTests: XCTestCase {

    private var window: UIWindow?

    override func tearDown() {
        window?.isHidden = true
        window = nil
        CYLPlusButton.remove()
        super.tearDown()
    }

    private func pages(_ count: Int) -> [UIViewController] { (0..<count).map { _ in UIViewController() } }

    private func attributes(_ count: Int) -> [[String: Any]] { (0..<count).map { [cylTabBarItemTitle: "T\($0)"] } }

    private func spin(_ controller: UIViewController) {
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
    }

    private func shownController(_ count: Int) -> CYLTabBarController {
        window?.isHidden = true
        let controller = CYLTabBarController(viewControllers: pages(count), tabBarItemsAttributes: attributes(count))
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        self.window = window
        spin(controller)
        return controller
    }

    /// [EN] The bar, the selection, the one page on screen, then a tap on another tab. Without an application UIKit does not put
    ///      the view of a tab other than the first into the window, also on a first assignment, so that is not asserted.
    /// [CN] TabBar、选中项、唯一显示的页面，再点另一个 Tab。没有应用时 UIKit 不会把第一个以外 Tab 的 view 放进窗口（首次赋值也一样），
    ///      因此不对此断言。
    private func check(_ controller: CYLTabBarController, items: Int, selected: Int, _ name: String) {
        spin(controller)
        XCTAssertEqual(controller.tabBar.items?.count, items, name)
        XCTAssertEqual(controller.selectedIndex, selected, name)
        if selected == 0 {
            XCTAssertTrue(controller.tabBar.selectedItem === controller.selectedViewController?.tabBarItem, "highlight, \(name)")
            XCTAssertNotNil(controller.selectedViewController?.viewIfLoaded?.window, name)
            XCTAssertEqual((controller.viewControllers ?? []).filter { $0.viewIfLoaded?.window != nil }.count, 1, name)
        }
        let tap = NSSelectorFromString("_didSelectButtonForItem:")
        let target = selected == 1 ? 0 : 1
        guard controller.tabBar.responds(to: tap), let tabs = controller.viewControllers,
              let barItems = controller.tabBar.items, barItems.count > target else { return }
        controller.tabBar.perform(tap, with: barItems[target])
        spin(controller)
        XCTAssertTrue(controller.selectedViewController === tabs[target], "tap, \(name)")
    }

    func testNewPagesAreOnTheBarAndTheFirstIsShown() {
        for (before, after) in [(3, 3), (5, 3), (3, 5), (8, 3), (3, 8)] {
            let controller = shownController(before)
            controller.tabBarItemsAttributes = attributes(after)
            controller.viewControllers = pages(after)
            check(controller, items: min(after, 5), selected: 0, "\(before) to \(after)")
        }
    }

    func testTheSamePagesAssignedAgainKeepTheSelectedPage() {
        for (count, index) in [(3, 0), (3, 1), (8, 0), (8, 1)] {
            let controller = shownController(count)
            controller.selectedIndex = index
            spin(controller)
            let tabs = controller.viewControllers
            controller.viewControllers = tabs
            check(controller, items: min(count, 5), selected: index, "same \(count), tab \(index)")
        }
    }

    func testReloadedTabsAreOnTheBar() {
        let controller = shownController(3)
        controller.reloadTabBarItems(withAttributes: attributes(3))
        check(controller, items: 3, selected: 0, "reload")
    }

    func testAssignedBeforeTheViewIsLoaded() {
        window?.isHidden = true
        let controller = CYLTabBarController(viewControllers: pages(3), tabBarItemsAttributes: attributes(3))
        controller.viewControllers = pages(3)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        self.window = window
        check(controller, items: 3, selected: 0, "before the view")
    }

    /// [EN] With a plus button the bar has the items it had after the first assignment. [CN] 有 PlusButton 时，item 数量与首次赋值后相同。
    func testNewPagesWithAPlusButtonAreOnTheBar() {
        CYLReplacedTabsPlusButton.register()
        for count in [2, 4] {
            let controller = shownController(count)
            let items = controller.tabBar.items?.count ?? 0
            XCTAssertGreaterThan(items, 0, "first assignment, \(count)")
            controller.viewControllers = pages(count)
            spin(controller)
            XCTAssertEqual(controller.tabBar.items?.count, items, "plus button, \(count)")
            XCTAssertEqual(controller.selectedIndex, 0, "plus button, \(count)")
            XCTAssertNotNil(controller.selectedViewController?.viewIfLoaded?.window, "plus button, \(count)")
        }
    }
}

/// [EN] A plus button without its own page. [CN] 没有自己页面的 PlusButton。
final class CYLReplacedTabsPlusButton: CYLPlusButton, CYLPlusButtonSubclassing {
    static func plusButton() -> Any {
        let button = CYLReplacedTabsPlusButton()
        button.frame = CGRect(x: 0, y: 0, width: 49, height: 49)
        return button
    }
}

/// [EN] A table page, the shape of the gallery in the report: records how UIKit takes it into the stack (issue #906).
/// [CN] 表格页面（与报告中的图库页面形态一致）：记录 UIKit 把它加入栈时的状态（issue #906）。
private final class CYLPushRecordingPage: UITableViewController {
    private(set) var animationsEnabledWhenAdded: Bool?
    private(set) var animationsEnabledAtViewWillAppear: Bool?
    private(set) var animationsEnabledAtViewDidLayoutSubviews: Bool?
    private(set) var animationKeysStartedInViewWillAppear: Int?
    private(set) var hadControllersAtViewDidLoad: Bool?
    /// [EN] Runs once, inside `viewDidAppear`. [CN] 在 `viewDidAppear` 中执行一次。
    var whenAppeared: (() -> Void)?
    private let box = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))

    override func willMove(toParent parent: UIViewController?) {
        super.willMove(toParent: parent)
        if parent != nil, animationsEnabledWhenAdded == nil { animationsEnabledWhenAdded = UIView.areAnimationsEnabled }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        hadControllersAtViewDidLoad = navigationController != nil && tabBarController != nil
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard animationsEnabledAtViewWillAppear == nil else { return }
        animationsEnabledAtViewWillAppear = UIView.areAnimationsEnabled
        view.addSubview(box)
        UIView.animate(withDuration: 5) { self.box.alpha = 0.5 }
        animationKeysStartedInViewWillAppear = box.layer.animationKeys()?.count ?? 0
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        let action = whenAppeared
        whenAppeared = nil
        action?()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if animationsEnabledAtViewDidLayoutSubviews == nil { animationsEnabledAtViewDidLayoutSubviews = UIView.areAnimationsEnabled }
    }
}

/// [EN] Starts animations in its callbacks and keeps the animation keys each start left on the layer (issue #906).
/// [CN] 在回调中启动动画，并记录每次启动后图层上的动画键（issue #906）。
private final class CYLPushAnimatingPage: UIViewController {
    private(set) var animationKeys: [String: [String]] = [:]

    private func animate(_ site: String, _ start: (UIView) -> Void) {
        guard animationKeys[site] == nil else { return }
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        view.addSubview(box)
        start(box)
        animationKeys[site] = box.layer.animationKeys() ?? []
    }

    func fade(_ site: String) {
        animate(site) { box in UIView.animate(withDuration: 5) { box.alpha = 0.5 } }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        fade("viewDidLoad")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        fade("viewWillAppear")
        animate("repeat") { box in
            UIView.animate(withDuration: 5, delay: 0, options: [.repeat, .autoreverse], animations: { box.alpha = 0.5 })
        }
        animate("property animator") { box in
            UIViewPropertyAnimator(duration: 5, curve: .linear) { box.alpha = 0.5 }.startAnimation()
        }
        animate("CABasicAnimation") { box in
            let animation = CABasicAnimation(keyPath: "opacity")
            animation.toValue = 0.5
            animation.duration = 5
            box.layer.add(animation, forKey: "explicit")
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        fade("viewDidAppear")
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        fade("viewWillDisappear")
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        fade("viewDidDisappear")
    }
}

private final class CYLPushAnimatingDelegate: NSObject, UINavigationControllerDelegate {
    func navigationController(_ navigationController: UINavigationController, willShow viewController: UIViewController, animated: Bool) {
        (viewController as? CYLPushAnimatingPage)?.fade("willShow")
    }

    func navigationController(_ navigationController: UINavigationController, didShow viewController: UIViewController, animated: Bool) {
        (viewController as? CYLPushAnimatingPage)?.fade("didShow")
    }
}

/**
 [EN] Issue #906: when a push is not animated and hides the tab bar, UIKit can grow the page on screen from the top left corner,
      unless the push runs with animations disabled. These tests pin what prevents it (animations off while UIKit adds the page, and
      no animation started in the callbacks of such a page); `CYLBaseNavigationPushLayoutTests` samples the size on screen. Outside
      such a change, a push keeps animations enabled. The tests of the change itself skip below iOS 27.
 [CN] Issue #906：当 push 不带动画且会隐藏 TabBar 时，UIKit 可能让页面在屏幕上从左上角放大，除非 push 在禁用动画的状态下执行。
      这里固定的是阻止放大的条件（UIKit 添加页面时动画处于关闭状态，这类页面的回调中启动的动画不会执行）；屏幕上的尺寸由
      `CYLBaseNavigationPushLayoutTests` 采样。在这样的变化之外，push 保持动画开启。针对该变化本身的测试在 iOS 27 以下跳过。
 */
@MainActor
final class CYLNonAnimatedPushTests: XCTestCase {

    /// [EN] The growth was measured from iOS 27.0, and the library changes nothing below it.
    /// [CN] 放大现象从 iOS 27.0 起测到，本库在更低版本上不做任何改变。
    private func skipBelowIOS27() throws {
        if #available(iOS 27.0, *) { return }
        throw XCTSkip("the push is unchanged below iOS 27")
    }

    private func spin(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func makeTabBarController(with navigation: UINavigationController,
                                      second: UIViewController? = nil) -> CYLTabBarController {
        CYLTabBarController(viewControllers: [navigation, second ?? UIViewController()],
                            tabBarItemsAttributes: [[cylTabBarItemTitle: "First"], [cylTabBarItemTitle: "Second"]],
                            styleType: .default, context: "push-\(UUID().uuidString)")
    }

    private func show(_ root: UIViewController, _ body: () -> Void) {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = root
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        spin(0.5)
        body()
    }

    private func withTabbedNavigation(_ body: (CYLTabBarController, CYLBaseNavigationController) -> Void) {
        let navigation = CYLBaseNavigationController(rootViewController: UIViewController())
        let controller = makeTabBarController(with: navigation)
        show(controller) { body(controller, navigation) }
    }

    @discardableResult
    private func push(_ navigation: UINavigationController, animated: Bool) -> CYLPushRecordingPage {
        let page = CYLPushRecordingPage(style: .insetGrouped)
        navigation.pushViewController(page, animated: animated)
        XCTAssertTrue(UIView.areAnimationsEnabled, "the push restores animations")
        spin(1)
        return page
    }

    func testNonAnimatedPushThatHidesTheTabBarRunsATablePageWithoutAnimations() throws {
        try skipBelowIOS27()
        withTabbedNavigation { _, navigation in
            let page = push(navigation, animated: false)
            XCTAssertEqual(page.animationsEnabledWhenAdded, false)
            XCTAssertEqual(page.animationsEnabledAtViewWillAppear, false)
            XCTAssertEqual(page.animationsEnabledAtViewDidLayoutSubviews, false)
        }
    }

    /// [EN] An animation started in `viewWillAppear` of such a page does not run. [CN] 这类页面在 `viewWillAppear` 中启动的动画不会执行。
    func testAnimationStartedWhileSuchAPageAppearsDoesNotRun() throws {
        try skipBelowIOS27()
        withTabbedNavigation { _, navigation in
            XCTAssertEqual(push(navigation, animated: false).animationKeysStartedInViewWillAppear, 0)
        }
    }

    func testNonAnimatedPushBelowIOS27KeepsAnimations() throws {
        if #available(iOS 27.0, *) { throw XCTSkip("from iOS 27 this push runs without animations") }
        withTabbedNavigation { _, navigation in
            XCTAssertEqual(push(navigation, animated: false).animationsEnabledWhenAdded, true)
        }
    }

    /// [EN] The second tab's page is not in a window yet. [CN] 第二个 Tab 的页面尚未进入 window。
    func testNonAnimatedPushRightAfterSwitchingTabRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        let second = CYLBaseNavigationController(rootViewController: UIViewController())
        let controller = makeTabBarController(with: CYLBaseNavigationController(rootViewController: UIViewController()),
                                              second: second)
        show(controller) {
            controller.selectedIndex = 1
            XCTAssertNil(second.topViewController?.viewIfLoaded?.window)
            XCTAssertEqual(push(second, animated: false).animationsEnabledWhenAdded, false)
        }
    }

    private func setStack(_ navigation: UINavigationController, hidingTheBar: Bool) -> CYLPushRecordingPage {
        let page = CYLPushRecordingPage(style: .insetGrouped)
        page.hidesBottomBarWhenPushed = hidingTheBar
        navigation.setViewControllers([navigation.viewControllers[0], page], animated: false)
        XCTAssertTrue(UIView.areAnimationsEnabled, "the call restores animations")
        spin(1)
        return page
    }

    /// [EN] A deep link: the app sets the flag itself. [CN] 深链接场景：App 自行设置该属性。
    func testNonAnimatedSetViewControllersThatHidesTheTabBarRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        withTabbedNavigation { _, navigation in
            XCTAssertEqual(setStack(navigation, hidingTheBar: true).animationsEnabledWhenAdded, false)
        }
    }

    /// [EN] Without `CYLBaseNavigationController`: the app wraps its own push, from a page of the stack.
    /// [CN] 不使用 `CYLBaseNavigationController`：App 在栈中的页面上包裹自己的 push。
    func testStackChangeOfAPlainNavigationControllerRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        let navigation = UINavigationController(rootViewController: UIViewController())
        let controller = makeTabBarController(with: navigation)
        show(controller) {
            let page = CYLPushRecordingPage(style: .insetGrouped)
            page.hidesBottomBarWhenPushed = true
            navigation.viewControllers[0].cylPerformStackChange(showing: page, animated: false) {
                navigation.pushViewController(page, animated: false)
            }
            XCTAssertTrue(UIView.areAnimationsEnabled, "the call restores animations")
            spin(1)
            XCTAssertEqual(page.animationsEnabledWhenAdded, false)
        }
    }

    /// [EN] The same for `setViewControllers`, called on the navigation controller itself.
    /// [CN] `setViewControllers` 同样如此，这次在导航控制器自身上调用。
    func testStackChangeSettingAPlainStackRunsWithoutAnimations() throws {
        try skipBelowIOS27()
        let navigation = UINavigationController(rootViewController: UIViewController())
        let controller = makeTabBarController(with: navigation)
        show(controller) {
            let page = CYLPushRecordingPage(style: .insetGrouped)
            page.hidesBottomBarWhenPushed = true
            navigation.cylPerformStackChange(showing: page, animated: false) {
                navigation.setViewControllers([navigation.viewControllers[0], page], animated: false)
            }
            XCTAssertTrue(UIView.areAnimationsEnabled, "the call restores animations")
            spin(1)
            XCTAssertEqual(page.animationsEnabledWhenAdded, false)
        }
    }

    /// [EN] Pins a known gap, not a requirement: the library sets the flag only after the call, so this call is not covered.
    /// [CN] 固定一个已知缺口而非需求：本库在调用之后才设置该属性，因此本调用未覆盖。
    func testKnownGapSetViewControllersWithoutTheAppsFlagIsNotCovered() {
        withTabbedNavigation { _, navigation in
            XCTAssertEqual(setStack(navigation, hidingTheBar: false).animationsEnabledWhenAdded, true)
        }
    }

    @MainActor
    private struct NestedPush {
        let nested = CYLPushRecordingPage(style: .insetGrouped)
        var enabledBefore: Bool?
        var enabledAfterwards: Bool?
    }

    /// [EN] Pushes a page without animation that pushes another one with animation once it has appeared.
    /// [CN] 不带动画 push 一个页面，它出现后再带动画 push 另一个页面。
    private func pushTwoNested(_ navigation: UINavigationController) -> NestedPush {
        var result = NestedPush()
        let page = CYLPushRecordingPage(style: .insetGrouped)
        page.whenAppeared = { [weak navigation] in
            result.enabledBefore = UIView.areAnimationsEnabled
            navigation?.pushViewController(result.nested, animated: true)
            result.enabledAfterwards = UIView.areAnimationsEnabled
        }
        navigation.pushViewController(page, animated: false)
        spin(1)
        return result
    }

    /// [EN] With animations turned back on for it, the nested page grows from the top left corner as well (measured on 27.2).
    /// [CN] 若为它重新开启动画，嵌套页面同样从左上角放大（27.2 实测）。
    func testAnimatedPushMadeInsideSuchAPushAppliesAtOnce() throws {
        try skipBelowIOS27()
        withTabbedNavigation { _, navigation in
            let result = pushTwoNested(navigation)
            XCTAssertEqual(result.enabledBefore, false, "made while the library has animations off")
            XCTAssertEqual(result.nested.animationsEnabledWhenAdded, false)
            XCTAssertEqual(result.enabledAfterwards, false, "the method never turns animations on")
            XCTAssertTrue(UIView.areAnimationsEnabled)
        }
    }

    /// [EN] Each callback the documents name: no `UIView` animation starts there during such a push. An explicit
    ///      `CABasicAnimation`, and an animation already running on another view, stay.
    /// [CN] 文档列出的每个回调：在这样的 push 中不会启动 `UIView` 动画；显式的 `CABasicAnimation` 与其他视图上已在运行的动画保留。
    func testAnimationsStartedInEachCallbackOfSuchAPushApplyAtOnce() throws {
        try skipBelowIOS27()
        let root = CYLPushAnimatingPage()
        let navigation = CYLBaseNavigationController(rootViewController: root)
        let delegate = CYLPushAnimatingDelegate()
        let controller = makeTabBarController(with: navigation)
        show(controller) {
            navigation.delegate = delegate
            let other = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
            controller.view.addSubview(other)
            UIView.animate(withDuration: 30) { other.alpha = 0.5 }
            XCTAssertFalse((other.layer.animationKeys() ?? []).isEmpty, "running before the push")
            let page = CYLPushAnimatingPage()
            navigation.pushViewController(page, animated: false)
            spin(1)
            XCTAssertFalse((other.layer.animationKeys() ?? []).isEmpty, "still running after the push")
            for site in ["viewDidLoad", "viewWillAppear", "viewDidAppear", "willShow", "didShow", "repeat", "property animator"] {
                XCTAssertEqual(page.animationKeys[site], [], site)
            }
            XCTAssertEqual(page.animationKeys["CABasicAnimation"], ["explicit"])
            for site in ["viewWillDisappear", "viewDidDisappear"] {
                XCTAssertEqual(root.animationKeys[site], [], site)
            }
        }
    }

    /// [EN] Animations are off before the outer call; the change runs as it is, and they stay off.
    /// [CN] 外层调用前动画已关闭；变化原样执行，动画保持关闭。
    func testPushMadeWhileTheAppHasAnimationsOffRunsAsItIs() {
        withTabbedNavigation { _, navigation in
            UIView.setAnimationsEnabled(false)
            defer { UIView.setAnimationsEnabled(true) }
            let result = pushTwoNested(navigation)
            XCTAssertEqual(result.nested.animationsEnabledWhenAdded, false)
            XCTAssertFalse(UIView.areAnimationsEnabled)
        }
    }

    func testViewDidLoadOfSuchAPushHasBothControllers() {
        withTabbedNavigation { _, navigation in
            XCTAssertEqual(push(navigation, animated: false).hadControllersAtViewDidLoad, true)
        }
    }

    func testAnimatedPushKeepsAnimations() {
        withTabbedNavigation { _, navigation in
            let page = push(navigation, animated: true)
            XCTAssertEqual(page.animationsEnabledWhenAdded, true)
            XCTAssertGreaterThan(page.animationKeysStartedInViewWillAppear ?? 0, 0)
        }
    }

    /// [EN] The page does not hide the bar (a deeper one), and the bar is visible. [CN] 页面不隐藏 TabBar（更深层页面），且 TabBar 可见。
    func testNonAnimatedPushThatDoesNotHideTheTabBarKeepsAnimations() {
        withTabbedNavigation { controller, navigation in
            push(navigation, animated: false)
            controller.tabBar.isHidden = false
            let page = push(navigation, animated: false)
            XCTAssertFalse(page.hidesBottomBarWhenPushed)
            XCTAssertEqual(page.animationsEnabledWhenAdded, true)
        }
    }

    func testNonAnimatedPushWithTheTabBarAlreadyHiddenKeepsAnimations() {
        withTabbedNavigation { controller, navigation in
            controller.tabBar.isHidden = true
            let page = push(navigation, animated: false)
            XCTAssertTrue(page.hidesBottomBarWhenPushed)
            XCTAssertEqual(page.animationsEnabledWhenAdded, true)
        }
    }

    /// [EN] The bar hidden by UIKit's own call, which the library's `cyl_setTabBarHidden:animated:` uses for the classic style and
    ///      Liquid Glass. UIKit sets `tabBar.isHidden` at once, so this passes with or without the fix; it pins that such a bar
    ///      is not treated as visible.
    /// [CN] 通过 UIKit 自身的调用隐藏 TabBar，本库的 `cyl_setTabBarHidden:animated:` 在经典样式与液态玻璃下即使用它。UIKit 立即设置
    ///      `tabBar.isHidden`，因此无论有无修复本测试都通过；它固定的是这样的 TabBar 不会被当作可见。
    func testNonAnimatedPushAfterTheTabBarWasHiddenByACallKeepsAnimations() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("the push is unchanged below iOS 27") }
        withTabbedNavigation { controller, navigation in
            controller.setTabBarHidden(true, animated: false)
            spin(0.5)
            let page = push(navigation, animated: false)
            XCTAssertTrue(page.hidesBottomBarWhenPushed)
            XCTAssertEqual(page.animationsEnabledWhenAdded, true)
        }
    }

    func testNonAnimatedPushWithoutATabBarControllerKeepsAnimations() {
        let navigation = CYLBaseNavigationController(rootViewController: UIViewController())
        show(navigation) {
            let page = push(navigation, animated: false)
            XCTAssertTrue(page.hidesBottomBarWhenPushed)
            XCTAssertEqual(page.animationsEnabledWhenAdded, true)
        }
    }

    func testNonAnimatedPushOutsideAWindowKeepsAnimations() {
        let navigation = CYLBaseNavigationController(rootViewController: UIViewController())
        let controller = makeTabBarController(with: navigation)
        controller.loadViewIfNeeded()
        navigation.topViewController?.loadViewIfNeeded()
        XCTAssertNil(navigation.topViewController?.view.window)
        XCTAssertNotNil(navigation.tabBarController)
        let page = push(navigation, animated: false)
        XCTAssertTrue(page.hidesBottomBarWhenPushed)
        XCTAssertEqual(page.animationsEnabledWhenAdded, true)
    }
}
