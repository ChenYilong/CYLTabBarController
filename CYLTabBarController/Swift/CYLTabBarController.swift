//
//  CYLTabBarController.swift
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
#if canImport(CYLAnimatedItem)
import CYLAnimatedItem
#endif
#if canImport(CYLAnimatedItemViews)
// [EN] SwiftPM: CYLAnimatedItemRenderingMode is in the views target. [CN] SwiftPM：CYLAnimatedItemRenderingMode 位于 views target。
import CYLAnimatedItemViews
#endif

/// [EN] The block run at the end of `-viewDidLayoutSubviews`. [CN] 在 `-viewDidLayoutSubviews` 末尾执行的 block。
public typealias CYLViewDidLayoutSubViewsBlock = (CYLTabBarController) -> Void
/// [EN] The block called when a tab is long pressed. [CN] 长按 Tab 时调用的 block。
public typealias CYLTabBarControllerDidLongPressControlBlock = (CYLTabBarController, UIControl) -> Void
public typealias CYLTabBarControllerItemsForLongPressControlBlock = (CYLTabBarController, UIControl) -> [CYLTabCardItem]
/// [EN] The completion of the configuration loaders. [CN] 配置加载方法的回调。
public typealias CYLTabBarControllerConfigurationCompletion = (CYLTabBarController?, Error?) -> Void
/// [EN] The provider of a view shown in place of a tab's icon. [CN] 显示在 Tab 图标位置的视图的提供 block。
public typealias CYLTabBarItemIconViewProvider = @convention(block) (Bool) -> UIView?
/// [EN] The handler of the tab bar item gestures. [CN] Tab 手势的处理 block。
public typealias CYLTabBarItemGestureHandler = (CYLTabBarController, CYLTabBarItemGesture, UIControl, UIViewController?) -> Void

/**
 * [EN] The delegate of `CYLTabBarController`: everything optional, on top of `UITabBarControllerDelegate`. Translated from the
 *      Objective-C protocol (docs/Swift-Migration.md, the class switch); the selectors are unchanged.
 * [CN] `CYLTabBarController` 的代理：所有方法可选，在 `UITabBarControllerDelegate` 之上。已从 Objective-C 协议翻译（docs/Swift-Migration.md，类迁移）；selector 不变。
 */
@objc(CYLTabBarControllerDelegate)
public protocol CYLTabBarControllerDelegate: UITabBarControllerDelegate {
    @objc(cyl_tabBarController:didLoadPage:forPlaceholder:atIndex:)
    optional func cyl_tabBarController(_ tabBarController: CYLTabBarController, didLoadPage page: UIViewController?,
                                       forPlaceholder placeholder: UIViewController, at index: UInt)
    @objc(tabBarController:requiresLoginToSelectViewController:)
    optional func tabBarController(_ tabBarController: CYLTabBarController, requiresLoginToSelect viewController: UIViewController) -> Bool
    @objc(tabBarController:presentLoginForViewController:completion:)
    optional func tabBarController(_ tabBarController: CYLTabBarController, presentLoginFor viewController: UIViewController,
                                   completion: @escaping CYLTabBarLoginCompletion)
    @objc(tabBarController:didSelectControl:)
    optional func tabBarController(_ tabBarController: CYLTabBarController, didSelect control: UIControl)
    @objc(tabBarController:didRecognizeTabBarItemGesture:control:viewController:)
    optional func tabBarController(_ tabBarController: CYLTabBarController, didRecognize gesture: CYLTabBarItemGesture, control: UIControl,
                                   viewController: UIViewController?)
    @objc(tabBarController:didLongPressControl:)
    optional func tabBarController(_ tabBarController: CYLTabBarController, didLongPress control: UIControl)
    @objc(tabBarController:itemsForLongPressControl:)
    optional func tabBarController(_ tabBarController: CYLTabBarController, itemsForLongPress control: UIControl) -> [CYLTabCardItem]
    @objc(tabBarController:shouldPerformCustomActionForViewController:)
    optional func tabBarController(_ tabBarController: CYLTabBarController, shouldPerformCustomActionFor viewController: UIViewController) -> Bool
    @objc(tabBarController:performCustomActionForViewController:)
    optional func tabBarController(_ tabBarController: CYLTabBarController, performCustomActionFor viewController: UIViewController)
    @objc(tabBarController:shouldShowPlatterLiquidLensViewForControl:)
    optional func tabBarController(_ tabBarController: CYLTabBarController, shouldShowPlatterLiquidLensViewFor control: UIControl) -> Bool
    /**
     * [EN] The tabs were reordered or the order was reset; `identifiers` holds every tab's identifier in the new order.
     * [CN] Tab 已重排或顺序已还原；`identifiers` 为新顺序下全部 Tab 的标识。
     */
    @objc(tabBarController:didReorderTabsWithIdentifiers:)
    optional func tabBarController(_ tabBarController: CYLTabBarController, didReorderTabsWithIdentifiers identifiers: [String])
}

/**
 * [EN] The tab bar controller. The class is Swift since the class switch (docs/Swift-Migration.md, phase 2 and 3); every member
 *      keeps its Objective-C selector and its Swift name. Stored properties that the Swift extensions of the other files need
 *      are `@objc` here, because an extension cannot declare stored properties; the FlatDesign ones exist in every build
 *      (a few bytes) because this file cannot name the FlatDesign types.
 * [CN] TabBarController。自类迁移起，本类为 Swift（docs/Swift-Migration.md，第 2、3 阶段）；每个成员保留其 Objective-C selector 与 Swift 名称。
 *      其他文件的 Swift 扩展需要的存储属性在这里声明为 `@objc`（扩展不能声明存储属性）；扁平样式相关的存储在所有构建中都存在（几个字节），
 *      因为本文件无法引用扁平样式的类型。
 */
@objc(CYLTabBarController)
open class CYLTabBarController: UITabBarController, CYLTabBarControllerDelegate, CYLTabBarControllerMemoryWarningSeam {

    // MARK: - Public state

    /// [EN] The style of the tab bar. [CN] TabBar 的样式。
    @objc open var tabBarStyleType: CYLTabBarStyleType = .default {
        didSet { _ = oldValue }
    }

