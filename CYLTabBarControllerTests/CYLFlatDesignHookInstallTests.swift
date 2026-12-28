//
//  CYLFlatDesignHookInstallTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import XCTest
import CYLTabBarController

/**
 [EN] Issue 671: push and pop are hooked for the FlatDesign style only. The classic style, Liquid Glass and a FlatDesign tab bar
      created on its own leave UIKit's push and pop in place; a controller that uses the FlatDesign style hooks them.
      A hook cannot be undone in a process, so this test skips when an earlier test already installed it: run the class alone.
 [CN] Issue 671：只有扁平样式会 hook push 与 pop。经典样式、液态玻璃，以及单独创建的扁平 TabBar 都保留 UIKit 原有的 push 与 pop；
      使用扁平样式的控制器才会 hook。同一进程内 hook 无法撤销，因此之前的测试已经安装时本测试跳过：请单独运行本测试类。
 */
@MainActor
final class CYLFlatDesignHookInstallTests: XCTestCase {

    /// [EN] The binary image that holds the code at `pointer`. [CN] `pointer` 处代码所在的二进制镜像。
    private func image(at pointer: UnsafeRawPointer) -> String {
        var info = Dl_info()
        guard dladdr(pointer, &info) != 0, let name = info.dli_fname else { return "" }
        return String(cString: name)
    }

    /// [EN] The images of the code `pushViewController` and `popViewController` of UINavigationController run now.
    /// [CN] UINavigationController 的 `pushViewController` 与 `popViewController` 当前执行的代码所在的镜像。
    private func pushAndPopImages() -> [String] {
        [#selector(UINavigationController.pushViewController(_:animated:)),
         #selector(UINavigationController.popViewController(animated:))].map { selector in
            guard let method = class_getInstanceMethod(UINavigationController.self, selector) else { return "" }
            return image(at: UnsafeRawPointer(method_getImplementation(method)))
        }
    }

    /// [EN] Whether neither of them runs code of this library, so no hook of it is in place.
    /// [CN] 两者是否都没有执行本库的代码，即本库没有安装 hook。
    private func pushAndPopAreNotHooked() -> Bool {
        let library = image(at: UnsafeRawPointer(Unmanaged.passUnretained(CYLTabBarController.self as AnyObject).toOpaque()))
        XCTAssertFalse(library.isEmpty, "the image of the library is found")
        return !pushAndPopImages().contains(library)
    }

    /// [EN] Sets up a tab bar controller of `style` in a window, then pushes and pops in its first tab.
    /// [CN] 在窗口中创建 `style` 样式的 TabBarController，然后在第一个 Tab 中 push 再 pop。
    private func pushAndPop(style: CYLTabBarStyleType) {
        let icon = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
        let navigation = UINavigationController(rootViewController: UIViewController())
        let controller = CYLTabBarController(viewControllers: [navigation, UIViewController()],
                                             tabBarItemsAttributes: [[cylTabBarItemTitle: "A", cylTabBarItemImage: icon],
                                                                     [cylTabBarItemTitle: "B", cylTabBarItemImage: icon]],
                                             styleType: style, context: UUID().uuidString)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        navigation.pushViewController(UIViewController(), animated: false)
        XCTAssertEqual(navigation.viewControllers.count, 2)
        _ = navigation.popViewController(animated: false)
        XCTAssertEqual(navigation.viewControllers.count, 1)
        window.isHidden = true
    }

    func testPushAndPopAreHookedOnlyForTheFlatDesignStyle() throws {
        guard let flatTabBar = NSClassFromString("CYLFlatDesignTabBar") as? UIView.Type else {
            throw XCTSkip("FlatDesign is not compiled into this target")
        }
        guard pushAndPopAreNotHooked() else {
            throw XCTSkip("push and pop were hooked earlier in this process; run this class alone: \(pushAndPopImages())")
        }

        pushAndPop(style: .system)
        XCTAssertTrue(pushAndPopAreNotHooked(), "the classic style leaves push and pop alone")
        pushAndPop(style: .liquidGlass)
        XCTAssertTrue(pushAndPopAreNotHooked(), "Liquid Glass leaves push and pop alone")

        _ = flatTabBar.init(frame: CGRect(x: 0, y: 0, width: 390, height: 83))
        XCTAssertTrue(pushAndPopAreNotHooked(), "a FlatDesign tab bar created on its own leaves push and pop alone")

        pushAndPop(style: .flatDesign)
        XCTAssertFalse(pushAndPopAreNotHooked(), "the FlatDesign style hooks push and pop")
    }
}
