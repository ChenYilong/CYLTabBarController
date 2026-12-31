//
//  CYLDemoTagList.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import CYLTabBarController
import CollectionViewClassifyMenu
import CYLTableViewPlaceHolder

/**
 [EN] Where the tag list gets its sections from: the Objective-C example's `UIViewController (CYLDemoSections)` (through an adapter in
      `CYLDemoBadgeTableViewController.swift`) or a Swift page that implements this protocol itself (Example-Swift-04's
      `CYLBadgeTagTableViewController`). The cells are only read for their title, subtitle, icon and checkmark.
 [CN] TagList 的 section 来源：Objective-C 示例的 `UIViewController (CYLDemoSections)`（通过 `CYLDemoBadgeTableViewController.swift` 中的适配器），
      或由 Swift 页面自己实现本协议（Example-Swift-04 的 `CYLBadgeTagTableViewController`）。cell 只用于读取标题、副标题、图标与勾号。
 */
protocol CYLDemoTagSectionSource: AnyObject {
    func demoSectionCount() -> Int
    func demoRowCount(inSection section: Int) -> Int
    func demoTitle(forSection section: Int) -> String?
    func demoCell(for tableView: UITableView, at indexPath: IndexPath) -> UITableViewCell
    func demoDidSelectRow(at indexPath: IndexPath, in tableView: UITableView)
}

/**
 [EN] The demo sections (`CYLDemoTagSectionSource`) as a CollectionViewClassifyMenu tag list (docs/instructions/examples.md,
      "Demo lists that need sections use a ClassifyMenu tag list"): one tag per row (its main title and icon; the subtitle is the
      long-press callout), a titled header per section, tags as wide as their title, titles that wrap up to 3 lines, a More / Less
      icon as the last tag after 3 rows of tags, the library's Liquid Glass tag style and a clear list background, so the page's grouped
      background shows. A tap does what tapping the old row did. The badge samples are tags too: a round badge image before the title
      (`CYLTag.badgeText` / `badgeColor` / `badgeAccessibilityLabel`, drawn by `CYLTagDataSource.menuImageForItem(at:)`). The twin of HarmonyOS `demoTagText`, Android `DemoTagList.tagText` and the mini
      program `cylTagText`.
 [CN] 演示 section（`UIViewController (CYLDemoSections)`）以 CollectionViewClassifyMenu 的 TagList 显示：每行一个 Tag（主标题与图标；
      副标题为长按浮层），每个分组有标题，Tag 宽度随标题自适应，标题最多换行 3 行，超过 3 行 Tag 后最后一个 Tag 是 More / Less 图标，
      使用库的液态玻璃 Tag 样式与透明的列表背景，让页面的分组背景显示出来。点击 Tag 与点击原行效果相同。角标样例也是 Tag：
      标题前的圆形角标图片（`CYLTag.badgeText` / `badgeColor` / `badgeAccessibilityLabel`，由 `CYLTagDataSource.menuImageForItem(at:)` 绘制）。对应 HarmonyOS 的 `demoTagText`、Android 的 `DemoTagList.tagText` 与小程序的 `cylTagText`。
 */
@objc(CYLDemoTagList)
final class CYLDemoTagList: NSObject, CYLMenuDelegate {

    @objc static let titleMaxLines = 3
    @objc static let visibleRows = 3

    private static let brackets = try? NSRegularExpression(pattern: "\\s*[（(]([^）)]*)[）)]")

    /**
     [EN] A tag's title is short: what a row's title says in brackets, "(…)" or "（…）", moves behind the row's subtitle (joined by " · ";
          shown on a long press). A title that is only brackets stays as it is. Returns the title and the subtitle ("" for none).
     [CN] Tag 的标题要短：行标题中括号「(…)」或「（…）」里的内容追加到行的副标题之后（以 " · " 连接，长按才显示）。只有括号的标题保持不变。
     */
    @objc static func tagText(title: String, subtitle: String?) -> [String] {
        guard let brackets else { return [title, subtitle ?? ""] }
        let range = NSRange(title.startIndex..., in: title)
        let notes = brackets.matches(in: title, range: range).compactMap { match -> String? in
            guard let note = Range(match.range(at: 1), in: title) else { return nil }
            let text = title[note].trimmingCharacters(in: .whitespaces)
            return text.isEmpty ? nil : text
        }
        let stripped = brackets.stringByReplacingMatches(in: title, range: range, withTemplate: "")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        if stripped.isEmpty { return [title, subtitle ?? ""] }
        let parts = [subtitle].compactMap { $0 }.filter { !$0.isEmpty } + notes
        return [stripped, parts.joined(separator: " · ")]
    }

