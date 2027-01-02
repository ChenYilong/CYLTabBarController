//
//  CYLMoreSheet.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit

#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif
#if canImport(CYLBadge)
import CYLBadge
#endif

/**
 [EN] The UIKit calls the sheet depends on. Unit tests replace them: a test bundle without a host app never completes a
      presentation.
 [CN] 面板依赖的 UIKit 调用。单元测试会替换它们：没有宿主 App 的测试包无法完成弹出过程。
 */
struct CYLMoreSheetScreen {
    var presented: (UIViewController) -> UIViewController? = { $0.presentedViewController }
    var present: (UIViewController, UIViewController) -> Void = { $0.present($1, animated: true) }
    var dismiss: (UIViewController, @escaping () -> Void) -> Void = { $0.dismiss(animated: true, completion: $1) }
    var presenting: (UIViewController) -> UIViewController? = { $0.presentingViewController }
}

/**
 [EN] What the "More" sheet needs from its controller. The public names come with the API of docs/More-Sheet.md.
 [CN] 「更多」面板从控制器读取的设置；公开名称随 docs/More-Sheet.md 的 API 一起提供。
 */
final class CYLMoreSheetState {
    var reorderingEnabled = true
    var storageKey: String?
    var store = CYLTabOrderStore()
    var screen = CYLMoreSheetScreen()
    /// [EN] Called after each move or restore that changes the order. [CN] 每次改变顺序的移动或还原之后调用。
    var didReorder: (([String]) -> Void)?
    var didReorderTabsBlock: ((CYLTabBarController, [String]) -> Void)?
    /// [EN] The tabs in the order the app set them, without the plus button's slot, and their identifiers in that order.
    /// [CN] App 设置时的 Tab 顺序（不含 PlusButton 的 slot）及同一顺序的标识。
    var appTabs: [UIViewController] = []
    var appIdentifiers: [String?] = []
    /// [EN] The reordered attributes the library last wrote; nil while the bar shows the app's own order.
    /// [CN] 库最近一次写入的重排属性；栏上显示 App 自身顺序时为 nil。
    var writtenAttributes: [[AnyHashable: Any]]?
    /// [EN] Counts the library's own settings of the tabs or the selection: meanwhile nothing is captured or reported.
    /// [CN] 库自身设置 Tab 或选中项的层数：期间不记录、不上报。
    var applyingDepth = 0
    var isApplying: Bool { applyingDepth > 0 }
    /// [EN] A row of the sheet or of the card is being selected: no tab button was tapped, so no control is reported.
    /// [CN] 正在选中面板或卡片中的行：没有点击任何 Tab 按钮，因此不上报控件。
    var suppressesControlReport = false
    /// [EN] The switch or the key changed while the sheet was open. [CN] 面板打开期间开关或 key 发生了变化。
    var needsRefresh = false
    /// [EN] Called after a row of the card opened by a long press on "More" selects its tab (the host views).
    /// [CN] 长按「更多」打开的卡片中某行选中 Tab 后调用（宿主视图使用）。
    var didChooseFromCard: ((UIViewController) -> Void)?

    init(storageKey: String) {
        self.storageKey = storageKey
    }
}

private enum CYLMoreSheetKeys {
    static var state: UInt8 = 0
    /// [EN] The number of first tabs that do not move. [CN] 固定不动的前若干个 Tab 数。
    static let lockedCount = 1
}

extension CYLTabBarController {

    /// [EN] The state if it exists: read this while the controller may be torn down. [CN] 已存在的状态：控制器可能正在销毁时使用。
    var cylExistingMoreSheetState: CYLMoreSheetState? {
        objc_getAssociatedObject(self, &CYLMoreSheetKeys.state) as? CYLMoreSheetState
    }

