//
//  CYLFlatDesignTableViewController.swift
//  CYLTabBarController
//
//  v1.99.x Created by 微博@iOS程序犭袁 ( http://weibo.com/luohanchenyilong/ ) on 10/20/15.
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import ObjectiveC
import CYLTabBarController
import CYLUtilsKit // [EN] Swift extensions of CYLUtils. [CN] CYLUtils 的 Swift 扩展方法。

private final class CYLFlatDesignDemoTabBar: UITabBar {
    override init(frame: CGRect) {
        super.init(frame: frame)
        tintColor = .green
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}

@objc(CYLFlatDesignTableViewController)
class CYLFlatDesignTableViewController: UITableViewController {

    /// [EN] The demo sections as a ClassifyMenu tag list, the first section of the table (docs/instructions/examples.md). [CN] 演示 section 以 ClassifyMenu 的 TagList 显示，是表格的第一个 section。
    private var demoTagList: CYLDemoTagList?

    // [EN] #216: the skin row shows the current theme, and a theme is also picked from a sheet while this list stays on screen.
    // [CN] #216：换肤行显示当前主题，而主题也可以在弹出列表中选择，此时本列表一直在屏幕上。
    override func cyl_themeDidChange(by manager: CYLThemeManager, identifier: (any NSCopying & NSObjectProtocol)?, theme: NSObject?) {
        super.cyl_themeDidChange(by: manager, identifier: identifier, theme: theme)
        if isViewLoaded {
            demoTagList?.reload()
            tableView.reloadData()
        }
    }