    /// [EN] Where the sections come from; weak, because a Swift page that is its own source also owns this list. [CN] section 的来源；弱引用，因为作为自身来源的 Swift 页面同时持有本 TagList。
    private weak var source: CYLDemoTagSectionSource?
    /// [EN] Keeps an adapter source alive (a page that is its own source leaves this nil). [CN] 持有适配器来源（页面自身作为来源时为 nil）。
    var ownedSource: CYLDemoTagSectionSource?
    private weak var tableView: UITableView?
    /// [EN] The demo rows are made and run with this table: it has no window, so the rows never reload the real table. [CN] 演示行用这个表格生成与执行：它没有 window，行不会刷新真正的表格。
    private let sourceTable = UITableView(frame: .zero, style: .insetGrouped)
    /// [EN] The table's row 0 of section 0. [CN] 表格第 0 个 section 的唯一一行。
    @objc let cell = CYLDemoTagListCell()
    private var signature: String?
    /// [EN] One page: how many sections are shown at first and added by each load from the table's footer; 0 shows all.
    /// [CN] 一页的分组数：首次显示以及表格上拉加载每次追加的数量；0 表示全部显示。
    private var pageSize = 0
    /// [EN] The load-more footer (it stays after the last page and then shows "no more data"), and the scroll view it is on.
    /// [CN] 上拉加载控件（最后一页后仍保留并显示“没有更多数据”）及其所在的滚动视图。
    private weak var footer: CYLRefreshFooter?
    private weak var footerScrollView: UIScrollView?
    private weak var host: UIViewController?
    /// [EN] Installs the host's pull to refresh on the list when the list scrolls itself (the table's header then moves there); set by a host
    ///      whose table has one. A closure, so this file needs no placeholder code in the examples without pull to refresh.
    /// [CN] 列表自身滚动时，在列表上安装宿主的下拉刷新（表格的刷新头随之移到列表）；由表格带刷新头的宿主设置。使用闭包，没有下拉刷新的示例无需引入占位图代码。
    var installListRefresh: ((UIScrollView) -> Void)?
    private var listHasRefresh = false
    /// [EN] All sections, and how many of them the list shows. [CN] 全部分组，以及列表当前显示的数量。
    private var allSections: [[String: Any]] = []
    private var loadedCount = 0
    /**
     [EN] Grows when what a row shows may have changed: a tag tap on any page, a skin, the login state. A new way for a row's
          state to change must raise it too, or `reloadIfChanged(for:)` leaves the old tags on screen.
     [CN] 行显示的内容可能变化时增加：任一页面点击 Tag、切换皮肤、登录状态变化。行状态新增的变化途径也必须增加它，否则
          `reloadIfChanged(for:)` 会保留旧的 Tag。
     */
    private static var contentVersion = 0
    private static let contentObservers: [NSObjectProtocol] = [Notification.Name.cylThemeDidChange, .cylTabBarLoginStateDidChange].map { name in
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in contentVersion += 1 }
    }
    /// [EN] The `contentVersion` that `reloadIfChanged(for:)` last built. [CN] `reloadIfChanged(for:)` 上次构建时的 `contentVersion`。
    private var builtVersion: Int?
    private var rowCounts: [Int] = []
    private var badgeRowCount = 0
    private var badgeCell: ((Int) -> UITableViewCell)?
    private var didSelectBadgeRow: ((Int) -> Void)?
    /// [EN] The badge samples whose badge a tap cleared, as tapping the old row cleared its badge. [CN] 已被点击清除角标的角标样例，与点击旧行清除其角标相同。
    private var clearedBadgeRows = Set<Int>()

    /// [EN] Makes the tag list; the host's table shows `cell` as the only row of its first section. [CN] 生成 TagList；宿主的表格把 `cell` 作为第一个 section 的唯一一行显示。
    @discardableResult
    static func install(on tableView: UITableView, host: UIViewController, source: CYLDemoTagSectionSource, badgeRowCount: Int,
                        badgeCell: @escaping (Int) -> UITableViewCell, didSelectBadgeRow: @escaping (Int) -> Void,
                        pageSize: Int = 5) -> CYLDemoTagList {
        _ = contentObservers
        let list = CYLDemoTagList()
        list.pageSize = pageSize
        list.host = host
        list.source = source
        list.badgeRowCount = badgeRowCount
        list.badgeCell = badgeCell
        list.didSelectBadgeRow = didSelectBadgeRow
        // [EN] The page behind the glass is a gradient (light and dark), so the glass has colors to bend and blur. [CN] 玻璃之后的页面是渐变色（浅色与深色），玻璃才有可折射、可模糊的颜色。
        tableView.backgroundView = CYLDemoGradientView()
        list.tableView = tableView
        list.cell.tableView = tableView
        list.cell.list.menuDelegate = list
        list.cell.scrollModeDidChange = { [weak list] in list?.applyScrollMode() }
        // [EN] A skin picked from the menu or the sheet changes the rows' subtitles. [CN] 从菜单或弹出列表选择皮肤会改变各行的副标题。
        host.view.cyl_themeDidChangeBlock = { [weak list] in list?.reload() }
        // [EN] Row icons depend on the appearance: build the tags again in light / dark. [CN] 行图标取决于外观：浅色 / 深色切换时重新生成 Tag。
        list.cell.colorAppearanceDidChange = { [weak list] in list?.reload() }
        list.reload()
        list.showsFirstPageOnRefresh(tableView)
        return list
    }

    /**
     [EN] For `viewWillAppear`: a tab switch alone changes no row, and reading every row again delays the switch, so `reload()`
          runs only when `contentVersion` moved since the last time here (and the first time).
     [CN] 用于 `viewWillAppear`：仅切换 Tab 不会改变任何行，而重新读取所有行会拖慢切换，因此只有 `contentVersion` 在上次调用后
          变化时（以及首次）才执行 `reload()`。
     */
    @objc(reloadIfChangedForHost:) func reloadIfChanged(for host: UIViewController) {
        let version = Self.contentVersion
        guard builtVersion != version else { return }
        reload()
        // [EN] A cancelled swipe back stays on the pushed page, which may still change rows. [CN] 取消的侧滑返回仍停留在推入的页面，该页面还可能改变行。
        let waits = host.transitionCoordinator?.animate(alongsideTransition: nil) { [weak self] context in
            if !context.isCancelled { self?.builtVersion = version }
        } ?? false
        if !waits { builtVersion = version }
    }

    /// [EN] Whether `loadMoreSections()` has sections left to add. [CN] `loadMoreSections()` 是否还有分组可追加。
    @objc var hasMoreSections: Bool { loadedCount < allSections.count }

    /// [EN] Adds the next `pageSize` sections; the shown ones are not rebuilt. [CN] 追加接下来的 `pageSize` 个分组，已显示的分组不重建。
    @objc func loadMoreSections() {
        guard hasMoreSections else { return }
        let next = Array(allSections[loadedCount..<min(loadedCount + pageSize, allSections.count)])
        loadedCount += next.count
        cell.list.appendSections(next)
        cell.setNeedsLayout()
    }

    /// [EN] After a pull to refresh: the first page only, rows read again, the load-more footer armed again.
    /// [CN] 下拉刷新后：只显示第一页，重新读取各行，上拉加载控件重新启用。
    @objc func showFirstPage() {
        signature = nil
        loadedCount = 0
        reload()
    }

    /// [EN] Adds `showFirstPage()` to the refresh header of `scrollView`; a second tap on the tab starts the same header.
    /// [CN] 让 `scrollView` 的刷新头执行 `showFirstPage()`；再次点击 Tab 触发的是同一个刷新头。
    private func showsFirstPageOnRefresh(_ scrollView: UIScrollView) {
        guard let header = scrollView.cylHeader, let refresh = header.refreshingBlock else { return }
        header.refreshingBlock = { [weak self] in
            self?.showFirstPage()
            refresh()
        }
    }

    /// [EN] Builds the tags again when a row's title, subtitle or checkmark changed; the sections the user expanded stay expanded. [CN] 行的标题、副标题或勾号变化时重新生成 Tag；用户已展开的分组保持展开。
    @objc func reload() {
        guard let source else { return }
        let sectionCount = source.demoSectionCount()
        var sections: [[String: Any]] = []
        var counts: [Int] = []
        for section in 0..<sectionCount {
            let rows = source.demoRowCount(inSection: section)
            counts.append(rows)
            let items: [[String: Any]] = (0..<rows).map { row in
                Self.item(from: source.demoCell(for: sourceTable, at: IndexPath(row: row, section: section)), identifier: "\(section)-\(row)")
            }
            sections.append([CYLTagSectionKey.title: source.demoTitle(forSection: section) ?? "", CYLTagSectionKey.items: items])
        }
        let traits = tableView?.traitCollection ?? UITraitCollection(userInterfaceStyle: .light)
        // [EN] The badge samples are tags too (docs/instructions/examples.md): the sample's title, its page, its icon and its badge. [CN] 角标样例也是 Tag（docs/instructions/examples.md）：样例的标题、页面、图标与角标。
        if let badgeCell, badgeRowCount > 0 {
            counts.append(badgeRowCount)
            sections.append([CYLTagSectionKey.title: cylDemoLocalizedString("角标"),
                             CYLTagSectionKey.items: (0..<badgeRowCount).map { Self.badgeItem(from: badgeCell($0), row: $0, cleared: clearedBadgeRows.contains($0)) }])
        }
        let newSignature = sections.map { section in
            let items = (section[CYLTagSectionKey.items] as? [[String: Any]]) ?? []
            return ((section[CYLTagSectionKey.title] as? String) ?? "") + "|" + items.map {
                "\($0[CYLTagItemKey.title] ?? "")-\($0[CYLTagItemKey.subtitle] ?? "")"
            }.joined(separator: "|")
        }.joined(separator: "||") + "|cleared:" + clearedBadgeRows.sorted().map(String.init).joined(separator: ",") + "|style:\(traits.userInterfaceStyle.rawValue)"
        guard newSignature != signature else { return }
        let expanded = (0..<sectionCount).filter { signature != nil && cell.list.isSectionExpanded($0) }
        signature = newSignature
        rowCounts = counts
        allSections = sections
        // [EN] A rebuild keeps the pages already loaded. [CN] 重建时保留已加载的分页。
        loadedCount = pageSize > 0 ? min(max(loadedCount, pageSize), sections.count) : sections.count
        cell.list.applyConfiguration(Self.configuration(sections: Array(sections.prefix(loadedCount))))
        // [EN] The configuration turns scrolling off; keep the current mode. [CN] 配置会关闭滚动；保持当前模式。
        cell.list.isScrollEnabled = cell.scrollsItself
        expanded.forEach { cell.list.setExpanded(true, forSection: $0, animated: false) }
        cell.setNeedsLayout()
        updateFooter()
    }

    /**
     [EN] When the list scrolls itself (it then reuses its cells, so a tab switch lays out only what is on screen), pull to
          refresh, the load-more footer and the tab bar's scroll hiding follow the list instead of the table.
     [CN] 列表自身滚动时（此时复用 cell，切换 Tab 只需布局屏幕上的内容），下拉刷新、上拉加载与 TabBar 滚动隐藏跟随列表而非表格。
     */
    private func applyScrollMode() {
        let scrolls = cell.scrollsItself
        cell.list.isScrollEnabled = scrolls
        if let host, #available(iOS 15.0, *) {
            host.setContentScrollView(scrolls ? cell.list.scrollView : nil, for: [.top, .bottom])
        }
        if scrolls, !listHasRefresh, let installListRefresh {
            listHasRefresh = true
            tableView?.cylHeader = nil
            installListRefresh(cell.list.scrollView)
            showsFirstPageOnRefresh(cell.list.scrollView)
        }
        updateFooter()
    }

    /// [EN] Adds the footer when sections remain; it stays attached after the last one and is re-armed if a rebuild adds sections.
    /// [CN] 有分组剩余时添加上拉加载控件；耗尽后仍保留，重建增加分组时重新启用。
    private func updateFooter() {
        guard let tableView else { return }
        let target: UIScrollView = cell.scrollsItself ? cell.list.scrollView : tableView
        if footer != nil, footerScrollView !== target {
            footerScrollView?.cylFooter = nil
            footer = nil
        }
        guard hasMoreSections else { return }
        if let footer {
            if footer.isNoMoreData { footer.resetNoMoreData() }
            return
        }
        let footer = CYLRefreshAutoNormalFooter { [weak self] in
            self?.loadMoreSections()
            // [EN] Ended on the next turn: this block runs inside the footer's state setter, which would then draw
            //      "Loading..." over the finished state.
            // [CN] 在下一轮主循环结束刷新：本闭包在刷新尾的 state setter 内执行，同步结束后 setter 会再画出“加载中”。
            DispatchQueue.main.async {
                guard let self else { return }
                if self.hasMoreSections {
                    self.footer?.endRefreshing()
                } else {
                    self.footer?.endRefreshingWithNoMoreData()
                }
            }
        }
        target.cylFooter = footer
        self.footer = footer
        footerScrollView = target
    }

    /// [EN] A tag from a row's cell: its main title and icon, its subtitle (and a checkmark) as the callout. [CN] 由一行的 cell 生成 Tag：主标题与图标，副标题（及勾号）为浮层。
    private static func item(from cell: UITableViewCell, identifier: String) -> [String: Any] {
        let mark = cell.accessoryType == .checkmark ? "✓" : nil
        let text = tagText(title: cell.textLabel?.text ?? "",
                           subtitle: [mark, cell.detailTextLabel?.text].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
        var item: [String: Any] = [CYLTagItemKey.identifier: identifier, CYLTagItemKey.title: text[0]]
        if !text[1].isEmpty { item[CYLTagItemKey.subtitle] = text[1] }
        if let image = cell.imageView?.image { item[CYLTagItemKey.image] = image }
        return item
    }

    /**
     [EN] A badge sample's tag: the old row's title and subtitle, the plain icon, and the badge as values (`badgeValue`, `badgeAttributes`): the tag draws the
          badge itself, so the icon is centred, keeps its size and stays the same once the badge is `cleared`. No image is rendered here.
     [CN] 角标样例的 Tag：旧行的标题与副标题、原图标，以及作为值的角标（`badgeValue`、`badgeAttributes`）：角标由 Tag 自己绘制，因此图标居中、尺寸不变，
          `cleared` 后也一样。这里不渲染任何图片。
     */
    private static func badgeItem(from cell: UITableViewCell, row: Int, cleared: Bool) -> [String: Any] {
        var result = item(from: cell, identifier: "badge-\(row)")
        let sample = UITableViewCell.cylBadgeSampleItem(forRow: row)
        result[CYLTagItemKey.image] = sample.icon
        // [EN] The sample's own icon size, as on the old row, with or without its badge. [CN] 与旧行相同，按样例图标自身尺寸显示，有无角标都一样。
        result[CYLTagItemKey.keepsImageSize] = true
        if !cleared {
            result[CYLTagItemKey.badgeValue] = sample.value
            result[CYLTagItemKey.badgeAttributes] = sample.attributes
        }
        return result
    }

    /// [EN] true after the user switched the example to flat; unset is Liquid Glass. [CN] 用户把示例切换为扁平后为 true；未设置时为液态玻璃。
    @objc static var usesFlatStyle: Bool { UserDefaults.standard.bool(forKey: "CYLDemoFlatStyle") }

    private static var styleConfiguration: [String: Any] {
        let background = usesFlatStyle ? "flat" : "liquidGlass"
        return [
        // [EN] `leading`: a wrapped title starts at the leading margin, not centered. [CN] `leading`：换行的标题从起始边距开始，不居中。
        CYLMenuStyleKey.titleMaxLines: titleMaxLines, CYLMenuStyleKey.contentAlignment: "leading", CYLMenuStyleKey.backgroundStyle: background,
        CYLMenuStyleKey.backgroundColor: "#00000000",
        // [EN] Each section is a Liquid Glass card (pin bbe56951 or newer). [CN] 每个分组是一张液态玻璃卡片（pin bbe56951 或更新）。
        CYLMenuStyleKey.sectionStyle: "insetGrouped",
        // [EN] No side inset: the cards line up with the table's own rounded sections (the cell is already inset). [CN] 左右无边距：卡片与表格自己的圆角分组对齐（cell 本身已有边距）。
        CYLMenuStyleKey.sectionInsets: "{10, 0, 10, 0}", CYLMenuStyleKey.sectionBackgroundStyle: background,
        ]
    }

    /// [EN] The tag list configuration of `sections`. [CN] `sections` 的 TagList 配置。
    static func configuration(sections: [[String: Any]]) -> [String: Any] {
        [
            // [EN] `none`: a tap selects nothing but still reports the item, so the host runs the row's action. [CN] `none`：点击不选中，仍回调条目，由宿主执行该行的动作。
            CYLTagListKey.selectionMode: "none",
            CYLTagListKey.scrollEnabled: false,
            CYLTagListKey.longPressAction: "callout",
            CYLTagListKey.defaultVisibleRows: visibleRows,
            CYLTagListKey.foldControl: [CYLMenuFoldControlKey.position: "tail", CYLMenuFoldControlKey.content: "icon"],
            // [EN] Liquid Glass tags; a clear list background so the page's grouped background shows (the default is a fixed white, and the header texts follow dark mode). [CN] 液态玻璃 Tag；列表背景透明，显示页面的分组背景（默认是固定白色，而标题文字会随深色模式变化）。
            CYLTagListKey.style: styleConfiguration,
            CYLTagListKey.sections: sections,
        ]
    }

    // MARK: - CYLMenuDelegate

    func menu(_: Any, didSelectItemAt indexPath: IndexPath) {
        guard let source, indexPath.section < rowCounts.count, indexPath.item < rowCounts[indexPath.section] else { return }
        // [EN] A row may change state now or later (an action sheet, a pushed page), also state other tabs show. [CN] 行可能立即或稍后（操作表、推入的页面）改变状态，其他 Tab 也会显示这些状态。
        Self.contentVersion += 1
        if indexPath.section == source.demoSectionCount() {
            // [EN] As tapping the old row did: its badge is cleared first, then the host's action runs. [CN] 与点击旧行相同：先清除其角标，再执行宿主的动作。
            clearedBadgeRows.insert(indexPath.item)
            reload()
            didSelectBadgeRow?(indexPath.item)
            return
        }
        source.demoDidSelectRow(at: indexPath, in: sourceTable)
        // [EN] The row may change a title or a checkmark (a skin, a switch). [CN] 该行可能改变标题或勾号（皮肤、开关）。
        DispatchQueue.main.async { [weak self] in self?.reload() }
    }

    func menu(_: Any, didChangeContentHeight _: CGFloat) {
        cell.setNeedsLayout()
    }
}

