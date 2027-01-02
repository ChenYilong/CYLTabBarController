//
//  CYLTabBarHostView.swift
//  CYLTabBarController
//
//  v1.100.0 Created by 微博@iOS程序犭袁 ( http://weibo.com/luohanchenyilong/ ) on 2026/11/08.
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

internal import CYLDeallocBlockExecutor
import ObjectiveC
import UIKit

#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif
#if canImport(CYLBadge)
import CYLBadge
#endif
/**
 * [EN] Helpers of `CYLTabBarHostView`: colors, badge animations, and what the host view shows as a badge. Translated from
 *      Objective-C (docs/Swift-Migration.md, step 36).
 * [CN] `CYLTabBarHostView` 的辅助函数：颜色、角标动画，以及宿主视图显示的角标。已从 Objective-C 翻译（docs/Swift-Migration.md，第 36 步）。
 */
enum CYLTabBarHostSupport {

    /**
     * [EN] The room left above the icons for a badge. [CN] 图标上方为角标留出的空间。
     */
    static let badgeRoom: CGFloat = 8

    /**
     * [EN] The pages of the configuration's tabs, in order, without the plus button's own page and placeholders.
     * [CN] 配置中各 Tab 的页面，按顺序，不含 PlusButton 自己的页面与占位页面。
     */
    static func pages(of tabBarController: UITabBarController?) -> [UIViewController] {
        // [EN] The plus button's own page is not one of the configuration's tabs. [CN] PlusButton 自己的页面不属于配置中的 Tab。
        let plusPage = (tabBarController as? CYLTabBarController).flatMap {
            CYLPlusButton.plusChildViewController(forTabBarContext: $0.context)
        }
        return (tabBarController?.viewControllers ?? []).filter { !$0.cyl_isPlaceholder && $0 !== plusPage }
    }

    /**
     * [EN] "#RRGGBB" / "#RRGGBBAA" or a UIColor; nil otherwise. [CN] "#RRGGBB" / "#RRGGBBAA" 或 UIColor；其他为 nil。
     */
    static func color(_ value: Any?) -> UIColor? {
        if let color = value as? UIColor {
            return color
        }
        guard let text = value as? String, text.hasPrefix("#") else { return nil }
        let hex = String(text.dropFirst())
        var number: UInt64 = 0
        guard hex.count == 6 || hex.count == 8, Scanner(string: hex).scanHexInt64(&number) else { return nil }
        let alpha = hex.count == 8 ? CGFloat(number & 0xFF) / 255 : 1
        let rgb = hex.count == 8 ? number >> 8 : number
        return UIColor(red: CGFloat((rgb >> 16) & 0xFF) / 255, green: CGFloat((rgb >> 8) & 0xFF) / 255, blue: CGFloat(rgb & 0xFF) / 255, alpha: alpha)
    }

    /**
     * [EN] A `CYLBadgeAnimationType` number or name; `fallback` otherwise. [CN] `CYLBadgeAnimationType` 数字或名称；其他为 `fallback`。
     */
    static func animation(_ value: Any?, fallback: CYLBadgeAnimationType) -> CYLBadgeAnimationType {
        if let number = value as? NSNumber, number.uintValue <= CYLBadgeAnimationType.scaleOnce.rawValue {
            return CYLBadgeAnimationType(rawValue: number.uintValue) ?? fallback
        }
        if let name = (value as? String)?.lowercased() {
            let names = ["none", "scale", "shake", "bounce", "breathe", "leftrightonce", "rightleftonce", "fadeinonce", "rollingonce", "scaleonce"]
            if let index = names.firstIndex(of: name) {
                return CYLBadgeAnimationType(rawValue: UInt(index)) ?? fallback
            }
        }
        return fallback
    }

    /**
     * [EN] Shows the badge `attributes` describe on `target` (a page or the plus button), its style first. A dot animates
     *      only with an animation of its own (`badgeAnimationType` is for text badges), as `cyl_showBadgeValue:@""`.
     * [CN] 在 `target`（页面或 PlusButton）上显示 `attributes` 描述的角标，先设置样式。红点仅在自身指定动画时播放（`badgeAnimationType` 用于
     *      文字角标），与 `cyl_showBadgeValue:@""` 相同。
     */
    static func showBadge(on target: CYLBadgeProtocol, _ attributes: [String: Any], animationType: CYLBadgeAnimationType) {
        let value = attributes[cylTabBarHostBadgeValue]
        let text = (value as? String) ?? (value as? NSNumber)?.stringValue ?? ""
        // [EN] The one parser of CYLBadge (S7, docs/Animated-Item-Badge.md), on the view that holds the badge: for a page, its tab
        //      button. Before PR #813 step 4 a page kept only color, radius and offset, so `textColor`, `maximumNumber`, `font` and the
        //      rest never reached a tab's badge (host view and configuration alike). A page without a button view yet keeps those three.
        // [CN] CYLBadge 唯一的解析函数（S7，docs/Animated-Item-Badge.md），作用在承载角标的视图上：页面为其 Tab 按钮。PR #813 第 4 步之前页面只保留颜色、
        //      半径与偏移，`textColor`、`maximumNumber`、`font` 等从未作用到 Tab 角标（宿主视图与配置都如此）。尚无按钮视图的页面仍只保留这三项。
        let badgeView = badgeView(of: target)
        if let badgeView {
            badgeView.cylApplyBadgeAttributes(attributes)
        } else {
            if let color = color(attributes[cylTabBarHostBadgeColor]) {
                target.cyl_badgeBackgroundColor = color
            }
            if let radius = attributes[cylTabBarHostBadgeRadius] as? NSNumber {
                target.cyl_badgeRadius = CGFloat(radius.doubleValue)
            }
            let offset = attributes[cylTabBarHostBadgeCenterOffset]
            if let pair = offset as? [Any], pair.count == 2 {
                target.cyl_badgeCenterOffset = CGPoint(x: (pair[0] as? NSNumber)?.doubleValue ?? 0, y: (pair[1] as? NSNumber)?.doubleValue ?? 0)
            } else if let point = offset as? NSValue, String(cString: point.objCType) == String(cString: NSValue(cgPoint: .zero).objCType) {
                target.cyl_badgeCenterOffset = point.cgPointValue
            }
        }
        let animation = animation(attributes[cylTabBarHostBadgeAnimation], fallback: animationType)
        if text.isEmpty {
            target.cyl_clearBadge()
        } else if text == "dot" {
            if attributes[cylTabBarHostBadgeAnimation] == nil || animation == .none {
                target.cyl_showBadge()
            } else {
                target.cyl_showBadgeValue("", animationType: animation)
            }
        } else {
            target.cyl_showBadgeValue(text, animationType: animation)
        }
        // [EN] The border belongs to the badge view, which exists only now. [CN] 边框属于角标视图，此时才存在。
        if !text.isEmpty {
            badgeView?.cylApplyBadgeAttributes(attributes)
        }
    }

    /**
     * [EN] The view that holds the badge of `target`: the view itself, or a page's tab button (through its item on Liquid Glass);
     *      nil while the page has no laid-out button.
     * [CN] 承载 `target` 角标的视图：视图本身，或页面的 Tab 按钮（液态玻璃下经由其 item）；页面尚无已布局的按钮时为 nil。
     */
    static func badgeView(of target: CYLBadgeProtocol) -> UIView? {
        if let view = target as? UIView {
            return view
        }
        guard let page = target as? UIViewController else { return nil }
        var host = page.cyl_getActualBadgeSuperView()
        if let item = host as? UITabBarItem {
            host = item.cyl_getActualBadgeSuperView()
        }
        return host as? UIView
    }

