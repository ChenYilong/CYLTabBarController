//
//  CYLMainRootViewController.swift
//  CYLTabBarController
//
//  Created by chenyilong on 7/3/2026.
//  Copyright © 2026 微博@iOS程序犭袁. All rights reserved.
//

import UIKit
import CYLTabBarController
import CYLUtilsKit // [EN] Swift extensions of CYLUtils. [CN] CYLUtils 的 Swift 扩展方法。

@objc(CYLMainRootViewController)
class CYLMainRootViewController: UINavigationController {

    /*!
     * [EN] The window's root view controller when it is a CYLMainRootViewController, otherwise nil. Use this instead of casting
     *      `CYLGetRootViewController()`, which returns the topmost presented view controller, e.g. a `UIAlertController`.
     * [CN] 窗口的根控制器是 CYLMainRootViewController 时返回它，否则返回 nil。请用它代替对 `CYLGetRootViewController()` 的强转：
     *      后者返回最顶层被 present 的控制器，例如 `UIAlertController`。
     */
    class func current() -> CYLMainRootViewController? {
        cylGetRootWindow()?.rootViewController as? CYLMainRootViewController
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        isNavigationBarHidden = true
        view.backgroundColor = .systemBackground // [EN] Dark Mode. [CN] 适配深色模式。
        // [EN] Scroll hiding self-test (issue #13, scripts/scroll-hide-self-test.sh): `-CYLScrollHideSelfTestFlatDesign YES`
        //      starts on the FlatDesign tab bar, which code can hide on every system (Liquid Glass is minimized by the system).
        // [CN] 滚动隐藏自测（issue #13，scripts/scroll-hide-self-test.sh）：`-CYLScrollHideSelfTestFlatDesign YES` 以扁平样式 TabBar 启动，
        //      在所有系统上都可以用代码隐藏（液态玻璃由系统缩小）。
        // [EN] `-CYLDemoManifestTheme light|dark|christmas`: the tab bar comes from the configuration manifest built into the app
        //      (docs/Configuration-Manifest.md) instead of code.
        // [CN] `-CYLDemoManifestTheme light|dark|christmas`：TabBar 来自 App 内置的配置清单（docs/Configuration-Manifest.md），而不是代码。
        let manifestTheme = UserDefaults.standard.string(forKey: "CYLDemoManifestTheme") ?? ""
        if UserDefaults.standard.bool(forKey: "CYLScrollHideSelfTestFlatDesign") {
            createFlatDesignTabBar()
        } else if !manifestTheme.isEmpty && createManifestTabBar(withTheme: manifestTheme) {
            // [EN] Built from the manifest. [CN] 已由清单创建。
        } else if UserDefaults.standard.bool(forKey: "CYLDemoFlatStyle") {
            // [EN] The user switched to flat; Liquid Glass otherwise. [CN] 用户已切换为扁平；否则为液态玻璃。
            createFlatDesignTabBar()
        } else {
            createLiquidGlassTabBar()
        }
//        createFlatDesignTabBar()
    }