/// [EN] The one table cell that holds the tag list and follows its height; clear, so the page's grouped background shows. [CN] 容纳 TagList 并跟随其高度的唯一表格 cell；背景透明，显示页面的分组背景。
@objc(CYLDemoTagListCell)
final class CYLDemoTagListCell: UITableViewCell {
    let list = CYLTagListView(frame: .zero)
    weak var tableView: UITableView?
    /// [EN] Whether the list is as tall as the page at most and scrolls itself; `-CYLDemoListScroll NO` keeps it as tall as its content. [CN] 列表是否最高为页面高度并自身滚动；`-CYLDemoListScroll NO` 保持与内容等高。
    private(set) var scrollsItself = false
    var scrollModeDidChange: (() -> Void)?
    private static let allowsListScroll = UserDefaults.standard.object(forKey: "CYLDemoListScroll") == nil
        || UserDefaults.standard.bool(forKey: "CYLDemoListScroll")
    var colorAppearanceDidChange: (() -> Void)?
    private var heightConstraint: NSLayoutConstraint!

    init() {
        super.init(style: .default, reuseIdentifier: nil)
        backgroundColor = .clear
        backgroundConfiguration = .clear()
        selectionStyle = .none
        accessibilityIdentifier = "cyl-demo-tag-list"
        list.backgroundColor = .clear
        list.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(list)
        heightConstraint = list.heightAnchor.constraint(equalToConstant: 44)
        // [EN] Below 1000 so a width that is not known yet never breaks the layout. [CN] 低于 1000，尚未确定宽度时不会破坏布局。
        heightConstraint.priority = UILayoutPriority(999)
        NSLayoutConstraint.activate([
            list.topAnchor.constraint(equalTo: contentView.topAnchor),
            list.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            list.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            list.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            heightConstraint,
        ])
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) is not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = contentView.bounds.width
        guard width > 0 else { return }
        var height = ceil(max(list.heightThatFitsWidth(width), list.contentHeight))
        // [EN] Only when the tag list is the table's one section: rows below it could not be reached. The table then has nothing
        //      to scroll.
        // [CN] 仅当 TagList 是表格唯一的 section 时：否则其下方的行无法到达。此时表格无需滚动。
        if Self.allowsListScroll, let tableView, tableView.numberOfSections == 1 {
            let page = floor(tableView.bounds.height - tableView.safeAreaInsets.top - tableView.safeAreaInsets.bottom)
            if page > 0 {
                height = min(height, page)
                if !scrollsItself {
                    scrollsItself = true
                    DispatchQueue.main.async { [weak self] in self?.scrollModeDidChange?() }
                }
            }
        }
        guard height > 0, abs(heightConstraint.constant - height) > 0.5 else { return }
        heightConstraint.constant = height
        // [EN] The table measures its rows again (after this layout pass). [CN] 表格重新测量各行（在本次布局之后）。
        DispatchQueue.main.async { [weak tableView] in tableView?.performBatchUpdates(nil) }
    }

    override func traitCollectionDidChange(_ previous: UITraitCollection?) {
        super.traitCollectionDidChange(previous)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previous) { colorAppearanceDidChange?() }
    }
}