    /**
     * [EN] An image loaded from a value (a file, an asset, a URL) is drawn as is, as an image name or a path in a configuration
     *      (#535): left automatic, the tab bar drew a full color icon as a gray template silhouette.
     * [CN] 由值（文件、asset、URL）加载的图片按原图绘制，与配置中的图片名或路径相同（#535）：保持 automatic 时，TabBar 会把全彩图标画成灰色模板剪影。
     */
    static func original(_ image: UIImage) -> UIImage {
        image.renderingMode == .automatic ? image.withRenderingMode(.alwaysOriginal) : image
    }

    /**
     * [EN] Rects contain `point`. [CN] 矩形中是否有包含 `point` 的。
     */
    static func rects(_ rects: [NSValue], contain point: CGPoint) -> Bool {
        rects.contains { $0.cgRectValue.contains(point) }
    }

    /**
     * [EN] The selectors of `UITabBarControllerDelegate` and `CYLTabBarControllerDelegate`: those the host does not handle
     *      itself go to the controller, so it keeps its own behavior.
     * [CN] `UITabBarControllerDelegate` 与 `CYLTabBarControllerDelegate` 的 selector：宿主未处理的交给 controller，使其保留自身行为。
     */
    static func isDelegateSelector(_ selector: Selector) -> Bool {
        let protocols = ["UITabBarControllerDelegate", "CYLTabBarControllerDelegate"].compactMap { NSProtocolFromString($0) }
        return protocols.contains { protocolObject in
            [false, true].contains { isRequired in protocol_getMethodDescription(protocolObject, selector, isRequired, true).name != nil }
        }
    }

    /**
     * [EN] Adds the FlatDesign delegate protocol to the class when that subspec is built, as the Objective-C class adopted it
     *      under `CYL_FLATDESIGN_AVAILABLE`; Core Swift cannot name it. Once.
     * [CN] 构建了扁平样式子库时，把其 delegate 协议加入该类（Objective-C 类在 `CYL_FLATDESIGN_AVAILABLE` 下遵循它）；Core 的 Swift 代码无法
     *      直接引用它。只执行一次。
     */
    static let adoptFlatDesignDelegate: Void = {
        if let flatProtocol = NSProtocolFromString("CYLFlatDesignUITabBarControllerDelegate") {
            class_addProtocol(CYLTabBarHostView.self, flatProtocol)
        }
    }()
}

/**
 * [EN] A tab bar for hosts that draw their own pages (React Native, Flutter): a view that holds a CYLTabBarController built
 *      from a configuration dictionary, with the pages left to the host (docs/Cross-Platform-Components.md). The delegate
 *      methods the host view does not handle go to the controller.
 * [CN] 供自行绘制页面的宿主（React Native、Flutter）使用的 TabBar：一个持有由配置字典创建的 CYLTabBarController 的视图，页面交给宿主
 *      （docs/Cross-Platform-Components.md）。宿主视图未处理的 delegate 方法交给 controller。
 */
@objc(CYLTabBarHostView)
open class CYLTabBarHostView: UIView {

    /**
     * [EN] The configuration; images are loaded off the main queue, and the controller is built once there is a window and
     *      a width. A newer configuration drops the result of an older, slower one. nil removes the controller.
     * [CN] 配置；图片在主队列之外加载，有 window 和宽度后创建 controller。较新的配置会丢弃较旧、较慢配置的结果。设为 nil 则移除 controller。
     */
    @objc open var configuration: [String: Any]? {
        didSet {
            appConfiguration = configuration
            reloadConfiguration()
        }
    }

    /**
     * [EN] The URL of a tab bar manifest to download (docs/Configuration-Manifest.md); setting it downloads the manifest and
     *      applies its configuration under the app's own configuration, which wins.
     * [CN] 要下载的 TabBar 配置清单的 URL（docs/Configuration-Manifest.md）；设置后下载清单，并把它的配置放在 App 自己的配置
     *      之下，App 的配置优先。
     */
    @objc open var manifestURL: String? {
        didSet { loadManifest() }
    }

    /**
     * [EN] The route of the manifest shipped with the app, used when the download fails (else the manifest's own
     *      `fallback.embeddedRoute`).
     * [CN] 随 App 发布的清单的路由，下载失败时使用（否则使用清单自身的 `fallback.embeddedRoute`）。
     */
    @objc open var embeddedManifestRoute: String?

    /**
     * [EN] The source of the manifest that was applied: "remote", "cache" or "embedded".
     * [CN] 已应用的清单的来源："remote"、"cache" 或 "embedded"。
     */
    @objc open var didApplyManifest: ((String) -> Void)?

    /**
     * [EN] The message of the failure that made the loader fall back to another source.
     * [CN] 导致加载器回退到其他来源的失败原因。
     */
    @objc open var didFailManifest: ((String) -> Void)?

    private static let relayNames = [
        "cyl.animation.didStart", "cyl.animation.didPause", "cyl.animation.didResume", "cyl.animation.didStop",
        "cyl.badge.didShow", "cyl.badge.didClear", "cyl.badge.didBecomeReady",
        "cyl.badge.animationDidStart", "cyl.badge.animationDidStop",
    ]
    private var relayKeyPrefix: String { "cyl.hostview.relay.\(UInt(bitPattern: ObjectIdentifier(self).hashValue))." }

    /**
     [EN] Every animation (`cyl.animation.*`) and badge (`cyl.badge.*`) moment of any view: the event name and the posted info as a
          JSON object string. Set by the React Native and Flutter wrappers; native code uses `CYLLifecycleCenter` directly.
     [CN] 任意视图的所有动画（`cyl.animation.*`）与角标（`cyl.badge.*`）时机：事件名与以 JSON 对象字符串表示的附带信息。
          由 React Native 与 Flutter 包装层设置；原生代码请直接使用 `CYLLifecycleCenter`。
     */
    @objc open var didPostLifecycleEvent: ((String, String) -> Void)? {
        didSet {
            let prefix = relayKeyPrefix
            for name in Self.relayNames { CYLLifecycleCenter.cancelCallback(key: prefix + name) }
            guard didPostLifecycleEvent != nil else { return }
            for name in Self.relayNames {
                CYLLifecycleCenter.addCallback(forCustomEvent: name, key: prefix + name) { [weak self] _, _, info in
                    var json = "{}"
                    if let userInfo = info.userInfo {
                        let printable = userInfo.mapValues { "\($0)" }
                        if let data = try? JSONSerialization.data(withJSONObject: printable),
                           let text = String(data: data, encoding: .utf8) { json = text }
                    }
                    self?.didPostLifecycleEvent?(name, json)
                }
            }
        }
    }

