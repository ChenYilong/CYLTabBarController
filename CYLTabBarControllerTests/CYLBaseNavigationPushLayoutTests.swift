//
//  CYLBaseNavigationPushLayoutTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import XCTest
import UIKit
import CYLTabBarController

/// [EN] Records every layout height, including while Core Animation would still be interpolating.
/// [CN] 记录每一次布局高度，包括 Core Animation 本会插值的过程。
private final class CYLFrameRecordingViewController: UIViewController {
    private(set) var layoutHeights: [CGFloat] = []

    override func loadView() {
        view = UIView()
        view.backgroundColor = .orange
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutHeights.append(view.bounds.height)
    }
}

/**
 [EN] iOS 27+: a non-animated push with `hidesBottomBarWhenPushed` must land on the final frame without a visible grow
      from zero / tab-bar-inset size (docs/FAQ.md).
 [CN] iOS 27+：带 `hidesBottomBarWhenPushed` 的无动画 push 必须以最终 frame 呈现，不能从 0 / 扣除 TabBar 的尺寸可见地撑开
      （docs/FAQ.md）。
 */
@MainActor
final class CYLBaseNavigationPushLayoutTests: XCTestCase {

    private var window: UIWindow?

    override func tearDown() {
        window?.isHidden = true
        window = nil
        super.tearDown()
    }

    private func skipBelowIOS27() throws {
        if #available(iOS 27.0, *) { return }
        throw XCTSkip("the push is unchanged below iOS 27")
    }

    private func makeHostedNavigation() -> (CYLBaseNavigationController, CYLTabBarController) {
        let root = UIViewController()
        let navigation = CYLBaseNavigationController(rootViewController: root)
        let tabBarController = CYLTabBarController(
            viewControllers: [navigation, UIViewController()],
            tabBarItemsAttributes: [[cylTabBarItemTitle: "First"], [cylTabBarItemTitle: "Second"]]
        )
        let host = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        host.rootViewController = tabBarController
        host.makeKeyAndVisible()
        window = host
        tabBarController.view.setNeedsLayout()
        tabBarController.view.layoutIfNeeded()
        return (navigation, tabBarController)
    }

    func testNonAnimatedPushUsesFinalHeightImmediately() throws {
        try skipBelowIOS27()
        let (navigation, tabBarController) = makeHostedNavigation()
        let pushed = CYLFrameRecordingViewController()
        navigation.pushViewController(pushed, animated: false)

        let navHeight = navigation.view.bounds.height
        let tabBarHeight = tabBarController.tabBar.bounds.height
        XCTAssertGreaterThan(navHeight, 0)
        XCTAssertGreaterThan(tabBarHeight, 0)
        XCTAssertEqual(pushed.view.bounds.height, navHeight, accuracy: 1)
        XCTAssertTrue(pushed.hidesBottomBarWhenPushed)
        XCTAssertGreaterThan(pushed.view.bounds.height, navHeight - tabBarHeight + 1,
                             "must not remain at the tab-bar-inset intermediate height")
    }

    func testNonAnimatedPushPresentationLayerMatchesFinalHeight() throws {
        try skipBelowIOS27()
        let (navigation, _) = makeHostedNavigation()
        let pushed = CYLFrameRecordingViewController()
        navigation.pushViewController(pushed, animated: false)

        let navHeight = navigation.view.bounds.height
        let expectation = expectation(description: "presentation layer after deferred layout")
        // [EN] Mid-animation the presentation layer would sit between 0 and the final height.
        // [CN] 若仍在动画中，presentation layer 会落在 0 与最终高度之间。
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            let presentationHeight = pushed.view.layer.presentation()?.bounds.height ?? pushed.view.bounds.height
            XCTAssertEqual(presentationHeight, navHeight, accuracy: 1,
                           "presentation layer must already be at the final height (no grow animation)")
            XCTAssertEqual(pushed.view.bounds.height, navHeight, accuracy: 1)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 2)
    }
}
