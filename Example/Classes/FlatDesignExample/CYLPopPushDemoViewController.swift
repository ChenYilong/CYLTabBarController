//
//  CYLPopPushDemoViewController.swift
//  CYLTabBarController
//
//  v1.99.x Created by 微博@iOS程序犭袁 ( http://weibo.com/luohanchenyilong/ ) on 10/20/15.
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import CYLTabBarController
import CYLUtilsKit // [EN] Swift extensions of CYLUtils. [CN] CYLUtils 的 Swift 扩展方法。

private struct CYLPopPushDemoRow {
    let title: String
    let detail: String
    let action: () -> Void
}

/// Another class, to show that `-cyl_pushViewController:animated:` only skips a page of the same class as the top one.
/// 另一个类：用于演示 `-cyl_pushViewController:animated:` 只会忽略与栈顶同类型的页面。
private final class CYLPopPushDemoOtherViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemTeal
        navigationItem.title = cylDemoLocalizedString("另一个类型的页面")
    }
}

/*!
 * [EN] Demo of the `cyl_pop…` / `cyl_push…` methods (UIViewController+CYLTabBarControllerExtention.h). Every row calls
 *      one method from this page, which is pushed onto a tab's navigation stack; the subtitle says what to expect.
 * [CN] `cyl_pop…` / `cyl_push…` 系列方法演示（UIViewController+CYLTabBarControllerExtention.h）。本页面被 push 到某个
 *      Tab 的导航栈中，每一行从本页面调用一个方法，副标题说明预期效果。
 */