    /// [EN] The block run at the end of `-viewDidLayoutSubviews`. [CN] 在 `-viewDidLayoutSubviews` 末尾执行的 block。
    @objc open var viewDidLayoutSubviewsBlock: CYLViewDidLayoutSubViewsBlock?

    /// [EN] The tab bar item attributes the tab bar was created with. [CN] 创建 TabBar 时传入的 Tab item 属性。
    @objc open var tabBarItemsAttributes: [[AnyHashable: Any]] = []

    /// [EN] Image insets of every tab (read-only; change them with `-updateImageInsets:`). [CN] 所有 Tab 的图片内边距（只读；用 `-updateImageInsets:` 修改）。
    @objc open internal(set) var imageInsets: UIEdgeInsets = .zero

    /// [EN] The title offset of every tab. [CN] 所有 Tab 的标题偏移。
    @objc open var titlePositionAdjustment: UIOffset = .zero {
        didSet { cylApplyTitlePositionAdjustmentToItems(titlePositionAdjustment) }
    }

    /// [EN] The image offset of every tab (read-only). [CN] 所有 Tab 的图片偏移（只读）。
    @objc open internal(set) var imagePositionAdjustment: UIOffset = .zero

    /// [EN] See `adjustTabBarItemImageViewSizeDependOnSuperView`. [CN] 见 `adjustTabBarItemImageViewSizeDependOnSuperView`。
    @objc open var adjustTabBarItemImageViewSizeDependOnSuperView = true

    /// [EN] Whether the views of unselected tabs are released on a memory warning. [CN] 收到内存警告时是否释放未选中 Tab 的视图。
    @objc open var unloadsUnselectedViewsOnMemoryWarning = false

    /// [EN] Whether the tab bar item animations loop. [CN] Tab 动画是否循环。
    @objc open var tabBarItemAnimationLoops = false {
        didSet {
            cylApplyTabBarItemAnimationPlayback()
            cylApplyAnimatedImagesLoops(tabBarItemAnimationLoops)
        }
    }

    /**
     [EN] The bar-wide default rendering mode of the animated tab icons (flat design, Liquid Glass and classic tab bars). It applies only to a tab that
          sets nothing itself: a per-tab `animationTint` or URL `tint` wins, then the tab's own `renderingMode` (the URL option), then this, then
          `automatic`. `.alwaysTemplate` tints with the tab's icon color (an opaque tint turns multi-color art into a one-color silhouette);
          `.alwaysOriginal` never tints; `.automatic` (default) tints only files detected as one-color (Lottie JSON, GIF); multi-color files, Rive, PAG and
          SVGA keep their own colors. Static images are not affected (`CYLTabBarControllerIconRenderingMode`).
     [CN] 动画 Tab 图标（扁平样式、液态玻璃与经典 TabBar）的栏级默认渲染模式。只对自身没有任何设置的 Tab 生效：按 Tab 的 `animationTint` 或 URL `tint`
          优先，其次是 Tab 自己的 `renderingMode`（URL 选项），然后是本属性，最后是 `automatic`。`.alwaysTemplate` 用 Tab 的图标颜色着色（不透明着色会把
          多色图形变成单色剪影）；`.alwaysOriginal` 从不着色；`.automatic`（默认）只给检测为单色的文件（Lottie JSON、GIF）着色；多色文件、Rive、PAG 与
          SVGA 保持自己的颜色。静态图片不受影响（见 `CYLTabBarControllerIconRenderingMode`）。
     */
    @objc open var tabBarItemAnimationRenderingMode: CYLAnimatedItemRenderingMode = .automatic {
        didSet {
            if oldValue != tabBarItemAnimationRenderingMode { cylApplyTabBarItemAnimationRenderingMode() }
        }
    }

    /// [EN] The deprecated speed storage. [CN] 已废弃的速度存储。
    private var storedLottieAnimationSpeed: CGFloat = 0

    /// [EN] The deprecated name of `tabBarItemAnimationSpeed`. [CN] `tabBarItemAnimationSpeed` 的已废弃名称。
    @available(*, deprecated, message: "Use tabBarItemAnimationSpeed")
    @objc open var lottieAnimationSpeed: CGFloat {
        get { storedLottieAnimationSpeed > 0 && storedLottieAnimationSpeed.isFinite ? storedLottieAnimationSpeed : 1.0 }
        set { storedLottieAnimationSpeed = newValue }
    }

    /// [EN] The deprecated name of `tabBarItemAnimationViewContentMode()`. [CN] `tabBarItemAnimationViewContentMode()` 的已废弃名称。
    @available(*, deprecated, message: "Use -tabBarItemAnimationViewContentMode")
    @objc open dynamic func lottieAnimationViewContentMode() -> UIView.ContentMode {
        .scaleAspectFit
    }

    /// [EN] How the animation views of the tabs are scaled (through the deprecated name, so an old override keeps working). [CN] Tab 动画视图的缩放方式（经由已废弃的名称，旧的重写仍然有效）。
    @objc open dynamic func tabBarItemAnimationViewContentMode() -> UIView.ContentMode {
        (self as CYLDeprecatedAnimationNames).lottieAnimationViewContentMode()
    }

    /// [EN] The speed of the tab animations. [CN] Tab 动画的速度。
    @objc open var tabBarItemAnimationSpeed: CGFloat {
        get { (self as CYLDeprecatedAnimationNames).lottieAnimationSpeed }
        set {
            (self as CYLDeprecatedAnimationNames).lottieAnimationSpeed = newValue
            cylApplyTabBarItemAnimationPlayback()
        }
    }

    // MARK: - State for the Swift extensions

