//
//  CYLTabSelectionSequenceTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import XCTest
import CYLTabBarController

/**
 [EN] The order of the selection while the user switches back and forth between two tabs, one of which needed login first: the
      controller's own path, and `CYLTabBarHostView` (React Native, Flutter) with an app that sets `selectedIndex` from
      `didSelectTab`.
 [CN] 用户在两个 Tab（其中一个先要求登录）之间来回切换时选中状态的顺序：控制器自身的路径，以及 App 根据 `didSelectTab` 设置
      `selectedIndex` 的 `CYLTabBarHostView`（React Native、Flutter）。
 */
final class CYLTabSelectionSequenceTests: XCTestCase {
    private var window: UIWindow?
    private var savedLoggedIn = false
    private let loggedInKey = "CYLTabBarControllerLoggedIn"

    override func setUp() {
        super.setUp()
        savedLoggedIn = UserDefaults.standard.bool(forKey: loggedInKey)
        UserDefaults.standard.set(false, forKey: loggedInKey)
    }

    override func tearDown() {
        CYLUtils.liquidGlassActiveOverride = nil
        UserDefaults.standard.set(savedLoggedIn, forKey: loggedInKey)
        window?.isHidden = true
        window = nil
        super.tearDown()
    }

    private func spin(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func show(_ root: UIViewController) {
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window?.rootViewController = root
        window?.makeKeyAndVisible()
    }

    private var attributes: [[String: Any]] {
        let icon = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
        return ["home", "city", "message"].map {
            [cylTabBarItemTitle: $0, cylTabBarItemIdentifier: $0, cylTabBarItemImage: icon]
        }
    }

    /// [EN] One tap as UIKit runs it; the classic tab bar also runs the button's action. [CN] 按系统顺序执行一次点击；经典 TabBar 还会执行按钮事件。
    private func tap(_ controller: CYLTabBarController, _ index: Int) {
        guard let page = controller.viewControllers?[index] else { return XCTFail("no page \(index)") }
        let button = page.cyl_tabButton
        guard controller.delegate?.tabBarController?(controller, shouldSelect: page) ?? true else { return }
        controller.selectedViewController = page
        controller.delegate?.tabBarController?(controller, didSelect: page)
        if !CYLUtils.isLiquidGlassActive(), let button {
            controller.tabChanged(to: button)
        }
    }

    /// [EN] The indexes of the tab buttons drawn selected. [CN] 显示为选中的 Tab 按钮下标。
    private func highlighted(_ controller: CYLTabBarController) -> [Int] {
        (controller.tabBar.cylVisibleControls() ?? []).enumerated().filter { $0.element.isSelected }.map { $0.offset }
    }

    func testSwitchingBetweenTwoTabsAfterLoginNeverShowsThePreviousOne() {
        let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController(), UIViewController()],
                                             tabBarItemsAttributes: attributes)
        // [EN] As the Objective-C example: the controller is its own delegate. [CN] 与 Objective-C 示例相同：控制器是自己的代理。
        controller.delegate = controller
        controller.cyl_loginRequiredTabBarItemIdentifiers = ["message"]
        var complete: CYLTabBarLoginCompletion?
        controller.cyl_loginHandler = { _, _, completion in complete = completion }
        show(controller)
        controller.view.layoutIfNeeded()
        spin(0.3)

        tap(controller, 2)
        XCTAssertEqual(controller.selectedIndex, 0, "refused until login")
        complete?(true)
        spin(0.1)
        XCTAssertEqual(controller.selectedIndex, 2, "selected by the login")