/// [EN] The gradient page behind the tag list, in one place for every page of the example (docs/instructions/examples.md, "Liquid Glass first"):
/// a light base in light mode, a dark base in dark mode, moving in a wave. It stands still with Reduce Motion or `-CYLDemoStaticGradient YES`.
/// [CN] TagList 之后的渐变页面，示例的全部页面共用一处（docs/instructions/examples.md，“Liquid Glass first”）：浅色模式为浅色底，深色模式为深色底，
/// 以波浪方式流动。开启“减弱动态效果”或使用 `-CYLDemoStaticGradient YES` 时静止。
final class CYLDemoGradientView: UIView {
    private static let waveKey = "cylDemoWave"
    private let gradient = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        gradient.locations = [0, 1]
        layer.addSublayer(gradient)
        updateColors()
        // [EN] Core Animation drops animations in the background; Reduce Motion can change while the page is shown. [CN] 进入后台后 Core Animation 会移除动画；页面显示期间“减弱动态效果”可能改变。
        for name in [UIApplication.willEnterForegroundNotification, UIAccessibility.reduceMotionStatusDidChangeNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(updateWave), name: name, object: nil)
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) is not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateWave()
    }

    override func traitCollectionDidChange(_ previous: UITraitCollection?) {
        super.traitCollectionDidChange(previous)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previous) { updateColors() }
    }

    /// [EN] Only the geometry moves, so the light / dark change of the colors works during the animation. [CN] 只移动几何参数，因此动画期间颜色的浅色 / 深色切换仍然有效。
    @objc private func updateWave() {
        gradient.removeAnimation(forKey: Self.waveKey)
        guard window != nil, !UIAccessibility.isReduceMotionEnabled, !UserDefaults.standard.bool(forKey: "CYLDemoStaticGradient") else { return }
        let moves: [(String, Any, Any)] = [
            ("locations", [0.0, 0.55], [0.45, 1.0]),
            ("startPoint", CGPoint(x: 0, y: 0), CGPoint(x: 0.5, y: 0)),
            ("endPoint", CGPoint(x: 1, y: 0.8), CGPoint(x: 0.6, y: 1)),
        ]
        let wave = CAAnimationGroup()
        wave.animations = moves.map { keyPath, from, to in
            let animation = CABasicAnimation(keyPath: keyPath)
            animation.fromValue = from
            animation.toValue = to
            return animation
        }
        wave.duration = 4
        wave.autoreverses = true
        wave.repeatCount = .infinity
        wave.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        gradient.add(wave, forKey: Self.waveKey)
    }

    private func updateColors() {
        // [EN] #00033F and #00FFBC (the owner's iTerm2 colors): into white in light mode, on the navy in dark mode. [CN] #00033F 与 #00FFBC（所有者的 iTerm2 颜色）：浅色模式混入白色，深色模式铺在深蓝底上。
        let hexes = traitCollection.userInterfaceStyle == .dark ? [0x00033F, 0x005B6B] : [0xA6FFE8, 0xB8B8C9]
        gradient.colors = hexes.map { UIColor(red: CGFloat(($0 >> 16) & 0xFF) / 255, green: CGFloat(($0 >> 8) & 0xFF) / 255, blue: CGFloat($0 & 0xFF) / 255, alpha: 1).cgColor }
    }
}
