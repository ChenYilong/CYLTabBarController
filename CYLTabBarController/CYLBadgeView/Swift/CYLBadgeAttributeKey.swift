//
//  CYLBadgeAttributeKey.swift
//  CYLBadge
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//
//  [EN] Built and unit-tested on macOS, 2026-11-29 (docs/Animated-Item-Badge.md, steps 13 and API design C).
//  [CN] 已于 2026-11-29 在 macOS 上构建并通过单元测试（docs/Animated-Item-Badge.md，第 13 步与 API 设计 C）。
//

import UIKit

#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif
/**
 [EN] Keys of a badge style dictionary: the same strings as `CYLTabBarHostView.badgeAttributes` (React Native, Flutter),
      plus more. Values are objects or strings (`#RRGGBB` colors, `{x, y}` offsets). One parser,
      `UIView.cylApplyBadgeAttributes(_:)`, serves animated items, `CYLTabBarHostView` and configuration files.
 [CN] 角标样式字典的键：与 `CYLTabBarHostView.badgeAttributes`（React Native、Flutter）相同的字符串，并有更多。值为对象或字符串
      （`#RRGGBB` 颜色、`{x, y}` 偏移）。一个解析器 `UIView.cylApplyBadgeAttributes(_:)` 同时服务动效 item、`CYLTabBarHostView` 与配置文件。
 */
@objc public final class CYLBadgeAttributeKey: NSObject {
    /** [EN] The badge text. [CN] 角标文字。 */
    @objc public static let value = "value"
    /** [EN] Background color. [CN] 背景色。 */
    @objc public static let color = "color"
    /** [EN] One of the 10 `CYLBadgeAnimationType` names, a number, or a `CAAnimation`. [CN] 10 个 `CYLBadgeAnimationType` 名称之一、数字，或 `CAAnimation`。 */
    @objc public static let animation = "animation"
    /** [EN] Radius. [CN] 半径。 */
    @objc public static let radius = "radius"
    /** [EN] Offset from the icon's top-trailing corner. [CN] 相对图标右上角的偏移。 */
    @objc public static let centerOffset = "centerOffset"
    /** [EN] Text color. [CN] 文字颜色。 */
    @objc public static let textColor = "textColor"
    /** [EN] Font (a `UIFont`, or a point size). [CN] 字体（`UIFont` 或字号）。 */
    @objc public static let font = "font"
    /** [EN] Border color. [CN] 边框颜色。 */
    @objc public static let borderColor = "borderColor"
    /** [EN] Border width. [CN] 边框宽度。 */
    @objc public static let borderWidth = "borderWidth"
    /** [EN] The number above which "99+" style text shows. [CN] 超过该数字时显示 "99+" 形式的文字。 */
    @objc public static let maximumNumber = "maximumNumber"
    /** [EN] Whether Reduce Motion stops the animation. [CN] 减弱动态效果时是否停止动画。 */
    @objc public static let respectsReduceMotion = "respectsReduceMotion"
    /** [EN] A text badge's smallest size: `[width, height]`, `"{w, h}"` or an `NSValue`. [CN] 文字角标的最小尺寸：`[宽, 高]`、`"{w, h}"` 或 `NSValue`。 */
    @objc public static let minimumSize = "minimumSize"
    /** [EN] Content insets: `[top, left, bottom, right]`, `"{t, l, b, r}"` or an `NSValue`. [CN] 内边距：`[上, 左, 下, 右]`、`"{t, l, b, r}"` 或 `NSValue`。 */
    @objc public static let contentInsets = "contentInsets"
    /** [EN] What VoiceOver says for the badge; empty: nothing. [CN] VoiceOver 对角标的朗读内容；空字符串：不朗读。 */
    @objc public static let accessibilityDescription = "accessibilityDescription"
}