    var cylMoreSheetState: CYLMoreSheetState {
        if let state = cylExistingMoreSheetState { return state }
        let state = CYLMoreSheetState(storageKey: "cyl.tabOrder." + String(describing: type(of: self)))
        objc_setAssociatedObject(self, &CYLMoreSheetKeys.state, state, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return state
    }

    /// [EN] The sheet on screen, or nil. [CN] 屏幕上的面板，没有时为 nil。
    var cylPresentedMoreSheet: CYLMoreSheetViewController? {
        // [EN] Read without creating the state: this also runs while the controller is torn down.
        // [CN] 只读取、不创建状态：控制器销毁过程中也会执行到这里。
        let screen = cylExistingMoreSheetState?.screen ?? CYLMoreSheetScreen()
        let presented = screen.presented(self) ?? viewIfLoaded?.window?.rootViewController.flatMap(screen.presented)
        let sheet = (presented as? UINavigationController)?.viewControllers.first as? CYLMoreSheetViewController
        return sheet?.owner === self ? sheet : nil
    }

    /**
     [EN] The one rule for a tab's identifier: `CYLTabBarItemIdentifier` in its attributes. A value set only on the view
          controller is not used (the sheet, the launch and the later sets must read the same source), nor is the default of
          `cyl_tabBarItemIdentifier`, which depends on the tab's position. All nil when the attributes do not match the tabs
          one to one.
     [CN] 取 Tab 标识的唯一规则：属性中的 `CYLTabBarItemIdentifier`。只设置在控制器上的值不使用（面板、启动与之后的设置必须读取同一来源），
          `cyl_tabBarItemIdentifier` 的默认值也不使用（它取决于 Tab 的位置）。属性与 Tab 数量不一致时全部为 nil。
     */
    func cylTabIdentifiers(of tabs: [UIViewController], attributes: [[AnyHashable: Any]]) -> [String?] {
        guard attributes.count == tabs.count else { return tabs.map { _ in nil } }
        return attributes.map { $0[cylTabBarItemIdentifier] as? String }
    }

    /// [EN] The identifiers of the displayed tabs. [CN] 当前显示的各 Tab 的标识。
    func cylExplicitTabIdentifiers() -> [String?] {
        cylTabIdentifiers(of: cylViewControllersByRemovingPlusSlot(viewControllers),
                          attributes: cylTabBarItemsAttributesByRemovingPlusSlot(tabBarItemsAttributes) ?? [])
    }

    /// [EN] The identifiers of the displayed tabs, in the app's own order. [CN] 当前各 Tab 的标识，按 App 自身顺序排列。
    func cylAppOrderIdentifiers() -> [String?] {
        let shown = cylViewControllersByRemovingPlusSlot(viewControllers)
        let identifiers = cylExplicitTabIdentifiers()
        let appTabs = cylMoreSheetState.appTabs
        let positions = appTabs.compactMap { tab in shown.firstIndex { $0 === tab } }
        guard positions.count == shown.count, appTabs.count == shown.count else { return identifiers }
        return positions.map { identifiers[$0] }
    }

    /**
     * [EN] The page sheet of a tap on the library "More". Presenting it selects nothing and reports nothing. `onChoose` runs
     *      after a row's tab is selected. Does nothing while another controller is presented or the tab card is shown.
     * [CN] 点击库的「更多」弹出的页面面板。弹出时不选中、不上报任何内容。`onChoose` 在行对应的 Tab 选中后执行。已有弹出的控制器或正在显示 Tab 卡片时什么都不做。
     */
    func cylPresentMoreSheet(onChoose: ((UIViewController) -> Void)? = nil) {
        // [EN] With the card up, a tap on "More" is the finger of its long press lifting.
        // [CN] 卡片显示时对「更多」的点击来自长按手指的抬起。
        guard let more = cylLibraryMore, let window = view.window, cylPresentedTabCard == nil else { return }
        // [EN] A controller whose view alone was added (the host views) cannot present: the window's root does.
        // [CN] 仅添加了 view 的控制器（宿主视图）无法弹出，由窗口的根控制器弹出。
        let isContained = parent != nil || presentingViewController != nil || window.rootViewController === self
        let screen = cylMoreSheetState.screen
        guard let presenter = isContained ? self : window.rootViewController, screen.presented(presenter) == nil else { return }

        let sheet = CYLMoreSheetViewController(owner: self, content: cylMoreSheetContent(folded: more.tabs))
        sheet.onFinish = { [weak self, weak sheet] chosen in
            guard let self else { return }
            // [EN] The new order first, also when no row was chosen. [CN] 先应用新顺序，未选行时也一样。
            if let sheet, !sheet.isDiscarded {
                if self.cylMoreSheetState.needsRefresh {
                    self.cylRefreshTabOrder(sheetIsGone: true)
                } else if case .reorderable(let model) = sheet.content {
                    self.cylApplySheetOrder(model)
                }
            }
            guard let chosen, self.selectedViewController !== chosen,
                  (self.viewControllers ?? []).contains(where: { $0 === chosen }),
                  self.cylSelectFoldedTab(chosen) else { return }
            onChoose?(chosen)
        }
        let navigation = UINavigationController(rootViewController: sheet)
        navigation.modalPresentationStyle = .pageSheet
        if #available(iOS 15.0, *), let presentation = navigation.sheetPresentationController {
            presentation.detents = [.medium(), .large()]
            presentation.prefersGrabberVisible = true
        }
        navigation.presentationController?.delegate = sheet
        navigation.view.accessibilityViewIsModal = true
        cylMoreSheetState.needsRefresh = false
        screen.present(presenter, navigation)
    }

    /// [EN] The reorderable list, or the plain list of the folded tabs when reordering is off or the identifiers do not allow it.
    /// [CN] 可排序列表；排序关闭或标识不满足条件时为仅含折叠 Tab 的普通列表。
    private func cylMoreSheetContent(folded: [UIViewController]) -> CYLMoreSheetViewController.Content {
        let state = cylMoreSheetState
        let tabs = cylViewControllersByRemovingPlusSlot(viewControllers)
        guard state.reorderingEnabled else {
            #if DEBUG
            print("CYLTabBarController: the More sheet cannot reorder: reordering is off.")
            #endif
            return .plain(folded)
        }
        let identifiers = cylExplicitTabIdentifiers()
        let appIdentifiers = cylAppOrderIdentifiers()
        guard CYLTabOrder.eligible(identifiers) else {
            #if DEBUG
            print("CYLTabBarController: the More sheet cannot reorder: every tab needs its own explicit identifier.")
            #endif
            return .plain(folded)
        }
        let displayed = identifiers.compactMap { $0 }
        let current = appIdentifiers.compactMap { $0 }
        // [EN] The installed "More" decides the bar's slots, not the current size class. [CN] 栏位数以已安装的「更多」为准，而非当前尺寸类别。
        let slots = tabs.count - folded.count
        let locked = CYLTabOrder.effectiveLocked(CYLMoreSheetKeys.lockedCount, slots: slots, count: current.count)
        // [EN] The list starts as the bar shows it, stored or not. [CN] 列表初始顺序即栏上当前顺序，与是否存储无关。
        return .reorderable(.init(tabs: Dictionary(uniqueKeysWithValues: zip(displayed, tabs)), current: current,
                                  order: CYLTabOrder.decode(saved: displayed, current: current, locked: locked),
                                  slots: slots, locked: locked))
    }
}