    @objc var pagesFromPageIdentifiers = false
    @objc var pageRegistry: CYLTabBarPageProviding?
    @objc var pageResolver: CYLTabBarPageProvider?
    @objc var pageLookupOrder: [String]?
    @objc var pagesByPageIdentifier: NSMutableDictionary? {
        didSet {
            if (pagesByPageIdentifier?.count ?? 0) > 0 {
                cylHadPageFromIdentifier = true
            }
        }
    }
    /// [EN] A tab of this controller has had a page from a page ID. [CN] 本控制器曾有 Tab 的页面来自页面 ID。
    private(set) var cylHadPageFromIdentifier = false
    @objc var skippedTabs: [CYLTabBarSkippedTab] = []
    private var storedObservingTabImageViewDefaultOffset = false
    /// [EN] Explicit accessors: Swift would name the setter after `isObserving…`, the Objective-C callers use `-setObservingTabImageViewDefaultOffset:`. [CN] 显式访问器：Swift 会按 `isObserving…` 命名 setter，而 Objective-C 调用方使用 `-setObservingTabImageViewDefaultOffset:`。
    @objc(isObservingTabImageViewDefaultOffset) var isObservingTabImageViewDefaultOffset: Bool {
        @objc(isObservingTabImageViewDefaultOffset) get { storedObservingTabImageViewDefaultOffset }
        @objc(setObservingTabImageViewDefaultOffset:) set { storedObservingTabImageViewDefaultOffset = newValue }
    }
    /// [EN] Backing flag of `automaticallyAdjustsImageOnlyTabs`, negated so that the default (false) means true (issues #257, #522). [CN] `automaticallyAdjustsImageOnlyTabs` 的存储标记，取反存储。
    @objc(cyl_imageOnlyTabsAdjustmentDisabled) var imageOnlyTabsAdjustmentDisabled = false
    private var invokeOnceViewDidLayoutSubViewsBlockStorage = false
    /// [EN] The "once" mode the layout block was registered with in CYLDeallocBlockExecutor; nil before the first layout.
    /// [CN] 布局 block 在 CYLDeallocBlockExecutor 中注册时的“只执行一次”模式；首次布局前为 nil。
    var cylLayoutBlockRegisteredInvokeOnce: Bool?
    /// [EN] Getter `shouldInvokeOnce…`, setter `setInvokeOnce…:` (the selectors the Objective-C property had). [CN] getter 为 `shouldInvokeOnce…`、setter 为 `setInvokeOnce…:`（与原 Objective-C 属性的 selector 相同）。
    @objc(shouldInvokeOnceViewDidLayoutSubViewsBlock) var invokeOnceViewDidLayoutSubViewsBlock: Bool {
        @objc(shouldInvokeOnceViewDidLayoutSubViewsBlock) get { invokeOnceViewDidLayoutSubViewsBlockStorage }
        @objc(setInvokeOnceViewDidLayoutSubViewsBlock:) set { invokeOnceViewDidLayoutSubViewsBlockStorage = newValue }
    }
    @objc(cyl_controlReportedInCurrentRunLoop) weak var controlReportedInCurrentRunLoop: UIControl?
    private var storedTabBarItemAnimationViewAdded = false
    @objc(isTabBarItemAnimationViewAdded) var isTabBarItemAnimationViewAdded: Bool {
        @objc(isTabBarItemAnimationViewAdded) get { storedTabBarItemAnimationViewAdded }
        @objc(setTabBarItemAnimationViewAdded:) set { storedTabBarItemAnimationViewAdded = newValue }
    }
    @objc var tabItemPlaceholderImage: UIImage?
    @objc var storedContext: String?
    @objc var cylClassicTabBarIsAnimating = false
    @objc var cylClassicTabBarHiddenRequest = false
    @objc var cylClassicTabBarAnimationGeneration: UInt = 0

    // FlatDesign state (always present; see the class comment)
    @objc var items: NSMutableArray = NSMutableArray()
    @objc(cyl_tabBarHidden) var cylTabBarHidden = false
    @objc var cylDelegateHasWillShowTabBar = false
    @objc var cylDelegateHasDidShowTabBar = false
    @objc var cylDelegateHasWillHideTabBar = false
    @objc var cylDelegateHasDidHideTabBar = false
    @objc var tabBarIsAnimating = false
    @objc var lastShowHideTabBar = false
    @objc var lastShowHideTabBarAnimated = false
    @objc var needsReloadItems = false
    @objc var cylDidRefreshSystemTabBarVisibility = false
    @objc var cylRefreshingSystemTabBarVisibility = false
    @objc var cylWaitingForVisibilityTransition = false
    @objc weak var cylRefreshedSystemTabBarWindow: UIWindow?
    @objc var parallaxOverlayView: UIView?

    // MARK: - Storage behind UIKit properties

    private var storedViewControllers: [UIViewController]?
    private var storedTabBarView: UIView?
    private var storedSelectedViewController: UIViewController?
    private var storedSelectedIndex = 0
    private var storedTabBarHeight: CGFloat = 0
    private var storedAllowsVerticalBar = false
    private var storedNoNeedUIDesignCompatibility = false

    @objc(cyl_setViewControllersStorage:) func cylSetViewControllersStorage(_ viewControllers: [UIViewController]?) { storedViewControllers = viewControllers }
    @objc(cyl_setStoredTabBar:) func cylSetStoredTabBar(_ tabBar: UIView?) { storedTabBarView = tabBar }
    @objc(cyl_storedTabBar) func cylStoredTabBar() -> UIView? { storedTabBarView }
    @objc(cyl_setSelectedViewControllerStorage:) func cylSetSelectedViewControllerStorage(_ viewController: UIViewController?) { storedSelectedViewController = viewController }
    @objc(cyl_setSelectedIndexStorage:) func cylSetSelectedIndexStorage(_ selectedIndex: UInt) { storedSelectedIndex = Int(selectedIndex) }
    @objc(cyl_tabBarHeightStorage) func cylTabBarHeightStorage() -> CGFloat { storedTabBarHeight }
    @objc(cyl_setTabBarHeightStorage:) func cylSetTabBarHeightStorage(_ tabBarHeight: CGFloat) { storedTabBarHeight = tabBarHeight }
    @objc(cyl_setAllowsVerticalBarStorage:) func cylSetAllowsVerticalBarStorage(_ allowsVerticalBar: Bool) { storedAllowsVerticalBar = allowsVerticalBar }
    @objc(cyl_replaceTabBarItemsAttributesStorage:) func cylReplaceTabBarItemsAttributesStorage(_ attributes: [[AnyHashable: Any]]) { tabBarItemsAttributes = attributes }

    // MARK: - Initializers