    /**
     * [EN] Builds the tab bar again from the effective configuration (the manifest's first, the app's over it).
     * [CN] 由生效的配置（先取清单的配置，再由 App 的配置覆盖）重新创建 TabBar。
     */
    private func reloadConfiguration() {
        generation += 1
        pendingConfiguration = nil
        guard let source = effectiveConfiguration() else {
            removeTabBarController()
            return
        }
        let generation = generation
        let resolver = imageResolver
        // [EN] Image loads can be slow (a dev server, a big file): never on the main queue. [CN] 图片加载可能较慢（开发服务器、大文件）：不在主队列进行。
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            // [EN] The routed file (`CYLTabBarControllerConfigurationRoute`, `CYLTabBarControllerManifestRoute`) first, so the tabs
            //      and the plus button that only the file describes get their images, page IDs and tap action too. The route keys
            //      are removed, so the controller does not read the file again.
            // [CN] 先读取路由指向的文件（`CYLTabBarControllerConfigurationRoute`、`CYLTabBarControllerManifestRoute`），这样只在文件中描述的
            //      Tab 与 PlusButton 也能得到图片、页面 ID 与点击操作。路由键会被移除，controller 不会再次读取该文件。
            var routed = source
            CYLConfigurationLocalization.applyRoutes(&routed)
            let resolved = CYLTabBarHostView.configuration(withImagesOf: routed, resolver: resolver)
            DispatchQueue.main.async {
                guard let self, generation == self.generation else { return }
                self.pendingConfiguration = resolved
                self.buildTabBarControllerIfReady()
            }
        }
    }

    /**
     * [EN] The manifest's configuration first, the app's own configuration over it, as the `CYLTabBarControllerManifestRoute`
     *      key does.
     * [CN] 先取清单的配置，再由 App 自己的配置覆盖，与 `CYLTabBarControllerManifestRoute` 键相同。
     */
    private func effectiveConfiguration() -> [String: Any]? {
        guard let app = appConfiguration else { return manifestConfiguration }
        guard let manifest = manifestConfiguration else { return app }
        return manifest.merging(app) { $1 }
    }

    /**
     * [EN] Downloads the manifest at `manifestURL` and applies its configuration; a failure falls back to the cached or the
     *      embedded manifest, as `CYLTabBarManifestLoader` does.
     * [CN] 下载 `manifestURL` 处的清单并应用它的配置；失败时按 `CYLTabBarManifestLoader` 的规则回退到缓存或内置清单。
     */
    private func loadManifest() {
        guard let text = manifestURL, !text.isEmpty, let url = URL(string: text) else { return }
        let loader = CYLTabBarManifestLoader()
        loader.embeddedManifestRoute = embeddedManifestRoute
        loader.loadManifest(with: url) { [weak self] manifest, source, error in
            guard let self else { return }
            if let error {
                self.didFailManifest?(error.localizedDescription)
            }
            if let manifest {
                self.manifestConfiguration = manifest.configuration()
                self.reloadConfiguration()
            }
            switch source {
            case .remote: self.didApplyManifest?("remote")
            case .cache: self.didApplyManifest?("cache")
            case .embedded: self.didApplyManifest?("embedded")
            case .none: break
            }
        }
    }

    /**
     * [EN] Sets the configuration from a JSON string; NO when it is not a JSON object. [CN] 用 JSON 字符串设置配置；不是 JSON 对象时返回 NO。
     */
    @discardableResult
    @objc open func setConfigurationJSON(_ json: String?) -> Bool {
        guard let data = json?.data(using: .utf8), !data.isEmpty,
              let parsed = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return false
        }
        configuration = parsed
        return true
    }

    /**
     * [EN] Loads an image the host knows (an asset, a dev server) from the value in the configuration; called off the main queue.
     * [CN] 由宿主按配置中的值加载其自己的图片（asset、开发服务器）；在主队列之外调用。
     */
    @objc open var imageResolver: ((Any) -> UIImage?)?

    @objc open var selectedIndex: Int {
        get { currentSelectedIndex }
        set {
            currentSelectedIndex = newValue
            applySelectedIndex()
        }
    }

    /**
     * [EN] The badge text of each tab. [CN] 每个 Tab 的角标文字。
     */
    @objc open var badgeValues: [String] = [] {
        didSet { applyBadgeValues() }
    }

    @objc open var plusButtonBadgeValue: String? {
        didSet { applyBadgeValues() }
    }

    /**
     * [EN] A `CYLBadgeAnimationType` raw value. [CN] `CYLBadgeAnimationType` 的原始值。
     */
    @objc open var badgeAnimationType = 0

    /// [EN] The pages and the plus button this view has shown a badge on: only those, and tabs it is given a value for, are touched.
    /// [CN] 本视图显示过角标的页面与 PlusButton：只处理这些对象以及有值的 Tab。
    private let hostBadgedPages = NSHashTable<AnyObject>.weakObjects()

    @objc open var badgeAttributes: [Any]? {
        didSet { applyBadgeValues() }
    }

    @objc open var plusButtonBadgeAttributes: [String: Any]? {
        didSet { applyBadgeValues() }
    }

    /**
     * [EN] An image per tab covering its button (a value, as in the configuration). [CN] 每个 Tab 覆盖其按钮的图片（与配置中相同的值）。
     */
    @objc open var tabCoverImages: [Any]? {
        didSet { reloadTabCovers() }
    }

    /**
     * [EN] The dark halves of `tabCoverImages`, by index (values of the same kinds). A cover with one shows it where the tab is
     *      shown in the dark style (the system's Dark Mode, or a skin's `cyl_userInterfaceStyle(for:)`; on Liquid Glass outside
     *      FlatDesign a skin has no effect and the system's style decides), and takes its size from the light image. No value at an index (`NSNull`, a shorter list, or one that gives no image): the light image in both
     *      styles. A value without a light image at its index: no cover. Setting either list covers the tabs again.
     * [CN] `tabCoverImages` 的深色版本，按下标对应（值的类型相同）。带深色版本的封面在 Tab 以深色风格显示时（系统深色模式，或皮肤的
     *      `cyl_userInterfaceStyle(for:)`；非扁平样式的液态玻璃上皮肤不生效，由系统风格决定）显示它，尺寸取自浅色图片。某下标没有值（`NSNull`、列表较短或取不到图片）时两种风格都用浅色图片；
     *      某下标只有深色值而没有浅色图片时不显示封面。设置任一列表都会重新覆盖 Tab。
     */
    @objc open var tabCoverDarkImages: [Any]? {
        didSet { reloadTabCovers() }
    }

    /**
     * [EN] Loads both cover lists off the main thread, pairs them and covers the tabs. Only the latest load is applied.
     * [CN] 在后台线程加载两个封面列表，配对后覆盖 Tab。只应用最新一次加载。
     */
    private func reloadTabCovers() {
        let lightValues = tabCoverImages ?? []
        let darkValues = tabCoverDarkImages ?? []
        let resolver = imageResolver
        coverGeneration += 1
        let generation = coverGeneration
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            func load(_ value: Any) -> Any {
                var image = CYLTabBarHostView.image(forValue: value, resolver: resolver)
                if let name = image as? String {
                    image = UIImage(named: name) as Any
                }
                return image is UIImage ? image : NSNull()
            }
            let light = lightValues.map(load)
            let dark = darkValues.map(load)
            DispatchQueue.main.async {
                guard let self, generation == self.coverGeneration else { return }
                self.loadedTabCoverImages = light.enumerated().map { index, value in
                    guard let lightImage = value as? UIImage, index < dark.count, let darkImage = dark[index] as? UIImage else { return value }
                    return UIImage.cylImage(withImageInfo: lightImage, darkImageInfo: darkImage) as Any? ?? value
                }
                self.applyTabCoverImages()
            }
        }
    }

    /**
     * [EN] YES: the height includes what rises above the bar (the plus button, the badges); a touch in the transparent strip
     *      away from them goes to the views below.
     * [CN] YES：高度包含高出 TabBar 的部分（PlusButton、角标）；落在远离它们的透明区域的触摸交给下方的视图。
     */
    @objc open var heightIncludesOverflow = false

    @objc open private(set) var preferredHeight: CGFloat = 0

    @objc open var didSelectTab: ((Int, String) -> Void)?
    @objc open var didLongPressTab: ((Int, String, String) -> Void)?

    /**
     * [EN] A row of a long press card made from the static rows (`cylTabBarItemLongPressItems`) was chosen: the tab's index
     *      (-1 for the plus button), its identifier, the row's identifier and the tab's title (docs/Tab-Card.md). A row's
     *      `image` is not read.
     * [CN] 选中了由静态行（`cylTabBarItemLongPressItems`）生成的长按卡片中的一行：Tab 的下标（PlusButton 为 -1）、其标识、该行的标识与
     *      Tab 的标题（docs/Tab-Card.md）。不读取行的 `image`。
     */
    @objc open var didSelectLongPressItem: ((Int, String, String, String) -> Void)?

    /**
     * [EN] The app's login state; until it sets one, the cached state of the library is used and reported. [CN] App 的登录状态；
     *      设置之前使用并上报库中缓存的状态。
     */
    @objc open var loggedIn: Bool {
        get { currentLoggedIn }
        set {
            currentLoggedIn = newValue
            loggedInSet = true
            guard let controller = tabBarController, controller.cyl_loggedIn != newValue else { return }
            let pages = CYLTabBarHostSupport.pages(of: controller)
            let before = controller.selectedViewController
            controller.cyl_loggedIn = newValue
            if newValue {
                // [EN] A selection the app set while logged out (it may come before the login state) is applied now.
                // [CN] App 在未登录时设置的选中（可能先于登录状态到达）现在生效。
                applySelectedIndex()
                return
            }
            // [EN] Logging out moved the selection away from a tab that needs login: tell the app.
            // [CN] 退出登录使选中离开了需要登录的 Tab：通知 App。
            let after = controller.selectedViewController
            if after !== before, let after, let index = pages.firstIndex(of: after) {
                currentSelectedIndex = index
                didSelectTab?(index, after.cyl_tabBarItemIdentifier ?? "")
            }
        }
    }

    @objc open var didRequestLogin: ((Int, String, String) -> Void)?
    @objc open var loginStateDidChange: ((Bool) -> Void)?

    @objc open func resetLoggedIn() {
        loggedInSet = false
        currentLoggedIn = false
    }

    @objc open var animationSpeed: CGFloat = 0 {
        didSet {
            if animationSpeed > 0 && animationSpeed.isFinite {
                tabBarController?.tabBarItemAnimationSpeed = animationSpeed
            }
        }
    }

    @objc open var animationLoops = false {
        didSet { tabBarController?.tabBarItemAnimationLoops = animationLoops }
    }

    /**
     * [EN] Plays every tab icon animation from progress 0. [CN] 从进度 0 开始播放每个 Tab 图标的动画。
     */
    @objc open func playAllAnimations() {
        tabBarController?.cyl_playAllTabBarItemAnimations()
    }

    /**
     [EN] True pauses every playing tab icon animation, false resumes them (`cyl.animation.didPause` / `didResume`). A React Native
          or Flutter list sets it from its own scroll events, as those do not reach the native registry.
     [CN] 为 true 时暂停所有正在播放的 Tab 图标动画，为 false 时恢复。React Native 或 Flutter 的列表据自己的滚动事件设置它，
          因为这些事件到不了原生注册表。
     */
    @objc open var animationsPaused = false {
        didSet {
            guard animationsPaused != oldValue else { return }
            CYLAnimationEventBridge.setAnimationsPaused(animationsPaused)
        }
    }

    /**
     * [EN] The library's language (`CYLSetLocalizationLanguage`); the controller is built again. [CN] 库的语言
     *      （`CYLSetLocalizationLanguage`）；重新创建 controller。
     */
    @objc open var language: String? {
        didSet {
            guard language != oldValue else { return }
            cylSetLocalizationLanguage(language)
            // [EN] Built again: the library's texts and the layout direction are set when the tab bar is created.
            // [CN] 重新创建：库的文字与布局方向在创建 TabBar 时设置。
            if tabBarController != nil, let configuration {
                self.configuration = configuration
            }
        }
    }

    @objc open var tabBarHidden = false {
        didSet {
            guard tabBarHidden != oldValue else { return }
            tabBarController?.setTabBarHidden(tabBarHidden, animated: true)
            updateTouchableRects()
        }
    }

    /**
     * [EN] Simulates a memory warning on the controller and returns one line per tab, in the library's language (issue #426).
     * [CN] 对 TabBarController 模拟内存警告，并返回每个 Tab 的结果（每个 Tab 一行），使用库的语言（issue #426）。
     */
    @discardableResult
    @objc open func simulateMemoryWarning() -> String {
        cylSimulateMemoryWarningReport(tabBarController)
    }

    @objc open var titlePositionAdjustment: NSValue? {
        didSet {
            guard titlePositionAdjustment != oldValue else { return }
            if let titlePositionAdjustment {
                tabBarController?.titlePositionAdjustment = titlePositionAdjustment.uiOffsetValue
            }
        }
    }

    @objc open var didTapPlusButton: (() -> Void)?
    @objc open var preferredHeightDidChange: ((CGFloat) -> Void)?

    /**
     * [EN] The tab bar, and the plus button with its badge, in this view's coordinates. [CN] TabBar，以及 PlusButton 与其角标，本视图坐标。
     */
    @objc open private(set) var touchableRects: [NSValue] = []
    @objc open var touchableRectsDidChange: (([NSValue]) -> Void)?

    @objc open private(set) var tabBarController: CYLTabBarController?

    // MARK: State

    /// [EN] Bumped by every new configuration, so a slow image load of an older one is dropped. [CN] 每份新配置加一，较早配置的慢速图片加载结果会被丢弃。
    private var generation = 0
    /// [EN] The configuration with its images loaded, waiting for a window and a width. [CN] 已加载图片、等待 window 与宽度的配置。
    private var pendingConfiguration: [String: Any]?
    /// [EN] The context this host gave its tab bar when the configuration names none; its plus button is removed with the host.
    /// [CN] 配置未指定 context 时，本宿主为其 TabBar 生成的 context；其 PlusButton 随宿主一起移除。
    private var generatedTabBarContext: String?
    /// [EN] The app's own configuration; the manifest's configuration is under it. [CN] App 自己的配置；清单的配置在它之下。
    private var appConfiguration: [String: Any]?
    /// [EN] The configuration of the manifest that was downloaded. [CN] 已下载清单的配置。
    private var manifestConfiguration: [String: Any]?
    /// [EN] `tabCoverImages` loaded and paired with `tabCoverDarkImages` (UIImage or NSNull), and the tab buttons now covered. [CN] 已加载并与 `tabCoverDarkImages` 配对的 `tabCoverImages`（UIImage 或 NSNull），以及当前被覆盖的 Tab 按钮。
    private var loadedTabCoverImages: [Any]?
    private var coveredTabButtons: [(button: UIControl, cover: UIView, selectedCover: UIView)] = []
    private var coverGeneration = 0
    /// [EN] The app set `loggedIn`. [CN] App 设置过 `loggedIn`。
    private var loggedInSet = false
    private var currentLoggedIn = false
    private var currentSelectedIndex = -1
    /** [EN] The plus button's identifier for `didSelectTab` (-1). [CN] `didSelectTab`（-1）中 PlusButton 的标识。 */
    private var plusButtonIdentifier = ""

    override public init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        _ = CYLTabBarHostSupport.adoptFlatDesignDelegate
    }

    required public init?(coder: NSCoder) {
        super.init(coder: coder)
        _ = CYLTabBarHostSupport.adoptFlatDesignDelegate
    }

    deinit {
        let prefix = relayKeyPrefix
        for name in Self.relayNames { CYLLifecycleCenter.cancelCallback(key: prefix + name) }
        removeTabBarController()
        // [EN] The registration stays in a global registry; without this, a later host with the same context takes over its plus button.
        // [CN] 登记保存在全局注册表中；不移除的话，之后使用同一 context 的宿主会接管它的 PlusButton。
        if let generatedTabBarContext {
            CYLPlusButton.remove(forTabBarContext: generatedTabBarContext)
        }
    }

    // MARK: Images

    /**
     * [EN] The image a value stands for: the host's resolver first, then a URL (a scheme of two letters or more, so "C:" style
     *      paths are not taken for one); the value itself when neither gives an image.
     * [CN] 值所代表的图片：先用宿主的 resolver，再尝试 URL（scheme 至少两个字母）；两者都得不到图片时返回值本身。
     */
    @objc(imageForValue:resolver:)
    class func image(forValue value: Any, resolver: ((Any) -> UIImage?)?) -> Any {
        if let image = resolver?(value) {
            return CYLTabBarHostSupport.original(image)
        }
        guard let text = value as? String, let url = URL(string: text), (url.scheme?.count ?? 0) >= 2 else {
            return value
        }
        let image = (try? Data(contentsOf: url)).flatMap { UIImage(data: $0, scale: UIScreen.main.scale) }
        return image.map(CYLTabBarHostSupport.original) ?? value
    }

    class func attributes(_ attributes: [String: Any], withImagesResolvedBy resolver: ((Any) -> UIImage?)?) -> [String: Any] {
        var result = attributes
        for key in [cylTabBarItemImage, cylTabBarItemSelectedImage, cylTabBarItemDarkImage, cylTabBarItemSelectedDarkImage,
                    cylPlusButtonBackgroundImage] {
            if let value = result[key] {
                result[key] = image(forValue: value, resolver: resolver)
            }
        }
        return result
    }

    class func configuration(withImagesOf configuration: [String: Any], resolver: ((Any) -> UIImage?)?) -> [String: Any] {
        var result = configuration
        if let items = configuration[cylTabBarControllerTabBarItemsAttributes] as? [Any] {
            result[cylTabBarControllerTabBarItemsAttributes] = items.enumerated().map { index, item -> Any in
                guard let dictionary = item as? [String: Any] else { return item }
                var attributes = self.attributes(dictionary, withImagesResolvedBy: resolver)
                // [EN] Pages are looked up by page ID: a tab with neither a page ID nor an identifier would get no page, and no tab.
                //      The host's pages are empty anyway, so it gets one of its own; the identifier reported stays empty.
                // [CN] 页面按页面 ID 查找：既没有页面 ID 也没有 identifier 的 Tab 得不到页面，也就不会显示。宿主的页面本来就是空的，因此为它
                //      指定一个页面 ID；回调中的 identifier 仍为空。
                if ((attributes[cylTabBarItemPageIdentifier] as? String) ?? "").isEmpty && ((attributes[cylTabBarItemIdentifier] as? String) ?? "").isEmpty {
                    attributes[cylTabBarItemPageIdentifier] = "CYLTabBarHostView-tab-\(index)"
                }
                return attributes
            }
        }
        if let plusButton = configuration[cylTabBarControllerPlusButton] as? [String: Any] {
            result[cylTabBarControllerPlusButton] = attributes(plusButton, withImagesResolvedBy: resolver)
        }
        return result
    }

    // MARK: The tab bar controller

    override open func didMoveToWindow() {
        super.didMoveToWindow()
        // [EN] Back in a window (a recycled or moved view): rejoin the view controller hierarchy. [CN] 重新进入 window（被复用或移动的视图）：重新加入视图控制器层级。
        if window != nil, let tabBarController, tabBarController.parent == nil {
            let parent = hostViewController
            parent?.addChild(tabBarController)
            tabBarController.didMove(toParent: parent)
        }
        buildTabBarControllerIfReady()
    }

    override open func layoutSubviews() {
        super.layoutSubviews()
        buildTabBarControllerIfReady()
        // [EN] The tab bar is laid out by the controller's view, after this view: lay it out now, or a resize (Flutter sets the
        //      preferred height) leaves `touchableRects` and the height measured on the old frame.
        // [CN] TabBar 由 controller 的视图在本视图之后布局：在这里先完成布局，否则尺寸变化（Flutter 设置所需高度）后，`touchableRects` 与高度
        //      仍按旧 frame 计算。
        tabBarController?.view.layoutIfNeeded()
        updatePreferredHeight()
    }

    private func buildTabBarControllerIfReady() {
        guard var configuration = pendingConfiguration, window != nil, bounds.width > 0 else { return }
        pendingConfiguration = nil
        removeTabBarController()
        // [EN] Every tab bar keeps its own plus button: a context of its own unless the configuration gives one.
        // [CN] 每个 TabBar 保留自己的 PlusButton：配置没有给出 context 时使用自己的 context。
        if !(configuration[cylTabBarControllerContext] is String) {
            // [EN] Unique, not the host's address: a freed host's address is reused, and the new host would take its plus button.
            // [CN] 使用唯一值而不是宿主地址：已释放宿主的地址会被复用，新宿主会取到它的 PlusButton。
            let context = generatedTabBarContext ?? "CYLTabBarHostView-\(UUID().uuidString)"
            generatedTabBarContext = context
            configuration[cylTabBarControllerContext] = context
        } else if let stale = generatedTabBarContext, (configuration[cylTabBarControllerContext] as? String) != stale {
            // [EN] The configuration names its own context now: the generated one's plus button is no longer this host's. Remove it here,
            //      not at deinit, so it does not stay registered while the host lives. An equal context is kept: deinit removes it.
            // [CN] 配置现在指定了自己的 context：生成的 context 下的 PlusButton 不再属于本宿主。在此移除，而不是等到 deinit，避免宿主存活期间
            //      它一直保留登记。与生成的 context 相同时保留它：由 deinit 移除。
            CYLPlusButton.remove(forTabBarContext: stale)
            generatedTabBarContext = nil
        }
        // [EN] The pages belong to the host: each tab gets an empty, transparent one. [CN] 页面由宿主绘制：每个 Tab 得到一个透明的空页面。
        // FIX: on iOS 17.5 the host view added no tab bar: the resolver was dropped, so every tab was skipped.
        // [EN] Both blocks are stored as the block objects: there a `@convention(block)` closure held as `Any` is not an `NSBlock`.
        // [CN] 两个 block 都以 block 对象本身存入：在 iOS 17.5 上，以 `Any` 保存的 `@convention(block)` 闭包不是 `NSBlock`。
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { _, _ in
            let page = UIViewController()
            page.view.backgroundColor = .clear
            return page
        }
        configuration[cylTabBarControllerPageResolver] = unsafeBitCast(resolver, to: AnyObject.self)
        configuration[cylTabBarControllerPageLookupOrder] = [cylTabBarPageSourceResolver]
        if let plusButton = configuration[cylTabBarControllerPlusButton] as? [String: Any] {
            let action: @convention(block) (CYLPlusButton) -> Void = { [weak self] _ in self?.didTapPlusButton?() }
            configuration[cylTabBarControllerPlusButtonAction] = unsafeBitCast(action, to: AnyObject.self)
            // [EN] Reported with index -1: `CYLTabBarItemIdentifier`, else `CYLTabBarItemPageIdentifier`, as on Android.
            // [CN] 下标 -1 时报告的标识：`CYLTabBarItemIdentifier`，没有时为 `CYLTabBarItemPageIdentifier`，与 Android 相同。
            plusButtonIdentifier = [cylTabBarItemIdentifier, cylTabBarItemPageIdentifier]
                .compactMap { plusButton[$0] as? String }.first { !$0.isEmpty } ?? ""
        } else {
            plusButtonIdentifier = ""
        }
        // [EN] The host views do not reorder (see `presentFoldedTabs`). [CN] 宿主视图不支持排序（见 `presentFoldedTabs`）。
        configuration["_CYLTabBarControllerKeepsTabOrder"] = true
        let tabBarController = CYLTabBarController(configuration: configuration)
        guard let pageCount = tabBarController.viewControllers?.count, pageCount > 0 else { return }
        // [EN] The host is the delegate (it conforms to the delegate protocols in an extension): set by key, as the property's
        //      type names FlatDesign's protocol too, which Core cannot name.
        // [CN] 宿主担任 delegate（在 extension 中遵循 delegate 协议）：通过 key 设置，因为该属性的类型还包含 Core 无法引用的扁平样式协议。
        tabBarController.setValue(self, forKey: "delegate")
        tabBarController.view.backgroundColor = .clear
        tabBarController.view.frame = bounds
        tabBarController.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        applyLayoutDirection(to: tabBarController)
        if tabBarHidden {
            tabBarController.setTabBarHidden(true, animated: false)
        }
        if let titlePositionAdjustment {
            tabBarController.titlePositionAdjustment = titlePositionAdjustment.uiOffsetValue
        }
        let parent = hostViewController
        parent?.addChild(tabBarController)
        addSubview(tabBarController.view)
        tabBarController.didMove(toParent: parent)
        tabBarController.cylMoreSheetState.didChooseFromCard = { [weak self, weak tabBarController] page in
            guard let tabBarController else { return }
            self?.reportFoldedTab(page, of: tabBarController)
        }
        tabBarController.cyl_didLongPressControlBlock = { [weak self] _, control in
            self?.didLongPress(control)
        }
        // [EN] Only with rows: a set block changes what lifting after a long press does. [CN] 仅在有静态行时设置：设置该 block 会改变长按后抬手的行为。
        func hasRows(_ attributes: [AnyHashable: Any]?) -> Bool {
            guard let rows = attributes?[cylTabBarItemLongPressItems] as? [Any] else { return false }
            return !rows.isEmpty
        }
        let plusButton = configuration[cylTabBarControllerPlusButton] as? [String: Any]
        if tabBarController.tabBarItemsAttributes.contains(where: { hasRows($0) }) || hasRows(plusButton) {
            tabBarController.cyl_itemsForLongPressControlBlock = { [weak self] controller, control in
                self?.longPressItems(for: control, of: controller, plusButton: plusButton) ?? []
            }
        }
        // [EN] The app's state once it set one; until then the cached one. [CN] App 设置过时使用其状态；之前使用缓存的状态。
        if loggedInSet {
            tabBarController.cyl_loggedIn = currentLoggedIn
        } else {
            currentLoggedIn = tabBarController.cyl_loggedIn
        }
        loginStateDidChange?(currentLoggedIn)
        if animationSpeed > 0 {
            tabBarController.tabBarItemAnimationSpeed = animationSpeed
        }
        tabBarController.tabBarItemAnimationLoops = animationLoops
        // [EN] The app shows the login screen: the tab is not selected now (see `didRequestLogin`).
        // [CN] 由 App 展示登录界面：此时不选中该 Tab（见 `didRequestLogin`）。
        tabBarController.cyl_loginHandler = { [weak self] controller, viewController, completion in
            completion(false)
            guard let host = self, let didRequestLogin = host.didRequestLogin else { return }
            let index = CYLTabBarHostSupport.pages(of: controller).firstIndex(of: viewController) ?? -1
            didRequestLogin(index, viewController.cyl_tabBarItemIdentifier ?? "", viewController.tabBarItem.title ?? "")
        }
        self.tabBarController = tabBarController
        applySelectedIndex()
        applyBadgeValues()
        applyTabCoverImages()
        setNeedsLayout()
    }

    private func removeTabBarController() {
        guard let tabBarController else { return }
        tabBarController.willMove(toParent: nil)
        tabBarController.view.removeFromSuperview()
        tabBarController.removeFromParent()
        self.tabBarController = nil
        updateTouchableRects()
    }

    private var hostViewController: UIViewController? {
        var responder = next
        while let current = responder {
            if let viewController = current as? UIViewController {
                return viewController
            }
            responder = current.next
        }
        return window?.rootViewController
    }

    /**
     * [EN] Right to left for a right-to-left language (e.g. Arabic), as the Objective-C example's `[UIView appearance]`.
     * [CN] 从右到左的语言（如阿拉伯语）使用从右到左布局，与 Objective-C 示例的 `[UIView appearance]` 相同。
     */
    private func applyLayoutDirection(to tabBarController: CYLTabBarController) {
        let rightToLeft = NSLocale.characterDirection(forLanguage: cylLocalizationLanguage()) == .rightToLeft
        let attribute: UISemanticContentAttribute = rightToLeft ? .forceRightToLeft : .unspecified
        tabBarController.view.semanticContentAttribute = attribute
        tabBarController.tabBar.semanticContentAttribute = attribute
    }

    // MARK: Touches

    /**
     * [EN] The plus button and the badges rise above the bar and the view: a touch there belongs to the tab bar, which
     *      hit-tests its plus button outside its bounds. With `heightIncludesOverflow`, a touch in the transparent strip above
     *      the bar, away from the plus button and its badge, goes to the views below.
     * [CN] PlusButton 与角标会高出 TabBar 与视图：落在那里的触摸属于 TabBar，TabBar 会在其边界之外检测 PlusButton。`heightIncludesOverflow` 时，
     *      落在 TabBar 上方透明区域、且不在 PlusButton 与其角标上的触摸交给下方的视图。
     */
    override open func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let tabBar = tabBarController?.tabBar
        let takesTouches = tabBar != nil && !isHidden && alpha > 0.01 && isUserInteractionEnabled
        // [EN] Above the bar, inside this view or not: the controller's view would hand the touch to a page, so the tab bar is
        //      asked directly. [CN] TabBar 上方（无论是否在本视图内）：controller 的视图会把触摸交给页面，因此直接询问 TabBar。
        if takesTouches, let tabBar, !tabBar.convert(tabBar.bounds, to: self).contains(point),
           let hit = tabBar.hitTest(convert(point, to: tabBar), with: event) {
            return hit
        }
        if takesTouches && heightIncludesOverflow && !CYLTabBarHostSupport.rects(touchableRects, contain: point) {
            return nil
        }
        return super.hitTest(point, with: event)
    }

    private var currentTouchableRects: [NSValue] {
        guard let tabBarController, !tabBarHidden else { return [] }
        let tabBar = tabBarController.tabBar
        var rects = [NSValue(cgRect: tabBar.convert(tabBar.bounds, to: self))]
        if let plusButton = CYLPlusButton(forTabBarContext: tabBarController.context), plusButton.isDescendant(of: tabBar), !plusButton.isHidden {
            var frame = plusButton.bounds
            for subview in plusButton.subviews where !subview.isHidden && subview.alpha > 0.01 {
                frame = frame.union(subview.frame)
            }
            rects.append(NSValue(cgRect: plusButton.convert(frame, to: self)))
        }
        return rects
    }

    private func updateTouchableRects() {
        let rects = currentTouchableRects
        guard rects != touchableRects else { return }
        touchableRects = rects
        touchableRectsDidChange?(rects)
    }

    // MARK: Selection, badges and covers

    private func applySelectedIndex() {
        let pages = CYLTabBarHostSupport.pages(of: tabBarController)
        guard let tabBarController, currentSelectedIndex >= 0, currentSelectedIndex < pages.count else { return }
        let page = pages[currentSelectedIndex]
        // [EN] Never a tab that needs login while logged out, whatever the order the app sets the values in.
        // [CN] 未登录时不选中需要登录的 Tab，无论 App 以何种顺序设置这些值。
        if !tabBarController.cyl_loggedIn && tabBarController.cyl_isLoginRequired(for: page) {
            return
        }
        if tabBarController.selectedViewController !== page {
            tabBarController.selectedViewController = page
        }
    }

    /**
     * [EN] Badges sit on the tab buttons, which exist once the tab bar is laid out. The values are read when the block runs, as the
     *      Android host: a block that waited for a layout shows the current badges, never older ones.
     * [CN] 角标位于 Tab 按钮上，TabBar 布局后按钮才存在。与 Android 宿主相同，在 block 执行时读取值：等待布局的 block 显示当前的角标，而不是旧的。
     */
    private func applyBadgeValues() {
        tabBarController?.perform(whenTabBarItemsReady: { [weak self] tabBarController in
            guard let host = self else { return }
            let animationType = CYLBadgeAnimationType(rawValue: UInt(max(host.badgeAnimationType, 0))) ?? .none
            let plusAttributes = host.plusButtonBadgeAttributes.flatMap { $0.isEmpty ? nil : $0 }
                ?? [cylTabBarHostBadgeValue: host.plusButtonBadgeValue ?? ""]
            for (index, page) in CYLTabBarHostSupport.pages(of: tabBarController).enumerated() {
                var attributes = (host.badgeAttributes.flatMap { index < $0.count ? $0[index] : nil }) as? [String: Any]
                // [EN] A tab this view was given nothing for (and never badged) keeps what it has, such as the badge of the
                //      configuration's `CYLTabBarItemBadgeValue`: the wrappers' empty default `badgeValues` (React Native, Flutter)
                //      must not clear it. A value of this view wins. As Android (PR #813, step 4).
                // [CN] 本视图没有为其提供值（且从未显示过角标）的 Tab 保留现有角标，例如配置中 `CYLTabBarItemBadgeValue` 的角标：封装层
                //      （React Native、Flutter）空的默认 `badgeValues` 不能清除它。本视图的值优先。与 Android 相同（PR #813 第 4 步）。
                if (attributes?.isEmpty ?? true) && index >= host.badgeValues.count && !host.hostBadgedPages.contains(page) {
                    continue
                }
                if attributes?.isEmpty ?? true {
                    attributes = [cylTabBarHostBadgeValue: index < host.badgeValues.count ? host.badgeValues[index] : ""]
                }
                host.hostBadgedPages.add(page)
                CYLTabBarHostSupport.showBadge(on: page, attributes ?? [:], animationType: animationType)
            }
            let plusGiven = !(host.plusButtonBadgeAttributes?.isEmpty ?? true) || host.plusButtonBadgeValue != nil
            if let plusButton = CYLPlusButton(forTabBarContext: tabBarController.context), plusGiven || host.hostBadgedPages.contains(plusButton) {
                host.hostBadgedPages.add(plusButton)
                CYLTabBarHostSupport.showBadge(on: plusButton, plusAttributes, animationType: animationType)
            }
        })
    }

    /**
     * [EN] Covers the tab buttons with the loaded images, removing the covers of an earlier list first.
     * [CN] 用已加载的图片覆盖 Tab 按钮，先移除之前列表的覆盖。
     */
    private func applyTabCoverImages() {
        guard let controller = tabBarController, loadedTabCoverImages != nil else { return }
        // [EN] Read when the block runs, as the badges. [CN] 与角标相同，在 block 执行时读取。
        controller.perform(whenTabBarItemsReady: { [weak self] tabBarController in
            guard let host = self else { return }
            let images = host.loadedTabCoverImages ?? []
            for covered in host.coveredTabButtons {
                covered.cover.removeFromSuperview()
                covered.selectedCover.removeFromSuperview()
                covered.button.cylCoverVisiableTabImageViewOrTabButton(true, contentNewView: covered.cover, seclectContentNewView: covered.selectedCover,
                                                                         offset: .zero, show: false, delayIfNeededForSeconds: 0, completion: nil)
            }
            host.coveredTabButtons = []
            for (index, page) in CYLTabBarHostSupport.pages(of: tabBarController).enumerated() {
                guard index < images.count, let image = images[index] as? UIImage, let button = page.cyl_tabButton else { continue }
                // [EN] A button holding the image, as the Objective-C example's `-selectedCover`: an image view here was taken for
                //      the tab's own icon by the views shown in place of it (a skin's network icons), and hidden on every
                //      selection change. [CN] 与 Objective-C 示例的 `-selectedCover` 相同，用按钮承载图片：使用 image view 时，替换图标的
                //      视图（皮肤的网络图标）会把它当成 Tab 自身的图标，在每次切换选中时将其隐藏。
                func cover() -> UIView {
                    let cover = UIButton(type: .custom)
                    cover.setImage(image, for: .normal)
                    cover.frame = CGRect(origin: .zero, size: image.size)
                    cover.contentMode = .center
                    cover.imageView?.contentMode = .scaleAspectFit
                    cover.isUserInteractionEnabled = false
                    // [EN] Decoration over the tab: VoiceOver reads the tab. [CN] Tab 上的装饰：VoiceOver 朗读 Tab 本身。
                    cover.accessibilityElementsHidden = true
                    return cover
                }
                let contentCover = cover()
                let selectedCover = cover()
                button.cylCoverVisiableTabImageViewOrTabButton(true, contentNewView: contentCover, seclectContentNewView: selectedCover,
                                                                 offset: .zero, show: true, delayIfNeededForSeconds: 0.1, completion: nil)
                host.coveredTabButtons.append((button, contentCover, selectedCover))
            }
        })
    }

    private func didLongPress(_ control: UIControl) {
        guard let didLongPressTab else { return }
        let tab = longPressedTab(control)
        didLongPressTab(tab.index, tab.identifier, tab.title)
    }

    /// [EN] What `didLongPressTab` and `didSelectLongPressItem` report for `control`. [CN] `didLongPressTab` 与 `didSelectLongPressItem` 对 `control` 上报的内容。
    private func longPressedTab(_ control: UIControl) -> (index: Int, identifier: String, title: String) {
        var identifier = control.cyl_tabBarItemIdentifier ?? ""
        // [EN] The plus button: its configured identifier (or page ID) first, as `didSelectTab` and Android.
        // [CN] PlusButton：先用配置的标识（或页面 ID），与 `didSelectTab` 及 Android 相同。
        if control.cylIsPlusControl(), !plusButtonIdentifier.isEmpty {
            identifier = plusButtonIdentifier
        }
        var index = -1
        if !control.cylIsPlusControl(), !identifier.isEmpty {
            index = CYLTabBarHostSupport.pages(of: tabBarController).firstIndex { $0.cyl_tabBarItemIdentifier == identifier } ?? -1
        }
        return (index, identifier, control.cyl_tabBarItemDisplayName)
    }

    /**
     * [EN] The card rows of `control`'s tab or of the plus button, from the static rows. "More" has none here: the library
     *      lists the folded tabs itself. A row without an identifier or a title is dropped.
     * [CN] 由静态行生成 `control` 对应 Tab 或 PlusButton 的卡片行。「更多」在此没有行：由库列出折叠的 Tab。缺少标识或标题的行被丢弃。
     */
    private func longPressItems(for control: UIControl, of controller: CYLTabBarController,
                                plusButton: [String: Any]?) -> [CYLTabCardItem] {
        guard !controller.cylIsLibraryMoreControl(control) else { return [] }
        let tab = longPressedTab(control)
        // [EN] The tab's title, as on Android: the button's accessibility label is not always set yet. [CN] 取 Tab 标题（与 Android 相同）：按钮的 accessibility label 未必已设置。
        let pages = CYLTabBarHostSupport.pages(of: controller)
        let tabTitle = pages.indices.contains(tab.index) ? pages[tab.index].tabBarItem.title ?? "" : tab.title
        var resolvedTabIndex = tab.index
        var attributes: [AnyHashable: Any]?
        if control.cylIsPlusControl() {
            attributes = plusButton
        } else {
            let viewControllers = controller.viewControllers ?? []
            let viewController: UIViewController?
            if let flatButtonClass = CYLControlTabBarSupport.flatDesignTabBarButtonClass, control.isKind(of: flatButtonClass) {
                viewController = control.value(forKeyPath: "tabBarItem.childViewController") as? UIViewController
            } else {
                let index = control.cyl_tabBarChildViewControllerIndex
                viewController = viewControllers.indices.contains(index) ? viewControllers[index] : nil
            }
            var viewControllerIndex: Int? = nil
            if let viewController {
                viewControllerIndex = viewControllers.firstIndex(of: viewController)
            }
            if viewControllerIndex == nil, pages.indices.contains(tab.index) {
                // [EN] Fall back to the identifier-resolved page if the control has no usable child view controller.
                // [CN] 控件的子视图控制器不可用时，回退到标识解析出的页面。
                viewControllerIndex = viewControllers.firstIndex(of: pages[tab.index])
            }
            if let index = viewControllerIndex {
                let viewController = viewControllers[index]
                // [EN] Resolve attributes from the control's page, not its identifier. [CN] 通过控件对应页面而非标识解析属性。
                attributes = controller.tabBarItemAttributes(at: UInt(index))
                resolvedTabIndex = pages.firstIndex(of: viewController) ?? tab.index
            }
        }
        let rows = attributes?[cylTabBarItemLongPressItems] as? [Any] ?? []
        return rows.compactMap { row in
            guard let row = row as? [String: Any], let identifier = row["identifier"] as? String, !identifier.isEmpty,
                  let title = row["title"] as? String, !title.isEmpty else { return nil }
            let item = CYLTabCardItem(identifier: identifier, title: title, image: nil) { [weak self] _ in
                self?.didSelectLongPressItem?(resolvedTabIndex, tab.identifier, identifier, tabTitle)
            }
            func flag(_ key: String) -> Bool? { row[key].flatMap { CYLConfigurationValues.boolValue($0) }?.boolValue }
            item.showsUnreadDot = flag("showsUnreadDot") == true
            item.isEnabled = flag("enabled") != false
            item.kind = row["kind"] as? String == "create" ? .create : .normal
            return item
        }
    }

    // MARK: Height

    private func updatePreferredHeight() {
        guard let tabBarController, tabBarController.tabBar.frame.height > 0 else { return }
        let tabBar = tabBarController.tabBar
        updateTouchableRects()
        var height = tabBar.frame.height
        if heightIncludesOverflow {
            var overflow = CYLTabBarHostSupport.badgeRoom
            if let plusButton = CYLPlusButton(forTabBarContext: tabBarController.context), plusButton.isDescendant(of: tabBar) {
                overflow = max(overflow, -plusButton.convert(plusButton.bounds, to: tabBar).minY)
            }
            height += overflow
        }
        height = ceil(height)
        guard abs(height - preferredHeight) >= 0.5 else { return }
        preferredHeight = height
        preferredHeightDidChange?(height)
    }

    // MARK: Delegate forwarding

    /**
     * [EN] The host is the tab bar controller's delegate, in place of the controller itself (which is its own delegate otherwise,
     *      as the Objective-C example's subclass is, calling `super`). The delegate methods the host does not handle go to the
     *      controller, so it keeps its own behavior: the tap recognizer, login and custom tab actions, placeholders, and the
     *      Liquid Glass lens decisions for the plus button's page.
     * [CN] 宿主代替 TabBarController 担任其 delegate；否则 controller 自己就是 delegate（Objective-C 示例的子类即如此，并调用 `super`）。宿主
     *      未处理的 delegate 方法交给 controller，使其保留自身行为：点击识别、登录与自定义 Tab 操作、占位控制器，以及 PlusButton 页面的液态玻璃
     *      放大镜判断。
     */
    override open func responds(to selector: Selector!) -> Bool {
        if super.responds(to: selector) {
            return true
        }
        return CYLTabBarHostSupport.isDelegateSelector(selector) && (tabBarController?.responds(to: selector) ?? false)
    }

    override open func forwardingTarget(for selector: Selector!) -> Any? {
        if CYLTabBarHostSupport.isDelegateSelector(selector), let tabBarController, tabBarController.responds(to: selector) {
            return tabBarController
        }
        return super.forwardingTarget(for: selector)
    }
}

