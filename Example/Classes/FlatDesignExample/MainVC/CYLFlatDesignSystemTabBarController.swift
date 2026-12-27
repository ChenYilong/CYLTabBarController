//
//  CYLFlatDesignSystemTabBarController.swift
//  CYLTabBarController
//
//  v1.99.x Created by 微博@iOS程序犭袁 ( http://weibo.com/luohanchenyilong/ ) on 10/20/15.
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit

@objc(CYLFlatDesignSystemTabBarController)
class CYLFlatDesignSystemTabBarController: UITabBarController {

    override func viewDidLoad() {
        super.viewDidLoad()

        var viewControllers: [UIViewController] = []
        let titles = [cylDemoLocalizedString("首页"), cylDemoLocalizedString("同城"), cylDemoLocalizedString("发布"),
                      cylDemoLocalizedString("消息"), cylDemoLocalizedString("我的")]
        let images = ["home_normal", "fishpond_normal", "post_highlight", "message_normal", "account_normal"]
        let selectedImages = ["home_highlight", "fishpond_highlight", "post_highlight", "message_highlight", "account_highlight"]
        for i in 0..<titles.count {
            let vc = CYLFlatDesignTableViewController()
            vc.title = titles[i]
            let nav = UINavigationController(rootViewController: vc)
            setUpChildViewController(nav, title: titles[i], imageName: images[i], selectedImageName: selectedImages[i])
            if i == 0 {
                nav.tabBarItem.badgeValue = "1"
            } else if i == 1 {
                nav.tabBarItem.badgeValue = "11"
                nav.tabBarItem.badgeColor = .systemBlue
            } else if i == 2 {
//                nav.tabBarItem.imagePositionAdjustment = UIOffset(horizontal: 0, vertical: -12)
            } else if i == 3 {
                nav.tabBarItem.badgeValue = cylDemoLocalizedString("新消息")
                nav.tabBarItem.setBadgeTextAttributes([.foregroundColor: UIColor.green], for: .normal)
            } else if i == 4 {
                nav.tabBarItem.badgeValue = "11"
                nav.tabBarItem.badgeColor = .systemRed
                // [CN] 让文字颜色和badgeColor一样，就变成一个点了
                // [EN] Make the text color the same as badgeColor, and the badge becomes a dot
                nav.tabBarItem.setBadgeTextAttributes([.foregroundColor: UIColor.systemRed], for: .normal)
            }

            viewControllers.append(nav)
        }

        self.viewControllers = viewControllers
    }

    private func setUpChildViewController(_ childVC: UIViewController, title: String, imageName: String, selectedImageName: String) {
        childVC.tabBarItem.title = title
        childVC.tabBarItem.image = UIImage(named: imageName)
        childVC.tabBarItem.selectedImage = UIImage(named: selectedImageName)
        childVC.tabBarItem.setTitleTextAttributes([.foregroundColor: UIColor.systemYellow], for: .selected)
    }
}
