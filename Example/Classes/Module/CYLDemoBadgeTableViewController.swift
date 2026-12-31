//
//  CYLDemoBadgeTableViewController.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import CYLTabBarController
import CYLTableViewPlaceHolder

/**
 [EN] What the four tab pages of the Objective-C example share (docs/Swift-Migration.md, step 112): inset grouped sections, the
      shared demo sections first (`UIViewController (CYLDemoSections)`), then this page's badge rows; pull to refresh and the
      placeholders (CYLTableViewPlaceHolder). The pages were four Objective-C copies of this code; Swift now, because
      `CYLBaseTableViewController` becomes an `open` Swift class in phase ②.
 [CN] Objective-C 示例四个 Tab 页面的共同部分（docs/Swift-Migration.md，第 112 步）：圆角分组样式，先显示共用的演示 section
      （`UIViewController (CYLDemoSections)`），再显示本页的角标行；下拉刷新与占位图（CYLTableViewPlaceHolder）。原为四份相同的
      Objective-C 代码；改为 Swift，因为第 ② 阶段 `CYLBaseTableViewController` 将成为 `open` 的 Swift 类。
 */
class CYLDemoBadgeTableViewController: CYLBaseTableViewController {

    /// [EN] The placeholder animation of this page. [CN] 本页占位图的动画类型。
    var placeholderAnimation: CYLDemoPlaceholderAnimation { .lottie }

    /// [EN] At least this many badge rows (every badge style has one). [CN] 至少这么多角标行（每种角标样式一行）。
    var minimumBadgeRowCount: Int { 15 }

    /// [EN] This page's own table sections after the tag list section (the badge samples are tags). [CN] TagList 一组之后本页自己的表格 section 数（角标样例是 Tag）。
    var pageSectionCount: Int { 0 }

    /// [EN] The demo sections are one tag list (`CYLDemoTagList`) in the first section of the table. [CN] 演示 section 是表格第一个 section 中的一个 TagList（`CYLDemoTagList`）。
    final var tagListSectionCount: Int { 1 }

    /// [EN] The demo sections' tag list. [CN] 演示 section 的 TagList。
    private var demoTagList: CYLDemoTagList?

    init() {
        // [EN] Inset grouped sections with rounded corners, as in the Settings app. [CN] 与系统“设置”相同的圆角分组样式。
        super.init(style: .insetGrouped)
    }

    override init(style: UITableView.Style) {
        super.init(style: style)
    }

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        UITableViewCell.cylSetUpAutomaticRowHeight(for: tableView)
        // [EN] The grouped background, so the rounded sections stand out. [CN] 分组背景色，使圆角分组清晰可见。
        view.backgroundColor = .systemGroupedBackground
        tableView.cylHeader = CYLRefreshNormalHeader(refreshingBlock: { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self?.tableView.cylHeader?.endRefreshing()
            }
        })
        // [EN] Pull to refresh, empty / no-network placeholders and the offline red bar.
        // [CN] 下拉刷新、无数据 / 无网络占位图与断网红条。
        CYLDemoPlaceholder.install(on: tableView, in: self, animation: placeholderAnimation, refresh: nil)
        // [EN] The badge samples are tags: a scratch cell supplies each one's title and subtitle, a tap does what tapping the row did. [CN] 角标样例是 Tag：用临时 cell 提供标题与副标题，点击效果与点击原行相同。
        let badgeSection = tagListSectionCount + pageSectionCount
        demoTagList = CYLDemoTagList.install(on: tableView, host: self, badgeRowCount: max(minimumBadgeRowCount, UITableViewCell.cylBadgeStyleCount()),
                                             badgeCell: { [weak self] row in
            let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
            self?.configure(cell, for: IndexPath(row: row, section: badgeSection))
            return cell
        }, didSelectBadgeRow: { [weak self] row in
            self?.didSelectPageRow(at: IndexPath(row: row, section: badgeSection))
        })
        demoTagList?.installListRefresh = { [weak self] scrollView in
            guard let self else { return }
            CYLDemoPlaceholder.install(on: scrollView, in: self, animation: self.placeholderAnimation, refresh: nil)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        demoTagList?.reloadIfChanged(for: self)
    }

    /// [EN] Refreshes the list for a second. [CN] 刷新列表一秒钟。
    @objc func refresh() {
        // [EN] The header is on the tag list when the list scrolls itself. [CN] 列表自身滚动时，刷新头在列表上。
        var list: UIScrollView = tableView
        if #available(iOS 15.0, *) { list = contentScrollView(for: .bottom) ?? tableView }
        list.cylHeader?.beginRefreshing()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak list] in
            list?.cylHeader?.endRefreshing()
        }
    }

    /// [EN] A badge row: the badge sample as the title, the page as the subtitle; both wrap. [CN] 角标行：角标样例为主标题，页面为副标题；均可换行。
    func configure(_ cell: UITableViewCell, for indexPath: IndexPath) {
        cell.cylShowBadge(forRow: indexPath.row)
        cell.textLabel?.text = UITableViewCell.cylBadgeTitle(forRow: indexPath.row)
        cell.detailTextLabel?.text = String(format: cylDemoLocalizedString("%@ CYLTabBarController on iOS %@"), title ?? "",
                                            "\(Float(UIDevice.current.systemVersion) ?? 0)")
        cell.cylWrapsTextLabels()
    }

    /// [EN] A row of this page (not of the demo sections). [CN] 本页的行（不属于演示 section）。
    func pageCell(for tableView: UITableView, at indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "Cell") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "Cell")
        configure(cell, for: indexPath)
        return cell
    }

    /// [EN] A tap on a row of this page (not of the demo sections). [CN] 点击本页的行（不属于演示 section）。
    func didSelectPageRow(at _: IndexPath) {
        // [EN] This page has no rows of its own to act on. [CN] 本页没有需要处理的自有行。
    }

    // MARK: - UITableViewDataSource / UITableViewDelegate

    /// [EN] This page's own rows are tags too (the first sections of the tag list), so the list can scroll itself. [CN] 本页自有行也是 Tag（TagList 的前几个分组），列表因此可以自身滚动。
    override func numberOfSections(in _: UITableView) -> Int {
        tagListSectionCount
    }

    override func tableView(_ _: UITableView, titleForHeaderInSection _: Int) -> String? {
        nil
    }

    override func tableView(_ _: UITableView, numberOfRowsInSection section: Int) -> Int {
        section < tagListSectionCount ? 1 : 0
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.section < tagListSectionCount, let demoTagList {
            return demoTagList.cell
        }
        return pageCell(for: tableView, at: indexPath)
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard indexPath.section >= tagListSectionCount else { return }
        tableView.deselectRow(at: indexPath, animated: true)
        didSelectPageRow(at: indexPath)
    }
}