// MARK: - The delegate methods the host handles itself
// [EN] Not a declared conformance: a public Swift conformance to a protocol of this module would make the generated header import
//      the umbrella header (a cycle). The controller calls these by selector, and `responds(to:)` answers for them.
// [CN] 不声明遵循协议：Swift 公开遵循本模块的协议会让生成的头文件导入总头文件（形成循环）。controller 通过 selector 调用它们，`responds(to:)` 会
//      对它们作出回答。

extension CYLTabBarHostView {

    @objc(tabBarController:shouldSelectViewController:)
    func cylTabBarController(_ tabBarController: UITabBarController, shouldSelectViewController viewController: UIViewController) -> Bool {
        guard let controller = self.tabBarController else { return true }
        // [EN] A tap on "More" presents the More sheet, a long press opens the card of the folded tabs; a chosen row reports the
        //      tab. [CN] 点击「更多」弹出「更多」面板，长按打开折叠 Tab 卡片；选中某行时上报该 Tab。
        if let more = controller.cylLibraryMore, viewController === more {
            presentFoldedTabs(of: controller)
            return false
        }
        // [EN] The plus button's own page is selected by the plus button (its page key), which the controller's check, made for
        //      tabs, refuses as the plus slot. [CN] PlusButton 自己的页面由 PlusButton 选中（其页面键）；controller 为 Tab 设计的检查会把它当作
        //      PlusButton 的位置而拒绝。
        if viewController === CYLPlusButton.plusChildViewController(forTabBarContext: controller.context) {
            controller.updateSelectionStatusIfNeeded(for: tabBarController, shouldSelect: viewController)
            return true
        }
        return controller.tabBarController(tabBarController, shouldSelect: viewController)
    }