    /**
     * [EN] The designated initializer: normalizes the configuration, sets up the tab bar, the plus button and the pages, and
     *      applies the options. `required`, so the configuration factories can build the class they are called on.
     * [CN] 指定初始化方法：规范化配置，设置 TabBar、PlusButton 与页面，并应用各选项。`required`，使配置工厂方法能构建被调用的那个类。
     */
    @objc(initWithConfiguration:)
    public required init(configuration: [String: Any]) {
        super.init(nibName: nil, bundle: nil)
        cylSetUp(withConfiguration: configuration)
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        cyl_didInitialize()
    }

    /// [EN] Convenience, so a subclass that overrides `init(configuration:)` inherits every initializer. [CN] 便利初始化方法：重写了 `init(configuration:)` 的子类因此继承所有初始化方法。
    public override convenience init(nibName _: String?, bundle _: Bundle?) {
        self.init(configuration: [:])
    }

    /// [EN] A tab bar controller without tabs. [CN] 没有 Tab 的 TabBarController。
    @objc public convenience init() {
        self.init(configuration: [:])
    }

    @objc(initWithViewControllers:tabBarItemsAttributes:)
    public required convenience init(viewControllers: [UIViewController], tabBarItemsAttributes: [[AnyHashable: Any]]) {
        self.init(viewControllers: viewControllers, tabBarItemsAttributes: tabBarItemsAttributes, imageInsets: .zero,
                  titlePositionAdjustment: .zero, styleType: .default, context: nil)
    }

    @objc(initWithViewControllers:tabBaritemsAttributes:)
    public convenience init(viewControllers: [UIViewController], tabBaritemsAttributes tabBarItemsAttributes: [[AnyHashable: Any]]) {
        self.init(viewControllers: viewControllers, tabBarItemsAttributes: tabBarItemsAttributes)
    }

    @objc(initWithViewControllers:tabBarItemsAttributes:imageInsets:titlePositionAdjustment:)
    public required convenience init(viewControllers: [UIViewController], tabBarItemsAttributes: [[AnyHashable: Any]], imageInsets: UIEdgeInsets,
                            titlePositionAdjustment: UIOffset) {
        self.init(viewControllers: viewControllers, tabBarItemsAttributes: tabBarItemsAttributes, imageInsets: imageInsets,
                  titlePositionAdjustment: titlePositionAdjustment, styleType: .default, context: nil)
    }

    @objc(initWithViewControllers:tabBarItemsAttributes:imageInsets:titlePositionAdjustment:context:)
    public required convenience init(viewControllers: [UIViewController], tabBarItemsAttributes: [[AnyHashable: Any]], imageInsets: UIEdgeInsets,
                            titlePositionAdjustment: UIOffset, context: String?) {
        self.init(viewControllers: viewControllers, tabBarItemsAttributes: tabBarItemsAttributes, imageInsets: imageInsets,
                  titlePositionAdjustment: titlePositionAdjustment, styleType: .default, context: context)
    }

    @objc(initWithViewControllers:tabBarItemsAttributes:styleType:context:)
    public required convenience init(viewControllers: [UIViewController], tabBarItemsAttributes: [[AnyHashable: Any]], styleType: CYLTabBarStyleType,
                            context: String?) {
        self.init(viewControllers: viewControllers, tabBarItemsAttributes: tabBarItemsAttributes, imageInsets: .zero,
                  titlePositionAdjustment: .zero, styleType: styleType, context: context)
    }

    @objc(initWithViewControllers:tabBarItemsAttributes:imageInsets:titlePositionAdjustment:styleType:context:)
    public required convenience init(viewControllers: [UIViewController], tabBarItemsAttributes: [[AnyHashable: Any]], imageInsets: UIEdgeInsets,
                            titlePositionAdjustment: UIOffset, styleType: CYLTabBarStyleType, context: String?) {
        var configuration: [String: Any] = [:]
        configuration[cylTabBarControllerViewControllers] = viewControllers
        configuration[cylTabBarControllerTabBarItemsAttributes] = tabBarItemsAttributes
        configuration[cylTabBarControllerImageInsets] = NSValue(uiEdgeInsets: imageInsets)
        configuration[cylTabBarControllerTitlePositionAdjustment] = NSValue(uiOffset: titlePositionAdjustment)
        configuration[cylTabBarControllerStyleType] = styleType.rawValue
        configuration[cylTabBarControllerContext] = context
        configuration["_CYLTabBarControllerKeepsEmptyViewControllers"] = true
        self.init(configuration: configuration)
    }

    // MARK: - Class factories

    @objc(tabBarControllerWithConfiguration:)
    public class func tabBarController(withConfiguration configuration: [String: Any]) -> Self {
        self.init(configuration: configuration)
    }

    @objc(tabBarControllerWithViewControllers:tabBarItemsAttributes:)
    public class func tabBarController(withViewControllers viewControllers: [UIViewController], tabBarItemsAttributes: [[AnyHashable: Any]]) -> Self {
        self.init(viewControllers: viewControllers, tabBarItemsAttributes: tabBarItemsAttributes)
    }

    @objc(tabBarControllerWithViewControllers:tabBarItemsAttributes:imageInsets:titlePositionAdjustment:)
    public class func tabBarController(withViewControllers viewControllers: [UIViewController], tabBarItemsAttributes: [[AnyHashable: Any]],
                                       imageInsets: UIEdgeInsets, titlePositionAdjustment: UIOffset) -> Self {
        self.init(viewControllers: viewControllers, tabBarItemsAttributes: tabBarItemsAttributes, imageInsets: imageInsets,
                  titlePositionAdjustment: titlePositionAdjustment)
    }

    @objc(tabBarControllerWithViewControllers:tabBarItemsAttributes:imageInsets:titlePositionAdjustment:context:)
    public class func tabBarController(withViewControllers viewControllers: [UIViewController], tabBarItemsAttributes: [[AnyHashable: Any]],
                                       imageInsets: UIEdgeInsets, titlePositionAdjustment: UIOffset, context: String?) -> Self {
        self.init(viewControllers: viewControllers, tabBarItemsAttributes: tabBarItemsAttributes, imageInsets: imageInsets,
                  titlePositionAdjustment: titlePositionAdjustment, context: context)
    }