/**
 [EN] The Objective-C example's demo sections (`UIViewController (CYLDemoSections)`, implemented in `CYLFlatDesignTableViewController.swift`) as the source of the
      shared tag list (`Example-Shared/CYLDemoTagList.swift`), which Example-Swift-04 also compiles and so cannot name those Objective-C methods itself.
 [CN] Objective-C 示例的演示 section（`UIViewController (CYLDemoSections)`，实现在 `CYLFlatDesignTableViewController.swift`）作为共用 TagList
      （`Example-Shared/CYLDemoTagList.swift`）的来源；Example-Swift-04 也编译该文件，因此它自己不能引用这些 Objective-C 方法。
 */
private final class CYLDemoObjCSectionSource: NSObject, CYLDemoTagSectionSource {
    private weak var host: UIViewController?

    init(host: UIViewController) {
        self.host = host
    }

    /// [EN] The page's own rows come first (they are on screen at once), then the demo sections. [CN] 本页自有行在前（首屏可见），然后是演示 section。
    private var page: CYLDemoBadgeTableViewController? { host as? CYLDemoBadgeTableViewController }
    private var pageSections: Int { page?.pageSectionCount ?? 0 }

    private func pagePath(_ indexPath: IndexPath) -> IndexPath {
        IndexPath(row: indexPath.row, section: (page?.tagListSectionCount ?? 0) + indexPath.section)
    }

    private func demoPath(_ indexPath: IndexPath) -> IndexPath {
        IndexPath(row: indexPath.row, section: indexPath.section - pageSections)
    }

    func demoSectionCount() -> Int { pageSections + (host?.cyl_demoSectionCount() ?? 0) }

    func demoRowCount(inSection section: Int) -> Int {
        if let page, section < pageSections {
            return page.tableView(page.tableView, numberOfRowsInSection: page.tagListSectionCount + section)
        }
        return host?.cyl_demoRowCount(inSection: section - pageSections) ?? 0
    }

    func demoTitle(forSection section: Int) -> String? {
        guard let page, section < pageSections else { return host?.cyl_demoTitle(forSection: section - pageSections) }
        let path = IndexPath(row: 0, section: page.tagListSectionCount + section)
        // [EN] A section header needs a title; a row without one above it gives its own. [CN] 分组标题必填；上方没有标题的行使用自身标题。
        return page.tableView(page.tableView, titleForHeaderInSection: path.section) ?? page.pageCell(for: page.tableView, at: path).textLabel?.text
    }

    func demoCell(for tableView: UITableView, at indexPath: IndexPath) -> UITableViewCell {
        if let page, indexPath.section < pageSections { return page.pageCell(for: page.tableView, at: pagePath(indexPath)) }
        return host?.cyl_demoCell(for: tableView, indexPath: demoPath(indexPath)) ?? UITableViewCell()
    }

    func demoDidSelectRow(at indexPath: IndexPath, in tableView: UITableView) {
        if let page, indexPath.section < pageSections {
            page.didSelectPageRow(at: pagePath(indexPath))
            return
        }
        host?.cyl_demoDidSelectRow(at: demoPath(indexPath), in: tableView)
    }
}

extension CYLDemoTagList {
    /// [EN] The Objective-C entry (`CYLFlatDesignTableViewController.swift`): the host's `CYLDemoSections` are the source. [CN] Objective-C 入口（`CYLFlatDesignTableViewController.swift`）：宿主的 `CYLDemoSections` 为来源。
    @discardableResult
    @objc(installOnTableView:host:badgeRowCount:badgeCell:didSelectBadgeRow:)
    static func install(on tableView: UITableView, host: UIViewController, badgeRowCount: Int, badgeCell: @escaping (Int) -> UITableViewCell,
                        didSelectBadgeRow: @escaping (Int) -> Void) -> CYLDemoTagList {
        let source = CYLDemoObjCSectionSource(host: host)
        let list = install(on: tableView, host: host, source: source, badgeRowCount: badgeRowCount, badgeCell: badgeCell, didSelectBadgeRow: didSelectBadgeRow)
        list.ownedSource = source
        return list
    }
}
