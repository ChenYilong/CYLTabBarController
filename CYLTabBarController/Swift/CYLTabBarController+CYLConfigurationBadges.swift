//
//  CYLTabBarController+CYLConfigurationBadges.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//
//  [EN] Badges from a configuration (docs/Configuration-File.md, "Setting badges at initialization", rules (1)-(7)): the iOS twin of
//       Android's CYLConfigurationBadges.kt. One merged style per kept tab (and the plus button) is shown through the badge path the
//       host view uses (`CYLTabBarHostSupport.showBadge`), once the tab buttons exist; no drawing code of its own.
//  [CN] 配置中的角标（docs/Configuration-File.md「初始化时指定角标」规则 (1)-(7)）：Android CYLConfigurationBadges.kt 的 iOS 对应实现。每个保留的
//       Tab（以及 PlusButton）合并为一个样式，在 Tab 按钮创建后通过宿主视图使用的角标路径（`CYLTabBarHostSupport.showBadge`）显示；没有自己的绘制代码。
//

import UIKit

#if canImport(CYLBadge)
import CYLBadge
#endif
#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif

/**
 * [EN] Pure helpers: values from a file, and the merge of rule (1). [CN] 纯函数：文件中的值，以及规则 (1) 的合并。
 */
enum CYLConfigurationBadges {

    /// [EN] The keys of a badge on an item or in the plus button. [CN] item 或 PlusButton 中角标的键。
    static let itemKeys = [cylTabBarItemBadgeValue, cylTabBarItemBadgeAttributes]

    /**
     * [EN] A badge value as text (rule 2): a string as it is, a number without a fraction when it has none (`5.0` → `"5"`);
     *      nil, with a warning, for anything else.
     * [CN] 角标值转为文字（规则 2）：字符串原样，数字没有小数部分时不带小数（`5.0` → `"5"`）；其他值为 nil 并给出警告。
     */
    static func text(_ value: Any?, key: String) -> String? {
        guard let value, !(value is NSNull) else { return nil }
        if let string = value as? String { return string }
        if let number = value as? NSNumber, !(number === kCFBooleanTrue || number === kCFBooleanFalse) {
            let double = number.doubleValue
            if double.isFinite, double == double.rounded(), abs(double) < 1e15 {
                return String(Int64(double))
            }
            return number.stringValue
        }
        CYLConfigurationValues.logInvalid(key, value)
        return nil
    }

    /**
     * [EN] A badge style dictionary (Protobuf map entries become a dictionary); nil, with a warning, for anything else.
     * [CN] 角标样式字典（Protobuf 的 map 条目转为字典）；其他值为 nil 并给出警告。
     */
    static func attributes(_ value: Any?, key: String) -> [String: Any]? {
        guard let value, !(value is NSNull) else { return nil }
        if let dictionary = CYLConfigurationValues.dictionaryFromMapEntries(value) as? [String: Any] {
            return dictionary
        }
        CYLConfigurationValues.logInvalid(key, value)
        return nil
    }

    /**
     * [EN] Normalizes the two badge keys of `item` in place. [CN] 原地规范化 `item` 中的两个角标键。
     */
    static func normalize(_ item: inout [String: Any]) {
        if item[cylTabBarItemBadgeValue] != nil {
            item[cylTabBarItemBadgeValue] = text(item[cylTabBarItemBadgeValue], key: cylTabBarItemBadgeValue)
        }
        if item[cylTabBarItemBadgeAttributes] != nil {
            item[cylTabBarItemBadgeAttributes] = attributes(item[cylTabBarItemBadgeAttributes], key: cylTabBarItemBadgeAttributes)
        }
    }

    /**
     * [EN] The style to show for `item` (rule 1): its attributes, with a present `CYLTabBarItemBadgeValue` in place of their
     *      `value`; nil when the item has no badge key.
     * [CN] `item` 要显示的样式（规则 1）：它的样式字典，存在 `CYLTabBarItemBadgeValue` 时替换其中的 `value`；item 没有角标键时为 nil。
     */
    static func style(of item: [String: Any]) -> [String: Any]? {
        let value = item[cylTabBarItemBadgeValue] as? String
        let attributes = item[cylTabBarItemBadgeAttributes] as? [String: Any]
        guard value != nil || attributes != nil else { return nil }
        var style = attributes ?? [:]
        if let value {
            style[CYLBadgeAttributeKey.value] = value
        } else if let own = style[CYLBadgeAttributeKey.value] {
            style[CYLBadgeAttributeKey.value] = text(own, key: cylTabBarItemBadgeAttributes) ?? ""
        }
        return style
    }