    /**
     * [EN] Every tap on a tab, also on the selected one, as `-tabBarController:didSelectControl:` in the Objective-C example.
     * [CN] 每次点击 Tab（包括已选中的 Tab），与 Objective-C 示例中的 `-tabBarController:didSelectControl:` 相同。
     */
    @objc(tabBarController:didSelectControl:)
    func cyl_tabBarController(_: UITabBarController, didSelectControl control: UIControl) {
        guard let controller = self.tabBarController, control.cylIsTabButton(), !control.cylIsPlusControl() else { return }
        // [EN] "More" is not a tab: nothing is reported for it, the chosen row is. [CN] 「更多」不是 Tab：不上报它，只上报所选的行。
        if controller.cylIsLibraryMoreControl(control) {
            return
        }
        if let selected = controller.selectedViewController, let index = CYLTabBarHostSupport.pages(of: controller).firstIndex(of: selected) {
            didSelectTab?(index, selected.cyl_tabBarItemIdentifier ?? "")
        }
    }

    /**
     * [EN] The folded tabs in the "More" sheet, as a plain list: the host views do not reorder yet. A chosen tab is reported
     *      through `didSelectTab` with its index in the configuration's tabs, as a tap on the bar is.
     * [CN] 在「更多」面板中以普通列表列出折叠的 Tab：宿主视图暂不支持排序。选中后以它在配置 Tab 中的下标通过 `didSelectTab` 上报，与点击栏上的
     *      Tab 相同。
     */
    private func presentFoldedTabs(of controller: CYLTabBarController) {
        controller.cylMoreSheetState.reorderingEnabled = false
        controller.cylPresentMoreSheet { [weak self, weak controller] page in
            guard let controller else { return }
            self?.reportFoldedTab(page, of: controller)
        }
    }