/**
 [EN] The list of the "More" sheet (docs/More-Sheet.md): a table in editing mode with the system's reorder control.
 [CN] 「更多」面板的列表（docs/More-Sheet.md）：处于编辑模式、使用系统排序控件的表格。
 */
final class CYLMoreSheetViewController: UIViewController, UITableViewDataSource, UITableViewDelegate,
                                        UIAdaptivePresentationControllerDelegate {

    struct Model {
        let tabs: [String: UIViewController]
        let current: [String]
        var order: [String]
        let slots: Int
        let locked: Int
    }

    enum Content {
        case plain([UIViewController])
        case reorderable(Model)
    }

    let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private(set) weak var owner: CYLTabBarController?
    private(set) var content: Content
    private(set) var rows: [CYLMoreSheetRow] = []
    /// [EN] Runs once, after the sheet is gone, with the chosen tab if a row was tapped. [CN] 面板消失后执行一次，点击行时带所选 Tab。
    var onFinish: ((UIViewController?) -> Void)?
    private var isClosing = false
    private var isFinished = false
    /// [EN] The tabs were replaced or reset under the sheet: its order is dropped. [CN] 面板打开期间 Tab 被替换或还原：丢弃其顺序。
    var isDiscarded = false

    init(owner: CYLTabBarController, content: Content) {
        self.owner = owner
        self.content = content
        super.init(nibName: nil, bundle: nil)
        title = cylLocalizedString("更多")
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("CYLMoreSheetViewController is created in code only")
    }

    var order: [String] {
        if case .reorderable(let model) = content { return model.order }
        return []
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(doneTapped))
        tableView.frame = view.bounds
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.dataSource = self
        tableView.delegate = self
        if case .reorderable = content {
            tableView.isEditing = true
            tableView.allowsSelectionDuringEditing = true
        }
        view.addSubview(tableView)
        reload()
    }

    private func reload() {
        if case .reorderable(let model) = content {
            rows = CYLTabOrder.rows(model.order, slots: model.slots, locked: model.locked)
            navigationItem.leftBarButtonItem = CYLTabOrder.isDefault(model.order, current: model.current) ? nil
                : UIBarButtonItem(title: cylLocalizedString("还原顺序"), style: .plain, target: self, action: #selector(restoreTapped))
        }
        tableView.reloadData()
    }

    // MARK: - [EN] Closing [CN] 关闭

    /// [EN] VoiceOver's escape gesture ends like Done. [CN] 旁白的退出手势与「完成」相同。
    override func accessibilityPerformEscape() -> Bool {
        doneTapped()
        return true
    }

    @objc func doneTapped() {
        close(choosing: nil)
    }

    private func close(choosing tab: UIViewController?) {
        // [EN] Not while something else is already dismissing the sheet. [CN] 面板正在被关闭时不再重复关闭。
        guard !isClosing, let navigation = navigationController, !navigation.isBeingDismissed,
              let screen = owner?.cylMoreSheetState.screen, let presenting = screen.presenting(navigation) else { return }
        isClosing = true
        screen.dismiss(presenting) { [self] in finish(chosen: tab) }
    }

    /// [EN] The one end of every way out. [CN] 所有关闭途径的唯一出口。
    private func finish(chosen: UIViewController?) {
        guard !isFinished else { return }
        isFinished = true
        onFinish?(chosen)
        onFinish = nil
    }

    func presentationControllerDidDismiss(_: UIPresentationController) {
        finish(chosen: nil)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        // [EN] The app or a reload of the tabs dismissed the sheet. Our own close finishes in its completion, with the choice.
        // [CN] App 或 Tab 重新加载关闭了面板。自己发起的关闭在其完成回调中结束并带上选择。
        if !isClosing, isBeingDismissed || navigationController?.isBeingDismissed == true || presentingViewController == nil {
            finish(chosen: nil)
        }
    }

    // MARK: - [EN] Reordering [CN] 排序

    private func apply(order: [String]) {
        guard case .reorderable(var model) = content, order != model.order else { return }
        model.order = order
        content = .reorderable(model)
        guard let state = owner?.cylMoreSheetState else { return }
        // [EN] The app's own order is stored as nothing. [CN] App 自身的顺序不做存储。
        state.store.save(CYLTabOrder.isDefault(order, current: model.current) ? nil : order, forKey: state.storageKey)
        owner?.cylReportReorder(order)
    }

    @objc func restoreTapped() {
        guard case .reorderable(let model) = content else { return }
        apply(order: model.current)
        reload()
    }

    func tableView(_: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        guard case .reorderable = content else { return false }
        switch rows[indexPath.row] {
        case .bar, .folded: return true
        case .locked, .split: return false
        }
    }

    func tableView(_: UITableView, targetIndexPathForMoveFromRowAt source: IndexPath,
                   toProposedIndexPath proposed: IndexPath) -> IndexPath {
        guard case .reorderable(let model) = content else { return source }
        return IndexPath(row: max(proposed.row, model.locked), section: proposed.section)
    }

    func tableView(_: UITableView, moveRowAt source: IndexPath, to destination: IndexPath) {
        guard case .reorderable(let model) = content else { return }
        if let next = CYLTabOrder.moveNative(model.order, from: source.row, to: destination.row,
                                             slots: model.slots, locked: model.locked) {
            apply(order: next)
        }
        // [EN] The table is in the middle of its move: put the divider back on the next run loop.
        // [CN] 表格正处于移动过程中：在下一个 runloop 将分隔行放回原位。
        DispatchQueue.main.async { [weak self] in
            UIView.performWithoutAnimation { self?.reload() }
        }
    }

    func tableView(_: UITableView, editingStyleForRowAt _: IndexPath) -> UITableViewCell.EditingStyle {
        .none
    }

    func tableView(_: UITableView, shouldIndentWhileEditingRowAt _: IndexPath) -> Bool {
        false
    }

    // MARK: - [EN] Rows [CN] 行

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        if case .plain(let tabs) = content { return tabs.count }
        return rows.count
    }

    func tableView(_: UITableView, viewForHeaderInSection _: Int) -> UIView? {
        guard case .reorderable = content else { return nil }
        let header = UITableViewHeaderFooterView()
        var configuration = UIListContentConfiguration.groupedFooter()
        configuration.text = cylLocalizedString("拖动手柄调整顺序，线以上的行占用标签栏的位置。")
        header.contentConfiguration = configuration
        return header
    }

    private func tab(at row: Int) -> UIViewController? {
        switch content {
        case .plain(let tabs):
            return tabs[row]
        case .reorderable(let model):
            switch rows[row] {
            case .locked(let identifier), .bar(let identifier), .folded(let identifier): return model.tabs[identifier]
            case .split: return nil
            }
        }
    }

    func tableView(_: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        guard let tab = tab(at: indexPath.row) else {
            var configuration = cell.defaultContentConfiguration()
            configuration.text = cylLocalizedString("未显示在标签栏")
            configuration.textProperties.font = .preferredFont(forTextStyle: .footnote)
            configuration.textProperties.color = .secondaryLabel
            cell.contentConfiguration = configuration
            cell.backgroundColor = .secondarySystemFill
            cell.selectionStyle = .none
            cell.accessibilityTraits = .header
            return cell
        }
        var isLocked = false
        if case .reorderable = content, case .locked = rows[indexPath.row] { isLocked = true }
        var configuration = cell.defaultContentConfiguration()
        configuration.text = tab.tabBarItem.title ?? tab.cyl_tabBarItemIdentifier
        configuration.image = tab.tabBarItem.image
        // [EN] The badge dot is part of the content: an editing accessory would take the place of the row's grip.
        // [CN] 角标圆点是内容的一部分：编辑附件视图会占用该行拖动手柄的位置。
        let pinned = isLocked ? cylLocalizedString("已固定") : nil
        if tab.cylHasRememberedBadge {
            let text = NSMutableAttributedString(string: "●", attributes: [.foregroundColor: UIColor.systemRed])
            if let pinned {
                text.append(NSAttributedString(string: " " + pinned, attributes: [.foregroundColor: UIColor.secondaryLabel]))
            } else {
                configuration.prefersSideBySideTextAndSecondaryText = true
            }
            configuration.secondaryAttributedText = text
            let badge = tab.tabBarItem.badgeValue ?? tab.cylRememberedBadgeText ?? ""
            cell.accessibilityValue = cylBadgeAccessibilityDescriptionEntryPoint(badge as NSString) as String?
            // [EN] The label without the dot, which VoiceOver would read as a symbol; the value says the badge.
            // [CN] 标签不含圆点（旁白会把它读成符号）；角标由 value 表达。
            cell.accessibilityLabel = [configuration.text, pinned].compactMap { $0 }.joined(separator: ", ")
        } else {
            configuration.secondaryText = pinned
        }
        cell.contentConfiguration = configuration
        // [EN] A row acts as a button; the current tab's row is the selected one. [CN] 行按按钮处理；当前 Tab 的行为选中状态。
        cell.accessibilityTraits.insert(.button)
        if owner?.selectedViewController === tab {
            cell.accessibilityTraits.insert(.selected)
        }
        if owner?.cylTabCanBeChosen(tab) == false {
            // [EN] Dimmed like the card's row; the grip stays, so the row can still be moved.
            // [CN] 与卡片的行一样变暗；拖动手柄保留，该行仍可移动。
            cell.contentView.alpha = 0.4
            cell.selectionStyle = .none
            cell.accessibilityTraits.insert(.notEnabled)
        }
        if isLocked {
            // [EN] One view per slot; a table in editing mode shows only the editing accessory.
            // [CN] 每个位置各用一个视图；编辑模式下表格只显示编辑附件视图。
            cell.accessoryView = cylLockMark()
            cell.editingAccessoryView = cylLockMark()
        }
        return cell
    }

    private func cylLockMark() -> UIImageView {
        let lock = UIImageView(image: UIImage(systemName: "lock.fill"))
        lock.tintColor = .secondaryLabel
        // [EN] The mark follows the text size. [CN] 标记随文字大小缩放。
        lock.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body)
        lock.adjustsImageSizeForAccessibilityContentSizeCategory = true
        lock.sizeToFit()
        return lock
    }

    /// [EN] The tab of a row that can be chosen: not the divider, not a disabled tab. [CN] 可选行对应的 Tab：分隔行与禁用的 Tab 除外。
    private func choosableTab(at row: Int) -> UIViewController? {
        guard let tab = tab(at: row), owner?.cylTabCanBeChosen(tab) != false else { return nil }
        return tab
    }

    /// [EN] The divider row and a disabled tab's row are not selectable. [CN] 分隔行与禁用 Tab 的行不可选中。
    func tableView(_: UITableView, shouldHighlightRowAt indexPath: IndexPath) -> Bool {
        choosableTab(at: indexPath.row) != nil
    }

    func tableView(_: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
        choosableTab(at: indexPath.row) == nil ? nil : indexPath
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let tab = choosableTab(at: indexPath.row) else { return }
        close(choosing: tab)
    }
}