extension CYLBadgeAnimationType {
    /**
     [EN] A `CYLBadgeAnimationType` from an attribute value: a number, or one of the names `none`, `scale`, `shake`, `bounce`,
          `breathe`, `leftRightOnce`, `rightLeftOnce`, `fadeInOnce`, `rollingOnce`, `scaleOnce` (any letter case). Nil for
          anything else (a `CAAnimation` is handled by the caller).
     [CN] 由属性值得到 `CYLBadgeAnimationType`：数字，或名称 `none`、`scale`、`shake`、`bounce`、`breathe`、`leftRightOnce`、
          `rightLeftOnce`、`fadeInOnce`、`rollingOnce`、`scaleOnce`（不区分大小写）。其他值为 nil（`CAAnimation` 由调用方处理）。
     */
    public init?(attributeValue value: Any?) {
        if let number = value as? NSNumber, number.uintValue <= CYLBadgeAnimationType.scaleOnce.rawValue {
            self.init(rawValue: number.uintValue)
            return
        }
        let names = ["none", "scale", "shake", "bounce", "breathe", "leftrightonce", "rightleftonce", "fadeinonce", "rollingonce", "scaleonce"]
        if let name = (value as? String)?.lowercased(), let index = names.firstIndex(of: name) {
            self.init(rawValue: UInt(index))
            return
        }
        return nil
    }
}

extension UIView {

    /**
     [EN] Applies the style keys of `attributes` (`CYLBadgeAttributeKey`) to this view's badge settings. Colors are a `UIColor`
          or `"#RRGGBB"` / `"#RRGGBBAA"`; an offset is an `NSValue(cgPoint:)` or `"{x, y}"`; a number is an `NSNumber` or a
          numeric string. `NSNull` and unknown types are ignored, never a crash. The value and the animation are not applied
          here: the caller shows the badge.
     [CN] 把 `attributes` 中的样式键（`CYLBadgeAttributeKey`）应用到本视图的角标设置。颜色为 `UIColor` 或 `"#RRGGBB"` / `"#RRGGBBAA"`；偏移为
          `NSValue(cgPoint:)` 或 `"{x, y}"`；数字为 `NSNumber` 或数字字符串。`NSNull` 与未知类型被忽略，不会崩溃。值与动画不在这里应用：
          由调用方显示角标。
     */
    @objc(cyl_applyBadgeAttributes:)
    public func cylApplyBadgeAttributes(_ attributes: [String: Any]) {
        if let color = Self.cylBadgeColor(attributes[CYLBadgeAttributeKey.color]) { cyl_badgeBackgroundColor = color }
        if let color = Self.cylBadgeColor(attributes[CYLBadgeAttributeKey.textColor]) { cyl_badgeTextColor = color }
        if let font = attributes[CYLBadgeAttributeKey.font] as? UIFont {
            cyl_badgeFont = font
        } else if let size = Self.cylBadgeNumber(attributes[CYLBadgeAttributeKey.font]) {
            cyl_badgeFont = UIFont.systemFont(ofSize: CGFloat(size), weight: .bold)
        }
        if let radius = Self.cylBadgeNumber(attributes[CYLBadgeAttributeKey.radius]) { cyl_badgeRadius = CGFloat(radius) }
        if let offset = Self.cylBadgePoint(attributes[CYLBadgeAttributeKey.centerOffset]) { cyl_badgeCenterOffset = offset }
        if let maximum = Self.cylBadgeNumber(attributes[CYLBadgeAttributeKey.maximumNumber]) { cyl_badgeMaximumBadgeNumber = Int(maximum) }
        // [EN] A Protobuf map gives "true" / "false" (PR #813 step 4, as Android). [CN] Protobuf 的 map 给出 "true" / "false"（PR #813 第 4 步，与 Android 相同）。
        if let respects = Self.cylBadgeBool(attributes[CYLBadgeAttributeKey.respectsReduceMotion]) { cyl_badgeRespectsReduceMotion = respects }
        if let size = Self.cylBadgeSize(attributes[CYLBadgeAttributeKey.minimumSize]) { cylBadgeMinimumSize = size }
        if let insets = Self.cylBadgeInsets(attributes[CYLBadgeAttributeKey.contentInsets]) { cylBadgeContentInsets = insets }
        if let text = attributes[CYLBadgeAttributeKey.accessibilityDescription] as? String { cylBadgeAccessibilityDescription = text }
        // [EN] The border belongs to the badge view, which exists only after the badge is shown: the caller applies again then.
        // [CN] 边框属于角标视图，它在显示角标之后才存在：调用方在那时再应用一次。
        if let badge = cyl_badge {
            if let color = Self.cylBadgeColor(attributes[CYLBadgeAttributeKey.borderColor]) { badge.layer.borderColor = color.cgColor }
            if let width = Self.cylBadgeNumber(attributes[CYLBadgeAttributeKey.borderWidth]) { badge.layer.borderWidth = CGFloat(width) }
        }
    }