    @objc(tabBarControllerWithViewControllers:tabBarItemsAttributes:styleType:context:)
    public class func tabBarController(withViewControllers viewControllers: [UIViewController], tabBarItemsAttributes: [[AnyHashable: Any]],
                                       styleType: CYLTabBarStyleType, context: String?) -> Self {
        self.init(viewControllers: viewControllers, tabBarItemsAttributes: tabBarItemsAttributes, styleType: styleType, context: context)
    }

    @objc(tabBarControllerWithViewControllers:tabBarItemsAttributes:imageInsets:titlePositionAdjustment:styleType:context:)
    public class func tabBarController(withViewControllers viewControllers: [UIViewController], tabBarItemsAttributes: [[AnyHashable: Any]],
                                       imageInsets: UIEdgeInsets, titlePositionAdjustment: UIOffset, styleType: CYLTabBarStyleType,
                                       context: String?) -> Self {
        self.init(viewControllers: viewControllers, tabBarItemsAttributes: tabBarItemsAttributes, imageInsets: imageInsets,
                  titlePositionAdjustment: titlePositionAdjustment, styleType: styleType, context: context)
    }

    deinit {
        cylStopObservingForDealloc()
    }

    /// [EN] After a coder or nib initialization. [CN] 通过 coder 或 nib 初始化之后。
    @objc(cyl_didInitialize)
    open func cyl_didInitialize() {
        // [EN] A hook for subclasses; the class itself has nothing to do after a coder or nib initialization. [CN] 供子类使用的钩子；通过 coder 或 nib 初始化之后，本类自身无需处理。
    }

    // MARK: - UIKit overrides

    open override var viewControllers: [UIViewController]? {
        get { isHandingTabsToUIKit ? super.viewControllers : storedViewControllers }
        set { cylSetViewControllers(newValue) }
    }

    /// [EN] While `cylHandToUIKit` runs (the classic style and Liquid Glass), `viewControllers` answers UIKit's own list:
    ///      UIKit reads the property to build the list it selects from. FlatDesign does not use it.
    /// [CN] `cylHandToUIKit` 执行期间（经典样式与液态玻璃），`viewControllers` 返回 UIKit 自己的列表：UIKit 读取该属性来生成
    ///      它用于选中的列表。扁平样式不使用它。
    private(set) var isHandingTabsToUIKit = false

    /// [EN] `-setViewControllers:animated:` of UITabBarController. UIKit must read its own list here: with more than five tabs
    ///      `viewControllers` used to answer nil during this call, UIKit built an empty list from it, and refusing a tab tap
    ///      then crashed with "Attempt to select tab ... that is not in the current tabs" (iOS 26, seen on 26.5).
    /// [CN] 调用 UITabBarController 的 `-setViewControllers:animated:`。此时 UIKit 必须读到它自己的列表：超过五个 Tab 时，
    ///      `viewControllers` 在调用期间曾返回 nil，UIKit 据此生成空列表，之后拒绝一次 Tab 点击就会崩溃（iOS 26，在 26.5 上出现）。
    func cylHandToUIKit(_ tabs: [UIViewController]?) {
        let wasHanding = isHandingTabsToUIKit
        isHandingTabsToUIKit = true
        defer { isHandingTabsToUIKit = wasHanding }
        super.setViewControllers(tabs, animated: false)
    }

    /// [EN] Selects with UIKit's own setter; nothing is reported. [CN] 使用 UIKit 自身的 setter 选中，不上报。
    func cylSelectInUIKitWithoutReport(_ viewController: UIViewController) {
        let wasHanding = isHandingTabsToUIKit
        isHandingTabsToUIKit = true
        defer { isHandingTabsToUIKit = wasHanding }
        super.selectedViewController = viewController
    }

    /// [EN] While UIKit replaces the tabs itself (`cylReplaceTabsInUIKit`): the getters answer UIKit's own list and selection,
    ///      and nothing is reported. [CN] UIKit 自己替换 Tab 期间（`cylReplaceTabsInUIKit`）：getter 返回 UIKit 自己的列表与选中，且不上报。
    private(set) var isUIKitReplacingTabs = false

    /// [EN] UIKit's selection and the plus slot before `cylReplaceTabsInUIKit`. [CN] `cylReplaceTabsInUIKit` 之前 UIKit 的选中与 PlusButton slot。
    private var cylBeforeReplacing: (index: Int, page: UIViewController?, slot: Int?) = (0, nil, nil)

    func cylIsPlusSlot(_ viewController: UIViewController) -> Bool {
        viewController.cyl_isPlaceholder || viewController === cylPrivate.cylContextPlusChildViewController()
    }

    /// [EN] UIKit keeps the old number while it replaces the tabs, and the plus slot may have moved there: the neighbour that
    ///      has the same number among the app's own tabs.
    /// [CN] UIKit 替换 Tab 时沿用原来的下标，而 PlusButton slot 可能移到了该位置：取 App 自己的 Tab 中序号相同的相邻页面。
    func cylIndexBesidePlusSlot(_ index: Int) -> Int {
        let tabs = viewControllers ?? []
        guard isUIKitReplacingTabs, index >= 0, index < tabs.count, cylIsPlusSlot(tabs[index]),
              tabs[index] !== cylBeforeReplacing.page else { return index }
        let slotWasBefore = cylBeforeReplacing.slot.map { $0 < cylBeforeReplacing.index } ?? false
        let neighbor = index == 0 || !slotWasBefore ? index + 1 : index - 1
        return neighbor < tabs.count ? neighbor : index
    }

    /// [EN] The index the library may select after it changed the tabs: never the plus slot (its page would open by itself),
    ///      unless that very page was selected before. Then the tab selected now, else the first tab that is not the slot.
    /// [CN] 库改动 Tab 后可以选中的下标：除非之前选中的就是它，否则不选 PlusButton slot（其页面会自行打开）；改选当前选中的 Tab，
    ///      否则选第一个不是 slot 的 Tab。
    func cylIndexAvoidingPlusSlot(_ index: Int, selectedBefore: UIViewController?) -> Int {
        let tabs = viewControllers ?? []
        guard tabs.indices.contains(index), cylIsPlusSlot(tabs[index]), tabs[index] !== selectedBefore else { return index }
        let current = selectedIndex
        if tabs.indices.contains(current), !cylIsPlusSlot(tabs[current]) { return current }
        return tabs.firstIndex(where: { !cylIsPlusSlot($0) }) ?? index
    }