// MARK: - [EN] The order on the bar [CN] 栏上的顺序

extension CYLTabBarController {

    /**
     [EN] Called for every new set of tabs: records the app's own order, keeps each tab with its attributes when the app sets
          tabs again while the bar is reordered, and applies the saved order before the first layout.
     [CN] 每次设置一组新 Tab 时调用：记录 App 自身顺序；栏上已重排时 App 再次设置 Tab，仍让每个 Tab 对应自己的属性；并在首次布局前应用已保存的顺序。
     */
    func cylArrangeNewTabs(_ newTabs: [UIViewController]) -> [UIViewController] {
        // [EN] A tear-down creates no state. [CN] 销毁过程中不创建状态。
        guard !newTabs.isEmpty else {
            cylExistingMoreSheetState?.appTabs = []
            cylExistingMoreSheetState?.appIdentifiers = []
            cylExistingMoreSheetState?.writtenAttributes = nil
            return newTabs
        }
        let state = cylMoreSheetState
        guard !state.isApplying else { return newTabs }
        var tabs = cylViewControllersByRemovingPlusSlot(newTabs)
        var attributes = cylTabBarItemsAttributesByRemovingPlusSlot(tabBarItemsAttributes) ?? []
        var isChanged = false
        var dropsReorder = false
        if let written = state.writtenAttributes {
            switch cylPairing(of: tabs, attributes: attributes, written: written, state: state) {
            case let .appOrder(appTabs, appAttributes):
                tabs = appTabs
                attributes = appAttributes
                isChanged = true
            case .asGiven:
                break
            case .unknown:
                dropsReorder = true
            }
        }
        state.appTabs = tabs
        state.appIdentifiers = cylTabIdentifiers(of: tabs, attributes: attributes)
        state.writtenAttributes = nil
        if state.reorderingEnabled, !dropsReorder, CYLTabOrder.eligible(state.appIdentifiers),
           let layout = cylSymmetricPlusLayout(forTabCount: tabs.count), layout.hasMore {
            let current = state.appIdentifiers.compactMap { $0 }
            let slots = CYLTabOrder.slotsFor(layout: layout)
            let locked = CYLTabOrder.effectiveLocked(CYLMoreSheetKeys.lockedCount, slots: slots, count: current.count)
            let saved = state.store.savedOrder(forKey: state.storageKey)
            let order = CYLTabOrder.decode(saved: saved, current: current, locked: locked)
            // [EN] With a saved order, later sets pair tabs with their own attributes even when nothing moves now.
            // [CN] 有已保存顺序时，即使本次没有移动，之后的设置也按 Tab 自身配对属性。
            if saved != nil { state.writtenAttributes = attributes }
            if order != current {
                let positions = order.compactMap { current.firstIndex(of: $0) }
                tabs = positions.map { tabs[$0] }
                attributes = positions.map { attributes[$0] }
                state.writtenAttributes = attributes
                isChanged = true
            }
        }
        guard isChanged else { return newTabs }
        cylPrivate.cylReplaceTabBarItemsAttributesStorage(attributes)
        return tabs
    }

