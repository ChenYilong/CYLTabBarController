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
 [EN] What the four tab pages of the Objective-C example share (docs/Swift-Migration.md, step 112): an inset grouped table with
      one tag list, whose first sections come from the page, followed by the shared demo sections (`UIViewController (CYLDemoSections)`)
      and badge samples; pull to refresh and placeholders (CYLTableViewPlaceHolder). The pages were four Objective-C copies of this code;
      Swift now, because `CYLBaseTableViewController` becomes an `open` Swift class in phase ②.
 [CN] Objective-C 示例四个 Tab 页面的共同部分（docs/Swift-Migration.md，第 112 步）：圆角分组表格中显示一个 TagList，先显示本页的分组，
      再显示共用的演示分组（`UIViewController (CYLDemoSections)`）与角标样例；下拉刷新与占位图（CYLTableViewPlaceHolder）。原为四份相同的
      Objective-C 代码；改为 Swift，因为第 ② 阶段 `CYLBaseTableViewController` 将成为 `open` 的 Swift 类。
 */
class CYLDemoBadgeTableViewController: CYLBaseTableViewController {

    /// [EN] The placeholder animation of this page. [CN] 本页占位图的动画类型。
    var placeholderAnimation: CYLDemoPlaceholderAnimation { .lottie }

    /// [EN] At least this many badge rows (every badge style has one). [CN] 至少这么多角标行（每种角标样式一行）。
    var minimumBadgeRowCount: Int { 15 }

    /// [EN] This page's own sections, prepended to the tag list's shared demo sections. [CN] 本页自己的分组，排在 TagList 共用演示分组之前。
    var pageSectionCount: Int { 0 }

    /// [EN] The tag list (`CYLDemoTagList`) is the first section of the table. [CN] TagList（`CYLDemoTagList`）是表格的第一个 section。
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
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        demoTagList?.reloadIfChanged(for: self)
    }

    /// [EN] Refreshes the list for a second. [CN] 刷新列表一秒钟。
    @objc func refresh() {
        tableView.cylHeader?.beginRefreshing()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            self?.tableView.cylHeader?.endRefreshing()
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
 [EN] The Objective-C example's page-owned sections followed by its shared demo sections (`UIViewController (CYLDemoSections)`, implemented in
      `CYLFlatDesignTableViewController.swift`) as the source of the shared tag list (`Example-Shared/CYLDemoTagList.swift`), which Example-Swift-04
      also compiles and so cannot name those Objective-C methods itself.
 [CN] Objective-C 示例中本页自己的分组以及共用演示分组（`UIViewController (CYLDemoSections)`，实现在 `CYLFlatDesignTableViewController.swift`）
      作为共用 TagList（`Example-Shared/CYLDemoTagList.swift`）的来源；Example-Swift-04 也编译该文件，因此它自己不能引用这些 Objective-C 方法。
 */
private final class CYLDemoObjCSectionSource: NSObject, CYLDemoTagSectionSource {
    private weak var host: UIViewController?
    private var page: CYLDemoBadgeTableViewController? { host as? CYLDemoBadgeTableViewController }
    private var pageSections: Int { page?.pageSectionCount ?? 0 }

    init(host: UIViewController) {
        self.host = host
    }

    func demoReading(_ body: () -> Void) {
        if let host { host.cyl_demoReading(body) } else { body() }
    }

    func demoSectionCount() -> Int { pageSections + (host?.cyl_demoSectionCount() ?? 0) }

    func demoRowCount(inSection section: Int) -> Int {
        guard section >= 0 else { return 0 }
        if section < pageSections, let page {
            return page.tableView(page.tableView, numberOfRowsInSection: page.tagListSectionCount + section)
        }
        return host?.cyl_demoRowCount(inSection: section - pageSections) ?? 0
    }

    func demoTitle(forSection section: Int) -> String? {
        guard section >= 0 else { return nil }
        if section < pageSections, let page {
            let tableSection = page.tagListSectionCount + section
            if let title = page.tableView(page.tableView, titleForHeaderInSection: tableSection) { return title }
            guard page.tableView(page.tableView, numberOfRowsInSection: tableSection) > 0 else { return nil }
            return page.pageCell(for: page.tableView, at: IndexPath(row: 0, section: tableSection)).textLabel?.text
        }
        return host?.cyl_demoTitle(forSection: section - pageSections)
    }

    func demoCell(for tableView: UITableView, at indexPath: IndexPath) -> UITableViewCell {
        if indexPath.section < pageSections, let page {
            let tableSection = page.tagListSectionCount + indexPath.section
            return page.pageCell(for: tableView, at: IndexPath(row: indexPath.row, section: tableSection))
        }
        let demoIndexPath = IndexPath(row: indexPath.row, section: indexPath.section - pageSections)
        return host?.cyl_demoCell(for: tableView, indexPath: demoIndexPath) ?? UITableViewCell()
    }

    func demoDidSelectRow(at indexPath: IndexPath, in tableView: UITableView) {
        if indexPath.section < pageSections, let page {
            let tableSection = page.tagListSectionCount + indexPath.section
            page.didSelectPageRow(at: IndexPath(row: indexPath.row, section: tableSection))
            return
        }
        let demoIndexPath = IndexPath(row: indexPath.row, section: indexPath.section - pageSections)
        host?.cyl_demoDidSelectRow(at: demoIndexPath, in: tableView)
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
