//
//  TabBarCommon.swift
//  HealthyHome
//
//  Created by apple on 2020/2/14.
//  Copyright © 2020 apple. All rights reserved.
//

import UIKit
import CYLTabBarController

class TabBarCommon: NSObject {
    
    /// MARK: 切换跳转主界面
    /// Replaces `window.rootViewController` with a new tab bar controller (#488: the old one is then deallocated; in
    /// DEBUG, `cyl_setRootViewControllerProvider` logs a warning if it is not).
    /// 用新的 TabBarController 替换 `window.rootViewController`（#488：旧的随后会释放；DEBUG 下未释放时会打印警告）。
    class func tabBarSelectIndex(_ selectIndex: Int) {
        CYLPlusButtonSubclass.register()
        // Rebuilt after a language change too, so every text shows in the new language.
        UIApplication.shared.delegate?.window??.cylSetRootViewControllerProvider {
            let tabBarController = makeRootTabBarController()
            #if !CYL_DEMO_PAG
            tabBarController.tabBarStyleType = .liquidGlass
            #endif
            tabBarController.selectedIndex = selectIndex
            return tabBarController
        }
    }
    
    /// [CN] MARK: 切换跳转主界面 操作其他事件
    /// [EN] MARK: Switch to the main screen and handle other events
    class func completionhandler(_ selectIndex: Int, _ completion: (() -> Void)? = nil) {
        tabBarSelectIndex(selectIndex)
        completion?()
    }
    
    /// [CN] MARK: 进入APP
    /// [EN] MARK: Enter the app
    class func enterApp(_ completion: (() -> Void)? = nil) {
        setUpRootTabBarController()
        completion?()
    }
    
    /// [CN] MARK: 创建根视图
    /// [EN] MARK: Create the root view
    class func setUpRootTabBarController() {
        CYLPlusButtonSubclass.register()
        // Rebuilt after a language change, so every text shows in the new language.
        UIApplication.shared.delegate?.window??.cylSetRootViewControllerProvider {
            makeRootTabBarController()
        }
        #if CYL_DEMO_PAG
        // [EN] The navigation bar button of the settings list rebuilds the tab bar in the other style.
        // [CN] 设置列表的导航栏按钮以另一种样式重建 TabBar。
        CYLDemoTabBarStyle.rebuildRootViewController = {
            setUpRootTabBarController()
        }
        #endif
    }

    /// [EN] Example-PAG (`CYL_DEMO_PAG`) builds the style chosen in its settings list (`CYLDemoTabBarStyle`).
    /// [CN] Example-PAG（`CYL_DEMO_PAG`）使用其设置列表中选择的样式（`CYLDemoTabBarStyle`）。
    private class func makeRootTabBarController() -> RootTabBarController {
        #if CYL_DEMO_PAG
        return RootTabBarController(viewControllers: viewControllers(), tabBarItemsAttributes: tabBarItemsAttributesForController(), styleType: CYLDemoTabBarStyle.styleType, context: nil)
        #else
        return RootTabBarController(viewControllers: viewControllers(), tabBarItemsAttributes: tabBarItemsAttributesForController())
        #endif
    }
    
    // [CN] MARK:主界面
    // [EN] MARK: Main screen
    class func viewControllers() -> [RootNavigationController] {

        let home = RootNavigationController(rootViewController: HomeVC())
        let healthy = RootNavigationController(rootViewController: HealthyVC())
        let friends = RootNavigationController(rootViewController: FriendsVC())
        let me = RootNavigationController(rootViewController: MeVC())
        
        let viewControllers = [home, healthy, friends, me]

        return viewControllers
    }
        
    
    class func tabBarItemsAttributesForController() -> [[AnyHashable: Any]] {
            
        let tabBarItemHome = [cylTabBarItemTitle: cylDemoLocalizedString("首页"),
                              cylTabBarItemImage: "Home",
                              cylTabBarItemSelectedImage: "HomeSelected"]
        
