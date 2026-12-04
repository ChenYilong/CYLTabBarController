//
//  SceneDelegate.swift
//  CYLTabBarController
//
//  UIScene life cycle is required for apps built with the iOS 27 SDK.
//

import UIKit
import CYLTabBarController

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo _: UISceneSession, options _: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = UIWindow(windowScene: windowScene)
        window.backgroundColor = .white
        self.window = window
        // TabBarCommon sets the root view controller through AppDelegate.window.
        (UIApplication.shared.delegate as? AppDelegate)?.window = window

        if isFirst() {
            let guide = GuideViewController()
            guide.timeEndBlock = {
                TabBarCommon.setUpRootTabBarController()
            }
            // [EN] The demo themes, and the launch arguments of the CI theme tests (as the Objective-C demo).
            // [CN] 演示主题，以及 CI 主题测试的启动参数（与 Objective-C Demo 相同）。
            UIViewController.cylSetUpThemeSettings()
            window.rootViewController = guide
        }else {
            TabBarCommon.setUpRootTabBarController()
        }

        window.makeKeyAndVisible()
    }
}