    /// [EN] Tabs were emptied: the next tabs replace earlier ones too. [CN] Tab 曾被清空：下一组 Tab 同样视为替换。
    var cylTabsWereEmptied = false

    /// [EN] Set by `viewWillAppear`: UIKit has built its bar by then, so first tabs arriving later replace its empty list.
    ///      (`isViewLoaded` is no sign: `UITabBarController` loads its view in `init`.)
    /// [CN] 由 `viewWillAppear` 设置：此时 UIKit 已建好 TabBar，之后到达的第一批 Tab 需要替换其空列表。
    ///      （不能用 `isViewLoaded` 判断：`UITabBarController` 在 `init` 中就加载了视图。）
    var cylHasBeenOnScreen = false

    /// [EN] `cylAddOneChildViewController` and the plus slot set up the tab items only, without `addChild`.
    /// [CN] `cylAddOneChildViewController` 与 PlusButton slot 只设置 Tab item，不调用 `addChild`。
    var cylSetsUpTabItemsOnly = false

    /// [EN] One call of UIKit's own setter removes the old pages, adds the new ones and keeps or changes the selection; the
    ///      library then takes its list and selection from UIKit. [CN] 一次调用 UIKit 自身的 setter：移除旧页面、添加新页面、保留或改变选中；
    ///      之后库从 UIKit 取回列表与选中。
    func cylReplaceTabsInUIKit(_ tabs: [UIViewController]?) {
        let wasReplacing = isUIKitReplacingTabs
        let old = super.viewControllers ?? []
        let oldIndex = super.selectedIndex
        cylBeforeReplacing = (oldIndex, old.indices.contains(oldIndex) ? old[oldIndex] : nil, old.firstIndex(where: cylIsPlusSlot))
        isUIKitReplacingTabs = true
        cylHandToUIKit(tabs)
        isUIKitReplacingTabs = wasReplacing
        // [EN] FIX: a dropped page that sat under "More" keeps `self` as its parent without being a child (plain UIKit does
        //      too). The parent is unretained: a page that outlives the controller would message freed memory.
        // [CN] FIX：原先收在「More」下、被丢弃的页面不是子控制器却仍以 `self` 为父控制器（原生 UIKit 同样如此）。父控制器不被持有：
        //      页面比控制器活得久时会访问已释放的内存。
        for page in old where page.parent === self && !children.contains(page) && !(tabs ?? []).contains(page) && !cylIsPlusSlot(page) {
            page.willMove(toParent: nil)
            page.removeFromParent()
        }
        if !wasReplacing {
            // [EN] The old selected page is not kept alive. [CN] 不继续持有旧的选中页面。
            cylBeforeReplacing = (0, nil, nil)
        }
        cylPrivate.cylSetSelectedViewControllerStorage(super.selectedViewController)
    }

    /// [EN] UIKit's list after `cylReplaceTabsInUIKit`. [CN] `cylReplaceTabsInUIKit` 之后 UIKit 的列表。
    var cylUIKitTabs: [UIViewController]? { super.viewControllers }

    open override var selectedViewController: UIViewController? {
        get { isUIKitReplacingTabs ? super.selectedViewController : storedSelectedViewController }
        set { cylSetSelectedViewController(newValue) }
    }

    open override var selectedIndex: Int {
        get { cylSelectedIndexInLibraryMore() ?? (tabBarStyleType == .flatDesign ? storedSelectedIndex : super.selectedIndex) }
        set { cylSetSelectedIndex(UInt(newValue)) }
    }

    open override var delegate: UITabBarControllerDelegate? {
        get { super.delegate }
        set { cylSetDelegate(newValue) }
    }

    /// [EN] The tab bar, typed `CYLTabBar` as the Objective-C header declared it (an unchecked cast, as before: the tab bar is replaced by
    ///      `CYLTabBar` through KVC when the controller is set up). [CN] TabBar，类型为 `CYLTabBar`，与 Objective-C 头文件的声明一致（与以前一样不检查类型：
    ///      设置控制器时已通过 KVC 把 TabBar 换成 `CYLTabBar`）。
    ///      FIX: launch crash in `init(configurationFile:)` — before that swap the tab bar is still a plain `UITabBar`, and
    ///      `unsafeDowncast` traps on it in a Debug build; `unsafeBitCast` never checks, as the Objective-C cast did.
    ///      启动崩溃：换成 `CYLTabBar` 之前 TabBar 还是普通 `UITabBar`，`unsafeDowncast` 在 Debug 构建中会崩溃；`unsafeBitCast` 不检查，与 Objective-C 的强制转换一致。
    open override var tabBar: CYLTabBar {
        unsafeBitCast(super.tabBar as AnyObject, to: CYLTabBar.self)
    }

    open override var isTabBarHidden: Bool {
        get { cylIsTabBarHidden() }
        set { cylSetTabBarHidden(newValue, animated: false) }
    }

    open override func setTabBarHidden(_ hidden: Bool, animated: Bool) {
        cylSetTabBarHidden(hidden, animated: animated)
    }

    open override func addChild(_ childController: UIViewController) {
        super.addChild(childController)
        cylOverrideAddChildViewController(childController)
    }

    open override func viewWillAppear(_ animated: Bool) {
        // [EN] The core's work is the keyed `.afterSuper` block `cyl.core.viewWillAppear` (CYLDeallocBlockExecutor), fired inside `super`. [CN] 核心的工作是带 key 的 `.afterSuper` block `cyl.core.viewWillAppear`（CYLDeallocBlockExecutor），在 `super` 内触发。
        cylHasBeenOnScreen = true
        cylRegisterViewWillAppearCallback()
        super.viewWillAppear(animated)
        cylEnableLegacyGlassForRequestedStyle()
    }