    /// No restriction in code: the orientations set in Xcode (Info.plist) apply. A navigation controller allows all but
    /// upside down by default on iPhone, which would leave one of them out.
    /// 代码中不做限制，以 Xcode 中的设置（Info.plist）为准。导航控制器在 iPhone 上默认不允许倒置竖屏，会漏掉这个方向。
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        .all
    }

    // MARK: createLiquidGlassTabBar

    @discardableResult
    func createLiquidGlassTabBar() -> UITabBarController {
        createLiquidGlassTabBar(withPlusButtonClass: CYLPlusButtonSubclass.self)
    }

    /*!
     * [EN] Replace the tab bar controller by one that shows the plus button of `plusButtonClass` (a `CYLPlusButtonSubclass`
     *      or `CYLSecondPlusButtonSubclass`): its context is that plus button's context. Used by the plus button's
     *      "Switch Style" menu, which switches to the OTHER plus button.
     * [CN] 将当前 TabBarController 替换为显示 `plusButtonClass`（`CYLPlusButtonSubclass` 或 `CYLSecondPlusButtonSubclass`）的 PlusButton 的
     *      TabBarController：它的 context 就是该 PlusButton 的 context。PlusButton 的“切换样式”菜单使用它，并切换到 **另一个** PlusButton。
     */
    @discardableResult
    func createLiquidGlassTabBar(withPlusButtonClass plusButtonClass: AnyClass) -> UITabBarController {
        let tabBarController = Self.newLiquidGlassTabBarController(withPlusButtonClass: plusButtonClass)
        viewControllers = [tabBarController]
        return tabBarController
    }

    /*!
     * [EN] The same, but only creates the tab bar controller, to be pushed from a page (for example a table cell). The
     *      plus button is registered for its own context, and stays registered next to the one of the tab bar
     *      controller you push from. A plus button class serves one tab bar controller at a time: pushing a third level
     *      with a plus button class that is still in use needs another plus button class (another context).
     * [CN] 同上，但只创建 TabBarController，用于从页面（例如 table cell）push。PlusButton 按它自己的 context 注册，并与当前 TabBarController
     *      的 PlusButton 同时保持注册。一个 PlusButton 类同一时间只服务于一个 TabBarController：push 到第三层且使用仍在使用中的 PlusButton 类时，需要另一个 PlusButton 类（另一个 context）。
     */
    class func newLiquidGlassTabBarController(withPlusButtonClass plusButtonClass: AnyClass) -> MainTabBarController {
        // Registers for the plus button class's own context; the plus button of the other class stays registered.
        // 按该 PlusButton 类自己的 context 注册；另一个类的 PlusButton 保持注册。
        guard let plusButtonType = plusButtonClass as? CYLPlusButton.Type else {
            preconditionFailure("Expected a CYLPlusButton subclass")
        }
        plusButtonType.register()
        let tabBarController = MainTabBarController(context: plusButtonType.matchedTabBarContext())
        tabBarController.allowsVerticalBar = true
        return tabBarController
    }

    @discardableResult
    func createNewTabBar(withContext context: String) -> UITabBarController {
        let tabBarController = MainTabBarController(context: context)
//        let tabBarController = CYLFlatDesignMainTabBarController()
        tabBarController.allowsVerticalBar = true
        viewControllers = [tabBarController]
        return tabBarController
    }

    // MARK: createManifestTabBar

    /// [EN] Registers the manifest's pages once. [CN] 清单中的页面只注册一次。
    private static let registerManifestPages: Void = {
        let pages: [String: UIViewController.Type] = [
            "home": CYLHomeViewController.self, "discover": CYLSameCityViewController.self,
            "Messages": CYLMessageViewController.self, "me": CYLMineViewController.self,
            "publish": CYLPlusDemoChildViewController.self,
        ]
        CYLTabBarPageRegistry.shared.register({ pageIdentifier, _ in
            let page = pages[pageIdentifier]?.init() ?? UIViewController()
            return CYLBaseNavigationController(rootViewController: page)
        }, forPageIdentifiers: Array(pages.keys))
    }()

    /*!
     * [EN] A tab bar from a configuration manifest (docs/Configuration-Manifest.md): the manifest, its string tables and
     *      the images of every version and theme are in Example-Shared/Configurations, bundled as "Configurations"; its page
     *      IDs open this example's own pages, registered once. `theme` is one of `themes.list` (light, dark, christmas).
     * [CN] 由配置清单创建 TabBar（docs/Configuration-Manifest.md）：清单、字符串表与各版本、各主题的图片都在 Example-Shared/Configurations 中，
     *      以 "Configurations" 打包；清单中的页面 ID 打开本示例自己的页面，只注册一次。`theme` 为 `themes.list` 之一（light、dark、christmas）。
     */
    private func createManifestTabBar(withTheme theme: String) -> Bool {
        _ = Self.registerManifestPages
        let manifest: CYLTabBarManifest
        let tabBarController: UITabBarController
        do {
            manifest = try CYLTabBarManifest.manifest(withRoute: "bundle:Configurations/Manifests/cyl_tabbar_manifest.json")
            tabBarController = try manifest.tabBarController()
        } catch {
            NSLog("🔴 CYLDemoManifestTheme: %@", error.localizedDescription)
            return false
        }
        // [EN] After the manifest registered its themes. A skin other than the light / dark pair stops following the system
        //      appearance, which would choose light or dark again.
        // [CN] 在清单注册其主题之后。浅色 / 深色以外的皮肤停止跟随系统外观，否则系统会重新选择浅色或深色。
        let themes = manifest.dictionary["themes"] as? [String: Any]
        let managerName = themes?["managerName"] as? String ?? "CYLConfigurationDemo"
        let manager = CYLThemeManagerCenter.themeManager(withName: managerName as NSString)
        if theme != themes?["default"] as? String && theme != themes?["darkMode"] as? String {
            manager.respondsSystemStyleAutomatically = false
            manager.identifierForTrait = nil
        }
        manager.currentThemeIdentifier = theme as NSString
        viewControllers = [tabBarController]
        return true
    }

    // MARK: createFlatDesignTabBar

    @discardableResult
    func createFlatDesignTabBar() -> CYLFlatDesignMainTabBarController {
        createFlatDesignTabBar(withPlusButtonClass: CYLPlusButtonSubclass.self)
    }

    @discardableResult
    func createFlatDesignTabBar(withPlusButtonClass plusButtonClass: AnyClass) -> CYLFlatDesignMainTabBarController {
        let tabBarController = Self.newFlatDesignTabBarController(withPlusButtonClass: plusButtonClass)
        viewControllers = [tabBarController]
        return tabBarController
    }

    class func newFlatDesignTabBarController(withPlusButtonClass plusButtonClass: AnyClass) -> CYLFlatDesignMainTabBarController {
        guard let plusButtonType = plusButtonClass as? CYLPlusButton.Type else {
            preconditionFailure("Expected a CYLPlusButton subclass")
        }
        plusButtonType.register()
        let tabBarController = CYLFlatDesignMainTabBarController(viewControllers: viewControllersForTabBar(),
                                                                 tabBarItemsAttributes: tabBarItemsAttributesForTabBar(),
                                                                 context: plusButtonType.matchedTabBarContext())

        //    let type = CYLTabBarStyleType.default
        //        return self.init(viewControllers: viewControllers,
        //                         tabBarItemsAttributes: tabBarItemsAttributes,
        //                         imageInsets: .zero,
        //                         titlePositionAdjustment: .zero,
        //                         styleType: type,
        //                         context: context)
        tabBarController.tabBarStyleType = .flatDesign
        return tabBarController
    }

    // MARK: other

    private class func viewControllersForTabBar() -> [UIViewController] {
        var viewControllers: [UIViewController] = []
        let tabBarItemsAttributes = tabBarItemsAttributesForTabBar()
        for attributes in tabBarItemsAttributes {
            let vc = CYLFlatDesignTableViewController()
//            vc.title = attributes[cylTabBarItemTitle]
//            vc.title = "\(attributes[cylTabBarItemTitle])（扁平）"

            let nav = UINavigationController(rootViewController: vc)
            //        setupChildViewController(nav,
            //                                 title: titles[i],
            //                             imageName: images[i],
            //                     selectedImageName: selectedImages[i],
            //                        lottieFilePath: lottieFilePaths[i])

            nav.cylGetViewControllerInsteadOfNavigation().title =
                "\(attributes[cylTabBarItemTitle] ?? "")\(cylDemoLocalizedString("（扁平）"))"

            //        if i == 0 {
            //            nav.cyl_tabBarItem.badgeValue = "1"
            //        } else if i == 1 {
            //            nav.cyl_tabBarItem.badgeValue = "11"
            //            nav.cyl_tabBarItem.badgeColor = .systemBlue
            //        } else if i == 2 {
            //            nav.cyl_tabBarItem.imagePositionAdjustment = UIOffset(horizontal: 0, vertical: -12)
            //        } else if i == 3 {
            //            nav.cyl_tabBarItem.badgeValue = "新消息"
            //            nav.cyl_tabBarItem.setBadgeTextAttributes([.foregroundColor: UIColor.green], for: .normal)
            //        } else if i == 4 {
            // [CN] // 设置badgeSize不为CGSizeZero、badgeValue为nil，就变成一个点了
            // [EN] If badgeSize is not CGSizeZero and badgeValue is nil, the badge becomes a dot.
            //            nav.cyl_tabBarItem.badgeValue = nil
            //            nav.cyl_tabBarItem.badgeSize = CGSize(width: 10, height: 10)
            //            nav.cyl_tabBarItem.badgeColor = .systemRed
            //        }
            viewControllers.append(nav)
        }
        return viewControllers
    }

    private class func tabBarItemsAttributesForTabBar() -> [[String: Any]] {
        MainTabBarController.tabBarItemsAttributesForTabBar()
    }
}
