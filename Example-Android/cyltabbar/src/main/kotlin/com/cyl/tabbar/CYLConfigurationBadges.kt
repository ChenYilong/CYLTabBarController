//
//  CYLConfigurationBadges.kt
//  cyltabbar
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

package com.cyl.tabbar

import android.view.View

/**
 * [EN] Badges that come from a configuration (docs/Configuration-File.md, "Badges in a configuration"), and the one place in the core
 *      that shows a badge style map on a view: the tab bar host view's `badgeValues` / `badgeAttributes` and the configuration's
 *      `CYLTabBarItemBadgeValue` / `CYLTabBarItemBadgeAttributes` both go through [show].
 * [CN] 来自配置的角标（docs/Configuration-File.md，“配置中的角标”），以及核心层中唯一把角标样式 map 显示到视图上的地方：TabBar 宿主视图的
 *      `badgeValues` / `badgeAttributes` 与配置的 `CYLTabBarItemBadgeValue` / `CYLTabBarItemBadgeAttributes` 都经过 [show]。
 */
internal object CYLConfigurationBadges {

    /**
     * [EN] The text of a badge value: a string as it is, a whole number without ".0" (5 and 5.0 -> "5"), anything else "".
     * [CN] 角标值的文字：字符串原样使用，整数不带 ".0"（5 与 5.0 -> "5"），其他为 ""。
     */
    fun text(value: Any?): String = when (value) {
        is String -> value
        is Number -> {
            val number = value.toDouble()
            if (number.isFinite() && number == Math.floor(number) && kotlin.math.abs(number) < 1e15) number.toLong().toString() else value.toString()
        }
        else -> ""
    }

    /**
     * [EN] The badge style of a tab or plus button map: its `CYLTabBarItemBadgeAttributes` with `CYLTabBarItemBadgeValue` as `value`
     *      (the value wins, so a Remote Config edit of the value keeps the style). null when the map sets neither key.
     * [CN] Tab 或 PlusButton map 的角标样式：其 `CYLTabBarItemBadgeAttributes`，并以 `CYLTabBarItemBadgeValue` 作为 `value`（值优先，
     *      所以 Remote Config 只改值时保留样式）。两个键都没有时为 null。
     */
    fun style(attributes: Map<String, Any?>?): Map<String, Any?>? {
        if (attributes == null) return null
        val hasValue = attributes.containsKey(CYLConstants.CYLTabBarItemBadgeValue) && attributes[CYLConstants.CYLTabBarItemBadgeValue] != null
        val map = attributeMap(attributes[CYLConstants.CYLTabBarItemBadgeAttributes])
        if (!hasValue && map == null) return null
        val style = LinkedHashMap<String, Any?>()
        map?.forEach { (key, value) -> if (key is String) style[key] = value }
        if (hasValue) style[CYLBadgeAttributeKey.VALUE] = text(attributes[CYLConstants.CYLTabBarItemBadgeValue])
        else style[CYLBadgeAttributeKey.VALUE] = text(style[CYLBadgeAttributeKey.VALUE])
        return style
    }

    private val colorKeys = setOf<Any?>(CYLBadgeAttributeKey.COLOR, CYLBadgeAttributeKey.TEXT_COLOR, CYLBadgeAttributeKey.BORDER_COLOR)

    /** [EN] The badge attributes in `value` without their color keys. [CN] `value` 中的角标属性，去掉颜色键。 */
    fun withoutColors(value: Any?): Map<Any?, Any?> = attributeMap(value)?.entries
        ?.filterNot { it.key in colorKeys }?.associate { it.key to it.value }.orEmpty()

    /**
     * [EN] `CYLTabBarItemBadgeAttributes` as a dictionary. Protocol Buffers text format writes a map as entries (`{key: "color" value: "#…"}`), one
     *      entry as one {key, value} dictionary and several as a list of them; both become the dictionary they stand for.
     * [CN] 把 `CYLTabBarItemBadgeAttributes` 转为字典。Protocol Buffers 文本格式把 map 写成条目（`{key: "color" value: "#…"}`），一个条目为一个 {key, value}
     *      字典，多个为它们的列表；两者都转为其表示的字典。
     */
    private fun attributeMap(value: Any?): Map<*, *>? = when (value) {
        is Map<*, *> -> if (value.size == 2 && value.containsKey("key") && value.containsKey("value")) mapOf(value["key"] to value["value"]) else value
        is List<*> -> if (value.isNotEmpty() && value.all { it is Map<*, *> && it.containsKey("key") }) value.associate { (it as Map<*, *>)["key"] to it["value"] } else null
        else -> null
    }