    open override func viewDidAppear(_ animated: Bool) {
        // [EN] The core's work is the keyed `.afterSuper` block `cyl.core.viewDidAppear` (CYLDeallocBlockExecutor), fired inside `super`. [CN] 核心的工作是带 key 的 `.afterSuper` block `cyl.core.viewDidAppear`（CYLDeallocBlockExecutor），在 `super` 内触发。
        cylRegisterViewDidAppearCallback()
        super.viewDidAppear(animated)
    }

    open override func viewWillDisappear(_ animated: Bool) {
        // [EN] The core's work is the keyed `.afterSuper` block `cyl.core.viewWillDisappear` (CYLDeallocBlockExecutor), fired inside `super`. [CN] 核心的工作是带 key 的 `.afterSuper` block `cyl.core.viewWillDisappear`（CYLDeallocBlockExecutor），在 `super` 内触发。
        cylRegisterViewWillDisappearCallback()
        super.viewWillDisappear(animated)
    }

    open override func viewDidDisappear(_ animated: Bool) {
        // [EN] The core's work is the keyed `.afterSuper` block `cyl.core.viewDidDisappear` (CYLDeallocBlockExecutor), fired inside `super`. [CN] 核心的工作是带 key 的 `.afterSuper` block `cyl.core.viewDidDisappear`（CYLDeallocBlockExecutor），在 `super` 内触发。
        cylRegisterViewDidDisappearCallback()
        super.viewDidDisappear(animated)
    }