    /// [EN] How a new set of tabs relates to the reordered bar. [CN] 新的一组 Tab 与已重排栏的关系。
    private enum CYLTabPairing {
        /// [EN] Each tab with its own attributes, in the app's order. [CN] 每个 Tab 与其自己的属性，按 App 顺序。
        case appOrder([UIViewController], [[AnyHashable: Any]])
        /// [EN] The app supplied attributes of its own. [CN] App 提供了自己的属性。
        case asGiven
        /// [EN] Neither the app's order nor the bar's: nothing is guessed, the reorder is dropped.
        /// [CN] 既非 App 顺序也非栏上顺序：不做猜测，放弃重排。
        case unknown
    }

    /**
     [EN] Called while `viewControllers` still holds the bar's order. Tabs the library knows keep their own attributes, in any
          order. With one new object among them, and the attributes the library wrote, the others must be where the bar or
          the app has them; the new one then takes the place of the missing one.
     [CN] 调用时 `viewControllers` 仍是栏上顺序。库认识的 Tab 无论顺序都保留各自的属性。其中有一个新对象且属性为库写入的属性时，其余 Tab 必须
          位于栏上或 App 顺序中的原位置；新对象取代缺少的那一个。
     */
    private func cylPairing(of tabs: [UIViewController], attributes: [[AnyHashable: Any]], written: [[AnyHashable: Any]],
                            state: CYLMoreSheetState) -> CYLTabPairing {
        let identifier = { (entry: [AnyHashable: Any]) in entry[cylTabBarItemIdentifier] as? String }
        let identifiers = attributes.map(identifier)
        let known = state.appIdentifiers.compactMap { $0 }
        guard attributes.count == tabs.count, CYLTabOrder.eligible(identifiers), known.count == state.appTabs.count else {
            return .asGiven
        }
        let entry = { (wanted: String) in attributes.first { identifier($0) == wanted } }
        let positions = tabs.map { tab in state.appTabs.firstIndex { $0 === tab } }
        let old = positions.compactMap { $0 }
        guard Set(old).count == old.count else { return .asGiven }
        if old.count == tabs.count {
            // [EN] The same objects, or fewer of them after a removal (the app's order then stays).
            // [CN] 相同对象，或移除后变少（此时保持 App 原顺序）。
            guard Set(identifiers.compactMap { $0 }) == Set(old.map { known[$0] }) else { return .asGiven }
            let order = tabs.count == state.appTabs.count ? old : old.sorted()
            return .appOrder(order.map { state.appTabs[$0] }, order.compactMap { entry(known[$0]) })
        }
        guard identifiers == written.map(identifier) else { return .asGiven }
        let shown = cylViewControllersByRemovingPlusSlot(viewControllers)
        guard tabs.count == state.appTabs.count, shown.count == tabs.count, old.count == tabs.count - 1,
              let added = positions.firstIndex(where: { $0 == nil }),
              let free = state.appTabs.indices.first(where: { !old.contains($0) }) else { return .unknown }
        let isInPlace = { (list: [UIViewController]) in tabs.indices.allSatisfy { $0 == added || tabs[$0] === list[$0] } }
        guard isInPlace(shown) || isInPlace(state.appTabs) else { return .unknown }
        var appTabs = state.appTabs
        appTabs[free] = tabs[added]
        return .appOrder(appTabs, known.compactMap(entry))
    }