        // Dark Mode (#620): "Home" also loads Home_dark (naming convention), this tab names its dark image, "Me" has its
        // own Dark appearance. 深色模式：见 README「适配深色模式」。
        let tabBarItemHealthy = [cylTabBarItemTitle: cylDemoLocalizedString("健康"),
                              cylTabBarItemImage: "Message",
                              cylTabBarItemDarkImage: "Message_night",
                              cylTabBarItemSelectedImage: "MessageSelected"]

        let tabBarItemFriends = [cylTabBarItemTitle: cylDemoLocalizedString("朋友圈"),
                              cylTabBarItemImage: "lianxiren",
                              cylTabBarItemSelectedImage: "lianxirenSelected"]
        
        let tabBarItemMe = [cylTabBarItemTitle: cylDemoLocalizedString("我的"),
                              cylTabBarItemImage: "Me",
                              cylTabBarItemSelectedImage: "MeSelected"]

        let tabBarItemsAttributes = [tabBarItemHome, tabBarItemHealthy, tabBarItemFriends, tabBarItemMe]
        #if CYL_DEMO_PAG
        // [EN] #604: PAG animations (Tencent libpag) instead of Lottie, with the `CYLTabBarController/PAG` subspec. Each name is
        //      "<name>.pag" in the main bundle (Example-Shared/PAGResources/tab-icons, fetched by scripts/fetch-animation-resources.py); "<name>_dark.pag" would be its Dark Mode version.
        //      Without the subspec the PAG keys are ignored and the images show.
        // [CN] #604：使用 PAG 动画（腾讯 libpag）代替 Lottie，需引入 `CYLTabBarController/PAG` 子库。每个名称对应 main bundle 中的
        //      「<名称>.pag」（Example-Shared/PAGResources/tab-icons，由 scripts/fetch-animation-resources.py 下载）；「<名称>_dark.pag」为其深色模式版本。未引入子库时忽略 PAG key，显示图片。
        // [EN] #477: each tab takes its own file through `CYLTabBarItemAttributesAddingAnimationFile()` ("<name>.pag": PAG,
        //      "<name>.json": Lottie, or the file type of any library added later); "" would leave a tab with its images.
        //      A tab icon's first frame shows until it is selected, so these files start with the icon visible.
        // [CN] #477：每个 Tab 通过 `CYLTabBarItemAttributesAddingAnimationFile()` 使用自己的文件（「名称.pag」为 PAG，
        //      「名称.json」为 Lottie，或以后新增动画库的文件类型）；"" 表示该 Tab 保持图片。
        //      选中之前显示动画的第一帧，因此这些文件的第一帧就能看到图标。
        let animationFiles = ["tab_home.pag", "tab_health.pag", "tab_moments.pag", "tab_me.pag"]
        // [EN] `-CYLDemoAnimationTint YES`: the `tint` option, which PAG (no tint API) gets as a color layer composited over its
        //      view: tab 1 in its title's colors ("title"), tab 2 in a fixed color with a Dark Mode one ("#1C1C1E" /
        //      `darkTint` "#FFFFFF").
        // [CN] `-CYLDemoAnimationTint YES`：`tint` 选项，PAG（没有着色 API）通过合成在其视图上方的颜色图层实现：第 1 个 Tab 使用标题颜色（"title"），
        //      第 2 个 Tab 使用固定颜色及其深色模式颜色（"#1C1C1E" / `darkTint` "#FFFFFF"）。
        let tints: [[CYLTabBarAnimationOption: String]] = UserDefaults.standard.bool(forKey: "CYLDemoAnimationTint")
            ? [[.tint: "title"], [.tint: "#1C1C1E", .darkTint: "#FFFFFF"]] : []
        return zip(tabBarItemsAttributes, animationFiles).enumerated().map { index, pair in
            let (attributes, fileName) = pair
            var item = CYLTabBarItemAttributesAddingAnimationFile(attributes, fileName, nil)
            if index < tints.count, let path = item[cylTabBarAnimationFilePath] as? String {
                item[cylTabBarAnimationFilePath] = nil
                item[cylTabBarAnimationDarkFilePath] = nil
                item[cylTabBarAnimationURL] = CYLTabBarAnimationURLWithOptions(URL(fileURLWithPath: path), tints[index])
            }
            // [EN] The generic size key, for any animation library: `CYLTabBarAnimationSize` (only for the animated tabs).
            // [CN] 通用的尺寸 key，适用于任意动画库：`CYLTabBarAnimationSize`（仅用于有动画的 Tab）。
            if item[cylTabBarAnimationFilePath] != nil || item[cylTabBarAnimationURL] != nil {
                item[cylTabBarAnimationSize] = NSValue(cgSize: CGSize(width: 33, height: 33))
            }
            return item
        }
        // #442 (Lottie 4.x): one Lottie file per tab follows Dark Mode, its colors set with Lottie's value providers.
        // Shown in SwiftManager (SPM, Lottie 4.x); this project's Core subspec keeps the images.
        // 每个 Tab 一份 Lottie 文件适配深色模式。SwiftManager（SPM，Lottie 4.x）中显示；本工程只引入 Core 子库，仍显示图片。
        // [EN] Only with Lottie: in a build without it the Lottie keys warn (`CYL_LOTTIE_REQUIRED`) and would be ignored.
        // [CN] 仅在引入 Lottie 时：没有 Lottie 的构建中 Lottie key 会给出警告（`CYL_LOTTIE_REQUIRED`），且不起作用。
        #elseif canImport(Lottie)
        let lottieAttributes = CYLTabBarItemsAttributesAddingLottieFiles(tabBarItemsAttributes, ["green_lottie_tab_home", "green_lottie_tab_discover", "green_lottie_tab_news", "green_lottie_tab_mine"], nil) as? [[AnyHashable: Any]] ?? []
        let darkColors = ["Icon_Shop", "Icon_Discovery", "Icon_Knowledge", "Icon_Mine"].map { layer -> [String: UIColor] in
            // Gray outline of the unselected icon → light gray, pale fill of the selected one → dark green.
            // 未选中的灰色描边 → 浅灰，选中的浅色填充 → 深绿。
            ["\(layer)_Normal.**.Color": UIColor(white: 0.78, alpha: 1),
             "\(layer)_Active_Main.**.Color": UIColor(red: 0.15, green: 0.39, blue: 0.16, alpha: 1)]
        }
        // [EN] `-CYLDemoAnimationTint YES`: the `tint` option, which Lottie 4.x gets through its official API (a
        //      `ColorValueProvider` on "**.Color"): tab 1 in its title's colors ("title"), tab 2 in a fixed color with a Dark
        //      Mode one ("#1C1C1E" / `darkTint` "#FFFFFF"); the other tabs keep their files' colors and `CYLTabBarLottieDarkColors`.
        // [CN] `-CYLDemoAnimationTint YES`：`tint` 选项，Lottie 4.x 通过其官方 API（"**.Color" 上的 `ColorValueProvider`）实现：
        //      第 1 个 Tab 使用标题颜色（"title"），第 2 个 Tab 使用固定颜色及其深色模式颜色（"#1C1C1E" / `darkTint` "#FFFFFF"）；
        //      其余 Tab 保持文件原色与 `CYLTabBarLottieDarkColors`。
        let tints: [[CYLTabBarAnimationOption: String]] = UserDefaults.standard.bool(forKey: "CYLDemoAnimationTint")
            ? [[.tint: "title"], [.tint: "#1C1C1E", .darkTint: "#FFFFFF"]] : []
        return zip(lottieAttributes, darkColors).enumerated().map { index, pair in
            var (item, colors) = pair
            if index < tints.count, let path = item["CYLTabBarLottieFilePath"] as? String {
                item["CYLTabBarLottieFilePath"] = nil
                item["CYLTabBarLottieDarkFilePath"] = nil
                item[cylTabBarAnimationURL] = CYLTabBarAnimationURLWithOptions(URL(fileURLWithPath: path), tints[index])
                colors = [:]
            }
            if !colors.isEmpty {
                item[CYLTabBarLottieDarkColors] = colors
            }
            return item
        }
        #else
        return tabBarItemsAttributes
        #endif
    }

    
}