    init() {
        // [EN] Inset grouped sections with rounded corners, as in the Settings app.
        // [CN] 与系统“设置”App 相同的圆角分组（Inset Grouped）样式。
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        UITableViewCell.cylSetUpAutomaticRowHeight(for: tableView)
        NSLog(cylDemoLocalizedString("🔴类名与方法名：%@（在第%@行）, 描述：%@"), "\(#function)", "\(#line)", self)
        view.backgroundColor = .systemGroupedBackground // [EN] The grouped background, so the rounded sections stand out. [CN] 分组背景色，使圆角分组清晰可见。
        navigationItem.title = title //✅sets navigation bar title.The right way to set the title of the navigation
        //    tabBarItem.title = "首页"   //❌sets tab bar title. Even the `tabBarItem.title` changed, this will be ignored in tabbar.
        //title = "首页1"                //❌sets both of these. Do not do this‼️‼️This may cause something strange  .
        //    navigationController?.tabBarItem.badgeValue = "3"
        //    navigationItem.leftBarButtonItem = UIBarButtonItem(image: UIImage(named: "home_normal"), style: .plain, target: self, action: #selector(refreshTabBar(_:)))
        //    navigationItem.leftBarButtonItem = UIBarButtonItem(image: UIImage(named: "home_normal"), style: .plain, target: self, action: #selector(refresh))

        let leftBarButtonItem = UIBarButtonItem(title: cylDemoLocalizedString("FlatDesign"), style: .plain, target: self,
                                                action: #selector(flatDesignTabBar(_:)))
        // [CN] leftBarButtonItem.tintColor = UIColor.redColor; // 确保使用原图色
        // [EN] leftBarButtonItem.tintColor = UIColor.redColor; // Make sure the original image color is used
        navigationItem.leftBarButtonItem = leftBarButtonItem

        navigationItem.rightBarButtonItem = UIBarButtonItem(title: cylDemoLocalizedString("LiquidGlass"), style: .plain, target: self,
                                                            action: #selector(refreshTabBar(_:)))
        //    navigationItem.rightBarButtonItem = UIBarButtonItem(title: "CYLTabBar", style: .plain, target: self, action: #selector(refresh))

        navigationItem.leftBarButtonItem?.tintColor = .red
        navigationItem.rightBarButtonItem?.tintColor = .red
        // [EN] Issue #216: the skin button, as on the Liquid Glass home page; its themes open as a UIMenu, and picking one
        //      restyles the tab bar in place. Issue #13: it is also the navigation bar button with a UIMenu of the "Manual: tap
        //      a navigation bar button" simulation (a tap outside the content ends the scroll hiding session). Appended, so
        //      `rightBarButtonItem` is unchanged.
        // [CN] Issue #216：换肤按钮，与液态玻璃首页相同；主题以 UIMenu 打开，选择后 TabBar 原地更换外观。issue #13：它同时是“手动：点击
        //      导航栏按钮”模拟中带 UIMenu 的导航栏按钮（在内容之外的点击会结束滚动隐藏会话）。追加在末尾，`rightBarButtonItem` 不变。
        let themeMenu = cylThemeMenu(withCompletion: { [weak self] in
            self?.tableView.reloadData()
        })
        let themeBarButtonItem = UIBarButtonItem(title: cylDemoLocalizedString("换肤"), menu: themeMenu)
        navigationItem.rightBarButtonItems = (navigationItem.rightBarButtonItems ?? []) + [themeBarButtonItem]

        // ✅ iOS 26修复方案

        // #425: red background, text color and the (-5, 3) offset come from CYLBadgeAppearance (SceneDelegate.swift
        // setUpBadgeAppearance()); a red dot has no text, so its text color never showed.
        // #425：红色背景和 (-5, 3) 偏移来自 CYLBadgeAppearance（SceneDelegate.swift setUpBadgeAppearance()），无需逐个设置；
        // 红点没有文字，原先设置的文字颜色不会显示。
        //                viewController0.cyl_badgeRadius = 11 / 2

        //以上对Badge的参数设置，需要在 cyl_showBadgeValue 调用之前执行。
        // Animated navigation item badges in a random color. 导航栏按钮的动画角标，使用随机颜色。
        navigationItem.rightBarButtonItem?.cylShowBadgeValue("", animationType: .shake, backgroundColor: .cyl_randomColor)
        navigationItem.leftBarButtonItem?.cylShowBadgeValue("", animationType: .breathe, backgroundColor: .cyl_randomColor)

        if #available(iOS 26.0, *) {
            let interaction = UIScrollEdgeElementContainerInteraction()

            interaction.scrollView = tableView
            interaction.edge = .bottom
            cylTabBarController?.tabBar.addInteraction(interaction)
        }
        // [EN] Pull to refresh, empty / no-network placeholders and the offline red bar (CYLTableViewPlaceHolder).
        // [CN] 下拉刷新、无数据 / 无网络占位图与断网红条（CYLTableViewPlaceHolder）。
        CYLDemoPlaceholder.install(on: tableView, in: self, animation: .lottie, refresh: nil)
        // [EN] The badge samples are tags too (docs/instructions/examples.md): a scratch cell gives each one's title and subtitle, a tap pushes the page the row pushed.
        // [CN] 角标样例也是 Tag（docs/instructions/examples.md）：用临时 cell 提供标题与副标题，点击后推入原行推入的页面。
        demoTagList = CYLDemoTagList.install(on: tableView, host: self, badgeRowCount: 50, badgeCell: { [weak self] row in
            let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
            cell.textLabel?.text = UITableViewCell.cylBadgeTitle(forRow: row)
            cell.detailTextLabel?.text = String.localizedStringWithFormat(cylDemoLocalizedString("%@ CYLTabBarController on iOS %@"),
                                                                          self?.title ?? "",
                                                                          UIDevice.current.systemVersion)
            return cell
        }, didSelectBadgeRow: { [weak self] _ in
            let vc = UIViewController()
            vc.hidesBottomBarWhenPushed = true
            vc.cyl_hidesBottomBarWhenPushed = true
            vc.view.backgroundColor = .systemBackground
            self?.navigationController?.pushViewController(vc, animated: true)
        })
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        demoTagList?.reloadIfChanged(for: self)
    }

    @objc private func refreshTabBar(_ _: Any?) {
        UserDefaults.standard.set(false, forKey: "CYLDemoFlatStyle")
        createNewTabBarDynamically()
    }

    @objc private func flatDesignTabBar(_ _: Any?) {
        UserDefaults.standard.set(true, forKey: "CYLDemoFlatStyle")
        CYLMainRootViewController.current()?.createFlatDesignTabBar()
    }

    private func createNewTabBarDynamically() {
        CYLPlusButtonSubclass.register()
        CYLMainRootViewController.current()?.createNewTabBar(withContext: NSStringFromClass(CYLTabBarController.self))
    }

    // MARK: - Table view data source

    // [EN] The demo sections (shared with the Liquid Glass pages) and the badge samples are one tag list: the table's only row.
    // [CN] 演示 section（与液态玻璃页面共用）和角标样例是一个 TagList：表格唯一的一行。
    override func numberOfSections(in _: UITableView) -> Int {
        1
    }

    override func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        1
    }