        for gap in [0, 0.001, 0.2] {
            for number in 0..<20 {
                let target = number % 2 == 0 ? 1 : 2
                tap(controller, target)
                XCTAssertEqual(controller.selectedIndex, target, "tap \(number), gap \(gap)")
                XCTAssertEqual(highlighted(controller), [target], "tap \(number), gap \(gap)")
                if gap > 0 {
                    spin(gap)
                    XCTAssertEqual(controller.selectedIndex, target, "after tap \(number), gap \(gap)")
                    XCTAssertEqual(highlighted(controller), [target], "after tap \(number), gap \(gap)")
                }
            }
        }
    }

    /**
     [EN] The login screen closes and the answer comes later (a network login): the test holds each completion and calls it when
          it chooses. A tab the user tapped meanwhile stays selected; of two logins, the newer tap's tab wins.
     [CN] 登录界面关闭后结果稍后才返回（网络登录）：测试持有每个 completion，在选定的时刻调用。用户在此期间点击的 Tab 保持选中；两次登录时
          以较新一次点击的 Tab 为准。
     */
    func testALateLoginAnswerDoesNotReplaceANewerTap() {
        let controller = CYLTabBarController(viewControllers: (0..<4).map { _ in UIViewController() },
                                             tabBarItemsAttributes: attributes + [attributes[0]])
        controller.delegate = controller
        controller.cyl_loginRequiredBlock = { controller, page in (controller.viewControllers?.firstIndex(of: page) ?? 0) >= 2 }
        var completions: [CYLTabBarLoginCompletion] = []
        controller.cyl_loginHandler = { _, _, completion in completions.append(completion) }
        show(controller)
        controller.view.layoutIfNeeded()
        spin(0.3)
        var seen: [Int] = []
        func record() {
            spin(0.05)
            seen.append(controller.selectedIndex)
            XCTAssertEqual(highlighted(controller), [controller.selectedIndex])
        }

        // [EN] Tab 2 asks for login, then the user taps tab 1 before the answer. [CN] Tab 2 要求登录，结果返回前用户点击了 Tab 1。
        tap(controller, 2)
        record()
        tap(controller, 1)
        record()
        completions[0](true)
        record()
        XCTAssertEqual(seen, [0, 1, 1])
        XCTAssertTrue(controller.cyl_loggedIn, "the login itself still counts")

        // [EN] The same, going back to the first tab before the answer. [CN] 同上，但结果返回前回到了第一个 Tab。
        controller.cyl_loggedIn = false
        controller.selectedIndex = 0
        completions = []
        seen = []
        tap(controller, 2)
        record()
        tap(controller, 1)
        record()
        tap(controller, 0)
        record()
        completions[0](true)
        record()
        XCTAssertEqual(seen, [0, 1, 0, 0])

        // [EN] Two logins, answered out of order and in order: the newer tap's tab. [CN] 两次登录，乱序与按序返回：都以较新点击的 Tab 为准。
        for order in [[1, 0], [0, 1]] {
            controller.cyl_loggedIn = false
            completions = []
            seen = []
            tap(controller, 2)
            record()
            tap(controller, 3)
            record()
            completions[order[0]](true)
            record()
            completions[order[1]](true)
            record()
            XCTAssertEqual(seen, order == [1, 0] ? [0, 0, 3, 3] : [0, 0, 0, 3], "answers \(order)")
            controller.selectedIndex = 0
        }

        // [EN] Tapped again while waiting: an app that answers only the first request still gets the tab.
        // [CN] 等待期间再次点击同一 Tab：只回应第一次请求的 App 仍能选中该 Tab。
        controller.cyl_loggedIn = false
        completions = []
        tap(controller, 2)
        spin(0.05)
        tap(controller, 2)
        spin(0.05)
        completions[0](true)
        spin(0.05)
        XCTAssertEqual(controller.selectedIndex, 2)
    }

    private func hostView(styleType: String) throws -> CYLTabBarHostView {
        let root = UIViewController()
        show(root)
        let view = CYLTabBarHostView(frame: CGRect(x: 0, y: 744, width: 390, height: 100))
        root.view.addSubview(view)
        view.loggedIn = true
        view.configuration = [cylTabBarControllerTabBarItemsAttributes: attributes,
                              cylTabBarControllerStyleType: styleType]
        for _ in 0..<300 where view.tabBarController == nil {
            view.layoutIfNeeded()
            spin(0.1)
        }
        let controller = try XCTUnwrap(view.tabBarController)
        controller.view.layoutIfNeeded()
        spin(0.3)
        return view
    }

    func testTheHostViewDoesNotReportATabTheAppSetsAsATap() throws {
        for (glass, style) in [(false, "default"), (true, "liquidGlass"), (false, "flatDesign"), (true, "flatDesign")] {
            CYLUtils.liquidGlassActiveOverride = glass
            let view = try hostView(styleType: style)
            var reported: [Int] = []
            view.didSelectTab = { index, _ in reported.append(index) }
            for index in [2, 1, 0] {
                view.selectedIndex = index
                spin(0.1)
                XCTAssertEqual(view.tabBarController?.selectedIndex, index, "\(style), glass \(glass)")
            }
            XCTAssertEqual(reported, [], "\(style), glass \(glass)")
            view.removeFromSuperview()
            window?.isHidden = true
        }
    }

    /// [EN] Two taps before the app answers the first one: the app's late answers must not start an endless back and forth.
    /// [CN] App 回应第一次点击之前又点击了一次：App 迟到的回应不能引发无休止的来回切换。
    func testAnAppThatAnswersLateEndsOnTheLastTappedTab() throws {
        // [EN] Only Liquid Glass reported a tab selected in code. [CN] 只有液态玻璃会上报代码选中的 Tab。
        CYLUtils.liquidGlassActiveOverride = true
        let view = try hostView(styleType: "liquidGlass")
        let controller = try XCTUnwrap(view.tabBarController)
        var reported: [Int] = []
        view.didSelectTab = { index, _ in reported.append(index) }
        tap(controller, 1)
        tap(controller, 2)
        var appIndex = 0
        var answered = 0
        while answered < reported.count && answered < 20 {
            let next = reported[answered]
            answered += 1
            if next != appIndex {
                appIndex = next
                view.selectedIndex = next
            }
            spin(0.02)
        }
        XCTAssertEqual(reported, [1, 2], "only the two taps")
        XCTAssertEqual(controller.selectedIndex, 2)
    }

    /// [EN] A host view on Liquid Glass (the path that reports in unit tests) and the reports it sends, with their tap numbers.
    /// [CN] 液态玻璃下的宿主视图（单元测试中会上报的路径）及其上报内容与点击序号。
    private func reportingHost() throws -> (CYLTabBarHostView, CYLTabBarController, () -> [[Int]]) {
        CYLUtils.liquidGlassActiveOverride = true
        let view = try hostView(styleType: "liquidGlass")
        let controller = try XCTUnwrap(view.tabBarController)
        var reported: [[Int]] = []
        view.didSelectTab = { [weak view] index, _ in reported.append([index, view?.tapNumber ?? -1]) }
        return (view, controller, { reported })
    }

    /// [EN] The app's answer arriving: the tap number first, then the index, as the bridges set them.
    /// [CN] App 的回应到达：与桥接层一样先设置点击序号，再设置下标。
    private func answer(_ view: CYLTabBarHostView, _ index: Int, tap number: Int) {
        view.answeredTapNumber = number
        view.selectedIndex = index
        spin(0.02)
    }

    private func assertShown(_ controller: CYLTabBarController, _ index: Int, _ message: String,
                             file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(controller.selectedIndex, index, message, file: file, line: line)
        XCTAssertEqual(highlighted(controller), [index], message, file: file, line: line)
    }

    func testTheHostViewNumbersEveryTapItReports() throws {
        let (view, controller, reports) = try reportingHost()
        XCTAssertEqual(view.tapNumber, 0, "no tap yet")
        XCTAssertEqual(view.answeredTapNumber, 0)
        tap(controller, 1)
        tap(controller, 2)
        XCTAssertEqual(reports(), [[1, 1], [2, 2]])
        // [EN] What the app or the library selects is not a tap. [CN] App 或本库的选中不是点击。
        view.selectedIndex = 0
        view.loggedIn = false
        view.loggedIn = true
        spin(0.05)
        XCTAssertEqual(view.tapNumber, 2)
        // [EN] A logout that leaves a tab needing login is reported once, with a number. [CN] 退出登录离开需要登录的 Tab：带编号上报一次。
        controller.cyl_loginRequiredTabBarItemIdentifiers = ["city"]
        view.selectedIndex = 1
        spin(0.05)
        view.loggedIn = false
        spin(0.05)
        XCTAssertEqual(reports(), [[1, 1], [2, 2], [0, 3]])
        assertShown(controller, 0, "after the logout")
    }

    func testAnAnswerForAnOlderTapIsNotApplied() throws {
        let (view, controller, reports) = try reportingHost()
        tap(controller, 1)
        tap(controller, 2)
        answer(view, 1, tap: 1)
        assertShown(controller, 2, "the late answer for tap 1")
        XCTAssertEqual(view.answeredTapNumber, 0, "used once")
        answer(view, 2, tap: 2)
        assertShown(controller, 2, "the answer for tap 2")
        // [EN] Out of order: the newer answer first. [CN] 乱序：较新的回应先到。
        tap(controller, 1)
        tap(controller, 0)
        answer(view, 0, tap: 4)
        assertShown(controller, 0, "the answer for tap 4")
        answer(view, 1, tap: 3)
        assertShown(controller, 0, "the late answer for tap 3")
        XCTAssertEqual(reports(), [[1, 1], [2, 2], [1, 3], [0, 4]], "answers are not reported")
    }

    func testTheAppsOwnChoiceIsAlwaysApplied() throws {
        let (view, controller, _) = try reportingHost()
        tap(controller, 1)
        tap(controller, 2)
        answer(view, 0, tap: 0)
        assertShown(controller, 0, "answeredTapNumber 0")
        tap(controller, 1)
        answer(view, 2, tap: 0)
        assertShown(controller, 2, "answeredTapNumber 0 again")
    }

    /// [EN] A re-render between a tap and its answer sends the old index and the old number again.
    /// [CN] 点击与其回应之间的重新渲染会再次发送旧下标与旧序号。
    func testARerenderWithTheOldIndexDoesNotMoveTheSelectionBack() throws {
        let (view, controller, _) = try reportingHost()
        tap(controller, 1)
        answer(view, 1, tap: 1)
        tap(controller, 2)
        answer(view, 1, tap: 1)
        assertShown(controller, 2, "re-render before the answer")
        XCTAssertEqual(view.selectedIndex, 2, "the host stays on the newest tap")
        // [EN] A later login state change applies the newest tap, not the older answer. [CN] 之后的登录状态变化应用最新点击，而非旧回应。
        view.loggedIn = false
        view.loggedIn = true
        spin(0.05)
        assertShown(controller, 2, "after the login state changed")
    }


    /// [EN] A tap on a FlatDesign tab button: the actions it registered for `.touchUpInside` (`sendActions` can do nothing in tests).
    /// [CN] 点击扁平样式的 Tab 按钮：执行其为 `.touchUpInside` 注册的动作（测试中 `sendActions` 可能什么也不做）。
    private func press(_ button: UIControl) {
        for target in button.allTargets {
            for action in button.actions(forTarget: target, forControlEvent: .touchUpInside) ?? [] {
                _ = (target as AnyObject).perform(Selector(action), with: button)
            }
        }
        spin(0.1)
    }

    /// [EN] The FlatDesign tab buttons, leading first. [CN] 扁平样式的 Tab 按钮，从前到后。
    private func flatDesignButtons(in view: UIView) throws -> [UIControl] {
        let buttonClass: AnyClass = try XCTUnwrap(NSClassFromString("CYLFlatDesignTabBarButton"))
        func find(_ view: UIView) -> [UIControl] {
            if view.isKind(of: buttonClass), let button = view as? UIControl { return [button] }
            return view.subviews.flatMap(find)
        }
        return find(view).sorted { $0.convert($0.bounds, to: nil).minX < $1.convert($1.bounds, to: nil).minX }
    }

    /// [EN] A new tab bar controller of the host view, once it is built. [CN] 宿主视图新建的 TabBarController（创建完成后）。
    private func rebuilt(_ view: CYLTabBarHostView, after old: CYLTabBarController) throws -> CYLTabBarController {
        for _ in 0..<300 where view.tabBarController == nil || view.tabBarController === old {
            view.layoutIfNeeded()
            spin(0.1)
        }
        let controller = try XCTUnwrap(view.tabBarController)
        XCTAssertFalse(controller === old)
        controller.view.layoutIfNeeded()
        spin(0.3)
        return controller
    }

    /// [EN] FlatDesign reports a tap before the selection changes: the report and the kept index are the tapped tab's.
    /// [CN] 扁平样式在选中变化之前上报点击：上报与保存的下标都是被点击的 Tab。
    func testAFlatDesignTapReportsTheTappedTab() throws {
        for glass in [false, true] {
            CYLUtils.liquidGlassActiveOverride = glass
            let view = try hostView(styleType: "flatDesign")
            let controller = try XCTUnwrap(view.tabBarController)
            var reported: [[Int]] = []
            view.didSelectTab = { [weak view] index, _ in reported.append([index, view?.tapNumber ?? -1]) }
            let buttons = try flatDesignButtons(in: controller.view)
            XCTAssertEqual(buttons.count, 3, "glass \(glass)")
            press(buttons[1])
            XCTAssertEqual(reported, [[1, 1]], "glass \(glass)")
            XCTAssertEqual(view.selectedIndex, 1, "the host keeps the tapped tab, glass \(glass)")
            XCTAssertEqual(controller.selectedIndex, 1, "glass \(glass)")
            view.loggedIn = false
            view.loggedIn = true
            spin(0.05)
            XCTAssertEqual(controller.selectedIndex, 1, "after the login state changed, glass \(glass)")
            let same = view.configuration
            view.configuration = same
            let next = try rebuilt(view, after: controller)
            XCTAssertEqual(next.selectedIndex, 1, "after a rebuild, glass \(glass)")
            window?.isHidden = true
        }
    }

    /// [EN] As React Native recycles the view: without a configuration the host starts a new life, so the number an app kept from
    ///      before does not drop its first `selectedIndex`.
    /// [CN] 如同 React Native 回收视图：没有配置后宿主开始新的生命周期，App 之前保留的编号不会使第一次 `selectedIndex` 被丢弃。
    func testRemovingTheConfigurationStartsTheNumberingAgain() throws {
        let (view, controller, reports) = try reportingHost()
        tap(controller, 1)
        tap(controller, 2)
        let configuration = view.configuration
        view.configuration = nil
        XCTAssertEqual(view.tapNumber, 0, "a new life")
        XCTAssertEqual(view.selectedIndex, -1, "a new life has no remembered tab")
        view.selectedIndex = -1
        view.configuration = configuration
        answer(view, 1, tap: 1)
        XCTAssertEqual(view.selectedIndex, 1, "the kept state of the app")
        let next = try rebuilt(view, after: controller)
        assertShown(next, 1, "after the remount")
        tap(next, 2)
        XCTAssertEqual(reports(), [[1, 1], [2, 2], [2, 1]])
    }

    /// [EN] A tap on a tab that needs login gets no number; the host does not select it by itself after the login, and keeps a
    ///      newer tap; what the app selects then is applied. [CN] 点击需要登录的 Tab 不编号；登录后宿主不会自行选中它，保留更新的点击；
    ///      此时 App 选择的 Tab 生效。
    func testAfterALoginTheHostKeepsANewerTapAndAppliesTheAppsChoice() throws {
        let (view, controller, _) = try reportingHost()
        view.loggedIn = false
        controller.cyl_loginRequiredTabBarItemIdentifiers = ["message"]
        var asked: [Int] = []
        view.didRequestLogin = { index, _, _ in asked.append(index) }
        view.selectedIndex = 2
        tap(controller, 2)
        XCTAssertEqual(asked, [2])
        XCTAssertEqual(view.tapNumber, 0, "no number for a tap that only asks for a login")
        tap(controller, 1)
        view.loggedIn = true
        spin(0.05)
        assertShown(controller, 1, "the newer tap stays after the login")
        answer(view, 2, tap: 0)
        assertShown(controller, 2, "the app's own choice after the login")
    }
}
