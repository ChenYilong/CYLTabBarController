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
