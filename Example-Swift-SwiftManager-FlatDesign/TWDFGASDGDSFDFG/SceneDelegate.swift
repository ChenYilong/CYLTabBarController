//
//  SceneDelegate.swift
//  TWDFGASDGDSFDFG
//
//  Created by River on 2026/9/30.
//

import UIKit
import CYLTabBarController

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?


    func scene(_ scene: UIScene, willConnectTo _: UISceneSession, options _: UIScene.ConnectionOptions) {
        // Use this method to optionally configure and attach the UIWindow `window` to the provided UIWindowScene `scene`.
        // If using a storyboard, the `window` property will automatically be initialized and attached to the scene.
        // This delegate does not imply the connecting scene or session are new (see `application:configurationForConnectingSceneSession` instead).
        guard let windowScene = (scene as? UIWindowScene) else { return }
        let window = UIWindow(windowScene: windowScene)
        // Rebuilt after a language change, so every text shows in the new language.
        // #535: a plus button, registered before the tab bar controller is created, to show its badge (MainTabBarController.swift).
        // #535：在创建 TabBarController 之前注册 PlusButton，用于演示其角标（见 MainTabBarController.swift）。
        DemoPlusButton.register()
        // [EN] The demo themes, and the launch arguments of the CI theme tests (as the Objective-C demo).
        // [CN] 演示主题，以及 CI 主题测试的启动参数（与 Objective-C Demo 相同）。
        UIViewController.cylSetUpThemeSettings()
        window.cylSetRootViewControllerProvider { MainTabBarController() }
        window.makeKeyAndVisible()
        self.window = window
    }

    func sceneDidDisconnect(_ _: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ _: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }

    func sceneWillResignActive(_ _: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    func sceneWillEnterForeground(_ _: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }

    func sceneDidEnterBackground(_ _: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
    }


}

