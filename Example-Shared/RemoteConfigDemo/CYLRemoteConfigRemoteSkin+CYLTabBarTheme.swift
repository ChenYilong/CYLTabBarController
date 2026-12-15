//
//  CYLRemoteConfigRemoteSkin+CYLTabBarTheme.swift
//
//  [EN] The `CYLTabBarTheme` methods of `CYLRemoteConfigRemoteSkin` (CYLRemoteConfigSkinDemo.swift), in a file of their own. Their names
//       (`cyl_tabBarAppearance(for:)`, `cyl_userInterfaceStyle(for:)`, `cyl_customize(_:)`) are requirements of the library's public
//       protocol, so an app must write them exactly like this. SonarCloud's Swift naming rule (swift:S100) reports every such name, its
//       Swift analyzer has no `// NOSONAR`, and automatic analysis reads no per-rule setting, so only this file is left out of the
//       analysis (.sonarcloud.properties); the rest of the demo stays analyzed. Keep other code out of this file.
//  [CN] `CYLRemoteConfigRemoteSkin`（CYLRemoteConfigSkinDemo.swift）的 `CYLTabBarTheme` 方法，单独放在一个文件中。它们的名称
//       （`cyl_tabBarAppearance(for:)`、`cyl_userInterfaceStyle(for:)`、`cyl_customize(_:)`）是本库公开协议的要求，App 必须原样书写。
//       SonarCloud 的 Swift 命名规则（swift:S100）会报告每一个这样的名称，其 Swift 分析器不支持 `// NOSONAR`，自动分析也不读取按规则的设置，
//       因此只把这个文件排除在分析之外（.sonarcloud.properties）；演示的其余部分仍然分析。不要把其他代码放进这个文件。
//

import CYLTabBarController
import UIKit

extension CYLRemoteConfigRemoteSkin: CYLTabBarTheme {
    /// [EN] On Liquid Glass (outside FlatDesign) the bar color is not drawn and the glass follows the system, so the skin's pale
    ///      titles (made for its dark bar) would vanish on light glass: there only the accent tints the selected tab.
    /// [CN] 液态玻璃下（扁平样式除外）不绘制 TabBar 背景色，玻璃跟随系统，皮肤为深色 TabBar 设计的浅色标题在浅色玻璃上会看不见：
    ///      此时只用 accent 为选中 Tab 着色。
    private func onGlass(_ tabBarController: CYLTabBarController) -> Bool {
        tabBarController.tabBarStyleType != .flatDesign && CYLConstants.isLiquidGlassActive()
    }

    func cyl_tabBarAppearance(for tabBarController: CYLTabBarController) -> UITabBarAppearance? {
        guard let tint else { return nil }
        if onGlass(tabBarController) {
            let appearance = UITabBarAppearance()
            appearance.configureWithDefaultBackground()
            let selected = accent ?? tint
            for item in [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance, appearance.compactInlineLayoutAppearance] {
                item.selected.iconColor = selected
                item.selected.titleTextAttributes = [.foregroundColor: selected]
            }
            return appearance
        }
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        if let bar { appearance.backgroundColor = bar }
        let normal = normal ?? .systemGray
        for item in [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance, appearance.compactInlineLayoutAppearance] {
            item.normal.iconColor = normal
            item.normal.titleTextAttributes = [.foregroundColor: normal]
            item.selected.iconColor = tint
            item.selected.titleTextAttributes = [.foregroundColor: tint]
        }
        return appearance
    }

    func cyl_userInterfaceStyle(for _: CYLTabBarController) -> UIUserInterfaceStyle { style }

    func cyl_customize(_ tabBarController: CYLTabBarController) {
        tabBarController.view.tintColor = onGlass(tabBarController) ? (accent ?? tint) : tint
    }
}