    override func tableView(_: UITableView, cellForRowAt _: IndexPath) -> UITableViewCell {
        demoTagList?.cell ?? UITableViewCell()
    }

    // MARK: UITableViewDelegate
}

// MARK: - CYLTabBarDemoSection

private enum CYLTabBarDemoRow: Int, CaseIterable {
    case showHideTabBar
    case itemNotCentered
    case itemCentered
    case itemBackgroundColor
    case tabBarHeight
    case compareSystemTabBar
    case pushSystemStyle
    case pushFlatDesign
    case popPushDemo
    case scrollTabs
}

private var cylTabBarDemoItemTitleKey: UInt8 = 0

/*!
 * [EN] The tab bar demo rows, one table for every style: the Liquid Glass pages and the FlatDesign page show the same
 *      rows (show / hide the tab bar, item layout and background, tab bar height, comparisons and pushes, the
 *      `cyl_pop` / `cyl_push` demo). A row the current style does not support says so in its subtitle and, when tapped,
 *      in an alert.
 * [CN] TabBar 演示行，所有样式共用一个列表：液态玻璃页面与扁平样式页面显示相同的行（显示 / 隐藏 TabBar、item 布局与背景、TabBar 高度、
 *      对比与 push、`cyl_pop` / `cyl_push` 演示）。当前样式不支持的行会在副标题中注明，点击时弹窗说明。
 */
extension UIViewController {

    /// [EN] Number of the tab bar demo rows. [CN] TabBar 演示行的行数。
    @objc func cyl_tabBarDemoRowCount() -> Int {
        CYLTabBarDemoRow.allCases.count
    }

    /// [EN] The tab bar controller of this page. [CN] 当前页面所在的 TabBarController。
    private func cyl_tabBarDemoTabBarController() -> CYLTabBarController? {
        cylOwningTabBarController() ?? cylTabBarController
    }

    /*!
     * [EN] Whether the current tab bar supports `row`: the item layout and background rows need FlatDesign tab items
     *      (`CYLFlatDesignTabBarItem`); with Liquid Glass or the classic style the system draws the tab items.
     * [CN] 当前 TabBar 是否支持 `row`：item 布局与背景行需要扁平样式的 item（`CYLFlatDesignTabBarItem`）；液态玻璃与经典样式的 item 由
     *      系统绘制。
     */
    private func cyl_isTabBarDemoRowSupported(_ row: CYLTabBarDemoRow) -> Bool {
        // [EN] Liquid Glass sizes its tab bar itself: `tabBarHeight` applies to FlatDesign and the classic style.
        // [CN] 液态玻璃的 TabBar 高度由系统决定：`tabBarHeight` 适用于扁平样式与经典样式。
        if row == .tabBarHeight {
            return cyl_tabBarDemoTabBarController()?.tabBarStyleType == .flatDesign || !CYLConstants.isLiquidGlassActive()
        }
        let needsFlatDesign = row == .itemNotCentered || row == .itemCentered || row == .itemBackgroundColor
        if !needsFlatDesign {
            return true
        }
        return cyl_tabBarDemoTabBarController()?.tabBarStyleType == .flatDesign &&
            !(cylflatdesign_tabBarController is CYLFlatDesignSystemTabBarController)
    }

