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

        // [EN] The demo themes, and the launch arguments of the CI theme tests (as the Objective-C demo): on every launch.
        // [CN] 演示主题，以及 CI 主题测试的启动参数（与 Objective-C Demo 相同）：每次启动都执行。
        UIViewController.cylSetUpThemeSettings()

        // [EN] A run of a CI self-test (scripts/*.sh launch arguments) shows no guide page: its 5 s countdown would delay the tab bar.
        // [CN] CI 自测运行（scripts/*.sh 的启动参数）不显示引导页：其 5 秒倒计时会推迟 TabBar 的出现。
        let isSelfTest = ["CYLDemoSelectIndex", "CYLDemoThemeSwitchTo", "CYLDemoThemeIdentifier", "CYLScrollHideSelfTest"]
            .contains { UserDefaults.standard.object(forKey: $0) != nil }

        if !isSelfTest && isFirst() {
            let guide = GuideViewController()
            guide.timeEndBlock = {
                TabBarCommon.setUpRootTabBarController()
            }
            window.rootViewController = guide
        }else {
            TabBarCommon.setUpRootTabBarController()
        }

        window.makeKeyAndVisible()
    }
}
