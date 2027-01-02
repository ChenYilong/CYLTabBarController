//
//  CYLTabBarController+CYLLegacyGlass.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//
//  [EN] A floating glass capsule tab bar for iOS 15 to 25 (docs/Liquid-Glass-Robustness.md, "Fluid style parity"). It decorates the
//       classic `CYLTabBar` through its public hooks and a few `@_spi(CYLLegacyGlass)` ones, and draws nothing on iOS 26 and later,
//       where the system has its own.
//       Compiled only with the SwiftPM trait `LegacyGlass`.
//  [CN] iOS 15 至 25 的悬浮玻璃胶囊 TabBar（docs/Liquid-Glass-Robustness.md，"Fluid style parity"）。通过公开接口及少量
//       `@_spi(CYLLegacyGlass)` 接口装饰经典 `CYLTabBar`；iOS 26 及以上由系统绘制，本实现什么也不做。仅在开启 SwiftPM trait `LegacyGlass` 时编译。
//

#if CYL_LEGACY_GLASS
import UIKit
#if canImport(CYLTabBarController)
@_spi(CYLLegacyGlass) import CYLTabBarController
#endif
#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif

/**
 * [EN] The settings of the legacy glass tab bar. Set them before `cylEnableLegacyGlass(_:)`, or call `setNeedsUpdate()` after a change.
 * [CN] 旧系统玻璃 TabBar 的设置。在 `cylEnableLegacyGlass(_:)` 之前设置，或修改后调用 `setNeedsUpdate()`。
 */
@objc(CYLLegacyGlassConfiguration)
@objcMembers
public final class CYLLegacyGlassConfiguration: NSObject {
    /** [EN] Space between the capsule and the screen's sides. [CN] 胶囊与屏幕两侧的距离。 */
    public var sideMargin: CGFloat = 21
    /** [EN] The tint of the bar's glass. [CN] TabBar 玻璃的着色。 */
    public var glassTintColor: UIColor?

    /// [EN] `.regular` (default) or `.clear`, see `CYLLegacyGlassView.glassStyle`. [CN] `.regular`（默认）或 `.clear`。
    public var glassStyle: CYLAnimatedItemGlassStyle = .regular
    /** [EN] `.light` or `.dark` to fix the glass; `.unspecified` follows the system. [CN] 固定玻璃的深浅；`.unspecified` 跟随系统。 */
    public var interfaceStyle: UIUserInterfaceStyle = .unspecified
    /** [EN] Press and drag along the bar to choose a tab. [CN] 按住并沿 TabBar 拖动选择 Tab。 */
    public var isLensEnabled = true
    /** [EN] Whether the selection shows under a control (tab button or plus button); nil: every tab button. [CN] 某个控件下是否显示选中效果；nil：所有 Tab 按钮。 */
    public var shouldShowSelection: ((UIControl) -> Bool)?
    /** [EN] The selection also shows under the plus button while its page is selected. [CN] 选中 PlusButton 页面时，选中效果也显示在其下方。 */
    public var showsSelectionUnderPlusButton = false
    /** [EN] Draw the last tab in its own circle, as iOS 26 draws the search tab. [CN] 最后一个 Tab 单独画成圆形（如 iOS 26 的搜索 Tab）。 */
    public var separatesLastTab = false
    /** [EN] Fade scrolled content out under the bar. [CN] 滚动内容在 TabBar 下方渐隐。 */
    public var showsScrollEdgeFade = true
    /**
     * [EN] With `separatesLastTab`: while the last tab is selected, its circle becomes a glass search field holding this bar, and
     *      the capsule shrinks to the tab selected before. The app is the bar's delegate; `.minimal` suits the glass.
     * [CN] 与 `separatesLastTab` 配合：选中最后一个 Tab 时，其圆形变为放置此搜索栏的玻璃搜索框，胶囊缩为此前选中的 Tab。
     *      搜索栏的代理由 App 设置；`.minimal` 样式与玻璃相配。
     */
    public var searchBar: UISearchBar?
}

/**
 * [EN] The legacy glass of one `CYLTabBarController`; get it from `cylEnableLegacyGlass(_:)`.
 * [CN] 一个 `CYLTabBarController` 的旧系统玻璃；由 `cylEnableLegacyGlass(_:)` 获得。
 */
@objc(CYLLegacyGlass)
public final class CYLLegacyGlass: NSObject, UIGestureRecognizerDelegate {

    private static let layoutKey = "cyl.legacyGlass.layout"
    private static let capsuleInset: CGFloat = 4

    /** [EN] The settings in use. [CN] 当前设置。 */
    @objc public let configuration: CYLLegacyGlassConfiguration
    /** [EN] The capsule behind the tabs. [CN] Tab 后面的胶囊。 */
    @objc public let barView = CYLLegacyGlassView()
    /** [EN] The selection under the selected tab; it lifts into the lens while a finger drags. [CN] 选中 Tab 下的选中胶囊；手指拖动时抬起为透镜。 */
    @objc public let selectionView = UIView()
    /** [EN] Whether the lens is up. [CN] 透镜是否抬起。 */
    @objc public private(set) var isLensLifted = false

