//
//  AppDelegate.swift
//  CYLTabBarController
//
//  v1.99.x Created by 微博@iOS程序犭袁 ( http://weibo.com/luohanchenyilong/ ) on 10/20/15.
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit

@objc(AppDelegate)
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?
    private var data: NSMutableData?

//    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
//        UIApplication.shared.isStatusBarHidden = false
//        // 设置主窗口,并设置根控制器
//        window = UIWindow()
//        window?.frame = UIScreen.main.bounds
//        window?.makeKeyAndVisible()
//        window?.rootViewController = CYLMainRootViewController()
//        setUpNavigationBarAppearance()
////        cylGetRootWindow()?.overrideUserInterfaceStyle = .dark
////        UIWindow.appearance().overrideUserInterfaceStyle = .dark
//        return true
//    }

//    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
////        return true
//    }

    func application(_: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options _: UIScene.ConnectionOptions) -> UISceneConfiguration {
        UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    // Orientations: not implemented, so the ones set in Xcode (Info.plist) apply, with no restriction in code.
    // 屏幕方向：不实现 `-application:supportedInterfaceOrientationsForWindow:`，以 Xcode 中的设置（Info.plist）为准，代码中不做任何限制。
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
