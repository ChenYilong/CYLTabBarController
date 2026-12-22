//
//  CYLMoreSheet.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit

/**
 [EN] The UIKit calls the sheet depends on. Unit tests replace them: a test bundle without a host app never completes a
      presentation.
 [CN] 面板依赖的 UIKit 调用。单元测试会替换它们：没有宿主 App 的测试包无法完成弹出过程。
 */
struct CYLMoreSheetScreen {
    var presented: (UIViewController) -> UIViewController? = { $0.presentedViewController }
    var present: (UIViewController, UIViewController) -> Void = { $0.present($1, animated: true) }
    var dismiss: (UIViewController, @escaping () -> Void) -> Void = { $0.dismiss(animated: true, completion: $1) }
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

    var cylMoreSheetState: CYLMoreSheetState {
        if let state = objc_getAssociatedObject(self, &CYLMoreSheetKeys.state) as? CYLMoreSheetState { return state }
        let state = CYLMoreSheetState(storageKey: "cyl.tabOrder." + String(describing: type(of: self)))
        objc_setAssociatedObject(self, &CYLMoreSheetKeys.state, state, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return state
    }

    /// [EN] The sheet on screen, or nil. [CN] 屏幕上的面板，没有时为 nil。
    var cylPresentedMoreSheet: CYLMoreSheetViewController? {
        // [EN] Read without creating the state: this also runs while the controller is torn down.
        // [CN] 只读取、不创建状态：控制器销毁过程中也会执行到这里。
        let screen = (objc_getAssociatedObject(self, &CYLMoreSheetKeys.state) as? CYLMoreSheetState)?.screen ?? CYLMoreSheetScreen()
        let presented = screen.presented(self) ?? viewIfLoaded?.window?.rootViewController.flatMap(screen.presented)
        let sheet = (presented as? UINavigationController)?.viewControllers.first as? CYLMoreSheetViewController
        return sheet?.owner === self ? sheet : nil
    }

    /**
     [EN] The identifier each tab was given: set on the view controller, or `CYLTabBarItemIdentifier` in its attributes. Never
          the default of `cyl_tabBarItemIdentifier`, which depends on the tab's position. All nil when the attributes do not
          match the tabs one to one.
     [CN] 每个 Tab 被指定的标识：设置在控制器上的值，或属性中的 `CYLTabBarItemIdentifier`。绝不使用 `cyl_tabBarItemIdentifier` 的默认值
          （它取决于 Tab 的位置）。属性与 Tab 数量不一致时全部为 nil。
     */
    func cylExplicitTabIdentifiers() -> [String?] {
        let all = viewControllers ?? []
        let tabs = cylViewControllersByRemovingPlusSlot(all)
        guard cylTabBarItemsAttributesByRemovingPlusSlot(tabBarItemsAttributes)?.count == tabs.count else {
            return tabs.map { _ in nil }
        }
        return tabs.map { tab in
            if let identifier = objc_getAssociatedObject(tab, CYLViewControllerTabBarKeys.tabBarItemIdentifier) as? String {
                return identifier
            }
            guard let index = all.firstIndex(where: { $0 === tab }) else { return nil }
            return tabBarItemAttributes(at: UInt(index))?[cylTabBarItemIdentifier] as? String
        }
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
        sheet.onFinish = { [weak self] chosen in
            guard let self, let chosen, self.selectedViewController !== chosen,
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
        sheet.presenter = presenter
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
        guard CYLTabOrder.eligible(identifiers), let layout = cylSymmetricPlusLayout(forTabCount: tabs.count) else {
            #if DEBUG
            print("CYLTabBarController: the More sheet cannot reorder: every tab needs its own explicit identifier.")
            #endif
            return .plain(folded)
        }
        let current = identifiers.compactMap { $0 }
        let slots = CYLTabOrder.slotsFor(layout: layout)
        let locked = CYLTabOrder.effectiveLocked(CYLMoreSheetKeys.lockedCount, slots: slots, count: current.count)
        let saved = state.store.savedOrder(forKey: state.storageKey)
        return .reorderable(.init(tabs: Dictionary(uniqueKeysWithValues: zip(current, tabs)), current: current,
                                  order: CYLTabOrder.decode(saved: saved, current: current, locked: locked),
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
    weak var presenter: UIViewController?
    private(set) var content: Content
    private(set) var rows: [CYLMoreSheetRow] = []
    /// [EN] Runs once, after the sheet is gone, with the chosen tab if a row was tapped. [CN] 面板消失后执行一次，点击行时带所选 Tab。
    var onFinish: ((UIViewController?) -> Void)?
    private var isClosing = false
    private var isFinished = false

    init(owner: CYLTabBarController, content: Content) {
        self.owner = owner
        self.content = content
        super.init(nibName: nil, bundle: nil)
        title = cylLocalizedString("更多")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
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

    @objc func doneTapped() {
        close(choosing: nil)
    }

    private func close(choosing tab: UIViewController?) {
        guard !isClosing, let presenter, let screen = owner?.cylMoreSheetState.screen else { return }
        isClosing = true
        screen.dismiss(presenter) { [self] in finish(chosen: tab) }
    }

    /// [EN] The one end of every way out. [CN] 所有关闭途径的唯一出口。
    private func finish(chosen: UIViewController?) {
        guard !isFinished else { return }
        isFinished = true
        onFinish?(chosen)
        onFinish = nil
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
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
        state.didReorder?(order)
    }

    @objc func restoreTapped() {
        guard case .reorderable(let model) = content else { return }
        apply(order: model.current)
        reload()
    }

    func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        guard case .reorderable = content else { return false }
        switch rows[indexPath.row] {
        case .bar, .folded: return true
        case .locked, .split: return false
        }
    }

    func tableView(_ tableView: UITableView, targetIndexPathForMoveFromRowAt source: IndexPath,
                   toProposedIndexPath proposed: IndexPath) -> IndexPath {
        guard case .reorderable(let model) = content else { return source }
        return IndexPath(row: max(proposed.row, model.locked), section: proposed.section)
    }

    func tableView(_ tableView: UITableView, moveRowAt source: IndexPath, to destination: IndexPath) {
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

    func tableView(_ tableView: UITableView, editingStyleForRowAt indexPath: IndexPath) -> UITableViewCell.EditingStyle {
        .none
    }

    func tableView(_ tableView: UITableView, shouldIndentWhileEditingRowAt indexPath: IndexPath) -> Bool {
        false
    }

    // MARK: - [EN] Rows [CN] 行

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if case .plain(let tabs) = content { return tabs.count }
        return rows.count
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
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

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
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
        configuration.secondaryText = isLocked ? cylLocalizedString("已固定") : nil
        cell.contentConfiguration = configuration
        var marks: [UIView] = []
        if tab.cylHasRememberedBadge {
            let dot = UIView()
            dot.backgroundColor = .systemRed
            dot.layer.cornerRadius = 4
            dot.widthAnchor.constraint(equalToConstant: 8).isActive = true
            dot.heightAnchor.constraint(equalToConstant: 8).isActive = true
            marks.append(dot)
            cell.accessibilityValue = cylBadgeAccessibilityDescriptionEntryPoint((tab.tabBarItem.badgeValue ?? "") as NSString) as String?
        }
        if isLocked {
            let lock = UIImageView(image: UIImage(systemName: "lock.fill"))
            lock.tintColor = .secondaryLabel
            marks.append(lock)
        }
        if !marks.isEmpty {
            let stack = UIStackView(arrangedSubviews: marks)
            stack.spacing = 8
            stack.alignment = .center
            stack.frame = CGRect(origin: .zero, size: stack.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize))
            cell.accessoryView = stack
            // [EN] A table in editing mode shows only the editing accessory. [CN] 编辑模式下表格只显示编辑附件视图。
            if tableView.isEditing {
                cell.editingAccessoryView = stack
            }
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let tab = tab(at: indexPath.row) else { return }
        close(choosing: tab)
    }
}