@objc(CYLPopPushDemoViewController)
class CYLPopPushDemoViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    private var tableView: UITableView!
    private var sections: [[CYLPopPushDemoRow]] = []
    private var sectionTitles: [String] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        tableView = UITableView(frame: view.bounds, style: .insetGrouped)
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.delegate = self
        tableView.dataSource = self
        view.addSubview(tableView)
        // [EN] Pull to refresh, empty / no-network placeholders and the offline red bar (CYLTableViewPlaceHolder).
        // [CN] 下拉刷新、无数据 / 无网络占位图与断网红条（CYLTableViewPlaceHolder）。
        CYLDemoPlaceholder.install(on: tableView, in: self, animation: .rive, refresh: nil)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // The tab bar controller, the tabs and the stack depth may have changed while this page was not visible.
        // 本页面不可见时，TabBarController、Tab 和栈深度都可能已经改变。
        let level = navigationController?.viewControllers.firstIndex(of: self) ?? 0
        navigationItem.title = String(format: cylDemoLocalizedString("cyl_pop / cyl_push（第 %@ 层）"), "\(level)")
        reloadRows()
    }

    // MARK: - Rows

    private var demoTabBarController: CYLTabBarController? {
        // Any style, flat design included. `-cyl_tabBarController` alone only finds the system styles.
        // 任意样式（包括扁平样式）。只用 `-cyl_tabBarController` 只能找到系统样式。
        cylOwningTabBarController() ?? cylTabBarController
    }

    private func titleOfTab(at index: Int) -> String {
        let viewControllers = demoTabBarController?.viewControllers ?? []
        guard index < viewControllers.count else {
            return cylDemoLocalizedString("不存在")
        }
        let viewController = viewControllers[index]
        return viewController.tabBarItem.title ?? viewController.title ?? NSStringFromClass(type(of: viewController))
    }

    private static func pushNewDemoPage(on navigationController: UINavigationController?) {
        let next = CYLPopPushDemoViewController()
        next.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(next, animated: true)
    }

    private static func newDemoPage() -> CYLPopPushDemoViewController {
        let next = CYLPopPushDemoViewController()
        next.hidesBottomBarWhenPushed = true
        return next
    }

    private func reloadRows() {
        let tabViewControllers = demoTabBarController?.viewControllers ?? []
        let lastIndex = max(tabViewControllers.count, 1) - 1
        let lastTitle = titleOfTab(at: lastIndex)
        let secondTitle = titleOfTab(at: 1)
        // The class of the last tab's root view controller: `ForClassType` selects the FIRST tab of that class.
        // 最后一个 Tab 的根控制器类型：`ForClassType` 选中的是该类型的 **第一个** Tab。
        let lastRoot = tabViewControllers.last?.cylGetViewControllerInsteadOfNavigation()
        let classType: UIViewController.Type = lastRoot.map { type(of: $0) } ?? UIViewController.self
        var classIndex = 0
        for viewController in tabViewControllers {
            if viewController.cylGetViewControllerInsteadOfNavigation().isKind(of: classType) { break }
            classIndex += 1
        }

        // #408: the last tab by its identifier (a default is generated when none is set), which stays right when tabs come
        // and go, unlike an index. 最后一个 Tab 的标识（未设置时自动生成默认值），增减 Tab 后依然准确，不像下标。
        let lastIdentifier = tabViewControllers.last?.cyl_tabBarItemIdentifier ?? ""
        // The second tab, for the `animated:` version (like `…AtIndex:animated:`). 第二个 Tab，用于 `animated:` 版本（同 `…AtIndex:animated:`）。
        let secondIdentifier = (tabViewControllers.count > 1 ? tabViewControllers[1].cyl_tabBarItemIdentifier : nil) ?? lastIdentifier
        let className = NSStringFromClass(classType)

        let popSelectRows = [
            CYLPopPushDemoRow(title: "cyl_popSelectTabBarChildViewControllerAtIndex:",
                              detail: String(format: cylDemoLocalizedString("Pop 当前导航栈到栈底，并选中「%@」（index %@），无动画"), lastTitle, "\(lastIndex)")) { [weak self] in
                _ = self?.cylPopSelectTabBarChildViewController(at: UInt(lastIndex))
            },
            CYLPopPushDemoRow(title: "…AtIndex:animated:",
                              detail: String(format: cylDemoLocalizedString("同上，选中「%@」（index 1），带 pop 动画"), secondTitle)) { [weak self] in
                _ = self?.cylPopSelectTabBarChildViewController(at: 1, animated: true)
            },
            CYLPopPushDemoRow(title: "…AtIndex:completion:",
                              detail: String(format: cylDemoLocalizedString("选中「%@」，并在 completion 中向该 Tab push 一个新的演示页"), lastTitle)) { [weak self] in
                self?.cylPopSelectTabBarChildViewController(at: UInt(lastIndex), completion: { selected in
                    Self.pushNewDemoPage(on: selected?.navigationController)
                })
            },
            CYLPopPushDemoRow(title: "…ForClassType:",
                              detail: String(format: cylDemoLocalizedString("选中第一个类型为 %@ 的 Tab（「%@」，index %@）"), className, titleOfTab(at: classIndex), "\(classIndex)")) { [weak self] in
                _ = self?.cylPopSelectTabBarChildViewController(forClassType: classType)
            },
            CYLPopPushDemoRow(title: "…ForClassType:completion:",
                              detail: cylDemoLocalizedString("同上，并在 completion 中向该 Tab push 一个新的演示页")) { [weak self] in
                self?.cylPopSelectTabBarChildViewController(forClassType: classType, completion: { selected in
                    Self.pushNewDemoPage(on: selected?.navigationController)
                })
            },
            CYLPopPushDemoRow(title: "…ForTabBarItemIdentifier:",
                              detail: String(format: cylDemoLocalizedString("选中标识为「%@」的 Tab（「%@」，index %@）"), lastIdentifier, lastTitle, "\(lastIndex)")) { [weak self] in
                _ = self?.cylPopSelectTabBarChildViewController(forTabBarItemIdentifier: lastIdentifier)
            },
            CYLPopPushDemoRow(title: "…ForTabBarItemIdentifier:animated:",
                              detail: String(format: cylDemoLocalizedString("同上，选中标识为「%@」的 Tab（「%@」），带 pop 动画"), secondIdentifier, secondTitle)) { [weak self] in
                _ = self?.cylPopSelectTabBarChildViewController(forTabBarItemIdentifier: secondIdentifier, animated: true)
            },
            CYLPopPushDemoRow(title: "…ForTabBarItemIdentifier:completion:",
                              detail: cylDemoLocalizedString("同上，并在 completion 中向该 Tab push 一个新的演示页")) { [weak self] in
                self?.cylPopSelectTabBarChildViewController(forTabBarItemIdentifier: lastIdentifier, completion: { selected in
                    Self.pushNewDemoPage(on: selected?.navigationController)
                })
            },
            CYLPopPushDemoRow(title: "…ForTabBarItemIdentifier:@\"unknown\"",
                              detail: cylDemoLocalizedString("返回 nil：不 pop、不切换 Tab")) { [weak self] in
                let selected = self?.cylPopSelectTabBarChildViewController(forTabBarItemIdentifier: "unknown")
                self?.showMessage(String(format: cylDemoLocalizedString("返回值：%@"), selected?.description ?? "nil"))
            },
            CYLPopPushDemoRow(title: cylDemoLocalizedString("…AtIndex:99（无效 index）"),
                              detail: cylDemoLocalizedString("返回 nil：不 pop、不切换 Tab")) { [weak self] in
                let selected = self?.cylPopSelectTabBarChildViewController(at: 99)
                self?.showMessage(String(format: cylDemoLocalizedString("返回值：%@"), selected?.description ?? "nil"))
            },
        ]

        let pushRows = [
            CYLPopPushDemoRow(title: cylDemoLocalizedString("pushViewController:animated:（普通 push）"),
                              detail: cylDemoLocalizedString("再 push 一层演示页，用来加深导航栈")) { [weak self] in
                Self.pushNewDemoPage(on: self?.navigationController)
            },
            CYLPopPushDemoRow(title: cylDemoLocalizedString("cyl_pushViewController:（与栈顶同类型）"),
                              detail: cylDemoLocalizedString("栈顶已经是演示页，push 另一个演示页会被忽略，防止重复 push")) { [weak self] in
                guard let self else { return }
                let count = navigationController?.viewControllers.count
                cylPush(Self.newDemoPage(), animated: true)
                if navigationController?.viewControllers.count == count {
                    showMessage(cylDemoLocalizedString("已忽略：栈顶已是同类型页面"))
                }
            },
            CYLPopPushDemoRow(title: cylDemoLocalizedString("cyl_pushViewController:（不同类型）"),
                              detail: cylDemoLocalizedString("push 一个不同类型的页面，正常 push")) { [weak self] in
                let other = CYLPopPushDemoOtherViewController()
                other.hidesBottomBarWhenPushed = true
                self?.cylPush(other, animated: true)
            },
            CYLPopPushDemoRow(title: cylDemoLocalizedString("cyl_pushOrPopToViewController:（栈中有同类型时 Pop）"),
                              detail: cylDemoLocalizedString("栈中已有演示页时，Pop 回最早的那个；否则 push 一个新的演示页")) { [weak self] in
                guard let self else { return }
                cylPushOrPop(to: Self.newDemoPage(), animated: true) { viewControllers, completionHandler in
                    completionHandler(!viewControllers.isEmpty, viewControllers.first, false, 0)
                }
            },
            CYLPopPushDemoRow(title: cylDemoLocalizedString("cyl_pushOrPopToViewController:（切换 Tab 后 Push）"),
                              detail: String(format: cylDemoLocalizedString("Pop 当前导航栈、选中「%@」，再向该 Tab push 一个新的演示页"), lastTitle)) { [weak self] in
                guard let self else { return }
                cylPushOrPop(to: Self.newDemoPage(), animated: true) { _, completionHandler in
                    completionHandler(false, nil, true, UInt(lastIndex))
                }
            },
            CYLPopPushDemoRow(title: "cyl_pushOrPopToViewController:…tabBarItemIdentifier:callback:",
                              detail: String(format: cylDemoLocalizedString("Pop 当前导航栈、选中标识为「%@」的 Tab，再向该 Tab push 一个新的演示页"), lastIdentifier)) { [weak self] in
                guard let self else { return }
                cylPushOrPop(to: Self.newDemoPage(), animated: true, tabBarItemIdentifier: lastIdentifier) { _, completionHandler in
                    // The index is ignored: the tab is selected by its identifier. index 被忽略：按标识选中 Tab。
                    completionHandler(false, nil, true, 0)
                }
            },
        ]

        sections = [popSelectRows, pushRows]
        sectionTitles = [cylDemoLocalizedString("Pop & Select（Pop 到栈底并切换 Tab）"), cylDemoLocalizedString("Push（防重复 Push / Push 或 Pop）")]
        tableView.reloadData()
    }

    private func showMessage(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: cylDemoLocalizedString("OK"), style: .default))
        present(alert, animated: true)
    }

    // MARK: - UITableViewDataSource

    func numberOfSections(in _: UITableView) -> Int {
        sections.count
    }

    func tableView(_: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].count
    }

    func tableView(_: UITableView, titleForHeaderInSection section: Int) -> String? {
        sectionTitles[section]
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        var cell: UITableViewCell! = tableView.dequeueReusableCell(withIdentifier: "row")
        if cell == nil {
            cell = UITableViewCell(style: .subtitle, reuseIdentifier: "row")
            cell.textLabel?.font = .systemFont(ofSize: 14, weight: .medium)
            cell.textLabel?.textColor = .systemBlue
            cell.detailTextLabel?.font = .systemFont(ofSize: 12)
            cell.detailTextLabel?.textColor = .secondaryLabel
            cell.detailTextLabel?.numberOfLines = 0
        }
        let row = sections[indexPath.section][indexPath.row]
        cell.textLabel?.text = row.title
        cell.detailTextLabel?.text = row.detail
        cell.cylWrapsTextLabels()
        cell.cylShowBadge(forRow: indexPath.row)
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        sections[indexPath.section][indexPath.row].action()
    }
}