    /// [EN] Attributes read from a reordered bar and handed back, in the app's own order; any others unchanged.
    /// [CN] 从重排后的栏读出又传回的属性按 App 自身顺序排列；其他属性原样返回。
    func cylAttributesInAppOrder(_ attributes: [[AnyHashable: Any]]) -> [[AnyHashable: Any]] {
        guard let state = cylExistingMoreSheetState, let written = state.writtenAttributes else { return attributes }
        let entries = cylTabBarItemsAttributesByRemovingPlusSlot(attributes) ?? []
        let identifier = { (entry: [AnyHashable: Any]) in entry[cylTabBarItemIdentifier] as? String }
        let known = state.appIdentifiers.compactMap { $0 }
        guard entries.map(identifier) == written.map(identifier), known.count == entries.count else { return attributes }
        return known.compactMap { wanted in entries.first { identifier($0) == wanted } }
    }

    /// [EN] Applies the order of a closed sheet, unless the set of tabs changed while it was open.
    /// [CN] 应用已关闭面板的顺序；面板打开期间 Tab 集合发生变化时放弃。
    func cylApplySheetOrder(_ model: CYLMoreSheetViewController.Model) {
        let shown = cylViewControllersByRemovingPlusSlot(viewControllers)
        let identifiers = cylAppOrderIdentifiers()
        let current = identifiers.compactMap { $0 }
        guard cylMoreSheetState.reorderingEnabled, Set(shown.map(ObjectIdentifier.init)) == Set(model.tabs.values.map(ObjectIdentifier.init)),
              CYLTabOrder.eligible(identifiers), Set(current) == Set(model.current) else { return }
        cylShowTabOrder(CYLTabOrder.decode(saved: model.order, current: current, locked: model.locked))
    }

    /// [EN] After the switch or the key changes; while the sheet is open, once it is gone. [CN] 开关或 key 变化后调用；面板打开时在其关闭后执行。
    func cylRefreshTabOrder(sheetIsGone: Bool = false) {
        let state = cylMoreSheetState
        if !sheetIsGone, cylPresentedMoreSheet != nil {
            state.needsRefresh = true
            return
        }
        state.needsRefresh = false
        guard let more = cylLibraryMore else { return }
        let identifiers = cylAppOrderIdentifiers()
        guard CYLTabOrder.eligible(identifiers) else { return }
        let current = identifiers.compactMap { $0 }
        let locked = CYLTabOrder.effectiveLocked(CYLMoreSheetKeys.lockedCount, slots: current.count - more.tabs.count,
                                                 count: current.count)
        let saved = state.reorderingEnabled ? state.store.savedOrder(forKey: state.storageKey) : nil
        cylShowTabOrder(CYLTabOrder.decode(saved: saved, current: current, locked: locked))
    }

