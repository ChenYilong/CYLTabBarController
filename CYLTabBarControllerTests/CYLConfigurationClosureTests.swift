//
//  CYLConfigurationClosureTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import XCTest
@testable import CYLTabBarController

/// [EN] A page resolver and a plus button action written in Swift, in the configuration dictionary. A plain closure is not an
///      `NSBlock` when held as `Any` on any iOS version, so those tests fail without the conversion everywhere; a
///      `@convention(block)` closure is one on iOS 26, so those tests can only fail on an older system (iOS 17.5).
/// [CN] 配置字典中用 Swift 编写的页面解析器与 PlusButton 回调。以 `Any` 保存的普通闭包在任何 iOS 版本上都不是 `NSBlock`，因此没有转换时
///      这些测试在任何系统上都失败；`@convention(block)` 闭包在 iOS 26 上是 `NSBlock`，对应测试只在更早的系统（iOS 17.5）上会失败。
final class CYLConfigurationClosureTests: XCTestCase {

    private typealias PageBlock = @convention(block) (String, [String: Any]) -> UIViewController?
    private typealias ActionBlock = @convention(block) (CYLPlusButton) -> Void

    private let context = UUID().uuidString

    override func tearDown() {
        CYLPlusButton.remove(forTabBarContext: context)
        super.tearDown()
    }

    private func configuration(resolver: Any) -> [String: Any] {
        [cylTabBarControllerContext: context,
         cylTabBarControllerTabBarItemsAttributes: [[cylTabBarItemTitle: "A", cylTabBarItemPageIdentifier: "a"],
                                                    [cylTabBarItemTitle: "B", cylTabBarItemPageIdentifier: "b"]],
         cylTabBarControllerPageResolver: resolver,
         cylTabBarControllerPageLookupOrder: [cylTabBarPageSourceResolver]]
    }

    private func assertPagesComeFrom(_ resolver: Any, _ pages: [UIViewController], line: UInt = #line) {
        let controller = CYLTabBarController(configuration: configuration(resolver: resolver))
        let shown = (controller.viewControllers ?? []).map { $0.cylGetViewControllerInsteadOfNavigation() }
        XCTAssertEqual(shown, pages, line: line)
    }

    func testAPageResolverThatIsASwiftClosureBuildsItsPages() throws {
        let pages = ["a": UIViewController(), "b": UIViewController()]
        let resolver: CYLTabBarPageProvider = { identifier, _ in pages[identifier] }
        assertPagesComeFrom(resolver, [try XCTUnwrap(pages["a"]), try XCTUnwrap(pages["b"])])
    }

    func testAPageResolverThatIsASwiftBlockBuildsItsPages() throws {
        let pages = ["a": UIViewController(), "b": UIViewController()]
        let resolver: PageBlock = { identifier, _ in pages[identifier] }
        assertPagesComeFrom(resolver, [try XCTUnwrap(pages["a"]), try XCTUnwrap(pages["b"])])
    }

    private func assertATapRuns(_ action: Any, taps: () -> Int, line: UInt = #line) throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24)).image { $0.fill(CGRect(x: 0, y: 0, width: 24, height: 24)) }
        let resolver: PageBlock = { _, _ in UIViewController() }
        var configuration = configuration(resolver: resolver)
        configuration[cylTabBarControllerPlusButton] = [cylTabBarItemTitle: "Post", cylTabBarItemImage: image]
        configuration[cylTabBarControllerPlusButtonAction] = action
        let controller = CYLTabBarController(configuration: configuration)
        XCTAssertNotNil(controller.viewControllers, line: line)
        let plusButton = try XCTUnwrap(CYLPlusButton(forTabBarContext: context), line: line)
        // [EN] What a reported tap runs. [CN] 上报点击时执行的内容。
        plusButton.perform(NSSelectorFromString("cyl_configurationPlusButtonTapped"))
        XCTAssertEqual(taps(), 1, line: line)
    }

    func testAPlusButtonActionThatIsASwiftClosureRunsOnATap() throws {
        var taps = 0
        let action: (CYLPlusButton) -> Void = { _ in taps += 1 }
        try assertATapRuns(action, taps: { taps })
    }

    func testAPlusButtonActionThatIsASwiftBlockRunsOnATap() throws {
        var taps = 0
        let action: ActionBlock = { _ in taps += 1 }
        try assertATapRuns(action, taps: { taps })
    }

    func testSwiftClosuresAreNormalizedToObjectiveCBlocks() throws {
        let resolver: CYLTabBarPageProvider = { _, _ in nil }
        let action: (CYLPlusButton) -> Void = { _ in
            // [EN] Empty on purpose: the test checks that it becomes a block and never calls it.
            // [CN] 有意留空：本测试只检查它被转换为 block，不会调用它。
        }
        var configuration = configuration(resolver: resolver)
        configuration[cylTabBarControllerPlusButtonAction] = action
        let normalized = CYLTabBarController.cyl_normalizedConfiguration(configuration)
        let blockClass: AnyClass = try XCTUnwrap(NSClassFromString("NSBlock"))
        for key in [cylTabBarControllerPageResolver, cylTabBarControllerPlusButtonAction] {
            let value = try XCTUnwrap(normalized[key], key)
            XCTAssertTrue((value as AnyObject).isKind(of: blockClass), key)
        }
    }
}
