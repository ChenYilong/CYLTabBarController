//
//  CYLRiveTabBarItemAnimationConfiguration.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

// [EN] What a Rive tab plays, read from its URL's options. No Rive type is used here, so this file compiles without
//      `RiveRuntime`: the `CYLAnimatedItem` framework target of the Xcode project builds it too, and a unit test checks the
//      option keys. The views that play the file are in the other files of this folder.
// [CN] 一个 Rive Tab 播放的内容，从其 URL 的选项中读取。这里不使用任何 Rive 类型，因此没有 `RiveRuntime` 也能编译：Xcode 工程的
//      `CYLAnimatedItem` framework target 同样编译它，单元测试据此检查选项 key。播放文件的视图在本目录的其他文件中。
import UIKit
#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif
#if SWIFT_PACKAGE
import CYLAnimatedItem
import CYLAnimatedItemSwift
#endif

/// [EN] What one tab plays, read from its URL's options (`CYLTabBarAnimationOptionRive…`). [CN] 一个 Tab 播放的内容，从其 URL 的选项中读取。
struct CYLRiveTabBarItemAnimationConfiguration {
    let fileURL: URL
    let artboardName: String?
    let stateMachineName: String?
    let activePropertyPath: String
    let activeDuration: TimeInterval
    let triggerPropertyPath: String?
    let lightColor: UIColor?
    /// [EN] Legacy runtime (files without a view model): a state machine input, a trigger input, or a linear animation.
    /// [CN] 旧版运行时（没有 view model 的文件）：状态机布尔输入、trigger 输入或线性动画。
    let stateMachineInput: String?
    let triggerInput: String?
    let animationName: String?
    /// [EN] A state machine number input set to the next value on each play (house.riv: `Rooms`).
    /// [CN] 每次播放设为下一个值的状态机数字输入（house.riv：`Rooms`）。
    let numberInput: String?
    /// [EN] `tint` = "title": the tab's title color, as a template image. [CN] `tint` 为 "title"：Tab 的标题颜色，与模板图片相同。
    let tintFollowsTitle: Bool
    /// [EN] `tint` = "#RRGGBB(AA)": a fixed color; with `darkTint`, a dynamic color that switches in Dark Mode.
    /// [CN] `tint` 为 "#RRGGBB(AA)"：固定颜色；同时有 `darkTint` 时为深色模式下切换的动态颜色。
    let fixedTintColor: UIColor?
    /// [EN] Rive's theme pattern: the view model instance used in light mode (nil: the default instance) and in Dark Mode.
    /// [CN] Rive 的主题方式：浅色模式下使用的 view model 实例（nil 表示默认实例）与深色模式下使用的实例。
    let viewModelInstanceName: String?
    let darkViewModelInstanceName: String?
    /// [EN] The values the number input steps through; empty: +1. [CN] 数字输入依次使用的值；为空时 +1。
    let numberValues: [Float]
    /// [EN] Played through the legacy runtime even with none of the three above. [CN] 即使没有以上三项，也通过旧版运行时播放。
    let forcesLegacyRuntime: Bool

    /// [EN] Seconds of a loop pass when the file gives none. [CN] 文件未给出时一次循环的秒数。
    static let loopSeconds: TimeInterval = 1.5
    /// [EN] The pause after an input goes back to false, before the next pass. [CN] 输入恢复为 false 后、下一次播放前的停顿。
    static let loopPauseSeconds: TimeInterval = 0.4

    /// [EN] Whether the file is played through Rive's legacy runtime. [CN] 是否通过 Rive 旧版运行时播放该文件。
    var usesLegacyRuntime: Bool {
        return forcesLegacyRuntime || stateMachineInput != nil || triggerInput != nil || animationName != nil || numberInput != nil
    }

    init(fileURL: URL, options: [String: String]) {
        self.fileURL = fileURL
        let keys = cylRiveOptionKeys(CYLDeclaredRiveOptionKeys.self)
        artboardName = options[keys.artboard]
        stateMachineName = options[keys.stateMachine]
        activePropertyPath = options[keys.activeProperty] ?? "active"
        // [EN] 1 second by default, at most a minute; 0 keeps it YES until the animation stops.
        // [CN] 默认 1 秒，最长一分钟；0 表示保持 YES，直到动画停止。
        if let duration = Double(options[keys.activeDuration] ?? ""), duration >= 0 {
            activeDuration = min(duration, 60)
        } else {
            activeDuration = 1
        }
        triggerPropertyPath = options[keys.triggerProperty]
        lightColor = options[keys.color].flatMap(Self.color(hex:))
        stateMachineInput = options[keys.input]
        triggerInput = options[keys.triggerInput]
        animationName = options[keys.animation]
        forcesLegacyRuntime = options[keys.legacyRuntime] == "1"
        numberInput = options[keys.numberInput]
        let tint = options[CYLTabBarAnimationOption.tint.rawValue]?.trimmingCharacters(in: .whitespaces)
        tintFollowsTitle = tint == "title"
        let lightTint = tint.flatMap { $0 == "title" ? nil : Self.color(hex: $0) }
        let darkTint = options[CYLTabBarAnimationOption.darkTint.rawValue].flatMap { Self.color(hex: $0.trimmingCharacters(in: .whitespaces)) }
        fixedTintColor = Self.dynamicColor(light: lightTint, dark: darkTint)
        viewModelInstanceName = options[keys.viewModelInstance].flatMap { $0.isEmpty ? nil : $0 }
        darkViewModelInstanceName = options[keys.darkViewModelInstance].flatMap { $0.isEmpty ? nil : $0 }
        numberValues = (options[keys.numberValues] ?? "").split(separator: ",")
            .compactMap { Float($0.trimmingCharacters(in: .whitespaces)) }
    }