    private func reportFoldedTab(_ page: UIViewController, of controller: CYLTabBarController) {
        guard let index = CYLTabBarHostSupport.pages(of: controller).firstIndex(of: page) else { return }
        didSelectTab?(index, page.cyl_tabBarItemIdentifier ?? "")
    }

    /**
     * [EN] The tabs are reported by `-tabBarController:didSelectControl:`; here only the plus button's own page: index -1 and
     *      the plus button's identifier.
     * [CN] Tab 由 `-tabBarController:didSelectControl:` 上报；这里只处理 PlusButton 自己的页面：下标 -1 与 PlusButton 的标识。
     */
    @objc(tabBarController:didSelectViewController:)
    func cylTabBarController(_: UITabBarController, didSelectViewController viewController: UIViewController) {
        guard let controller = self.tabBarController,
              viewController === CYLPlusButton.plusChildViewController(forTabBarContext: controller.context) else {
            return
        }
        // [EN] The configured identifier (or page ID) first: without one the plus button's identifier is its run-time class name.
        // [CN] 先用配置的标识（或页面 ID）：没有时 PlusButton 的标识是其运行时类名。
        let identifier = plusButtonIdentifier.isEmpty ? CYLPlusButton(forTabBarContext: controller.context)?.cyl_tabBarItemIdentifier : plusButtonIdentifier
        didSelectTab?(-1, identifier ?? "")
    }
}