    /**
     * [EN] The look of every tab's badge from a skin (or the top level): its color and offset, under a tab's own ones.
     * [CN] 皮肤（或顶层）给出的所有 Tab 角标的外观：颜色与偏移，位于 Tab 自身设置之下。
     */
    static func look(color: Any?, offset: Any?) -> [String: Any] {
        var look: [String: Any] = [:]
        if let color, !(color is NSNull) { look[CYLBadgeAttributeKey.color] = color }
        if let offset, !(offset is NSNull) {
            if let text = offset as? String, !text.hasPrefix("{") {
                CYLConfigurationValues.logInvalid(cylTabBarItemBadgePositionAdjustment, offset)
            } else {
                look[CYLBadgeAttributeKey.centerOffset] = offset
            }
        }
        return look
    }
}

private let cylConfigurationBadgeStyleKey = CYLUtilsKeys.key("cyl_configurationBadgeStyle")
private let cylConfigurationBadgeLookKey = CYLUtilsKeys.key("cyl_configurationBadgeTopLevelLook")
private let cylConfigurationBadgeAnimationKey = CYLUtilsKeys.key("cyl_configurationBadgeAnimationType")

extension CYLTabBarController {

    /**
     * [EN] Called at the end of `-initWithConfiguration:`: remembers each kept tab's badge style on its page (rule 3: by item, after
     *      the left-out tabs were removed), and shows the badges once the tab buttons exist (rule 4), once (rule 5).
     * [CN] 在 `-initWithConfiguration:` 末尾调用：把每个保留的 Tab 的角标样式记录在其页面上（规则 3：按 item，在移除被排除的 Tab 之后），
     *      并在 Tab 按钮创建后显示角标（规则 4），只显示一次（规则 5）。
     */
    func cylApplyConfigurationBadges(_ normalized: [String: Any], items: [[String: Any]], pages: [UIViewController], plusButtonAttributes: [String: Any]?) {
        let animation = normalized[cylTabBarControllerBadgeAnimationType] as? NSNumber
        objc_setAssociatedObject(self, cylConfigurationBadgeAnimationKey, animation, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        let topLevelLook = CYLConfigurationBadges.look(color: normalized[cylTabBarItemBadgeBackgroundColor],
                                                       offset: normalized[cylTabBarItemBadgePositionAdjustment])
        objc_setAssociatedObject(self, cylConfigurationBadgeLookKey, topLevelLook.isEmpty ? nil : topLevelLook, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        // [EN] `pages` line up with `items` (both without the left-out tabs); the plus button's own page joins `viewControllers` later.
        // [CN] `pages` 与 `items` 一一对应（都不含被排除的 Tab）；PlusButton 自己的页面之后才加入 `viewControllers`。
        var styles: [(UIViewController, [String: Any])] = []
        for (index, page) in pages.enumerated() where index < items.count {
            if let style = CYLConfigurationBadges.style(of: items[index]) {
                objc_setAssociatedObject(page, cylConfigurationBadgeStyleKey, style as NSDictionary, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                styles.append((page, style))
            }
        }
        let plusStyle = plusButtonAttributes.flatMap { CYLConfigurationBadges.style(of: $0) }
        guard !styles.isEmpty || plusStyle != nil || !topLevelLook.isEmpty else { return }
        perform(whenTabBarItemsReady: { tabBarController in
            for (page, style) in styles where (tabBarController.viewControllers ?? []).contains(where: { $0 === page }) {
                tabBarController.cylShowConfigurationBadge(style, on: page)
            }
            if let plusStyle, let plusButton = CYLPlusButton(forTabBarContext: tabBarController.context) {
                tabBarController.cylShowConfigurationBadge(plusStyle, on: plusButton)
            }
        })
    }

    /**
     * [EN] `-updateTabBarItemAtIndex:attributes:` with a badge key shows it on that tab (and remembers it as the tab's own style for
     *      a later skin switch). Without a badge key nothing happens.
     * [CN] 带角标键的 `-updateTabBarItemAtIndex:attributes:` 在该 Tab 上显示角标（并记录为该 Tab 自己的样式，供之后换肤使用）。没有角标键时不做任何事。
     */
    func cylShowUpdatedBadge(at index: Int, attributes: [String: Any]) {
        guard CYLConfigurationBadges.itemKeys.contains(where: { attributes[$0] != nil }),
              let pages = viewControllers, index >= 0, index < pages.count else { return }
        var item = attributes
        CYLConfigurationBadges.normalize(&item)
        guard let style = CYLConfigurationBadges.style(of: item) else { return }
        let page = pages[index]
        objc_setAssociatedObject(page, cylConfigurationBadgeStyleKey, style as NSDictionary, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        perform(whenTabBarItemsReady: { tabBarController in
            tabBarController.cylShowConfigurationBadge(style, on: page)
        })
    }

    /// [EN] The bar's animation for text badges. [CN] TabBar 的文字角标动画。
    private var cylConfigurationBadgeAnimationType: CYLBadgeAnimationType {
        let number = objc_getAssociatedObject(self, cylConfigurationBadgeAnimationKey) as? NSNumber
        return number.flatMap { CYLBadgeAnimationType(rawValue: $0.uintValue) } ?? .none
    }

    /**
     * [EN] The skin's look (the current configuration skin), else the configuration's top level. [CN] 皮肤的外观（当前配置皮肤），否则为配置顶层的外观。
     */
    private func cylConfigurationBadgeLook() -> [String: Any] {
        if let theme = cylThemeManager().currentTheme as? CYLTabBarConfigurationTheme {
            let look = CYLConfigurationBadges.look(color: theme.value(forName: cylTabBarItemBadgeBackgroundColor),
                                                   offset: theme.value(forName: cylTabBarItemBadgePositionAdjustment))
            if !look.isEmpty { return look }
        }
        return objc_getAssociatedObject(self, cylConfigurationBadgeLookKey) as? [String: Any] ?? [:]
    }

    /**
     * [EN] Shows a style on a page or the plus button, under the skin's look. A page under "More" has no tab button: the badge goes
     *      on its item, which the More list shows (rule 6).
     * [CN] 在页面或 PlusButton 上显示样式，位于皮肤外观之下。"More" 中的页面没有 Tab 按钮：角标写到它的 item 上，More 列表会显示（规则 6）。
     */
    func cylShowConfigurationBadge(_ style: [String: Any], on target: CYLBadgeProtocol) {
        var merged = cylConfigurationBadgeLook()
        merged.merge(style) { $1 }
        if let page = target as? UIViewController, cylIsUnderMore(page) {
            let text = merged[CYLBadgeAttributeKey.value] as? String ?? ""
            // [EN] "" is no badge, "dot" is the item's empty badge (a dot), anything else is the text. [CN] "" 为无角标，"dot" 为 item 的空角标（红点），其他为文字。
            if text.isEmpty {
                page.tabBarItem.badgeValue = nil
            } else if text == "dot" {
                page.tabBarItem.badgeValue = ""
            } else {
                page.tabBarItem.badgeValue = text
            }
            return
        }
        CYLTabBarHostSupport.showBadge(on: target, merged, animationType: cylConfigurationBadgeAnimationType)
    }

    /// [EN] A page whose tab sits in the More list. [CN] Tab 位于 More 列表中的页面。
    private func cylIsUnderMore(_ page: UIViewController) -> Bool {
        guard let pages = viewControllers, pages.count > 5, let index = pages.firstIndex(where: { $0 === page }) else { return false }
        // [EN] UIKit decides how many tabs fit (five on an iPhone, more in a regular width): a page whose item is on the bar is not
        //      under More. Before the bar has its items, the iPhone rule answers. [CN] 由 UIKit 决定能放下多少个 Tab（iPhone 为 5 个，
        //      常规宽度下更多）：条目在栏上的页面不在 More 之下。栏还没有条目时使用 iPhone 的规则。
        if let items = tabBar.items, !items.isEmpty {
            return !items.contains(where: { $0 === page.tabBarItem })
        }
        return index >= 4
    }

    /**
     * [EN] After a skin switch: the look again on every tab badge the file gave, never its value (rule 5). A tab's own color and
     *      offset stay.
     * [CN] 换肤之后：对文件给出的每个 Tab 角标重新应用外观，从不恢复其值（规则 5）。Tab 自身的颜色与偏移保持不变。
     */
    func cylRestyleConfigurationBadges() {
        let look = cylConfigurationBadgeLook()
        guard !look.isEmpty || objc_getAssociatedObject(self, cylConfigurationBadgeLookKey) != nil else { return }
        perform(whenTabBarItemsReady: { tabBarController in
            for page in tabBarController.viewControllers ?? [] {
                guard let own = objc_getAssociatedObject(page, cylConfigurationBadgeStyleKey) as? [String: Any],
                      let host = CYLTabBarHostSupport.badgeView(of: page) else { continue }
                var restyle = look
                for key in [CYLBadgeAttributeKey.color, CYLBadgeAttributeKey.centerOffset] where own[key] != nil {
                    restyle[key] = own[key]
                }
                host.cylApplyBadgeAttributes(restyle)
            }
        })
    }
}