    private weak var controller: CYLTabBarController?
    private let separatedView = CYLLegacyGlassView()
    private let fadeView = CYLLegacyGlassFadeView()
    private let accessoryGlass = CYLLegacyGlassView()
    private var accessoryView: UIView?
    private var accessoryHeight: CGFloat = 0
    // [EN] The room the accessory takes above the bar, as last laid out; 0 beside a shrunk bar.
    // [CN] 附件视图在 TabBar 上方占用的高度（最近一次布局的结果）；与缩小的 TabBar 并排时为 0。
    private var accessoryExtra: CGFloat = 0
    private var insetViewControllers: [(controller: Weak, inset: CGFloat)] = []
    private var observation: NSKeyValueObservation?
    private var hiddenObservation: NSKeyValueObservation?
    private lazy var lensRecognizer: UILongPressGestureRecognizer = {
        let recognizer = UILongPressGestureRecognizer(target: self, action: #selector(handleLens(_:)))
        recognizer.minimumPressDuration = 0.15
        recognizer.delegate = self
        return recognizer
    }()
    private var savedItemEdgeInsets: UIEdgeInsets = .zero
    // [EN] What this class last wrote; a different value found later is the app's, and is the one to give back.
    // [CN] 本类上次写入的值；之后读到不同的值即为 App 所设，应归还该值。
    private var appliedItemEdgeInsets: UIEdgeInsets?
    private var appliedInterfaceStyle: UIUserInterfaceStyle?
    private var savedInterfaceStyle: UIUserInterfaceStyle = .unspecified
    private var assignedScrollEdge: UITabBarAppearance?
    // [EN] Shrunk by scrolling, and the search field: the states with a single tab in the capsule. [CN] 滚动缩小与搜索框：胶囊内只有一个 Tab 的状态。
    private var isShrunk = false
    private var showsSingleTab = false
    private weak var installedSearchBar: UISearchBar?
    private var previousIndex = 0
    private var hiddenControls: [(view: UIView, alpha: CGFloat)] = []
    private var centeredIcons: [(button: UIControl, observation: NSKeyValueObservation)] = []
    private var shrunkPlusControls: [(button: UIControl, title: UILabel?, alignment: NSTextAlignment, observations: [NSKeyValueObservation])] = []
    // [EN] The plus title's font before the search tab set its 10 pt, and that 10 pt: the font comes back outside the search tab.
    // [CN] 搜索标签把 PlusButton 标题设为 10 pt 之前的字体，以及该 10 pt：离开搜索标签后恢复该字体。
    private var plusTitleFontsBeforeSearch: [(title: UILabel, saved: UIFont, searched: UIFont)] = []
    private var keyboardLift: CGFloat = 0
    // [EN] Where UIKit put the bar, while the keyboard lifts it. [CN] 键盘抬起 TabBar 期间，UIKit 原本放置它的位置。
    private var restingY: CGFloat?
    // [EN] A lifted bar no longer reaches the home indicator, so the capsule keeps the resting inset. [CN] 抬起的 TabBar 不再覆盖 Home 指示条区域，胶囊沿用静止时的边距。
    private var restingBottomInset: CGFloat?
    // [CN] 回到原位时 Tab 按钮的高度；抬起时 UIKit 会把按钮变高。
    // [EN] The tab buttons' height at rest; lifted, UIKit makes the buttons taller.
    private var restingItemHeight: CGFloat?
    private var liftObservation: NSKeyValueObservation?
    private var keyboardObserver: NSObjectProtocol?
    private let magnifier = CYLLegacyGlassMagnifier()
    private var lastTrack: (x: CGFloat, time: TimeInterval)?
    private var settle: DispatchWorkItem?
    // [EN] The backgrounds that were cleared, as the app last set them; only these fields are written back on removal.
    // [CN] 被清除的背景（以 App 最后一次设置的值为准）；移除时只写回这些字段。
    private var savedStandard: Background?
    private var savedScrollEdge: Background?
    private var hadScrollEdge = false
    private var savedItems: [(item: UITabBarItem, standard: Background?, scrollEdge: Background?)] = []

    private struct Background {
        // [EN] What a cleared appearance holds instead of nothing: invisible, kept by copies, absent from a new appearance.
        //      In an edited copy, a field still holding one was not touched; a field the app set, or set to nil, is the app's.
        // [CN] 清除后的外观用它们代替“空”：不可见、复制后保留、新建外观中没有。副本中仍持有标记的字段未被改动；App 设置过（包括设为 nil）的
        //      字段归 App 所有。
        static let clearedColor = UIColor(red: 1.0 / 255, green: 0, blue: 0, alpha: 0)
        // [EN] A second marker, for the shadow color of the scroll edge appearance assigned here: that one then differs from the
        //      standard appearance it was made from, and the app's edit of the latter, assigned to both, is not taken for it.
        // [CN] 第二个标记，用于本类赋予的 scroll edge 外观的阴影颜色：使它与来源的 standard 外观不同，App 修改后者并同时赋给两者时，
        //      不会被当成本类赋予的那个。
        static let assignedColor = UIColor(red: 2.0 / 255, green: 0, blue: 0, alpha: 0)
        private static func isMarker(_ color: UIColor?) -> Bool { color == clearedColor || color == assignedColor }
        static let clearedImage = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { _ in
            // [EN] Draws nothing on purpose: the 1x1 image stays transparent. It is compared by identity (===) and never drawn.
            // [CN] 有意不绘制：1x1 图像保持透明，只按对象身份（===）比较，从不绘制。
        }

        var effect: UIBlurEffect?
        var color: UIColor?
        var image: UIImage?
        var shadowColor: UIColor?
        var shadowImage: UIImage?

        // [EN] All nil: the app's value for a copy of the assigned scroll edge, whose marker fields stand for nothing.
        // [CN] 全为 nil：本类赋予的 scroll edge 副本所代表的 App 值（其中的标记字段代表“空”）。
        init() { effect = nil }

        init(_ appearance: UITabBarAppearance) {
            effect = appearance.backgroundEffect
            color = appearance.backgroundColor
            image = appearance.backgroundImage
            shadowColor = appearance.shadowColor
            shadowImage = appearance.shadowImage
        }

        // [EN] UIKit may read a `.clear` color back as nil. [CN] UIKit 可能把 `.clear` 颜色读回为 nil。
        private static func isEmpty(_ color: UIColor?) -> Bool { color == nil || color == .clear || isMarker(color) }
        private var hasNoImage: Bool { image == nil || image === Self.clearedImage }

        var isClear: Bool {
            effect == nil && Self.isEmpty(color) && hasNoImage && Self.isEmpty(shadowColor)
                && (shadowImage == nil || shadowImage === Self.clearedImage)
        }

        var isClearedCopy: Bool {
            image === Self.clearedImage || shadowImage === Self.clearedImage || color == Self.clearedColor || Self.isMarker(shadowColor)
        }

        /// [EN] What the app means: in an edit of a cleared copy, each field still holding a marker (and the effect, which has
        ///      none) has its `saved` value; a new appearance is taken as it is.
        /// [CN] App 的实际意图：在清除后副本的修改中，仍持有标记的字段（以及没有标记的 effect）是 `saved` 中的值；新建的外观原样采用。
        func latest(after saved: Background?) -> Background {
            guard isClearedCopy, let saved else { return self }
            var result = self
            if effect == nil { result.effect = saved.effect }
            if color == Self.clearedColor { result.color = saved.color }
            if image === Self.clearedImage { result.image = saved.image }
            if Self.isMarker(shadowColor) { result.shadowColor = saved.shadowColor }
            if shadowImage === Self.clearedImage { result.shadowImage = saved.shadowImage }
            return result
        }

        /// [EN] `current`, with these background fields. [CN] 在 `current` 上写回这些背景字段。
        func applied(to current: UITabBarAppearance) -> UITabBarAppearance {
            let copy = UITabBarAppearance(barAppearance: current)
            copy.backgroundEffect = effect
            copy.backgroundColor = color
            copy.backgroundImage = image
            copy.shadowColor = shadowColor
            copy.shadowImage = shadowImage
            return copy
        }
    }

    private struct Weak { weak var value: UIViewController? }

    init(controller: CYLTabBarController, configuration: CYLLegacyGlassConfiguration) {
        self.controller = controller
        self.configuration = configuration
        super.init()
    }

    private var tabBar: CYLTabBar? { controller?.tabBar as? CYLTabBar }

    func install() {
        guard let tabBar else { return }
        // [EN] A bar that scrolling already hid comes back first: once the handler is set, restores ask it to expand, not to unhide.
        // [CN] 先恢复已被滚动隐藏的 TabBar：处理闭包设置之后，恢复操作只会请它展开，而不会取消隐藏。
        controller?.cylRestoreScrollMinimizedTabBar()
        savedItemEdgeInsets = tabBar.cylItemEdgeInsets
        hadScrollEdge = tabBar.scrollEdgeAppearance != nil
        selectionView.isUserInteractionEnabled = false
        selectionView.accessibilityElementsHidden = true
        tabBar.cylSetManualLifecycleDispatch(true, for: [.viewDidLayoutSubviews], timings: [.end])
        tabBar.cylAddLifecycleCallback(for: .viewDidLayoutSubviews, timing: .end, key: Self.layoutKey) { [weak self] _, _, _ in
            self?.layOut()
        }
        observation = controller?.observe(\.selectedViewController) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.setNeedsUpdate() }
        }
        // [EN] A hidden bar takes its accessory with it, so the pages get that space back. [CN] TabBar 隐藏时附件随之消失，页面收回这部分空间。
        // [EN] The layer: observing the view's `isHidden` does not fire here. [CN] 观察图层：观察视图的 `isHidden` 在这里不触发。
        hiddenObservation = tabBar.layer.observe(\.isHidden) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.updatePageInsets() }
        }
        tabBar.addGestureRecognizer(lensRecognizer)
        tabBar.cylLegacyPlatterView = barView
        tabBar.cylPassesThroughTouch = { [weak self] point in
            MainActor.assumeIsolated { self?.passesThrough(point) ?? false }
        }
        tabBar.cylStandardAppearanceDidChange = { [weak self] in
            MainActor.assumeIsolated { self?.rebuildScrollEdge() }
        }
        controller?.cylScrollMinimizeHandler = { [weak self] shrink in
            MainActor.assumeIsolated { self?.setShrunk(shrink) ?? false }
        }
        keyboardObserver = NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillChangeFrameNotification,
                                                                  object: nil, queue: .main) { [weak self] notification in
            let frame = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue
            MainActor.assumeIsolated { self?.keyboardWillChange(to: frame) }
        }
        setNeedsUpdate()
    }

    func uninstall() {
        tabBar?.cylLegacyPlatterView = nil
        tabBar?.cylLegacyAccessoryView = nil
        controller?.cylRestoreScrollMinimizedTabBar()
        controller?.cylScrollMinimizeHandler = nil
        isShrunk = false
        observation = nil
        hiddenObservation = nil
        keyboardObserver.map(NotificationCenter.default.removeObserver)
        keyboardObserver = nil
        endLens()
        // [EN] Cancelled before the search bar and the tabs change: the layout callback would attach the bar and hide the tabs again.
        // [CN] 在改动搜索框与 Tab 之前取消：布局回调会重新挂上搜索框并隐藏 Tab。
        _ = tabBar?.cylCancelLifecycleCallback(key: Self.layoutKey)
        showHiddenControls()
        restorePlusTitleFontsBeforeSearch()
        removeSearchBar()
        setAccessoryView(nil, height: 0)
        [barView, selectionView, separatedView, fadeView].forEach { $0.removeFromSuperview() }
        guard let tabBar else { return }
        let tint = tabBar.barTintColor
        tabBar.tabBarButtonArray.forEach { $0.removeTarget(self, action: #selector(buttonTapped), for: .touchUpInside) }
        tabBar.plusButton?.removeTarget(self, action: #selector(buttonTapped), for: .touchUpInside)
        tabBar.removeGestureRecognizer(lensRecognizer)
        tabBar.cylPassesThroughTouch = nil
        tabBar.cylStandardAppearanceDidChange = nil
        // [EN] A new appearance the app set since is left alone. In a cleared copy, the fields the app has set since stay,
        //      every other one gets its saved value back.
        // [CN] App 之后设置的新外观保持不变。清除后的副本中，App 之后设置的字段保留，其余字段恢复保存的值。
        func restored(_ current: UITabBarAppearance?, _ saved: Background?) -> UITabBarAppearance? {
            guard let current, let saved, Background(current).isClearedCopy else { return nil }
            return Background(current).latest(after: saved).applied(to: current)
        }
        if let appearance = restored(tabBar.standardAppearance, savedStandard) { tabBar.standardAppearance = appearance }
        if !hadScrollEdge {
            // [EN] Nil again only while it is still the appearance assigned here; any other one is the app's.
            // [CN] 仅当它仍是本类赋予的外观时才恢复为 nil；其他外观归 App 所有。
            if tabBar.scrollEdgeAppearance != nil && tabBar.scrollEdgeAppearance == assignedScrollEdge {
                tabBar.scrollEdgeAppearance = nil
            } else if let scrollEdge = tabBar.scrollEdgeAppearance, isAssignedScrollEdge(scrollEdge, tint: tint) {
                // [EN] A copy of the assigned one that only the app's barTintColor changed (UIKit wrote it in): it goes too.
                // [CN] 仅因 App 的 barTintColor 而与本类赋予外观不同的副本（UIKit 写入的）：该副本同样移除。
                tabBar.scrollEdgeAppearance = nil
            } else if let scrollEdge = tabBar.scrollEdgeAppearance {
                // [EN] As above: a copy of the assigned one takes nothing from the standard appearance.
                // [CN] 同上：本类赋予外观的副本不从 standard 外观取值。
                let baseline: Background? = Background(scrollEdge).shadowColor == Background.assignedColor ? Background() : savedStandard
                if let appearance = restored(scrollEdge, baseline) { tabBar.scrollEdgeAppearance = appearance }
            }
        } else if let appearance = restored(tabBar.scrollEdgeAppearance, savedScrollEdge) {
            tabBar.scrollEdgeAppearance = appearance
        }
        if tabBar.cylItemEdgeInsets == appliedItemEdgeInsets {
            tabBar.cylItemEdgeInsets = savedItemEdgeInsets
        }
        appliedItemEdgeInsets = nil
        restoreInterfaceStyle(of: tabBar)
        tabBar.cylPlusButtonAlignmentOffset = 0
        if tabBar.plusButton != nil {
            _ = tabBar.plusButtonIndex()
        }
        // [EN] Also items the app gave a copy of the bar's cleared appearance: they get the bar's saved background.
        // [CN] 也包括 App 用 TabBar 清除后外观的副本设置的 item：恢复为 TabBar 保存的背景。
        let unsaved = (tabBar.items ?? []).filter { item in !savedItems.contains { $0.item === item } }
        for saved in savedItems + unsaved.map({ (item: $0, standard: nil, scrollEdge: nil) }) {
            if let appearance = restored(saved.item.standardAppearance, saved.standard ?? savedStandard) { saved.item.standardAppearance = appearance }
            if let appearance = restored(saved.item.scrollEdgeAppearance, saved.scrollEdge ?? savedStandard) { saved.item.scrollEdgeAppearance = appearance }
        }
        savedItems = []
        tabBar.setNeedsLayout()
    }

    /**
     * [EN] Lays the glass out again after a configuration change.
     * [CN] 修改设置后重新布局玻璃。
     */
    @objc public func setNeedsUpdate() {
        tabBar?.setNeedsLayout()
    }

    /**
     * [EN] Shows `view` in a glass capsule above the bar (for example a mini player), and adds its height to the pages' safe area;
     *      nil removes it. It moves and hides with the tab bar.
     * [CN] 在 TabBar 上方的玻璃胶囊中显示 `view`（例如迷你播放器），并把其高度加到页面安全区域；传 nil 移除。随 TabBar 一起移动与隐藏。
     */
    @objc(setAccessoryView:height:) public func setAccessoryView(_ view: UIView?, height: CGFloat) {
        accessoryView?.removeFromSuperview()
        accessoryGlass.removeFromSuperview()
        accessoryView = view
        accessoryHeight = view == nil ? 0 : height
        accessoryExtra = view == nil ? 0 : height + 8
        updatePageInsets()
        setNeedsUpdate()
    }

    // MARK: - [EN] Layout [CN] 布局

    private func capsuleFrame(in tabBar: UITabBar) -> CGRect {
        // [EN] With a home indicator the capsule floats `sideMargin` above the screen edge; without one it nearly fills the bar.
        // [CN] 有 Home 指示条时胶囊距屏幕底部 `sideMargin`；没有时几乎占满 TabBar。
        let safeBottom = restingBottomInset ?? tabBar.safeAreaInsets.bottom
        let bottomGap = safeBottom > 0 ? min(configuration.sideMargin, safeBottom) : 2
        let insets = tabBar.safeAreaInsets
        return CGRect(x: insets.left + configuration.sideMargin, y: 0,
                      width: tabBar.bounds.width - insets.left - insets.right - 2 * configuration.sideMargin,
                      height: tabBar.bounds.height - bottomGap)
    }

    private func layOut() {
        guard let tabBar, tabBar.bounds.width > 0 else { return }
        makeSystemBackgroundClear(tabBar)
        var capsule = capsuleFrame(in: tabBar)
        // [EN] The tabs stay inside the capsule, so the safe area counts too. Right-to-left layout mirrors the tabs after placing
        //      them, so the two sides swap. [CN] Tab 要在胶囊内，因此同样计入安全区域。从右到左布局会在摆放后镜像 Tab，所以两侧互换。
        let inset = configuration.sideMargin + Self.capsuleInset
        let safe = tabBar.safeAreaInsets
        let isRTL = tabBar.effectiveUserInterfaceLayoutDirection == .rightToLeft
        let itemInsets = UIEdgeInsets(top: 0, left: inset + (isRTL ? safe.right : safe.left),
                                      bottom: 0, right: inset + (isRTL ? safe.left : safe.right))
        if tabBar.cylItemEdgeInsets != itemInsets {
            if tabBar.cylItemEdgeInsets != (appliedItemEdgeInsets ?? savedItemEdgeInsets) {
                savedItemEdgeInsets = tabBar.cylItemEdgeInsets
            }
            appliedItemEdgeInsets = itemInsets
            // [EN] Triggers the next layout pass, which lands here again. [CN] 触发下一次布局，再次进入这里。
            tabBar.cylItemEdgeInsets = itemInsets
            return
        }
        appliedItemEdgeInsets = itemInsets
        showHiddenControls()
        // [EN] The plus button is laid out around the middle of the area above the home indicator; it moves as far as the tabs do.
        //      The offset is part of its computed center, so it does not add up and leaves the button's transform to the app.
        // [CN] PlusButton 以 Home 指示条以上区域的中线布局；它与 Tab 移动相同距离。偏移计入其中心的计算，不会累加，transform 仍由 App 使用。
        if tabBar.plusButton != nil {
            tabBar.cylPlusButtonAlignmentOffset = capsule.midY - (tabBar.bounds.height - (restingBottomInset ?? tabBar.safeAreaInsets.bottom)) / 2
            _ = tabBar.plusButtonIndex()
        }
        let buttons = tabBar.tabBarButtonArray
        for button in buttons {
            button.center.y = capsule.midY
            // [CN] 抬起时 UIKit 把 Tab 按钮变高（82），图标与标题随之下移约 17 pt，超出胶囊；恢复原位高度后，图标与标题居中于胶囊。
            // [EN] Lifted, UIKit makes the tab buttons taller (82), which moves their icons and titles about 17 pt down, past the capsule; at the resting height they stay centered on it.
            if let restingItemHeight { button.bounds.size.height = restingItemHeight }
            button.addTarget(self, action: #selector(buttonTapped), for: .touchUpInside)
        }
        tabBar.plusButton?.addTarget(self, action: #selector(buttonTapped), for: .touchUpInside)
        applyInterfaceStyle(to: tabBar)

        fadeView.isHidden = !configuration.showsScrollEdgeFade
        fadeView.frame = CGRect(x: 0, y: -24, width: tabBar.bounds.width, height: tabBar.bounds.height + 24)
        let full = capsule
        let separated = separatedButton()
        if let last = separated {
            let diameter = capsule.height
            // [EN] The last tab is on the left in a right-to-left layout. [CN] 从右到左布局中最后一个 Tab 在左侧。
            if last.center.x < capsule.midX {
                separatedView.frame = CGRect(x: max(last.center.x - diameter / 2, capsule.minX), y: capsule.minY,
                                             width: diameter, height: diameter)
                let start = max(last.frame.maxX, separatedView.frame.maxX + 8)
                capsule = CGRect(x: start, y: capsule.minY, width: capsule.maxX - start, height: capsule.height)
            } else {
                separatedView.frame = CGRect(x: min(last.center.x - diameter / 2, capsule.maxX - diameter), y: capsule.minY,
                                             width: diameter, height: diameter)
                capsule.size.width = min(last.frame.minX, separatedView.frame.minX - 8) - capsule.minX
            }
            showsIconOnly(last, tabBar.traitCollection.verticalSizeClass == .compact)
        } else {
            separatedView.removeFromSuperview()
        }

        if let controller, let selected = controller.selectedViewController, selected !== controller.viewControllers?.last {
            previousIndex = controller.selectedIndex
        }
        let isSearching = configuration.searchBar != nil && separated != nil
            && controller?.selectedViewController === controller?.viewControllers?.last
        // [EN] Shrunk or searching: one tab in a circle at the leading side, the accessory or the search field beside it.
        // [CN] 缩小或搜索状态：前导侧圆形内一个 Tab，旁边是附件视图或搜索框。
        var inline: CGRect?
        var showsSeparated = separated != nil
        if isShrunk || isSearching {
            let kept = isSearching ? control(forIndex: previousIndex) : selectedTabControl()
            let diameter = full.height
            let pill = CGRect(x: isRTL ? full.maxX - diameter : full.minX, y: full.minY, width: diameter, height: diameter)
            // [EN] The tabs are numbered by position, after this pass: the core is told where the button was.
            // [CN] 本次布局之后按位置为 Tab 编号：把按钮原来的位置告知核心库。
            tabBar.cylLegacyMovedControl = kept.map { ($0, $0.frame.minX) }
            kept?.center.x = pill.midX
            if let kept, kept === tabBar.plusButton {
                // [CN] 缩小时，抬高的 PlusButton 留在圆形内：图片在上，标题在下，整组居中于圆形中线（见 placesShrunkPlus）。
                // [EN] Shrunk, a raised PlusButton stays in the circle: the image above the title, the pair centred on the circle's middle (see placesShrunkPlus).
                kept.center.y = pill.midY
                placesShrunkPlus(kept, inSearch: isSearching)
            } else if let kept {
                // [EN] No wider than the circle: a full item width would take touches meant for the accessory or the search field.
                //      The next layout pass gives the width back. [CN] 不宽于圆形：保留整个 item 宽度会抢走附件视图或搜索框的触摸。下一次布局恢复宽度。
                kept.bounds.size.width = diameter
                showsIconOnly(kept, tabBar.traitCollection.verticalSizeClass == .compact)
            }
            var others: [UIView] = tabBar.tabBarButtonArray + [tabBar.plusButton].compactMap { $0 }
            others.removeAll { $0 === kept || (!isSearching && $0 === separated) }
            hide(others)
            var lower = isRTL ? full.minX : pill.maxX + 8
            var upper = isRTL ? pill.minX - 8 : full.maxX
            // [EN] When the separated tab itself is kept, it is in the leading circle: its own circle would stay empty.
            // [CN] 保留的正是单独的 Tab 时，它已在前导侧圆形内：原来的圆形会是空的。
            if !isSearching && kept === separated {
                showsSeparated = false
            }
            if !isSearching && showsSeparated {
                if isRTL { lower = separatedView.frame.maxX + 8 } else { upper = separatedView.frame.minX - 8 }
            }
            if !showsSeparated {
                separatedView.removeFromSuperview()
            }
            inline = CGRect(x: lower, y: full.minY, width: upper - lower, height: diameter)
            capsule = pill
        }
        // [EN] Outside the search tab the plus title's search font is undone (the expanded bar places no plus button).
        // [CN] 不在搜索标签时撤销 PlusButton 标题的搜索字体（展开的 TabBar 不放置 PlusButton）。
        if !isSearching { restorePlusTitleFontsBeforeSearch() }
        barView.frame = capsule
        showsSingleTab = inline != nil
        if installedSearchBar !== configuration.searchBar || !isSearching {
            removeSearchBar()
        }
        if isSearching, let inline, let searchBar = configuration.searchBar {
            separatedView.frame = inline
            installedSearchBar = searchBar
            searchBar.frame = inline.insetBy(dx: 6, dy: 0)
            attach(searchBar, to: tabBar, at: tabBar.subviews.count)
        }
        for glass in [barView, separatedView, accessoryGlass] {
            glass.glassTintColor = configuration.glassTintColor
            glass.glassStyle = configuration.glassStyle
            glass.overrideUserInterfaceStyle = configuration.interfaceStyle
        }
        selectionView.overrideUserInterfaceStyle = configuration.interfaceStyle
        fadeView.overrideUserInterfaceStyle = configuration.interfaceStyle
        stack([fadeView, barView] + (showsSeparated ? [separatedView] : []) + [selectionView], in: tabBar)
        if !isLensLifted {
            moveSelection(to: restingSelection(), animated: false)
        }
        // [EN] Off means off: a disabled recognizer cancels no touch. [CN] 关闭时停用手势，避免取消按钮的触摸。
        lensRecognizer.isEnabled = configuration.isLensEnabled && inline == nil
        layOutAccessory(in: tabBar, capsule: capsuleFrame(in: tabBar), inline: isSearching ? nil : inline)
    }

    // MARK: - [EN] Shrunk bar and search field [CN] 缩小的 TabBar 与搜索框

    // [EN] Called where scrolling would hide the bar: it shrinks instead. [CN] 滚动本应隐藏 TabBar 时调用：改为缩小。
    private func setShrunk(_ shrunk: Bool) -> Bool {
        guard let tabBar else { return false }
        // [EN] Restoring a bar that never shrank (scrolling hid it before the glass was on) is left to the core, which unhides it.
        // [CN] 从未缩小的 TabBar（启用玻璃之前已被滚动隐藏）交由核心库恢复显示。
        guard shrunk != isShrunk else { return shrunk }
        isShrunk = shrunk
        endLens()
        tabBar.setNeedsLayout()
        UIView.animate(withDuration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.35, delay: 0,
                       options: [.beginFromCurrentState, .allowUserInteraction]) {
            tabBar.layoutIfNeeded()
        }
        return true
    }

    private func passesThrough(_ point: CGPoint) -> Bool {
        guard let tabBar, barView.superview === tabBar, barView.frame.width == barView.frame.height else { return false }
        var drawn = [barView.frame]
        if separatedView.superview === tabBar { drawn.append(separatedView.frame) }
        if accessoryView != nil { drawn.append(accessoryGlass.frame) }
        // [EN] A PlusButton kept in the circle may stick out above it: that part is still its own, no wider than the circle.
        // [CN] 圆形内保留的 PlusButton 可能向上凸出：凸出部分仍可点击，宽度不超过圆形。
        if let plusButton = tabBar.plusButton, !plusButton.cylIsInvisiable() {
            let touchable = plusButton.touchableRect(in: tabBar)
            drawn.append(touchable.intersection(CGRect(x: barView.frame.minX, y: touchable.minY,
                                                       width: barView.frame.width, height: touchable.height)))
        }
        return !drawn.contains { $0.contains(point) }
    }

    private func selectedTabControl() -> UIControl? {
        guard let controller, let page = controller.selectedViewController else { return nil }
        if let plusButton = plusButton(asPageAt: controller.selectedIndex) {
            return plusButton
        }
        return tabButton(of: page)
    }

    // [EN] The PlusButton, if the page at `index` is its own: that page's tab button is only the empty slot under it.
    // [CN] `index` 处是 PlusButton 自己的页面时返回 PlusButton：该页面的 Tab 按钮只是它下面的空位。
    private func plusButton(asPageAt index: Int) -> CYLPlusButton? {
        guard let tabBar, let plusButton = tabBar.plusButton, tabBar.hasPlusChildViewController(),
              index == Int(tabBar.plusButtonIndex()) else { return nil }
        return plusButton
    }

    // [EN] Past UIKit's five items the later pages have no button of their own, and the last button is More.
    // [CN] 超过 UIKit 的 5 个 item 时，靠后的页面没有自己的按钮，最后一个按钮是 More。
    private var hasPagesBehindMore: Bool {
        (controller?.viewControllers?.count ?? 0) > (tabBar?.tabBarButtonArray.count ?? 0)
    }

    // [EN] The button that stands for `page`: its own, or More. [CN] 代表 `page` 的按钮：它自己的按钮，或 More。
    private func tabButton(of page: UIViewController) -> UIControl? {
        page.cyl_tabButton ?? (hasPagesBehindMore ? tabBar?.tabBarButtonArray.last : nil)
    }

    private func control(forIndex index: Int) -> UIControl? {
        guard let pages = controller?.viewControllers, pages.indices.contains(index) else { return nil }
        return plusButton(asPageAt: index) ?? pages[index].cyl_tabButton ?? tabBar?.plusButton
    }

    private func hide(_ views: [UIView]) {
        // [EN] Once per view: a second record would hold alpha 0 and give that back. [CN] 每个视图只记录一次：重复记录会保存并还原 alpha 0。
        for view in views where !hiddenControls.contains(where: { $0.view === view }) {
            hiddenControls.append((view, view.alpha))
            view.alpha = 0
        }
    }

    private func showHiddenControls() {
        for entry in hiddenControls { entry.view.alpha = entry.alpha }
        hiddenControls = []
        // [EN] UIKit's layout gives the icon its own place again. [CN] 由 UIKit 布局恢复图标原位置。
        for entry in centeredIcons { entry.button.setNeedsLayout() }
        centeredIcons = []
        for entry in shrunkPlusControls {
            entry.title?.textAlignment = entry.alignment
            // [CN] 图片恢复原始大小（placesShrunkPlus 中的上限只在缩小时生效）。
            // [EN] The image returns to its own size (the cap in placesShrunkPlus applies only while shrunk).
            entry.button.subviews.first(where: { $0 is UIImageView })?.transform = .identity
            entry.button.setNeedsLayout()
        }
        shrunkPlusControls = []
    }

    // [EN] Outside the search tab the plus title gets back the font it had before the search tab set 10 pt. Only a title still at that
    //      10 pt is changed; the entry is dropped either way. The core restores the title only on some selection changes, so this is not left to it.
    // [CN] 不在搜索标签时，PlusButton 标题恢复为搜索标签设为 10 pt 之前的字体。只改仍为该 10 pt 的标题；记录无论如何都删除。
    //      核心库只在某些选中变化时才恢复标题，因此不依赖它。
    private func restorePlusTitleFontsBeforeSearch() {
        for entry in plusTitleFontsBeforeSearch where entry.title.font == entry.searched {
            entry.title.font = entry.saved
        }
        plusTitleFontsBeforeSearch = []
    }

    // [EN] Compact height puts icon and title side by side, too wide for the circle: the icon alone, as in the system's circle.
    // [CN] 紧凑高度下图标与标题左右排列，超出圆形：与系统一致，只显示图标。
    private func showsIconOnly(_ button: UIControl, _ iconOnly: Bool) {
        guard iconOnly else { return }
        button.subviews.compactMap { $0 as? UILabel }.forEach { hide([$0]) }
        guard let icon = button.subviews.first(where: { $0 is UIImageView }) else { return }
        // [EN] UIKit's button layout runs after this pass and puts the icon back, so its position is watched.
        // [CN] UIKit 的按钮布局在此之后执行并将图标移回原处，因此监听其位置。
        let center: () -> Void = { [weak button, weak icon] in
            guard let button, let icon else { return }
            let target = CGPoint(x: button.bounds.midX, y: icon.center.y)
            guard abs(icon.center.x - target.x) > 0.5 || abs(icon.center.y - target.y) > 0.5 else { return }
            icon.center = target
        }
        centeredIcons.append((button, icon.layer.observe(\.position) { _, _ in MainActor.assumeIsolated { center() } }))
        center()
    }

    // [CN] 缩小时，抬高的 PlusButton 的标题留在圆形内：图片在上，标题在下，间距 2 pt，整组居中于按钮中线（即圆形中线）。
    //      组高随图片与标题的实际尺寸变化。标题位于按钮范围内，因此同样可以点击。没有标题时图片居中。
    //      UIKit 的按钮布局在此之后执行并移回图片与标题，因此同时监听两者的位置与尺寸。下一次布局（展开）恢复原位。
    // [EN] Shrunk, a raised PlusButton keeps its title inside the circle: the image above the title, 2 pt apart, the pair centred on the button's
    //      middle (the circle's middle). The pair's height follows the real sizes of the image and the title. The title lies inside the button's
    //      bounds, so it takes taps too. Without a title the image is centred. UIKit's button layout runs after this pass and moves both back,
    //      so both positions and sizes are watched. The next layout pass (expanding) restores them.
    private func placesShrunkPlus(_ button: UIControl, inSearch: Bool) {
        let icon = button.subviews.first(where: { $0 is UIImageView })
        let label = button.subviews.first(where: { $0 is UILabel }) as? UILabel
        let title = (label?.text ?? "").isEmpty ? nil : label
        // [CN] 文字居中于框内；展开时恢复原对齐，对齐取第一次保存的值，而不是已居中的值。
        // [EN] The text is centred in its frame; expanding restores the original alignment, the one saved first, not the centred one.
        let saved = shrunkPlusControls.first { $0.button === button && $0.title === title }
        let alignment = saved?.alignment ?? title?.textAlignment ?? .natural
        shrunkPlusControls.removeAll { $0.button === button }
        title?.textAlignment = .center
        // [CN] 只有带标题时，且在小屏上，才限制图片高度：标题是否在屏幕内取决于图片高度（见 smallScreenPlusIconMaxHeight）；没有标题的图片仍居中。
        // [EN] The image height is capped only with a title, and only on a small screen: whether the title is on screen depends on the image height (see smallScreenPlusIconMaxHeight). An untitled image stays centred.
        let capsImage = title != nil && isSmallScreenWithoutHomeIndicator
        // [CN] 搜索标签中缩小的标题使用 10 pt；离开搜索标签后恢复原字体（restorePlusTitleFontsBeforeSearch）。
        // [EN] In the search tab the shrunk title uses 10 pt; outside it the font before the search tab comes back (restorePlusTitleFontsBeforeSearch).
        let searchFont = inSearch ? UIFont.systemFont(ofSize: 10) : nil
        // [CN] 记下标题在改为 10 pt 之前的字体（每个标题只记一次）；离开搜索标签时由 restorePlusTitleFontsBeforeSearch 恢复。
        // [EN] Note the title's font before it becomes 10 pt (once per title); restorePlusTitleFontsBeforeSearch puts it back outside search.
        if let title, let searchFont, let saved = title.font, saved != searchFont,
           !plusTitleFontsBeforeSearch.contains(where: { $0.title === title }) {
            plusTitleFontsBeforeSearch.append((title, saved, searchFont))
        }
        let place: () -> Void = { [weak button, weak icon, weak title] in
            guard let button else { return }
            if let title, let searchFont, title.font != searchFont { title.font = searchFont }
            // [CN] 图片超过上限时等比缩小：只改 transform，中心与 bounds 仍由 UIKit 与本类设置，因此不会引起新的位置变化回调。
            // [EN] An image taller than the cap is scaled down evenly by its transform only: its centre and bounds stay as UIKit and this class set them, so no new position callback follows.
            let iconScale: CGFloat = icon.map { capsImage && $0.bounds.height > Self.smallScreenPlusIconMaxHeight ? Self.smallScreenPlusIconMaxHeight / $0.bounds.height : 1 } ?? 1
            if let icon, icon.transform != CGAffineTransform(scaleX: iconScale, y: iconScale) { icon.transform = CGAffineTransform(scaleX: iconScale, y: iconScale) }
            let iconHeight = (icon?.bounds.height ?? 0) * iconScale
            let titleHeight = title?.bounds.height ?? 0
            let gap: CGFloat = icon != nil && title != nil ? 2 : 0
            let top = button.bounds.midY - (iconHeight + gap + titleHeight) / 2
            if let icon {
                let target = CGPoint(x: button.bounds.midX, y: top + iconHeight / 2)
                if abs(icon.center.x - target.x) > 0.5 || abs(icon.center.y - target.y) > 0.5 { icon.center = target }
            }
            if let title {
                let target = CGPoint(x: button.bounds.midX, y: top + iconHeight + gap + titleHeight / 2)
                if abs(title.center.x - target.x) > 0.5 || abs(title.center.y - target.y) > 0.5 { title.center = target }
            }
        }
        // [CN] 框的位置与大小分别设置，两者都要监听，否则高度变化后的第一次位置变化会用旧高度计算。
        // [EN] UIKit sets the position and the bounds separately, so both are watched: a position change before a height change would use the old height.
        var observations: [NSKeyValueObservation] = []
        for layer in [icon?.layer, title?.layer].compactMap({ $0 }) {
            observations.append(layer.observe(\.position) { _, _ in MainActor.assumeIsolated { place() } })
            observations.append(layer.observe(\.bounds) { _, _ in MainActor.assumeIsolated { place() } })
        }
        shrunkPlusControls.append((button, title, alignment, observations))
        place()
    }

    // [CN] 小屏（长边不超过 667 pt，底部安全区为 0，即没有 Home 指示条）上，缩小且带标题的 PlusButton 图片高度上限（pt）。
    //      iPhone SE 上圆形中线约在 641.5：图片 36 pt 时标题底边在 666.5；37 pt 时正好在 667（屏幕底边）；图片框 50 pt（44 pt 符号）时在 674，移出屏幕。
    // [EN] The cap on the height of a shrunk, titled PlusButton image, in points, on a small screen (longer side at most 667 pt, bottom safe
    //      area 0, no home indicator). On iPhone SE the circle's middle is about 641.5: at 36 pt the title's bottom is 666.5; at 37 pt exactly
    //      667 (the screen's bottom); at the 50 pt image frame of a 44 pt symbol it is 674, off the screen.
    private static let smallScreenPlusIconMaxHeight: CGFloat = 36
    // [CN] 小屏的长边上限（iPhone SE 为 667 pt）。
    // [EN] The longer side of a small screen (667 pt on iPhone SE).
    private static let smallScreenMaxSide: CGFloat = 667
    // [CN] 窗口是否为没有 Home 指示条的小屏：长边不超过 smallScreenMaxSide，且底部安全区为 0（抬起时取静止时的值）。
    // [EN] Whether the window is a small screen without a home indicator: the longer side is at most smallScreenMaxSide, and the bottom
    //      safe area is 0 (the resting value while lifted).
    private var isSmallScreenWithoutHomeIndicator: Bool {
        guard let tabBar, let window = tabBar.window else { return false }
        return max(window.bounds.width, window.bounds.height) <= Self.smallScreenMaxSide && (restingBottomInset ?? tabBar.safeAreaInsets.bottom) == 0
    }

    private func removeSearchBar() {
        guard let searchBar = installedSearchBar, searchBar.superview === tabBar else { return }
        searchBar.resignFirstResponder()
        searchBar.removeFromSuperview()
        keyboardWillChange(to: nil)
    }

    // [EN] The bar holding the focused search field stays above the keyboard. [CN] 放置搜索框的 TabBar 保持在键盘上方。
    private func keyboardWillChange(to frame: CGRect?) {
        guard let tabBar else { return }
        var lift: CGFloat = 0
        // [EN] A hidden keyboard (its top at or below the window's bottom edge) lifts nothing. The field can still be first responder when the
        //      hide notification arrives; the bar's bottom plus 8 pt then passes the screen edge on a device without a home indicator
        //      (SE: 665 + 8 > 667) and the bar would stay 6 pt high.
        // [CN] 键盘已隐藏（顶边在窗口底边或其下方）时不抬起。收到隐藏通知时搜索框可能仍是第一响应者；此时 TabBar 底边加 8 pt 会超过屏幕底边
        //      （无 Home 指示条的 SE：665 + 8 > 667），TabBar 就会停在高 6 pt 的位置。
        let windowBottom = tabBar.window?.bounds.maxY ?? .greatestFiniteMagnitude
        if let frame, frame.minY < windowBottom, let searchBar = installedSearchBar, searchBar.superview === tabBar, searchBar.searchTextField.isFirstResponder {
            let bottom = tabBar.convert(barView.frame, to: nil).maxY + keyboardLift
            lift = max(0, bottom + 8 - frame.minY)
        }
        guard lift != keyboardLift else { return }
        let resting = restingY ?? tabBar.frame.minY
        keyboardLift = lift
        restingY = lift > 0 ? resting : nil
        restingBottomInset = lift > 0 ? restingBottomInset ?? tabBar.safeAreaInsets.bottom : nil
        // [CN] 抬起前（仍在原位）记下 Tab 按钮的高度。
        // [EN] Noted before the lift, while the bar is still at rest.
        restingItemHeight = lift > 0 ? restingItemHeight ?? tabBar.tabBarButtonArray.first?.bounds.height : nil
        // [EN] The frame moves, not the transform: UIKit's next frame assignment would cancel a translation.
        // [CN] 移动 frame 而不是 transform：UIKit 下一次设置 frame 会抵消平移。
        liftObservation = lift > 0 ? liftObservation ?? tabBar.layer.observe(\.position) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.keepLifted() }
        } : nil
        tabBar.frame.origin.y = resting - lift
        // [EN] Back at rest: UIKit keeps the item frames it laid out while lifted (height 82) until the next layout. Lay out now.
        // [CN] 回到原位：UIKit 会保留抬起时布局的 item 框（高度 82），直到下一次布局。现在重新布局。
        if lift == 0 {
            tabBar.setNeedsLayout()
            tabBar.layoutIfNeeded()
        }
    }

    private func keepLifted() {
        guard let tabBar, let restingY, abs(tabBar.frame.minY - (restingY - keyboardLift)) > 0.5 else { return }
        // [EN] UIKit placed the bar again: lift it from there. [CN] UIKit 重新放置了 TabBar：从新位置抬起。
        self.restingY = tabBar.frame.minY
        tabBar.frame.origin.y -= keyboardLift
    }

    // MARK: - [EN] Appearance of the app's [CN] App 的外观

    // [EN] On the bar, so its icons, titles and accessory follow `interfaceStyle` with the glass. [CN] 设在 TabBar 上，图标、标题与附件随玻璃一起跟随。
    private func applyInterfaceStyle(to tabBar: UITabBar) {
        guard configuration.interfaceStyle != .unspecified else {
            restoreInterfaceStyle(of: tabBar)
            return
        }
        if tabBar.overrideUserInterfaceStyle != appliedInterfaceStyle {
            savedInterfaceStyle = tabBar.overrideUserInterfaceStyle
        }
        appliedInterfaceStyle = configuration.interfaceStyle
        tabBar.overrideUserInterfaceStyle = configuration.interfaceStyle
    }

    private func restoreInterfaceStyle(of tabBar: UITabBar) {
        if tabBar.overrideUserInterfaceStyle == appliedInterfaceStyle {
            tabBar.overrideUserInterfaceStyle = savedInterfaceStyle
        }
        appliedInterfaceStyle = nil
    }

    private func attach(_ view: UIView, to tabBar: UITabBar, at index: Int) {
        if view.superview !== tabBar {
            tabBar.insertSubview(view, at: index)
        }
    }

    // [EN] Bottom to top, under the tabs. Reordered on every pass, so turning `separatesLastTab` on later stacks like the first layout.
    // [CN] 从下到上排列在 Tab 之下。每次布局都校正顺序，因此之后开启 `separatesLastTab` 与首次布局的层级一致。
    private func stack(_ views: [UIView], in tabBar: UITabBar) {
        var lower: UIView?
        for view in views {
            let index = tabBar.subviews.firstIndex(of: view)
            let lowerIndex = lower.flatMap { tabBar.subviews.firstIndex(of: $0) }
            if index == nil || index ?? 0 < lowerIndex ?? 0 {
                if let lower {
                    tabBar.insertSubview(view, aboveSubview: lower)
                } else {
                    tabBar.insertSubview(view, at: 0)
                }
            }
            lower = view
        }
    }

    private func layOutAccessory(in tabBar: CYLTabBar, capsule: CGRect, inline: CGRect?) {
        guard let accessoryView else { return }
        tabBar.cylLegacyAccessoryView = accessoryView
        // [EN] Above the capsule, and above a raised plus button. [CN] 位于胶囊与凸起的 PlusButton 之上。
        let top = min(capsule.minY, tabBar.plusButton.map { $0.convert($0.bounds, to: tabBar).minY } ?? 0)
        // [EN] Beside a shrunk bar, as iOS 26 places it. [CN] TabBar 缩小时放在其旁边，与 iOS 26 一致。
        accessoryGlass.frame = inline ?? CGRect(x: capsule.minX, y: top - 8 - accessoryHeight, width: capsule.width, height: accessoryHeight)
        accessoryView.frame = accessoryGlass.frame
        // [EN] Above the bar it also takes what a raised PlusButton pushed it up by. [CN] 位于 TabBar 上方时，还包括凸起的 PlusButton 把它顶高的部分。
        accessoryExtra = inline == nil ? accessoryHeight + 8 + max(0, -top) : 0
        attach(accessoryGlass, to: tabBar, at: tabBar.subviews.count)
        attach(accessoryView, to: tabBar, at: tabBar.subviews.count)
        updatePageInsets()
    }

    // [EN] Each page carries the accessory's height only while the accessory can be seen. [CN] 仅在附件可见时，页面才带有附件的高度。
    private func updatePageInsets() {
        let extra = accessoryView == nil || tabBar?.isHidden != false ? 0 : accessoryExtra
        let pages = controller?.viewControllers ?? []
        for entry in insetViewControllers {
            guard let page = entry.controller.value, !pages.contains(where: { $0 === page }) else { continue }
            page.additionalSafeAreaInsets.bottom -= entry.inset
        }
        var applied: [(controller: Weak, inset: CGFloat)] = []
        for page in pages {
            let old = insetViewControllers.first { $0.controller.value === page }?.inset ?? 0
            if extra != old { page.additionalSafeAreaInsets.bottom += extra - old }
            if extra != 0 { applied.append((Weak(value: page), extra)) }
        }
        insetViewControllers = applied
    }

    private func cleared(_ appearance: UITabBarAppearance) -> UITabBarAppearance {
        let copy = UITabBarAppearance(barAppearance: appearance)
        copy.backgroundEffect = nil
        copy.backgroundColor = Background.clearedColor
        copy.backgroundImage = Background.clearedImage
        copy.shadowColor = Background.clearedColor
        copy.shadowImage = Background.clearedImage
        return copy
    }

    // [EN] A scroll edge appearance this class assigns is remembered, to take only that one away again. [CN] 记录本类赋予的 scroll edge 外观，之后只移除它。
    private func assignScrollEdge(to tabBar: UITabBar) {
        let appearance = cleared(tabBar.standardAppearance)
        // [EN] The other marker when the app built its standard appearance from an assigned one. [CN] App 的 standard 外观源自本类赋予的外观时用另一个标记。
        appearance.shadowColor = tabBar.standardAppearance.shadowColor == Background.assignedColor ? Background.clearedColor : Background.assignedColor
        tabBar.scrollEdgeAppearance = appearance
        assignedScrollEdge = tabBar.scrollEdgeAppearance
    }

    // [EN] The assigned scroll edge appearance, or a copy of it that only the bar's barTintColor changed (UIKit writes that into the
    //      copy). An app edit of the copy (color, effect, item appearance) is not one. [CN] 本类赋予的 scroll edge 外观，或仅因 TabBar 的
    //      barTintColor 而改变的副本（UIKit 会把它写入副本）。App 对副本的修改（颜色、effect、item 外观）不属于此类。
    private func isAssignedScrollEdge(_ appearance: UITabBarAppearance, tint: UIColor?) -> Bool {
        guard let assigned = assignedScrollEdge else { return false }
        if appearance == assigned { return true }
        guard Background(appearance).color == tint else { return false }
        let copy = UITabBarAppearance(barAppearance: appearance)
        copy.backgroundColor = assigned.backgroundColor
        return copy == assigned
    }

    // [EN] A new standard appearance that is still clear (item colors changed on a copy) reaches the scroll edge one, while that
    //      is still the one assigned here.
    // [CN] 仍为清除状态的新 standard 外观（在副本上改了 item 颜色）同步到 scroll edge 外观，前提是后者仍是本类赋予的那个。
    private func rebuildScrollEdge() {
        guard let tabBar, !hadScrollEdge, let appearance = tabBar.scrollEdgeAppearance, appearance == assignedScrollEdge,
              Background(tabBar.standardAppearance).isClear else { return }
        assignScrollEdge(to: tabBar)
    }

    private func makeSystemBackgroundClear(_ tabBar: UITabBar) {
        let tint = tabBar.barTintColor
        var clearedStandard = false
        let standard = Background(tabBar.standardAppearance)
        if !standard.isClear {
            savedStandard = standard.latest(after: savedStandard)
            tabBar.standardAppearance = cleared(tabBar.standardAppearance)
            clearedStandard = true
        }
        if let appearance = tabBar.scrollEdgeAppearance {
            let background = Background(appearance)
            if !hadScrollEdge && background.shadowColor == Background.assignedColor && isAssignedScrollEdge(appearance, tint: tint) {
                // [EN] Our own assigned copy, which only the app's barTintColor reached: not the app's scroll edge, so it is assigned again.
                // [CN] 本类赋予外观的副本，仅因 App 的 barTintColor 而改变：不是 App 的 scroll edge，因此重新赋予。
                assignScrollEdge(to: tabBar)
            } else if !background.isClear {
                // [EN] The app's own edit. Its marker fields, from a copy of the assigned one, stand for nothing, not for the standard's values.
                // [CN] App 自己的修改。其标记字段来自本类赋予外观的副本，代表“空”，而不是 standard 的值。
                let baseline: Background? = background.shadowColor == Background.assignedColor ? Background() : savedStandard
                hadScrollEdge = true
                savedScrollEdge = background.latest(after: savedScrollEdge ?? baseline)
                tabBar.scrollEdgeAppearance = cleared(appearance)
            } else if clearedStandard && !hadScrollEdge && appearance == assignedScrollEdge {
                assignScrollEdge(to: tabBar)
            }
        } else {
            // [EN] Nil: never set, or set back to nil by the app; either way nil is what to give back. [CN] nil：从未设置或被 App 设回 nil；都应归还 nil。
            hadScrollEdge = false
            savedScrollEdge = nil
            assignScrollEdge(to: tabBar)
        }
        // [EN] A per-item appearance (per-tab colors) replaces the bar's, background included. [CN] 单个 item 的外观（单独颜色）会连背景一起替换 TabBar 的外观。
        for item in tabBar.items ?? [] {
            let standard = item.standardAppearance.map(Background.init)
            let scrollEdge = item.scrollEdgeAppearance.map(Background.init)
            guard standard?.isClear == false || scrollEdge?.isClear == false else { continue }
            let index = savedItems.firstIndex { $0.item === item } ?? savedItems.count
            if index == savedItems.count { savedItems.append((item, nil, nil)) }
            if let standard, !standard.isClear, let appearance = item.standardAppearance {
                savedItems[index].standard = standard.latest(after: savedItems[index].standard ?? savedStandard)
                item.standardAppearance = cleared(appearance)
            }
            if let scrollEdge, !scrollEdge.isClear, let appearance = item.scrollEdgeAppearance {
                savedItems[index].scrollEdge = scrollEdge.latest(after: savedItems[index].scrollEdge ?? savedStandard)
                item.scrollEdgeAppearance = cleared(appearance)
            }
        }
    }

    // MARK: - [EN] Selection and lens [CN] 选中与透镜

    private func selectedControl() -> UIControl? {
        guard let controller, let page = controller.selectedViewController else { return nil }
        if let plusButton = plusButton(asPageAt: controller.selectedIndex) {
            return showsSelection(under: plusButton) ? plusButton : nil
        }
        guard let button = tabButton(of: page), showsSelection(under: button) else { return nil }
        return button
    }

    // [EN] A single tab in a circle carries no selection capsule. [CN] 圆形内单个 Tab 时不显示选中胶囊。
    private func restingSelection() -> UIControl? {
        showsSingleTab ? nil : selectedControl()
    }

    // [EN] One rule for the resting selection and the lens. [CN] 静止选中效果与透镜使用同一规则。
    private func showsSelection(under control: UIControl) -> Bool {
        if let decide = configuration.shouldShowSelection {
            return decide(control)
        }
        if control === tabBar?.plusButton && configuration.showsSelectionUnderPlusButton {
            return true
        }
        // [EN] The app's Liquid Glass settings decide: `CYLPlusButtonShowsSelection` and the delegate method.
        // [CN] 由 App 的液态玻璃设置决定：`CYLPlusButtonShowsSelection` 与代理方法。
        return controller?.cylShowsLegacyLens(for: control) ?? true
    }

    // [EN] The tab drawn in its own circle, if any. None with pages behind More: it would be the More button.
    // [CN] 单独画成圆形的 Tab（如有）。有页面收在 More 中时没有：否则单独画出的会是 More 按钮。
    private func separatedButton() -> UIControl? {
        guard configuration.separatesLastTab, let tabBar, tabBar.tabBarButtonArray.count > 1, !hasPagesBehindMore else { return nil }
        return controller?.viewControllers?.last?.cyl_tabButton ?? tabBar.tabBarButtonArray.last
    }

    // [EN] The separated tab's circle holds only a circle. [CN] 单独的圆形 Tab 内只放圆形选中效果。
    private func selectionWidth(for control: UIControl) -> CGFloat {
        let height = barView.frame.height - 2 * Self.capsuleInset
        return control === separatedButton() ? height : min(control.bounds.width, max(77, height))
    }

    private func moveSelection(to control: UIControl?, animated: Bool) {
        guard let tabBar, let control else {
            selectionView.isHidden = true
            return
        }
        let button = control.convert(control.bounds, to: tabBar)
        let height = barView.frame.height - 2 * Self.capsuleInset
        let width = selectionWidth(for: control)
        let frame = CGRect(x: button.midX - width / 2, y: barView.frame.minY + Self.capsuleInset, width: width, height: height)
        let changes = {
            self.selectionView.bounds.size = frame.size
            self.selectionView.center = CGPoint(x: frame.midX, y: frame.midY)
            self.selectionView.layer.cornerRadius = height / 2
            self.selectionView.backgroundColor = self.isLensLifted ? .clear : Self.selectionWash
        }
        let wasHidden = selectionView.isHidden
        selectionView.isHidden = false
        // [EN] Springs the change when animated and reduce motion is off; otherwise applies it at once.
        // [CN] 动画开启且未开启减少动态效果时以弹簧动画应用变化；否则立即应用。
        let springs = animated && !wasHidden && !UIAccessibility.isReduceMotionEnabled
        guard springs else {
            changes()
            return
        }
        UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.75, initialSpringVelocity: 0,
                       options: [.beginFromCurrentState], animations: changes)
    }

    @objc private func buttonTapped() {
        if isShrunk {
            controller?.cylRestoreScrollMinimizedTabBar()
        }
        // [EN] After UIKit and the controller applied the selection. [CN] 在 UIKit 与控制器应用选中之后。
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.moveSelection(to: self.restingSelection(), animated: true)
        }
    }

    // [EN] The control under a press: the PlusButton inside its touchable area, else the visible control nearest in x. A disabled
    //      one counts too, so that a press on it is not handed to a neighbor.
    // [CN] 按压所在的控件：位于 PlusButton 可点击区域内时为 PlusButton，否则为横向最近的可见控件。禁用的控件同样参与，避免它上面的按压
    //      落到相邻控件。
    private func control(at point: CGPoint) -> UIControl? {
        guard let tabBar else { return nil }
        var controls = tabBar.tabBarButtonArray
        func midX(_ control: UIControl) -> CGFloat { control.convert(control.bounds, to: tabBar).midX }
        if let plusButton = tabBar.plusButton, !plusButton.cylIsInvisiable() {
            if plusButton.touchableRect(in: tabBar).contains(point) { return plusButton }
            // [EN] A PlusButton with a page sits on that page's tab button: the slot is the PlusButton's, or the press would
            //      skip its action and `+shouldSelectPlusChildViewController`.
            // [CN] 有页面的 PlusButton 盖在该页面的 Tab 按钮上：这个位置属于 PlusButton，否则按压会绕过它的事件与
            //      `+shouldSelectPlusChildViewController`。
            if tabBar.hasPlusChildViewController() {
                let x = midX(plusButton)
                controls.removeAll { abs(midX($0) - x) < 1 }
            }
            controls.append(plusButton)
        }
        return controls.filter { !$0.isHidden }.min { abs(midX($0) - point.x) < abs(midX($1) - point.x) }
    }

    // [EN] Whether lifting the finger at `point` activates `control`. A tab is picked wherever the finger is lifted, as on iOS 26.
    //      The PlusButton is a normal control: the release has to be within UIControl's tolerance (70 pt) of its touchable area.
    // [CN] 在 `point` 抬起手指是否触发 `control`。与 iOS 26 一致，Tab 在任何抬手位置都会选中。PlusButton 是普通控件：抬手位置须在其
    //      可点击区域的 UIControl 容差（70 pt）以内。
    private func activates(_ control: UIControl, releasedAt point: CGPoint) -> Bool {
        guard control.isEnabled, let tabBar else { return false }
        guard let plusButton = tabBar.plusButton, control === plusButton else { return true }
        return plusButton.touchableRect(in: tabBar).insetBy(dx: -70, dy: -70).contains(point)
    }

    @objc private func handleLens(_ recognizer: UILongPressGestureRecognizer) {
        guard let tabBar else { return }
        let point = recognizer.location(in: tabBar)
        switch recognizer.state {
        case .began:
            isLensLifted = true
            moveSelection(to: selectedControl(), animated: false)
            lift(true)
            track(point)
        case .changed:
            track(point)
        case .ended:
            isLensLifted = false
            lift(false)
            // [EN] The long press cancelled the button's own touch, so the tap is sent once, here. [CN] 长按取消了按钮自身的触摸，点击只在这里发送一次。
            if let target = control(at: point), activates(target, releasedAt: point) {
                target.sendActions(for: .touchUpInside)
            }
            buttonTapped()
        case .cancelled, .failed:
            isLensLifted = false
            lift(false)
            buttonTapped()
        default:
            break
        }
    }

    // [EN] Darkens light glass and lightens dark glass, so the content stays visible. [CN] 浅色玻璃略加深、深色玻璃略提亮，背后内容仍可见。
    private static let selectionWash = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.12) : UIColor(white: 0, alpha: 0.07) }

    private func lift(_ lifted: Bool) {
        if !lifted {
            endLens()
        }
        let changes = {
            // [EN] A lifted lens is clear glass with a lit edge; at rest, a faint wash. [CN] 抬起的透镜是带亮边的透明玻璃；静止时是淡淡的底色。
            self.selectionView.backgroundColor = lifted ? .clear : Self.selectionWash
            self.selectionView.layer.borderWidth = lifted ? 1 : 0
            self.selectionView.layer.borderColor = UIColor(white: 1, alpha: 0.6).cgColor
            self.selectionView.transform = lifted && !UIAccessibility.isReduceMotionEnabled ? CGAffineTransform(scaleX: 1.2, y: 1.3) : .identity
        }
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0,
                       options: [.beginFromCurrentState, .allowUserInteraction], animations: changes)
    }

    private func endLens() {
        settle?.cancel()
        settle = nil
        lastTrack = nil
        magnifier.end()
    }

    // [EN] The lens follows the finger, and is not shown over a control that vetoes the selection. [CN] 透镜跟随手指；在否决选中效果的控件上不显示。
    private func track(_ point: CGPoint) {
        guard let target = control(at: point), target.isEnabled, showsSelection(under: target) else {
            selectionView.isHidden = true
            endLens()
            return
        }
        if selectionView.isHidden { moveSelection(to: target, animated: false) }
        let width = selectionWidth(for: target)
        let range = separatedButton() == nil ? barView.frame : barView.frame.union(separatedView.frame)
        let x = min(max(point.x, range.minX + width / 2), range.maxX - width / 2)
        guard !UIAccessibility.isReduceMotionEnabled else {
            selectionView.bounds.size.width = width
            selectionView.center.x = x
            return
        }
        // [EN] The faster the finger, the longer and flatter the lens; it settles when the finger rests.
        // [CN] 手指越快，透镜越长越扁；手指停住后恢复。
        let now = CACurrentMediaTime()
        let speed = lastTrack.map { abs(point.x - $0.x) / CGFloat(max(now - $0.time, 1.0 / 120)) } ?? 0
        lastTrack = (point.x, now)
        shapeLens(x: x, width: width, stretch: min(speed / 2000, 0.3))
        settle?.cancel()
        let rest = DispatchWorkItem { [weak self] in
            guard let self, self.isLensLifted, !self.selectionView.isHidden else { return }
            self.shapeLens(x: x, width: width, stretch: 0)
        }
        settle = rest
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: rest)
    }

    private func shapeLens(x: CGFloat, width: CGFloat, stretch: CGFloat) {
        guard let tabBar else { return }
        let scale = CGSize(width: 1.2 + stretch, height: 1.3 - stretch * 0.7)
        let height = selectionView.bounds.height
        let lens = CGRect(x: x - width * scale.width / 2, y: selectionView.center.y - height * scale.height / 2,
                          width: width * scale.width, height: height * scale.height)
        let controls = tabBar.tabBarButtonArray + [tabBar.plusButton].compactMap { $0 }
        UIView.animate(withDuration: 0.1, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
            self.selectionView.bounds.size.width = width
            self.selectionView.center.x = x
            self.selectionView.transform = CGAffineTransform(scaleX: scale.width, y: scale.height)
        }
        magnifier.show(lens, over: controls, in: tabBar)
    }

    public func gestureRecognizer(_: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        // [EN] A press on the accessory, or on a control inside the PlusButton (issue #202), is theirs, not the lens's.
        // [CN] 按在附件视图或 PlusButton 内部控件（issue #202）上的触摸属于它们，不启动透镜。
        if let plusButton = tabBar?.plusButton, let view = touch.view, view !== plusButton, view.isDescendant(of: plusButton) {
            return false
        }
        return accessoryView == nil || !accessoryGlass.frame.contains(touch.location(in: tabBar))
    }

    public func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        true
    }
}