    /**
     * [EN] The color the icon is drawn in. `tint` "title": the tab's title color. A fixed `tint` (with `darkTint`): drawn on the
     *      unselected tab only; the selected tab takes the title's selected color, as with "title" (user decision,
     *      2026-11-19). `selected` is nil when the caller does not tell the state (`-cyl_applyAnimationViewTintColor:`), then
     *      the fixed color is used in both states, as before.
     * [CN] 图标的绘制颜色。`tint` 为 "title"：Tab 的标题颜色。固定 `tint`（及 `darkTint`）：只用于未选中的 Tab；选中的 Tab 使用标题的选中颜色，
     *      与 "title" 相同（用户决定，2026-11-19）。调用方未告知状态时 `selected` 为 nil（`-cyl_applyAnimationViewTintColor:`），此时两种状态都使用
     *      固定颜色，与以前相同。
     */
    func tintColor(titleColor: UIColor?, selected: Bool?) -> UIColor? {
        if let fixedTintColor {
            return selected == true ? (titleColor ?? fixedTintColor) : fixedTintColor
        }
        return tintFollowsTitle ? titleColor : nil
    }

    /// [EN] The value a play sets on the number input: the one after `current` in `numberValues`, cycling; without values,
    ///      `current + 1`. [CN] 一次播放设置到数字输入的值：`numberValues` 中 `current` 的下一个，循环；没有值时为 `current + 1`。
    func nextNumber(after current: Float) -> Float {
        guard !numberValues.isEmpty else {
            return current + 1
        }
        let index = numberValues.firstIndex(of: current).map { $0 + 1 } ?? 0
        return numberValues[index % numberValues.count]
    }

    /// [EN] `light` in light mode and `dark` in Dark Mode; nil without `light` (a "title" tint has no fixed color, so `dark`
    ///      alone is ignored); `light` alone when `dark` is nil.
    /// [CN] 浅色模式为 `light`、深色模式为 `dark`；没有 `light` 时为 nil（"title" 着色没有固定颜色，单独的 `dark` 被忽略）；`dark` 为 nil 时只用 `light`。
    static func dynamicColor(light: UIColor?, dark: UIColor?) -> UIColor? {
        guard let light else {
            return nil
        }
        guard let dark else {
            return light
        }
        return UIColor { $0.userInterfaceStyle == .dark ? dark : light }
    }

    /// [EN] "#RRGGBB" or "#RRGGBBAA" ("#" optional). [CN] "#RRGGBB" 或 "#RRGGBBAA"（"#" 可省略）。
    static func color(hex: String) -> UIColor? {
        let digits = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard digits.count == 6 || digits.count == 8, var value = UInt64(digits, radix: 16) else {
            return nil
        }
        if digits.count == 6 {
            value = (value << 8) | 0xFF
        }
        func component(_ shift: UInt64) -> CGFloat {
            return CGFloat((value >> shift) & 0xFF) / 255
        }
        return UIColor(red: component(24), green: component(16), blue: component(8), alpha: component(0))
    }
}

// [EN] The Rive option keys, read in one place through a protocol witness, which gives no warning even in a build whose importer does not find the Rive animator header and so marks them "Rive is not part of this build". Under Swift Package Manager `CYLAnimatedItem/include` links to that header.
// [CN] Rive 的选项 key，集中在一处、经由协议见证读取：即使某种构建的导入器找不到 Rive 的 animator 头文件、从而把它们标记为 "Rive is not part of this build"，这里也不产生警告。Swift Package Manager 下 `CYLAnimatedItem/include` 链接了该头文件。
private struct CYLRiveOptionKeys {
    let artboard: String
    let stateMachine: String
    let activeProperty: String
    let activeDuration: String
    let triggerProperty: String
    let color: String
    let input: String
    let triggerInput: String
    let animation: String
    let legacyRuntime: String
    let numberInput: String
    let viewModelInstance: String
    let darkViewModelInstance: String
    let numberValues: String
}

private protocol CYLRiveOptionKeySource {
    static var keys: CYLRiveOptionKeys { get }
}

private enum CYLDeclaredRiveOptionKeys: CYLRiveOptionKeySource {
    @available(*, deprecated)
    static var keys: CYLRiveOptionKeys {
        CYLRiveOptionKeys(
            artboard: CYLTabBarAnimationOption.riveArtboard.rawValue,
            stateMachine: CYLTabBarAnimationOption.riveStateMachine.rawValue,
            activeProperty: CYLTabBarAnimationOption.riveActiveProperty.rawValue,
            activeDuration: CYLTabBarAnimationOption.riveActiveDuration.rawValue,
            triggerProperty: CYLTabBarAnimationOption.riveTriggerProperty.rawValue,
            color: CYLTabBarAnimationOption.riveColor.rawValue,
            input: CYLTabBarAnimationOption.riveInput.rawValue,
            triggerInput: CYLTabBarAnimationOption.riveTriggerInput.rawValue,
            animation: CYLTabBarAnimationOption.riveAnimation.rawValue,
            legacyRuntime: CYLTabBarAnimationOption.riveLegacyRuntime.rawValue,
            numberInput: CYLTabBarAnimationOption.riveNumberInput.rawValue,
            viewModelInstance: CYLTabBarAnimationOption.riveViewModelInstance.rawValue,
            darkViewModelInstance: CYLTabBarAnimationOption.riveDarkViewModelInstance.rawValue,
            numberValues: CYLTabBarAnimationOption.riveNumberValues.rawValue)
    }
}

private func cylRiveOptionKeys<Source: CYLRiveOptionKeySource>(_ source: Source.Type) -> CYLRiveOptionKeys {
    source.keys
}