    /// [EN] Cell of the tab bar demo row `row`. [CN] 第 `row` 个 TabBar 演示行的 cell。
    @objc(cyl_tabBarDemoCellForTableView:row:) func cyl_tabBarDemoCell(for tableView: UITableView, row rowIndex: Int) -> UITableViewCell {
        let identifier = "CYLTabBarDemoCell"
        let cell = tableView.dequeueReusableCell(withIdentifier: identifier) ?? UITableViewCell(style: .subtitle, reuseIdentifier: identifier)
        let row = CYLTabBarDemoRow(rawValue: rowIndex) ?? .popPushDemo
        let title: String
        let symbolName: String
        var pushes = false
        switch row {
        case .showHideTabBar:
            title = cylDemoLocalizedString("Show / hide CYLFlatDesignTabBar")
            symbolName = "eye"
        case .itemNotCentered:
            title = cylDemoLocalizedString("Change CYLFlatDesignTabBarItem 不居中显示（系统效果）")
            symbolName = "text.alignleft"
        case .itemCentered:
            title = cylDemoLocalizedString("Change CYLFlatDesignTabBarItem 居中显示")
            symbolName = "text.aligncenter"
        case .itemBackgroundColor:
            title = cylDemoLocalizedString("设置 CYLFlatDesignTabBarItem 背景色")
            symbolName = "paintbrush"
        case .tabBarHeight:
            title = cylDemoLocalizedString("改变 CYLFlatDesignTabBar 高度")
            symbolName = "arrow.up.and.down"
        case .compareSystemTabBar:
            title = cylDemoLocalizedString("和系统 UITabBar 比较")
            symbolName = "rectangle.split.2x1"
            pushes = true
        case .pushSystemStyle:
            title = cylDemoLocalizedString("Push To 系统 UITabBarController（另一个 PlusButton）")
            symbolName = "square.stack"
            pushes = true
        case .pushFlatDesign:
            title = cylDemoLocalizedString("Push To 另一个 CYLFlatDesignTabBarController（另一个 PlusButton）")
            symbolName = "square.stack.3d.up"
            pushes = true
        case .popPushDemo:
            title = cylDemoLocalizedString("cyl_pop / cyl_push 系列方法演示")
            symbolName = "arrow.uturn.left"
            pushes = true
        case .scrollTabs:
            title = cylDemoLocalizedString("可横向滚动的 Tab 与滑动切换")
            symbolName = "arrow.left.and.right"
            pushes = true
        }
        let supported = cyl_isTabBarDemoRowSupported(row)
        cell.textLabel?.text = title
        cell.detailTextLabel?.text = supported ? nil : (row == .tabBarHeight
            ? cylDemoLocalizedString("液态玻璃不支持：TabBar 高度由系统决定（扁平样式与经典样式支持）")
            : cylDemoLocalizedString("当前 TabBar 样式不支持：仅扁平样式（CYLFlatDesignTabBar）支持"))
        cell.imageView?.image = UIImage(systemName: symbolName)
        cell.accessoryType = pushes ? .disclosureIndicator : .none
        cell.cylWrapsTextLabels()
        cell.textLabel?.textColor = supported ? .label : .secondaryLabel
        return cell
    }

