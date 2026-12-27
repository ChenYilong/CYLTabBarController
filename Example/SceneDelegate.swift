//
//  SceneDelegate.swift
//  CYLTabBarController
//
//  Created by chenyilong on 2026/4/16.
//  Copyright © 2026 微博@iOS程序犭袁. All rights reserved.
//

import UIKit
import CYLTabBarController

@objc(SceneDelegate)
class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo _: UISceneSession, options _: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = UIWindow(windowScene: windowScene)
        self.window = window
        window.frame = windowScene.coordinateSpace.bounds
        window.backgroundColor = .systemBackground // [EN] Dark Mode. [CN] 适配深色模式。
        setUpBadgeAppearance()
        // [EN] Issue #216: register the demo skins and make the one saved last time current, before the tab bar appears.
        // [CN] Issue #216：在 TabBar 显示之前注册演示皮肤，并将上次保存的皮肤设为当前主题。
        UIViewController.cylSetUpThemeSettings()

        // Rebuilt after a language change (the language row in every list), so every text shows in the new language.
        window.cylSetRootViewControllerProvider {
            CYLMainRootViewController()
        }
        window.makeKeyAndVisible()
        // [CN] 要根据你的window与tabbar的关系，来设置， 如果你 设置了 self.window.rootViewController = rootViewController; 那么你应该用下面的方式来设置暗黑模式, 否则 window的overrideUserInterfaceStyle 不认, 只跟随系统
        // [EN] Set this according to the relationship between your window and tabbar. If you set
        //      self.window.rootViewController = rootViewController; then you should set Dark Mode as below; otherwise the
        //      window's overrideUserInterfaceStyle is ignored and it only follows the system.
//        window.rootViewController?.overrideUserInterfaceStyle = .light

//        UIWindow.appearance().overrideUserInterfaceStyle = .dark
        setUpNavigationBarAppearance()
    }

    /*!
     * #425: the badge style shared by the whole demo, set once before any badge is shown. Badges then set only what
     * differs (e.g. a random color, or the "NEW" tab's offset). Red background and white text are already the defaults.
     * #425：整个 Demo 共用的角标样式，在显示任何角标之前统一设置一次。之后每个角标只需设置不同之处
     * （如随机颜色、"NEW" Tab 的偏移）。红色背景和白色文字本来就是默认值，无需设置。
     */
    private func setUpBadgeAppearance() {
        CYLBadgeAppearance.global.centerOffset = CGPoint(x: -5, y: 3)
    }

    /**
     * [CN] 设置navigationBar样式
     * [EN] Set the navigationBar style
     */
    private func setUpNavigationBarAppearance() {
//        let navigationBarAppearance = UINavigationBar.appearance()
//        let backgroundColor = UIColor.cyl_systemBackground
//        let textAttributes: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 18),
//                                                             .foregroundColor: UIColor.cyl_label]
//        navigationBarAppearance.barTintColor = backgroundColor
//        navigationBarAppearance.titleTextAttributes = textAttributes
    }
}