    open override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        cylViewDidLayoutSubviews()
    }

    open override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        cylViewWillLayoutSubviews()
    }

    open override func didReceiveMemoryWarning() {
        // [EN] The unloading is the keyed `.afterSuper` block `cyl.core.memoryWarning` of CYLDeallocBlockExecutor, fired by the
        //      library's hook inside `super`: a real warning and `cylSimulateMemoryWarning` (which calls this method) both run it.
        // [CN] 卸载逻辑是 CYLDeallocBlockExecutor 中带 key 的 `.afterSuper` block `cyl.core.memoryWarning`，由库的 hook 在 `super` 内触发：
        //      真实的内存警告与 `cylSimulateMemoryWarning`（调用本方法）都会执行它。
        cylRegisterMemoryWarningCallback()
        super.didReceiveMemoryWarning()
    }

    open override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?,
                                    context: UnsafeMutableRawPointer?) {
        cylObserveValue(forKeyPath: keyPath, of: object, change: change, context: context)
    }

    open override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        // [EN] UIKit may set the tabs again in here, from `viewControllers` (seen on iPhone Duo): with the library "More" it
        //      must get its own short list, or its own "More" replaces the library's.
        // [CN] UIKit 可能在此按 `viewControllers` 重新设置 Tab（在 iPhone Duo 上出现）：使用库的「更多」时它应读到自己的短列表，
        //      否则 UIKit 的「更多」会取代库的。
        let wasHanding = isHandingTabsToUIKit
        isHandingTabsToUIKit = wasHanding || cylLibraryMore != nil
        super.traitCollectionDidChange(previousTraitCollection)
        isHandingTabsToUIKit = wasHanding
        cylTraitCollectionDidChange(from: previousTraitCollection)
        // [EN] Tabs set at a regular width have no library "More": set them again once the width is compact, so that they
        //      fold. An installed "More" is left as it is.
        // [CN] 常规宽度下设置的 Tab 没有库的「更多」：宽度变为紧凑后重新设置，使其折叠。已安装的「更多」保持不变。
        if cylLibraryMore == nil, previousTraitCollection?.horizontalSizeClass == .regular,
           traitCollection.horizontalSizeClass == .compact {
            let tabs = cylViewControllersByRemovingPlusSlot(viewControllers)
            if cylSymmetricPlusLayout(forTabCount: tabs.count)?.hasMore == true {
                viewControllers = tabs
            }
        }
    }

    // MARK: - Properties with logic

    /// [EN] The context (several tab bar controllers, plus buttons). [CN] context（多个 TabBarController 与 PlusButton）。
    @objc open var context: String? { cyl_context }

    /// [EN] The `tabBarHeight`: the system height until one is set. [CN] `tabBarHeight`：未设置时为系统高度。
    @objc open var tabBarHeight: CGFloat {
        get { cylResolvedTabBarHeight() }
        set { cylApplyTabBarHeight(newValue) }
    }

    /// [EN] The tab bar of the style, created on first use. [CN] 当前样式的 TabBar，首次使用时创建。
    @objc(cyl_tabBar) open var cyl_tabBar: UIView? {
        get { cylLazyTabBar() }
        set { cylSetStoredTabBar(newValue) }
    }

    @objc(cyl_setTabBar:) open func cyl_setTabBar(_ tabBar: UIView?) { cylSetStoredTabBar(tabBar) }

    /**
     * [EN] YES when the app does not use the compatibility design: only Liquid Glass can be in compatibility, and only below iOS 26
     *      the answer is always YES.
     * [CN] App 不使用兼容设计时为 YES：只有液态玻璃才可能处于兼容模式，iOS 26 以下始终为 YES。
     */
    @objc open var noNeedUIDesignCompatibility: Bool {
        get {
            guard #available(iOS 26.0, *), CYLConstants.isLiquidGlassActive() else {
                return true
            }
            return storedNoNeedUIDesignCompatibility
        }
        set { storedNoNeedUIDesignCompatibility = newValue }
    }

    @objc open var allowsVerticalBar: Bool {
        get { storedAllowsVerticalBar }
        set { cylApplyAllowsVerticalBar(newValue) }
    }

    @objc open internal(set) var tabBarItemAnimationURLs: NSMutableArray = NSMutableArray()
    @objc open internal(set) var tabBarItemAnimationSizes: NSMutableArray = NSMutableArray()

    /// [EN] Sets the image insets of every tab. [CN] 设置所有 Tab 的图片内边距。
    @objc open func updateImageInsets(_ imageInsets: UIEdgeInsets) {
        self.imageInsets = imageInsets
        cylApplyImageInsetsToItems(imageInsets)
    }

    /// [EN] The frame of the tab bar in the view (height plus the bottom safe area). [CN] TabBar 在 view 中的 frame（高度加底部安全区）。
    @objc(tabBarFrame) var tabBarFrame: CGRect {
        let height = tabBarHeight + view.safeAreaInsets.bottom
        return CGRect(x: 0, y: view.bounds.height - height, width: view.bounds.width, height: height)
    }

    /// [EN] The speed and loop mode to the views already added (none before the tab bar is laid out). [CN] 把速度与循环模式应用到已添加的视图（TabBar 布局前没有视图）。
    @objc(cyl_applyTabBarItemAnimationPlayback) func cylApplyTabBarItemAnimationPlayback() {
        guard cylTabBarItemAnimationGetServiceEntryPoint() != nil, isViewLoaded, let tabBar = cyl_tabBar as? CYLTabBar else {
            return
        }
        tabBar.cylSetAllTabBarItemAnimations(speed: tabBarItemAnimationSpeed, loops: tabBarItemAnimationLoops)
    }

    /// [EN] Plays every tab's animation from the start. [CN] 让每个 Tab 的动画从头播放。
    @objc open func cyl_playAllTabBarItemAnimations() {
        for control in cylAllTabButtonsForAnimatedImages() {
            cylPlayAnimatedImages(ofTabButton: control)
        }
        guard cylTabBarItemAnimationGetServiceEntryPoint() != nil, let tabBar = cyl_tabBar as? CYLTabBar else {
            return
        }
        cylApplyTabBarItemAnimationPlayback()
        tabBar.cylRestartAllTabBarItemAnimations()
    }

    // MARK: - Helpers

    @objc open func hideTabBarShadowImageView() {
        guard tabBarStyleType != .flatDesign else {
            return
        }
        cyl_tabBar?.layoutIfNeeded()
        (cyl_tabBar as? UITabBar)?.cylTabShadowImageView()?.cylSetHidden(true)
    }

    @available(*, deprecated)
    @objc open func hideTabBadgeBackgroundSeparator() {
        hideTabBarShadowImageView()
    }

    @objc open func hasPlusButton() -> Bool { cylContextPlusButton() != nil }

    @objc(cyl_contextPlusButton) func cylContextPlusButton() -> CYLPlusButton? { CYLPlusButton.cylPlusButton(forOwner: self) }

    @objc(cyl_contextPlusChildViewController) func cylContextPlusChildViewController() -> UIViewController? {
        CYLPlusButton.plusChildViewController(forOwner: self)
    }

    @objc open func allItemsInTabBarCount() -> UInt {
        var count = (cyl_tabBar as? UITabBar)?.cyl_tabbarItemsCount ?? 0
        if hasPlusButton() { count += 1 }
        return UInt(count)
    }

    @objc open func appDelegate() -> UIApplicationDelegate? { UIApplication.shared.delegate }

    // MARK: - Status bar, orientation, layout (UIKit overrides)

    open override var childForStatusBarStyle: UIViewController? { cylChildViewControllerForStatusBarStyle() }
    open override var childForStatusBarHidden: UIViewController? { childForStatusBarStyle }
    open override var childForScreenEdgesDeferringSystemGestures: UIViewController? { cylDisplayedViewController() }
    open override var preferredStatusBarUpdateAnimation: UIStatusBarAnimation {
        childForStatusBarStyle?.preferredStatusBarUpdateAnimation ?? super.preferredStatusBarUpdateAnimation
    }
    open override var childForHomeIndicatorAutoHidden: UIViewController? { childForStatusBarStyle }

    @available(iOS, deprecated: 16.0)
    open override var shouldAutorotate: Bool {
        if let presented = cylPresentedViewControllerForOrientation() {
            return presented.shouldAutorotate
        }
        var controller = cylDisplayedViewController()
        if let navigationController = controller as? UINavigationController {
            controller = navigationController.topViewController
        }
        return controller?.shouldAutorotate ?? true
    }

    open override var supportedInterfaceOrientations: UIInterfaceOrientationMask { cylSupportedInterfaceOrientations() }

    open override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        cylTabBarMinimizeLifecycleEvent()
        unsafeBitCast(self, to: CYLFlatDesignLayoutHooks.self).cylFlatDesignViewWillTransition?(to: size, with: coordinator)
        super.viewWillTransition(to: size, with: coordinator)
    }

    /// [EN] The theme callback of every view controller: the work is `-cyl_tabBarThemeDidChangeByManager:theme:`. [CN] 每个控制器的主题回调：实际工作在 `-cyl_tabBarThemeDidChangeByManager:theme:`。
    open override func cyl_themeDidChange(by manager: CYLThemeManager, identifier: (any NSCopying & NSObjectProtocol)?, theme: NSObject?) {
        super.cyl_themeDidChange(by: manager, identifier: identifier, theme: theme)
        cylTabBarThemeDidChange(by: manager, theme: theme)
    }

    @available(iOS 26.0, *)
    open override var tabBarMinimizeBehavior: UITabBarController.MinimizeBehavior {
        get { cylSystemTabBarMinimizeBehaviorForApp() }
        set { cylSetSystemTabBarMinimizeBehaviorFromApp(newValue) }
    }

    // MARK: - UITabBarControllerDelegate

    open dynamic func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        cylTabBarController(tabBarController, shouldSelect: viewController)
    }
}

/**
 * [EN] The FlatDesign side of `-viewWillTransitionToSize:withTransitionCoordinator:`, implemented in the FlatDesign subspec. Optional.
 * [CN] `-viewWillTransitionToSize:withTransitionCoordinator:` 的扁平样式部分，由扁平样式子库实现。可选。
 */
@objc protocol CYLFlatDesignLayoutHooks {
    @objc(cyl_flatDesignViewWillTransitionToSize:withTransitionCoordinator:)
    optional func cylFlatDesignViewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator)
}

/// [EN] The deprecated animation names, declared again without the mark: a call through this protocol gives no compiler warning and, being an Objective-C message, still reaches an old override.
/// [CN] 不带废弃标记地重新声明已废弃的动画名称：经由本协议调用不会产生编译警告，且仍是 Objective-C 消息，旧的重写依然生效。
@objc private protocol CYLDeprecatedAnimationNames {
    var lottieAnimationSpeed: CGFloat { get set }
    func lottieAnimationViewContentMode() -> UIView.ContentMode
}

extension CYLTabBarController: CYLDeprecatedAnimationNames {}