    /// [EN] Runs the tab bar demo row `row`; `tableView` may be nil. [CN] 执行第 `row` 个 TabBar 演示行；`tableView` 可为 nil。
    @objc(cyl_didSelectTabBarDemoRow:inTableView:) func cyl_didSelectTabBarDemoRow(_ rowIndex: Int, in _: UITableView?) {
        let row = CYLTabBarDemoRow(rawValue: rowIndex) ?? .popPushDemo
        if !cyl_isTabBarDemoRowSupported(row) {
            let message = row == .tabBarHeight
                ? cylDemoLocalizedString("液态玻璃不支持：TabBar 高度由系统决定（扁平样式与经典样式支持）")
                : cylDemoLocalizedString("该功能需要扁平样式的 TabBarItem（CYLFlatDesignTabBarItem）。液态玻璃与经典样式的 TabBarItem 由系统绘制，不支持修改布局与背景色。")
            let alert = UIAlertController(title: cylDemoLocalizedString("当前 TabBar 样式不支持"), message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: cylDemoLocalizedString("OK"), style: .cancel))
            present(alert, animated: true)
            return
        }
        let tabBarController = cyl_tabBarDemoTabBarController()
        switch row {
        case .showHideTabBar:
            if let tabBarController {
                tabBarController.setTabBarHidden(!tabBarController.isTabBarHidden, animated: true)
            }
        case .itemNotCentered, .itemCentered:
            guard let item = navigationController?.cyl_tabBarItem else { break }
            item.layoutCentered = row == .itemCentered
            if let title = item.title {
                objc_setAssociatedObject(self, &cylTabBarDemoItemTitleKey, title, .OBJC_ASSOCIATION_COPY_NONATOMIC)
                item.title = nil
            } else {
                item.title = objc_getAssociatedObject(self, &cylTabBarDemoItemTitleKey) as? String
            }
        case .itemBackgroundColor:
            for viewController in tabBarController?.viewControllers ?? [] {
                guard let item = viewController.cyl_tabBarItem else { continue }
                let isOn = item.backgroundColor != nil
                item.backgroundColor = isOn ? nil : UIColor(red: 0.18, green: 0.18, blue: 0.18, alpha: 1.0)
                item.selectedBackgroundColor = isOn ? nil : .black
            }
        case .tabBarHeight:
            if let tabBarController {
                tabBarController.tabBarHeight += 10
                if tabBarController.tabBarHeight >= 100 {
                    tabBarController.tabBarHeight = 49
                }
            }
        case .compareSystemTabBar:
            navigationController?.pushViewController(CYLFlatDesignTabBarDemoViewController(), animated: true)
        case .pushSystemStyle:
            // [EN] Same logic as the plus button's "Switch Style" menu: a tab bar controller with the OTHER plus button.
            // [CN] 与 PlusButton“切换样式”菜单相同：push 一个使用 **另一个** PlusButton 的 TabBarController。
            let plusButtonClass: AnyClass = CYLPlusButtonSubclass.alternatePlusButtonClass(forOwner: self)
            let liquidGlassTabBarController = CYLMainRootViewController.newLiquidGlassTabBarController(withPlusButtonClass: plusButtonClass)
            liquidGlassTabBarController.hidesBottomBarWhenPushed = true
            navigationController?.pushViewController(liquidGlassTabBarController, animated: true)
        case .pushFlatDesign:
            let plusButtonClass: AnyClass = CYLPlusButtonSubclass.alternatePlusButtonClass(forOwner: self)
            let flatDesignTabBarController = CYLMainRootViewController.newFlatDesignTabBarController(withPlusButtonClass: plusButtonClass)
            flatDesignTabBarController.hidesBottomBarWhenPushed = true
            navigationController?.pushViewController(flatDesignTabBarController, animated: true)
        case .popPushDemo:
            // [EN] Every `cyl_pop…` / `cyl_push…` method, from a page pushed onto this tab's navigation stack.
            // [CN] 从 push 到当前 Tab 导航栈中的页面调用每一个 `cyl_pop…` / `cyl_push…` 方法。
            let viewController = CYLPopPushDemoViewController()
            viewController.hidesBottomBarWhenPushed = true
            navigationController?.pushViewController(viewController, animated: true)
        case .scrollTabs:
            navigationController?.pushViewController(CYLDemoScrollTabsController.makeTabBarController(), animated: true)
        }
    }
}

// MARK: - CYLDemoSections

/**
 [EN] One row of a demo section: a settings row of the library, a tab bar demo row of this demo, a skin of the list, or
      a scroll hiding simulation. Each kind has its own index, instead of one number that encodes them all.
 [CN] 演示 section 中的一行：库的设置行、本 Demo 的 TabBar 演示行、皮肤列表中的一个皮肤，或一个滚动隐藏模拟。每种行各有自己的序号，而不是用一个数字同时表示它们。
 */