/// [EN] The gradient that fades content out under the bar. [CN] 让内容在 TabBar 下方渐隐的渐变。
private final class CYLLegacyGlassFadeView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    private let blur = CYLLegacyGlassProgressiveBlur()

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(blur)
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        blur.frame = bounds
        applyColors()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        applyColors()
    }

    private func applyColors() {
        let base = UIColor.systemBackground.resolvedColor(with: traitCollection)
        (layer as? CAGradientLayer)?.colors = [base.withAlphaComponent(0).cgColor, base.withAlphaComponent(0.6).cgColor]
    }
}

private enum CYLLegacyGlassKeys {
    nonisolated(unsafe) static var glass: UInt8 = 0
}

extension CYLTabBarController {

    /**
     * [EN] The legacy glass in use; nil until `cylEnableLegacyGlass(_:)`, and always nil on iOS 26 and later.
     * [CN] 正在使用的旧系统玻璃；调用 `cylEnableLegacyGlass(_:)` 之前为 nil，iOS 26 及以上总是 nil。
     */
    @objc(cyl_legacyGlass) public var cylLegacyGlass: CYLLegacyGlass? {
        objc_getAssociatedObject(self, &CYLLegacyGlassKeys.glass) as? CYLLegacyGlass
    }

    /**
     * [EN] Gives the classic tab bar the floating glass look on iOS 15 to 25. Returns nil, and changes nothing, on iOS 26 and later
     *      or for a FlatDesign tab bar. Calling it again replaces the previous configuration.
     * [CN] 让经典 TabBar 在 iOS 15 至 25 上呈现悬浮玻璃外观。iOS 26 及以上或 FlatDesign TabBar 返回 nil 且不做任何改动。再次调用替换原设置。
     */
    @discardableResult
    @objc(cyl_enableLegacyGlass:)
    public func cylEnableLegacyGlass(_ configuration: CYLLegacyGlassConfiguration = CYLLegacyGlassConfiguration()) -> CYLLegacyGlass? {
        if #available(iOS 26.0, *) { return nil }
        cylLegacyGlass?.uninstall()
        objc_setAssociatedObject(self, &CYLLegacyGlassKeys.glass, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        loadViewIfNeeded()
        // [EN] The bar is a `CYLTabBar` once the view is loaded. [CN] 视图加载后 TabBar 即为 `CYLTabBar`。
        guard tabBarStyleType != .flatDesign, (tabBar as UITabBar).isKind(of: CYLTabBar.self) else { return nil }
        let glass = CYLLegacyGlass(controller: self, configuration: configuration)
        objc_setAssociatedObject(self, &CYLLegacyGlassKeys.glass, glass, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        glass.install()
        return glass
    }

    /**
     * [EN] Removes the legacy glass and restores the tab bar. The `.liquidGlass` style then does not turn it on again.
     * [CN] 移除旧系统玻璃并恢复 TabBar。之后 `.liquidGlass` 样式不再自动启用它。
     */
    @objc(cyl_disableLegacyGlass) public func cylDisableLegacyGlass() {
        cylDeclineRequestedLegacyGlass()
        cylLegacyGlass?.uninstall()
        objc_setAssociatedObject(self, &CYLLegacyGlassKeys.glass, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}

// [EN] Found by name from the core, which cannot import this module. [CN] 核心库无法导入本模块，按类名查找。
@objc(CYLLegacyGlassAutoEnabler) final class CYLLegacyGlassAutoEnabler: NSObject {
    @MainActor @objc(enableOn:) static func enable(on controller: CYLTabBarController) {
        if controller.cylLegacyGlass == nil {
            controller.cylEnableLegacyGlass()
        }
    }
}

#endif