    /**
     * [EN] The style a skin gives every tab's badge: `CYLTabBarItemBadgePositionAdjustment` as `centerOffset`; empty when the skin does not set it.
     *      Never a color: the CYLBadge has its own colors, set only through its own API, so `CYLTabBarItemBadgeBackgroundColor` is accepted and ignored.
     * [CN] 皮肤给所有 Tab 角标的样式：`CYLTabBarItemBadgePositionAdjustment` 作为 `centerOffset`；皮肤没有设置时为空。
     *      从不包含颜色：CYLBadge 有自己的颜色，只能通过它自己的 API 设置，因此 `CYLTabBarItemBadgeBackgroundColor` 被接受但忽略。
     */
    fun themeStyle(values: (String) -> Any?): Map<String, Any?> {
        val style = LinkedHashMap<String, Any?>()
        values(CYLConstants.CYLTabBarItemBadgePositionAdjustment)?.let { style[CYLBadgeAttributeKey.CENTER_OFFSET] = it }
        return style
    }

    /**
     * [EN] The animation named by `CYLTabBarControllerBadgeAnimationType` (a name in any letter case, or its number); null when missing or unknown.
     * [CN] `CYLTabBarControllerBadgeAnimationType` 指定的动画（任意大小写的名称或其编号）；缺省或无法识别时为 null。
     */
    fun animationType(value: Any?): CYLEnums.CYLBadgeAnimationType? {
        if (value == null) return null
        val type = CYLBadgeAttributeKey.animationType(mapOf(CYLBadgeAttributeKey.ANIMATION to value))
        val isNone = (value as? String)?.trim()?.equals("none", ignoreCase = true) == true || (value as? Number)?.toInt() == CYLEnums.CYLBadgeAnimationType.None.rawValue
        return if (type == CYLEnums.CYLBadgeAnimationType.None && !isNone) null else type
    }

    /**
     * [EN] A style change applies at the next show: a badge on screen is shown again with its value and animation, so it takes the new look now.
     * [CN] 样式修改在下次显示时生效：屏幕上的角标以其值与动画重新显示，从而立即采用新外观。
     */
    fun restyleShownBadge(view: View) {
        val state = view.cylBadgeState
        val value = state.value ?: return
        if (view.cylIsShowBadge()) view.cylShowBadgeValue(value, state.animationType)
    }

    /**
     * [EN] The style keys a host view gave each view. [CN] 宿主视图给每个视图应用过的样式键。
     */
    private val appliedKeys = java.util.WeakHashMap<View, Set<String>>()

    /**
     * [EN] A rebuilt button takes its badge style over, and with it the keys that style was given with. [CN] 重建的按钮接手角标样式，同时接手应用过的样式键。
     */
    fun carryAppliedKeys(from: View, to: View) {
        appliedKeys[from]?.let { appliedKeys[to] = it }
    }

    /**
     * [EN] Shows the badge `style` describes on `target` (a tab button or the plus button), its look first. With `remembers` the style keys
     *      given to each view are kept, so a key the new style lacks goes back to its default: what `defaults` gives for it, else the badge's.
     * [CN] 在 `target`（Tab 按钮或 PlusButton）上显示 `style` 描述的角标，先设置外观。`remembers` 为 true 时记录每个视图已应用的样式键，新样式中没有的键恢复默认值：`defaults` 给出的值，否则为角标的默认值。
     */
    fun show(target: View, style: Map<String, Any?>, fallback: CYLEnums.CYLBadgeAnimationType, remembers: Boolean = false,
             defaults: (Set<String>) -> Map<String, Any?> = { emptyMap() }) {
        val value = text(style[CYLBadgeAttributeKey.VALUE])
        if (remembers) {
            val keys = style.filterValues { it != null }.keys.toSet()
            val removed = appliedKeys[target].orEmpty() - keys
            if (removed.isNotEmpty()) {
                target.cylResetBadgeAttributes(removed)
                defaults(removed).takeIf { it.isNotEmpty() }?.let { target.cylApplyBadgeAttributes(it) }
            }
            appliedKeys[target] = keys
        }
        // [EN] The one parser of `:cylbadge` (S7): colors, radius, offset, font, border and the rest. [CN] `:cylbadge` 唯一的解析函数（S7）：颜色、半径、偏移、字体、边框等。
        target.cylApplyBadgeAttributes(style)
        val animation = if (style[CYLBadgeAttributeKey.ANIMATION] != null) CYLBadgeAttributeKey.animationType(style) else fallback
        when (value) {
            "" -> target.cylClearBadge()
            // [EN] A dot animates only with an animation of its own, as on iOS. [CN] 红点仅在自身指定动画时播放，与 iOS 相同。
            "dot" -> if (style[CYLBadgeAttributeKey.ANIMATION] == null) target.cylShowBadge() else target.cylShowBadgeValue("", animation)
            else -> target.cylShowBadgeValue(value, animation)
        }
    }
}