private enum CYLDemoRow {
    /// [EN] A settings row of the library. [CN] 库的设置行。
    case settings(Int)
    /// [EN] A tab bar demo row of this demo. [CN] 本 Demo 的 TabBar 演示行。
    case tabBarDemo(CYLTabBarDemoRow)
    /// [EN] A skin of the skin list (issue #216). [CN] 皮肤列表中的一个皮肤（issue #216）。
    case theme(Int)
    /// [EN] A scroll hiding simulation (issue #13). [CN] 一个滚动隐藏模拟（issue #13）。
    case scrollHideSimulation(Int)
    /// [EN] The row that expands / collapses the simulations. [CN] 展开 / 收起模拟列表的行。
    case scrollHideSimulationToggle
}

/// [EN] The settings row that lists the scroll hiding simulations in an action sheet (issue #13).
/// [CN] 用操作表列出滚动隐藏模拟的设置行（issue #13）。
private let cylScrollHideSimulationMenuSettingsRow = 21
/// [EN] Key of the associated object that remembers whether the simulation list is expanded.
/// [CN] 关联对象的 key，记录模拟列表是否展开。
private var cylScrollHideSimulationListExpandedKey: UInt8 = 0
private var cylDemoSectionsCacheKey: UInt8 = 0

/*!
 * [EN] The demo rows of every page, Liquid Glass and FlatDesign alike, grouped by function into sections with headers:
 *      general, tab bar appearance, updating tabs in place, tab pages / selection / login, the plus button, navigation.
 *      They gather the shared settings rows (`UIViewController+CYLSettingsSection`) and the tab bar demo rows above.
 *      A page shows these `cyl_demoSectionCount()` sections first, then its own rows (e.g. the badge samples).
 * [CN] 所有页面（液态玻璃与扁平样式相同）的演示行，按功能分组为带标题的 section：通用、TabBar 外观、原地更新 Tab、Tab 页面 / 选中 /
 *      登录、PlusButton、跳转与对比。包括共用的设置行（`UIViewController+CYLSettingsSection`）和上面的 TabBar 演示行。页面先显示这
 *      `cyl_demoSectionCount()` 个 section，然后是自己的行（如角标样例）。
 */
extension UIViewController {

