//
//  CYLDemoScrollTabsController.swift
//  CYLTabBarController demo
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import CYLTabBarController

/**
 [EN] Demo: tabs that scroll sideways and page swipes (docs/Tab-Bar-Scroll.md). Eight tabs and a raised plus button with its
      own page, set up in code and in the FlatDesign style on purpose: only the library's own bar scrolls.
 [CN] 示例：可横向滚动的 Tab 与页面滑动切换（docs/Tab-Bar-Scroll.md）。8 个 Tab 和一个带页面的凸起加号按钮，有意用代码配置并使用扁平样式：
      只有库自绘的栏可以滚动。
 */
final class CYLDemoScrollTabsController: NSObject {

    @objc static func makeTabBarController() -> UIViewController {
        let icons = ["house", "star", "heart", "bell", "bookmark", "clock", "flag", "person"]
        let plusPage = "scroll-demo-plus"
        var pages: [String: UIViewController] = [plusPage: page(title: "+")]
        let items: [[String: Any]] = icons.enumerated().map { index, icon in
            let name = "scroll-demo-\(index)"
            let title = String(format: cylDemoLocalizedString("页面 %ld"), index + 1)
            pages[name] = page(title: title)
            return [cylTabBarItemTitle: title, cylTabBarItemImage: UIImage(systemName: icon) ?? UIImage(), cylTabBarItemPageIdentifier: name,
                    cylTabBarItemIdentifier: name]
        }
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { name, _ in pages[name] }
        let plusImage = UIImage(systemName: "plus.circle.fill",
                                withConfiguration: UIImage.SymbolConfiguration(pointSize: 34)) ?? UIImage()
        let controller = CYLTabBarController(configuration: [
            cylTabBarControllerContext: "cyl-demo-scroll-tabs",
            cylTabBarControllerStyleType: CYLTabBarStyleType.flatDesign.rawValue,
            cylTabBarControllerScrollMode: "scrollable",
            cylTabBarControllerSwipeToSwitchTab: true,
            cylTabBarControllerTabBarItemsAttributes: items,
            cylTabBarControllerPageResolver: resolver,
            cylTabBarControllerPageLookupOrder: [cylTabBarPageSourceResolver],
            cylTabBarControllerPlusButton: [
                cylTabBarItemTitle: cylDemoLocalizedString("发布"),
                cylTabBarItemImage: plusImage,
                cylTabBarItemPageIdentifier: plusPage,
                cylPlusButtonCenterYOffset: -12
            ] as [String: Any]
        ])
        controller.hidesBottomBarWhenPushed = true
        return controller
    }

    private static func page(title: String) -> UIViewController {
        let page = UIViewController()
        let background = CYLDemoGradientView(frame: page.view.bounds)
        background.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        page.view.addSubview(background)
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: .largeTitle)
        label.adjustsFontForContentSizeCategory = true
        label.translatesAutoresizingMaskIntoConstraints = false
        page.view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: page.view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: page.view.centerYAnchor)
        ])
        return page
    }
}
