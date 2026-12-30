//
//  CYLFlatDesignTabBarDemoViewController.swift
//  CYLTabBarController
//
//  v1.99.x Created by 微博@iOS程序犭袁 ( http://weibo.com/luohanchenyilong/ ) on 10/20/15.
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import CYLTabBarController

@objc(CYLFlatDesignTabBarDemoViewController)
class CYLFlatDesignTabBarDemoViewController: UIViewController, UITableViewDelegate, UITableViewDataSource, CYLFlatDesignTabBarDelegate {

    private var tableView: UITableView!
    private var tabBar: CYLFlatDesignTabBar!
    private var uitabBar: UITabBar!

    private lazy var datas: [String] = [
        cylDemoLocalizedString("设置 barTintColor"),
        cylDemoLocalizedString("设置 backgroundImage"),
        cylDemoLocalizedString("设置 shadowImage"),
        cylDemoLocalizedString("设置 tintColor"),
        cylDemoLocalizedString("设置 items"),
        cylDemoLocalizedString("设置 清空"),
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground // [EN] The grouped background, so the rounded sections stand out. [CN] 分组背景色，使圆角分组清晰可见。
        initSubviews()
        // [EN] Pull to refresh, empty / no-network placeholders and the offline red bar (CYLTableViewPlaceHolder).
        // [CN] 下拉刷新、无数据 / 无网络占位图与断网红条（CYLTableViewPlaceHolder）。
        CYLDemoPlaceholder.install(on: tableView, in: self, animation: .pag, refresh: nil)
    }

    private func initSubviews() {
        let titles = [cylDemoLocalizedString("主页"), cylDemoLocalizedString("同城"), cylDemoLocalizedString("消息")]
        let images = ["home_normal", "fishpond_normal", "message_normal"]
        let selectedImages = ["home_highlight", "fishpond_highlight", "message_highlight"]
        var items: [UITabBarItem] = []
        for i in 0..<titles.count {
            let selectedImage = UIImage.cylImageNamed(selectedImages[i])
            // Dark Mode (#620): +cyl_imageNamed: also loads "<name>_dark" (home_normal_dark); "消息" combines two images by hand.
            // 深色模式（#620）：+cyl_imageNamed: 会同时加载「<name>_dark」（home_normal_dark）；「消息」手动合成两张图。
            let darkImageName: String? = images[i] == "message_normal" ? "message_normal_night" : nil
            let image = UIImage.cylImage(withImageInfo: images[i], darkImageInfo: darkImageName)
            items.append(UITabBarItem(title: titles[i], image: image, selectedImage: selectedImage))
        }

        tabBar = CYLFlatDesignTabBar()
        tabBar.cyl_context = NSStringFromClass(type(of: self))

        tabBar.delegate = self
        // [EN] The FlatDesign bar takes its own item type, not `UITabBarItem`. [CN] 扁平样式 TabBar 使用自己的 item 类型，而非 `UITabBarItem`。
        tabBar.items = items.map { CYLFlatDesignTabBarItem(title: $0.title, image: $0.image, selectedImage: $0.selectedImage) }
        view.addSubview(tabBar)

        uitabBar = UITabBar()
        uitabBar.items = items
        uitabBar.cyl_context = NSStringFromClass(type(of: self))

        view.addSubview(uitabBar)

        tableView = UITableView(frame: view.bounds, style: .insetGrouped)
        tableView.delegate = self
        tableView.dataSource = self
        UITableViewCell.cylSetUpAutomaticRowHeight(for: tableView)
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .singleLine
        view.insertSubview(tableView, at: 0)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let navigationBarMaxY = navigationController?.navigationBar.frame.maxY ?? 0
        tabBar.frame = CGRect(x: 0, y: navigationBarMaxY + 20, width: view.frame.size.width, height: 49)

        var uitabBarHeight = tabBar.frame.size.height
        if CYLConstants.isLiquidGlassActive() {
            uitabBarHeight = 91
        }
        uitabBar.frame = CGRect(x: 0, y: tabBar.frame.maxY + 10, width: view.frame.size.width, height: uitabBarHeight)
        tableView.frame = CGRect(x: 0, y: uitabBar.frame.maxY, width: view.frame.size.width,
                                 height: view.frame.size.height - (uitabBar.frame.maxY + 10))
    }

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        datas.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        var cell: UITableViewCell! = tableView.dequeueReusableCell(withIdentifier: "cell")
        if cell == nil {
            cell = UITableViewCell(style: .default, reuseIdentifier: "cell")
            cell.textLabel?.font = .systemFont(ofSize: 14)
        }

        cell.textLabel?.text = datas[indexPath.row]
        cell.cylWrapsTextLabels()
        cell.cylShowBadge(forRow: indexPath.row)
        return cell
    }

    func tableView(_: UITableView, didSelectRowAt indexPath: IndexPath) {
        if indexPath.row == 0 {
            tabBar.barTintColor = UIColor.cyl_randomColor.withAlphaComponent(0.5)
            uitabBar.barTintColor = tabBar.barTintColor
        } else if indexPath.row == 1 {
            tabBar.backgroundImage = UIImage.cylImage(with: .cyl_randomColor, size: CGSize(width: 4, height: 4))
            uitabBar.backgroundImage = tabBar.backgroundImage
        } else if indexPath.row == 2 {
            tabBar.shadowImage = UIImage.cylImage(with: .cyl_randomColor, size: CGSize(width: 4, height: 1))
            uitabBar.shadowImage = tabBar.shadowImage
        } else if indexPath.row == 3 {
            tabBar.tintColor = .cyl_randomColor
            uitabBar.tintColor = tabBar.tintColor
        } else if indexPath.row == 4 {
            if let items = tabBar.items, !items.isEmpty {
                tabBar.items = Array(items.dropLast())
            }
            if let uitabBarItems = uitabBar.items, !uitabBarItems.isEmpty {
                uitabBar.items = Array(uitabBarItems.dropLast())
            }
        } else if indexPath.row == 5 {
            tabBar.backgroundImage = nil
            tabBar.shadowImage = nil
            tabBar.tintColor = nil
            tabBar.barTintColor = nil
            tabBar.items = nil

            uitabBar.backgroundImage = nil
            uitabBar.shadowImage = nil
            uitabBar.tintColor = nil
            uitabBar.barTintColor = nil
            uitabBar.items = nil
        }
    }

    func tabBar(_: CYLFlatDesignTabBar, didSelect _: CYLFlatDesignTabBarItem) {
        if let tabBarController = cylflatdesign_tabBarController as? CYLTabBarController {
            tabBarController.setTabBarHidden(!tabBarController.isTabBarHidden, animated: true)
        }

        /*!
         * else {
                CYLFlatDesignUIViewController *tabBarController = self.cylflatdesign_tabBarController;
                if (tabBarController.isTabBarHidden) {
                    [tabBarController setTabBarHidden:NO animated:YES];
                } else {
                    [tabBarController setTabBarHidden:YES animated:YES];
                }
            }
         */
    }
}