    private static func cylBadgeColor(_ value: Any?) -> UIColor? {
        if let color = value as? UIColor { return color }
        guard var text = (value as? String)?.trimmingCharacters(in: .whitespaces), text.hasPrefix("#") else { return nil }
        text.removeFirst()
        guard text.count == 6 || text.count == 8, let rgba = UInt64(text, radix: 16) else { return nil }
        let hasAlpha = text.count == 8
        let r = CGFloat((rgba >> (hasAlpha ? 24 : 16)) & 0xFF) / 255
        let g = CGFloat((rgba >> (hasAlpha ? 16 : 8)) & 0xFF) / 255
        let b = CGFloat((rgba >> (hasAlpha ? 8 : 0)) & 0xFF) / 255
        let a = hasAlpha ? CGFloat(rgba & 0xFF) / 255 : 1
        return UIColor(red: r, green: g, blue: b, alpha: a)
    }

    private static func cylBadgeBool(_ value: Any?) -> Bool? {
        if let bool = value as? Bool { return bool }
        switch (value as? String)?.lowercased() {
        case "true", "yes", "1": return true
        case "false", "no", "0": return false
        default: return nil
        }
    }

    private static func cylBadgeNumber(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        if let text = value as? String { return Double(text) }
        return nil
    }

    private static func cylBadgeNumbers(_ value: Any?, count: Int) -> [CGFloat]? {
        guard let array = value as? [Any], array.count == count else { return nil }
        let numbers = array.compactMap { ($0 as? NSNumber).map { CGFloat($0.doubleValue) } }
        return numbers.count == count ? numbers : nil
    }

    // [EN] An `NSValue` of another type (or a number) is ignored. [CN] 其他类型的 `NSValue`（或数字）被忽略。
    private static func cylBadgeValue(_ value: Any?, type: String) -> NSValue? {
        guard let boxed = value as? NSValue, String(cString: boxed.objCType).hasPrefix("{" + type) else { return nil }
        return boxed
    }

    private static func cylBadgeSize(_ value: Any?) -> CGSize? {
        if let pair = cylBadgeNumbers(value, count: 2) { return CGSize(width: pair[0], height: pair[1]) }
        if let boxed = cylBadgeValue(value, type: "CGSize") { return boxed.cgSizeValue }
        if let text = value as? String, text.hasPrefix("{") { return NSCoder.cgSize(for: text) }
        return nil
    }

    private static func cylBadgeInsets(_ value: Any?) -> UIEdgeInsets? {
        if let edges = cylBadgeNumbers(value, count: 4) {
            return UIEdgeInsets(top: edges[0], left: edges[1], bottom: edges[2], right: edges[3])
        }
        if let boxed = cylBadgeValue(value, type: "UIEdgeInsets") { return boxed.uiEdgeInsetsValue }
        if let text = value as? String, text.hasPrefix("{") { return NSCoder.uiEdgeInsets(for: text) }
        return nil
    }

    private static func cylBadgePoint(_ value: Any?) -> CGPoint? {
        // [EN] `[x, y]`, as the tab bar host view takes it. [CN] `[x, y]`，与 TabBar 宿主视图的写法相同。
        if let pair = value as? [Any], pair.count == 2, let x = (pair[0] as? NSNumber)?.doubleValue, let y = (pair[1] as? NSNumber)?.doubleValue {
            return CGPoint(x: x, y: y)
        }
        // [EN] Only a boxed CGPoint: an NSNumber is an NSValue too, and `cgPointValue` of it raised (rule 7, PR #813 step 4).
        // [CN] 仅接受封装的 CGPoint：NSNumber 也是 NSValue，对其调用 `cgPointValue` 会抛出异常（规则 7，PR #813 第 4 步）。
        if let point = cylBadgeValue(value, type: "CGPoint") { return point.cgPointValue }
        if let text = value as? String, text.hasPrefix("{") { return NSCoder.cgPoint(for: text) }
        return nil
    }
}