    func cylReportReorder(_ identifiers: [String]) {
        let state = cylMoreSheetState
        state.didReorder?(identifiers)
        state.didReorderTabsBlock?(self, identifiers)
        cylDelegate?.tabBarController?(self, didReorderTabsWithIdentifiers: identifiers)
    }

    /**
     [EN] Shows the tabs in `order`: the one apply of docs/More-Sheet.md. It moves no tab that stays on its side, keeps the
          selected tab by identity and reports no selection.
     [CN] 按 `order` 显示 Tab：docs/More-Sheet.md 中唯一的应用步骤。不移动仍在原侧的 Tab，按对象保持选中项，不上报任何选中。
     */
    private func cylShowTabOrder(_ order: [String]) {
        let state = cylMoreSheetState
        let all = viewControllers ?? []
        let tabs = cylViewControllersByRemovingPlusSlot(all)
        let identifiers = cylExplicitTabIdentifiers().compactMap { $0 }
        let attributes = cylTabBarItemsAttributesByRemovingPlusSlot(tabBarItemsAttributes) ?? []
        let positions = order.compactMap { identifiers.firstIndex(of: $0) }
        guard !state.isApplying, let more = cylLibraryMore, order != identifiers, positions.count == tabs.count, identifiers.count == tabs.count,
              attributes.count == tabs.count, let layout = cylSymmetricPlusLayout(forTabCount: tabs.count),
              // [EN] A layout that no longer matches the installed "More" (a size class change) leaves the bar as it is.
              // [CN] 布局与已安装的「更多」不再一致（尺寸类别变化）时，栏保持不变。
              layout.more.count == more.tabs.count else { return }
        let target = positions.map { tabs[$0] }
        let targetAttributes = positions.map { attributes[$0] }
        let folded = layout.more.map { target[$0] }
        var selected = selectedViewController
        let wasFolded = Set(more.tabs.map(ObjectIdentifier.init))
        // [EN] A folded tab has no button to read: only the bar's badges have a value. [CN] 折叠 Tab 没有按钮可读：只有栏上角标有值。
        var badges: [ObjectIdentifier: String] = [:]
        for tab in tabs where !wasFolded.contains(ObjectIdentifier(tab)) && tab.cyl_isShowBadge() {
            badges[ObjectIdentifier(tab)] = tab.cyl_badge?.text ?? ""
            tab.cylRememberBadge(badges[ObjectIdentifier(tab)])
        }
        state.applyingDepth += 1
        defer { state.applyingDepth -= 1 }
        let isAppOrder = target.count == state.appTabs.count && zip(target, state.appTabs).allSatisfy { $0 === $1 }
        state.writtenAttributes = isAppOrder ? nil : targetAttributes

        if tabBarStyleType == .flatDesign {
            // [EN] No in-place reload there: the setter path. [CN] 扁平样式没有原地刷新：走 setter 路径。
            cylResetTabBarItemContent()
            cylPrivate.cylReplaceTabBarItemsAttributesStorage(targetAttributes)
            viewControllers = target
            // [EN] The setter path made a new "More". [CN] setter 路径创建了新的「更多」。
            if selected === more { selected = cylLibraryMore }
        } else {
            for list in [cylPrivate.cylTabBarItemAnimationURLs(), cylPrivate.cylTabBarItemAnimationSizes()] where list.count == positions.count {
                let old = list.map { $0 }
                list.removeAllObjects()
                list.addObjects(from: positions.map { old[$0] })
            }
            // [EN] The slot keeps its object and its index, in the list and in the attributes. [CN] slot 保持原对象与原下标（列表与属性均如此）。
            var nextTabs = target.makeIterator()
            let newAll = all.map { cylIsPlusSlotViewController($0) ? $0 : nextTabs.next() ?? $0 }
            var nextAttributes = targetAttributes.makeIterator()
            let newAttributes = tabBarItemsAttributes.map { entry in
                cylTabBarItemsAttributesByRemovingPlusSlot([entry])?.isEmpty == true ? entry : nextAttributes.next() ?? entry
            }
            if let shown = more.shownTab, !folded.contains(where: { $0 === shown }) {
                more.showList()
            }
            more.replaceTabs(folded)
            cylPrivate.cylReplaceTabBarItemsAttributesStorage(newAttributes)
            // [EN] A selected tab that ends folded: "More" is the selection while UIKit reloads. UIKit reads the getter, and a
            //      folded tab is not in its list, so it would show the first tab. The selection is restored below.
            // [CN] 选中的 Tab 最终处于折叠状态时：UIKit 刷新期间以「更多」为选中项。UIKit 会读取 getter，而折叠 Tab 不在其列表中，
            //      否则会显示第一个 Tab。下面再恢复选中项。
            if let selected, folded.contains(where: { $0 === selected }) {
                super.selectedViewController = more
                cylPrivate.cylSetSelectedViewControllerStorage(more)
            }
            cylHandToUIKit(newAll.filter { !more.folds($0) } + [more])
            cylTabSetupStorage.cylSetViewControllersStorage(newAll)
            cylRearmViewDidLayoutSubviewsBlockInvokeOnce()
            cylPrivate.cylSetTabBarItemAnimationViewAdded(false)
        }
        if let selected {
            selectedViewController = selected
        }
        cylSetNeedsUpdateTabBarItemSelectedTitles(self)
        if isViewLoaded {
            view.setNeedsLayout()
            view.layoutIfNeeded()
        }
        cylRestoreBadges(badges, wasFolded: wasFolded)
    }

