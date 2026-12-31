//
//  CYLSameCityViewController.swift
//  CYLTabBarController
//
//  v1.99.x Created by 微博@iOS程序犭袁 ( http://weibo.com/luohanchenyilong/ ) on 10/20/15.
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import CYLTabBarController

/// [EN] The launch screen is opened once. [CN] 启动页面只打开一次。
private var cYLSameCityDidOpenLaunchScreen = false

/**
 [EN] The "Nearby" tab of the Objective-C example (Swift since docs/Swift-Migration.md step 112): the "Default tint" row (the page
      `CYLDefaultTintViewController`, one to one with the HarmonyOS example's row), then badge rows; a badge row pushes the details
      page without the navigation bar.
 [CN] Objective-C 示例的「同城」Tab（自第 112 步起为 Swift）：「Default tint」行（页面 `CYLDefaultTintViewController`，与鸿蒙示例的行一一
      对应），然后是角标行；点击角标行推入没有导航栏的详情页。
 */
@objc(CYLSameCityViewController)
class CYLSameCityViewController: CYLDemoBadgeTableViewController {

    override var placeholderAnimation: CYLDemoPlaceholderAnimation { .pag }

    /// [EN] The default tint section comes first in the tag list. [CN] 默认着色分组排在 TagList 的最前面。
    override var pageSectionCount: Int { 1 }

    private var defaultTintSection: Int { tagListSectionCount }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // [EN] `-cylScreen default-tint` (with `-CYLDemoSelectedTab city`): opens the page once at launch (screenshots).
        // [CN] `-cylScreen default-tint`（与 `-CYLDemoSelectedTab city` 一起使用）：启动时打开一次该页面（用于截图）。
        if !cYLSameCityDidOpenLaunchScreen, CYLDefaultTintViewController.isRequestedAtLaunch {
            cYLSameCityDidOpenLaunchScreen = true
            navigationController?.pushViewController(CYLDefaultTintViewController(), animated: false)
        }
    }

    override func pageCell(for tableView: UITableView, at indexPath: IndexPath) -> UITableViewCell {
        guard indexPath.section == defaultTintSection else { return super.pageCell(for: tableView, at: indexPath) }
        let cell = tableView.dequeueReusableCell(withIdentifier: "DefaultTintCell") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "DefaultTintCell")
        cell.textLabel?.text = cylDemoLocalizedString("Default tint")
        cell.detailTextLabel?.text = cylDemoLocalizedString("A one-color file takes the built-in tint of its state and color mode; a multi-color file keeps its colors")
        cell.accessibilityIdentifier = "cyl-default-tint"
        cell.cylWrapsTextLabels()
        cell.accessoryType = .disclosureIndicator
        // [EN] A glass row, like the tag list's cards above it (a plain row is white on the gradient page); the row's own title is its header. [CN] 玻璃行，与上方 TagList 的卡片一致（普通行在渐变页面上是白色）；行标题即标题，不再重复分组标题。
        var background = UIBackgroundConfiguration.listGroupedCell()
        background.backgroundColor = .clear
        background.customView = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))
        cell.backgroundConfiguration = background
        return cell
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == defaultTintSection ? 1 : super.tableView(tableView, numberOfRowsInSection: section)
    }

    override func didSelectPageRow(at indexPath: IndexPath) {
        if indexPath.section == defaultTintSection {
            navigationController?.pushViewController(CYLDefaultTintViewController(), animated: true)
            return
        }
        let viewController = CYLDetailsViewController()
        viewController.cyl_navigationBarHidden = true
        viewController.cyl_disablePopGestureRecognizer = true
        navigationController?.pushViewController(viewController, animated: true)
    }
}