    /// [EN] Whether the scroll hiding simulation list is expanded (collapsed by default). [CN] 滚动隐藏模拟列表是否展开（默认收起）。
    private var cyl_isScrollHideSimulationListExpanded: Bool {
        get { (objc_getAssociatedObject(self, &cylScrollHideSimulationListExpandedKey) as? Bool) ?? false }
        set { objc_setAssociatedObject(self, &cylScrollHideSimulationListExpandedKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    /// [EN] The row that expands / collapses the simulation list. [CN] 展开 / 收起模拟列表的行。
    private func cyl_scrollHideSimulationToggleCell(for tableView: UITableView) -> UITableViewCell {
        let identifier = "CYLScrollHideSimulationToggleCell"
        var cell: UITableViewCell! = tableView.dequeueReusableCell(withIdentifier: identifier)
        if cell == nil {
            cell = UITableViewCell(style: .default, reuseIdentifier: identifier)
            cell.textLabel?.numberOfLines = 0
            cell.textLabel?.textColor = tableView.tintColor ?? .systemBlue
        }
        let expanded = cyl_isScrollHideSimulationListExpanded
        cell.textLabel?.text = expanded
            ? cylDemoLocalizedString("收起模拟列表")
            : String(format: cylDemoLocalizedString("展开全部 %@ 个模拟"), "\(cylScrollHideSimulationRowCount())")
        cell.imageView?.image = UIImage(systemName: expanded ? "chevron.up" : "chevron.down")
        return cell
    }

    /// [EN] Expands or collapses the simulation list with a row animation. [CN] 以行动画展开或收起模拟列表。
    private func cyl_toggleScrollHideSimulationList(at indexPath: IndexPath, in tableView: UITableView) {
        let expand = !cyl_isScrollHideSimulationListExpanded
        cyl_isScrollHideSimulationListExpanded = expand
        guard tableView.window != nil else { return }
        // [EN] The simulation rows follow the toggle row. [CN] 模拟行紧跟在展开 / 收起行之后。
        let indexPaths = (0..<cylScrollHideSimulationRowCount()).map { IndexPath(row: indexPath.row + 1 + $0, section: indexPath.section) }
        tableView.beginUpdates()
        if expand {
            tableView.insertRows(at: indexPaths, with: .fade)
        } else {
            tableView.deleteRows(at: indexPaths, with: .fade)
        }
        tableView.reloadRows(at: [indexPath], with: .none)
        tableView.endUpdates()
        if !expand {
            // [EN] After collapsing, keep the toggle row on screen. [CN] 收起后让展开 / 收起行保持可见。
            tableView.scrollToRow(at: indexPath, at: .none, animated: true)
        }
    }

    /*!
     * [EN] The sections: the library's settings groups (`cylSettingsGroups()`), with this demo's tab bar rows added to the
     *      appearance group and, right after it, one row per scroll hiding simulation (issue #13; the appearance group holds
     *      the menu of the same simulations), and a last section for the navigation and comparison rows.
     * [CN] 各 section：使用库提供的设置分组（`cylSettingsGroups()`），本 Demo 的 TabBar 演示行加入外观分组，紧随其后是每个滚动隐藏模拟一行
     *      （issue #13；外观分组中有这些模拟的菜单行），最后一个 section 放跳转与对比的行。
     */
    private func cyl_demoSections() -> [(title: String, rows: [CYLDemoRow])] {
        (objc_getAssociatedObject(self, &cylDemoSectionsCacheKey) as? [(title: String, rows: [CYLDemoRow])]) ?? cyl_buildDemoSections()
    }

    /// [EN] Builds the sections once for all the reads in `body` (a tag list reading every row), instead of once per row.
    /// [CN] 为 `body` 内的所有读取（TagList 读取各行）只构建一次分组，而不是每行构建一次。
    @nonobjc func cyl_demoReading(_ body: () -> Void) {
        objc_setAssociatedObject(self, &cylDemoSectionsCacheKey, cyl_buildDemoSections(), .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        defer { objc_setAssociatedObject(self, &cylDemoSectionsCacheKey, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
        body()
    }

    private func cyl_buildDemoSections() -> [(title: String, rows: [CYLDemoRow])] {
        var sections: [(title: String, rows: [CYLDemoRow])] = []
        for group in cylSettingsGroups() {
            guard let settingsGroup = CYLSettingsGroup(rawValue: group.intValue) else { continue }
            var rows: [CYLDemoRow] = []
            for row in cylSettingsRows(in: settingsGroup) {
                // [EN] Settings row 21 (the simulation menu) heads the simulation section below. [CN] 设置第 21 行（模拟菜单）放在下方模拟 section 的首行。
                if row.intValue == cylScrollHideSimulationMenuSettingsRow {
                    continue
                }
                rows.append(.settings(row.intValue))
            }
            if settingsGroup == .tabBarAppearance {
                // [EN] Show / hide, height, item layout and background color of the tab bar.
                // [CN] 显示 / 隐藏、高度、TabBarItem 布局与背景色。
                rows += [.tabBarDemo(.showHideTabBar), .tabBarDemo(.tabBarHeight), .tabBarDemo(.itemNotCentered),
                         .tabBarDemo(.itemCentered), .tabBarDemo(.itemBackgroundColor)]
            }
            sections.append((cylTitle(for: settingsGroup), rows))
            if settingsGroup == .tabBarAppearance {
                // [EN] Issue #13: one row per simulated interruption of scroll hiding. [CN] issue #13：每个滚动隐藏的模拟意外情况一行。
                // [EN] Settings row 21 (the same simulations in an action sheet) first, then a row that expands / collapses the
                //      list. The list (almost 40 rows) is collapsed by default, so it does not flood the page.
                // [CN] 先放设置第 21 行（操作表中的同样模拟），再放一行用于展开 / 收起列表。列表（近 40 行）默认收起，避免占满整个页面。
                var simulationRows: [CYLDemoRow] = [.settings(cylScrollHideSimulationMenuSettingsRow), .scrollHideSimulationToggle]
                if cyl_isScrollHideSimulationListExpanded {
                    simulationRows += (0..<cylScrollHideSimulationRowCount()).map { .scrollHideSimulation($0) }
                }
                sections.append((cylDemoLocalizedString("滚动隐藏：模拟意外情况（issue #13）"), simulationRows))
            }
            if settingsGroup == .plusButton {
                // [EN] Issue #216: every skin, one row each (color themes and holiday skins).
                // [CN] Issue #216：所有皮肤，每行一个（配色主题与节日皮肤）。
                sections.append((cylThemeListSectionTitle(), (0..<cylThemeListRowCount()).map { .theme($0) }))
            }
        }
        var navigationRows: [CYLDemoRow] = [.tabBarDemo(.compareSystemTabBar), .tabBarDemo(.pushSystemStyle),
                                            .tabBarDemo(.pushFlatDesign), .tabBarDemo(.popPushDemo)]
        // [EN] A new demo row goes on a tab other than the first (the examples rule): the second tab only.
        // [CN] 新增演示行放在第一个以外的 Tab（示例规则）：仅第二个 Tab。
        if self is CYLSameCityViewController {
            navigationRows.append(.tabBarDemo(.scrollTabs))
        }
        sections.append((cylDemoLocalizedString("跳转与对比"), navigationRows))
        return sections
    }

    private func cyl_demoRow(at indexPath: IndexPath) -> CYLDemoRow {
        cyl_demoSections()[indexPath.section].rows[indexPath.row]
    }

    @objc func cyl_demoSectionCount() -> Int {
        cyl_demoSections().count
    }

    @objc(cyl_demoRowCountInSection:) func cyl_demoRowCount(inSection section: Int) -> Int {
        cyl_demoSections()[section].rows.count
    }

    @objc(cyl_demoTitleForSection:) func cyl_demoTitle(forSection section: Int) -> String? {
        cyl_demoSections()[section].title
    }

    @objc(cyl_demoCellForTableView:indexPath:) func cyl_demoCell(for tableView: UITableView, indexPath: IndexPath) -> UITableViewCell {
        switch cyl_demoRow(at: indexPath) {
        case .scrollHideSimulationToggle:
            return cyl_scrollHideSimulationToggleCell(for: tableView)
        case .tabBarDemo(let row):
            return cyl_tabBarDemoCell(for: tableView, row: row.rawValue)
        case .theme(let index):
            return cylThemeListCell(for: tableView, row: index)
        case .scrollHideSimulation(let index):
            return cylScrollHideSimulationCell(for: tableView, row: index)
        case .settings(let index):
            return cylSettingsCell(for: tableView, row: index)
        }
    }

    @objc(cyl_demoDidSelectRowAtIndexPath:inTableView:) func cyl_demoDidSelectRow(at indexPath: IndexPath, in tableView: UITableView) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch cyl_demoRow(at: indexPath) {
        case .scrollHideSimulationToggle:
            cyl_toggleScrollHideSimulationList(at: indexPath, in: tableView)
        case .tabBarDemo(let row):
            cyl_didSelectTabBarDemoRow(row.rawValue, in: nil)
        case .scrollHideSimulation(let index):
            cylDidSelectScrollHideSimulationRow(index)
        case .theme(let index):
            cylDidSelectThemeListRow(index)
            // [EN] The checkmarks of the list and the skin row follow the new theme. [CN] 列表勾号与换肤行随新主题更新。
            if tableView.window != nil {
                tableView.reloadData()
            }
        case .settings(let index):
            // [EN] Run the row, then reload the demo sections (e.g. the checkmarks). [CN] 执行该行，然后刷新演示 section（如勾号）。
            cylDidSelectSettingsRow(index)
            if tableView.window != nil {
                tableView.reloadSections(IndexSet(integersIn: 0..<cyl_demoSectionCount()), with: .none)
            }
        }
    }
}