    /// [EN] After a reorder: each tab on the bar shows its badge again. [CN] 重排后：栏上每个 Tab 重新显示其角标。
    private func cylRestoreBadges(_ badges: [ObjectIdentifier: String], wasFolded: Set<ObjectIdentifier>) {
        guard let more = cylLibraryMore else { return }
        for tab in cylViewControllersByRemovingPlusSlot(viewControllers) where !more.folds(tab) && tab.tabBarItem.badgeValue == nil {
            if let value = badges[ObjectIdentifier(tab)] {
                if !tab.cyl_isShowBadge() { tab.cyl_showBadgeValue(value, animationType: .none) }
            } else if wasFolded.contains(ObjectIdentifier(tab)) {
                // [EN] The remembered value, a dot when only that is known, or nothing when the badge was cleared meanwhile.
                // [CN] 显示记录的数值；只知道是圆点时显示圆点；期间已清除则不显示。
                if let value = tab.cylRememberedBadgeText {
                    if tab.cyl_badge?.text != value || !tab.cyl_isShowBadge() { tab.cyl_showBadgeValue(value, animationType: .none) }
                } else if tab.cylHasRememberedBadge {
                    if !tab.cyl_isShowBadge() { tab.cyl_showBadge() }
                } else if tab.cyl_isShowBadge() {
                    tab.cyl_clearBadge()
                }
            }
        }
        cylSetNeedsUpdateFoldedTabsBadge()
    }
}

// MARK: - [EN] Public API [CN] 公开 API

extension CYLTabBarController {

    /**
     * [EN] Whether the "More" sheet can reorder the tabs (default true); false shows the folded tabs as a plain list and the
     *      bar in the app's own order.
     * [CN] 「更多」面板是否允许排序 Tab（默认 true）；false 时面板为折叠 Tab 的普通列表，栏按 App 自身顺序显示。
     */
    @objc(cyl_moreSheetReorderingEnabled)
    public var moreSheetReorderingEnabled: Bool {
        get { cylMoreSheetState.reorderingEnabled }
        set {
            guard cylMoreSheetState.reorderingEnabled != newValue else { return }
            cylMoreSheetState.reorderingEnabled = newValue
            cylRefreshTabOrder()
        }
    }

    /**
     * [EN] The `UserDefaults` key of the saved order. The default holds the controller's class name; give each controller of
     *      the same class its own key. nil or empty: the library stores nothing, and the app saves what it is told.
     * [CN] 保存顺序的 `UserDefaults` key。默认值包含控制器类名；同一类的多个控制器请分别设置。nil 或空串：库不做存储，由 App 保存回调给出的顺序。
     */
    @objc(cyl_tabOrderStorageKey)
    public var tabOrderStorageKey: String? {
        get { cylMoreSheetState.storageKey }
        set {
            guard cylMoreSheetState.storageKey != newValue else { return }
            cylMoreSheetState.storageKey = newValue
            if newValue?.isEmpty == false {
                cylRefreshTabOrder()
            }
        }
    }

    /**
     * [EN] Called once after each change of the order, with every tab's identifier.
     * [CN] 顺序每次变化后调用一次，参数为全部 Tab 的标识。
     */
    @objc(cyl_didReorderTabsBlock)
    public var didReorderTabsBlock: ((CYLTabBarController, [String]) -> Void)? {
        get { cylMoreSheetState.didReorderTabsBlock }
        set { cylMoreSheetState.didReorderTabsBlock = newValue }
    }

    /**
     * [EN] Clears the saved order and shows the app's own. Reported once, and only when a saved order existed or the bar
     *      showed another order. With the sheet open, after it is dismissed.
     * [CN] 清除已保存的顺序并恢复 App 自身顺序。仅当存在已保存顺序或栏上顺序不同时回调一次。面板打开时在其关闭后执行。
     */
    @objc(cyl_resetTabOrder)
    public func resetTabOrder() {
        let state = cylMoreSheetState
        let hadSavedOrder = state.store.savedOrder(forKey: state.storageKey) != nil
        state.store.save(nil, forKey: state.storageKey)
        let show = { [weak self] in
            guard let self else { return }
            let identifiers = self.cylAppOrderIdentifiers()
            guard CYLTabOrder.eligible(identifiers) else { return }
            let isReordered = self.cylExplicitTabIdentifiers() != identifiers
            let current = identifiers.compactMap { $0 }
            self.cylShowTabOrder(current)
            if hadSavedOrder || isReordered {
                self.cylReportReorder(current)
            }
        }
        if let sheet = cylPresentedMoreSheet, let navigation = sheet.navigationController,
           let presenting = state.screen.presenting(navigation) {
            sheet.isDiscarded = true
            state.screen.dismiss(presenting, show)
        } else {
            show()
        }
    }
}
