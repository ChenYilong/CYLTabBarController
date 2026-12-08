//
//  CYLRemoteConfigSkinDemo.swift
//
//  [EN] The skin demo's model, the iOS twin of the Android demo (Example-Android/example-remoteconfig: FakeRemoteConfig.kt, SkinStore.kt,
//       Skins.kt; docs/Remote-Config-Example.md, "The skin scenario"). Three parts:
//       - `CYLFakeRemoteConfigBackend`: a fake Remote Config SERVER on the device, in its own UserDefaults suite, seeded from `template.json`.
//         The console publishes to it (a new version with another skin); the app never reads it directly.
//       - `CYLRemoteConfigDemoFakeServer`: the app's way to that server, a library `CYLRemoteConfigSource` like Firebase REST (600 ms, fails offline).
//       - `CYLRemoteConfigSkinStore` and `CYLRemoteConfigSkins`: what the app has fetched and activated (its own suite), and how a skin is put
//         on the default theme manager: the 17 skins the library's demo settings register, plus the skins a remote `CYLTabBarControllerThemes`
//         brings (`campaign`), made here from their colors.
//  [CN] 换肤演示的模型，与 Android 演示对应（Example-Android/example-remoteconfig：FakeRemoteConfig.kt、SkinStore.kt、Skins.kt；
//       docs/Remote-Config-Example.md，“换肤场景”）。三部分：
//       - `CYLFakeRemoteConfigBackend`：设备上的 fake Remote Config「服务器」，保存在自己的 UserDefaults suite 中，初始内容为 `template.json`。
//         控制台向它发布（换一个皮肤的新版本）；App 从不直接读取它。
//       - `CYLRemoteConfigDemoFakeServer`：App 通向该服务器的途径，一个与 Firebase REST 相同的库 `CYLRemoteConfigSource`（耗时 600 ms，离线时失败）。
//       - `CYLRemoteConfigSkinStore` 与 `CYLRemoteConfigSkins`：App 已拉取、已激活的内容（自己的 suite），以及如何把皮肤设置到默认主题管理器上：
//         库的演示设置注册的 17 个皮肤，加上远程 `CYLTabBarControllerThemes` 带来的皮肤（`campaign`），后者在这里由颜色生成。
//

import UIKit
import CYLTabBarController

/// [EN] The remote parameters of the skin demo. [CN] 换肤演示的远程参数。
enum CYLRemoteConfigSkinKeys {
    static let themeIdentifier = "CYLTabBarControllerThemeIdentifier"
    static let themes = "CYLTabBarControllerThemes"
    /// [EN] A BOOLEAN: dark mode picks "Dark". [CN] BOOLEAN：深色模式选用 "Dark"。
    static let followsSystem = "CYLDemoThemeFollowsSystem"
    /// [EN] The server version the values came from, the library's version key (`CYLRemoteConfigLoader` refuses an older one than the
    ///      defaults'), kept with them. [CN] 值所属的服务器版本，即库的版本键（低于默认值版本时 `CYLRemoteConfigLoader` 拒绝），与值一起保存。
    static let fetchedVersion = cylTabBarControllerConfigurationVersion
    static let skinKeys = [themeIdentifier, themes, followsSystem]
}

/**
 * [EN] The fake Remote Config server (Android `FakeRemoteConfigBackend`). It owns the published template and its version; `publish` is the
 *      console's Publish button and posts `didPublish` (the real-time channel). Thread safe: UserDefaults, and every read is one call.
 * [CN] fake Remote Config 服务器（Android `FakeRemoteConfigBackend`）。它保存已发布的模板及其版本；`publish` 即控制台的发布按钮，并发送 `didPublish`
 *      （实时通道）。线程安全：UserDefaults，每次读取都是一次调用。
 */
enum CYLFakeRemoteConfigBackend {
    static let didPublish = Notification.Name("CYLFakeRemoteConfigDidPublish")
    /// [EN] The simulated network time of a fetch. [CN] 一次拉取模拟的网络耗时。
    static let latency: TimeInterval = 0.6

    private static let templateKey = "template"
    private static let versionKey = "version"
    private static let offlineKey = "offline"
    private static var storage: UserDefaults { UserDefaults(suiteName: "CYLFakeRemoteConfigServer") ?? .standard }

    private static func seed() -> String {
        guard let url = Bundle.main.url(forResource: "template", withExtension: "json"), let data = try? Data(contentsOf: url) else {
            return "{\"parameters\": {}}"
        }
        return String(decoding: data, as: UTF8.self)
    }

    static func template() -> String { storage.string(forKey: templateKey) ?? seed() }

    static func version() -> Int {
        let version = storage.integer(forKey: versionKey)
        return version > 0 ? version : 1
    }

    /// [EN] The skin the server publishes now. [CN] 服务器当前发布的皮肤。
    static func skin() -> String { publishedValue(template(), CYLRemoteConfigSkinKeys.themeIdentifier) ?? "" }

    static var isOffline: Bool {
        get { storage.bool(forKey: offlineKey) }
        set { storage.set(newValue, forKey: offlineKey) }
    }

    /// [EN] A new template version with this skin (and the follow-system switch when given). [CN] 带有该皮肤（以及给出时的跟随系统开关）的新模板版本。
    /// [EN] `notify: false` is for launch-argument publishes: a script that says when to fetch must not get a real-time fetch too.
    /// [CN] `notify: false` 用于启动参数发布：脚本自己决定何时拉取，不能再触发一次实时拉取。
    @discardableResult
    static func publish(skin: String, followsSystem: Bool? = nil, notify: Bool = true) -> Int {
        let next = version() + 1
        storage.set(withPublished(template(), skin: skin, followsSystem: followsSystem), forKey: templateKey)
        storage.set(next, forKey: versionKey)
        if notify {
            DispatchQueue.main.async { NotificationCenter.default.post(name: didPublish, object: nil) }
        }
        return next
    }

    /// [EN] Back to the template of the app, version 1. [CN] 回到 App 内的模板，版本 1。
    static func reset() {
        [templateKey, versionKey, offlineKey].forEach(storage.removeObject(forKey:))
    }

    /// [EN] What a fetch gets: the version and the template; fails while offline. [CN] 一次拉取得到的内容：版本与模板；离线时失败。
    static func fetchNow() throws -> (version: Int, template: String) {
        if isOffline { throw CYLRemoteConfigDemoError(message: "The fake server is offline.") }
        return (version(), template())
    }

    /// [EN] The template with the skin parameter set (and the follow-system one, a BOOLEAN, when given). [CN] 设置了皮肤参数（以及跟随系统参数）的模板。
    static func withPublished(_ template: String, skin: String, followsSystem: Bool?) -> String {
        var root = (try? JSONSerialization.jsonObject(with: Data(template.utf8)) as? [String: Any]) ?? [:]
        var parameters = root["parameters"] as? [String: Any] ?? [:]
        parameters[CYLRemoteConfigSkinKeys.themeIdentifier] = ["defaultValue": ["value": skin], "valueType": "STRING"]
        if let followsSystem {
            parameters[CYLRemoteConfigSkinKeys.followsSystem] = ["defaultValue": ["value": followsSystem ? "true" : "false"], "valueType": "BOOLEAN"]
        }
        root["parameters"] = parameters
        let data = (try? JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys])) ?? Data()
        return String(decoding: data, as: UTF8.self)
    }

    /// [EN] One published parameter's value, or nil. [CN] 一个已发布参数的值，没有时为 nil。
    static func publishedValue(_ template: String, _ key: String) -> String? {
        let root = try? JSONSerialization.jsonObject(with: Data(template.utf8)) as? [String: Any]
        let parameter = (root?["parameters"] as? [String: Any])?[key] as? [String: Any]
        return (parameter?["defaultValue"] as? [String: Any])?["value"].map { "\($0)" }
    }
}

/**
 * [EN] The app's way to the fake server (Android `FakeServer`): a library `CYLRemoteConfigSource`, read as a network source, 600 ms,
 *      failing while the server is offline. The values carry the version they came from as the library's version parameter
 *      (`CYLTabBarControllerConfigurationVersion`, a JSON parameter like the template's own `version`).
 * [CN] App 通向 fake 服务器的途径（Android `FakeServer`）：库的 `CYLRemoteConfigSource`，像网络来源一样读取，耗时 600 ms，服务器离线时失败。
 *      值中以库的版本参数（`CYLTabBarControllerConfigurationVersion`，与模板自己的 `version` 一样是 JSON 参数）带上所属版本。
 */
final class CYLRemoteConfigDemoFakeServer: CYLRemoteConfigDemoSource, @unchecked Sendable {
    override var name: String { "FakeServer" }

    override func fetchPayload() async throws -> CYLRemoteConfigPayload {
        try await Task.sleep(nanoseconds: UInt64(CYLFakeRemoteConfigBackend.latency * 1_000_000_000))
        let fetched = try CYLFakeRemoteConfigBackend.fetchNow()
        return try CYLRemoteConfigDemoSources.payload(fromTemplate: Data(fetched.template.utf8),
                                                      extraValues: [CYLRemoteConfigSkinKeys.fetchedVersion: "{\"versionNumber\": \(fetched.version)}"])
    }
}

/**
 * [EN] What the app remembers between launches (Android `SkinStore`): the ACTIVATED values (the next launch starts from them) and the
 *      FETCHED ones waiting for the next launch, only the skin parameters; plus the two switches of the page.
 * [CN] App 在两次启动之间记住的内容（Android `SkinStore`）：已「激活」的值（下次启动从它开始）与等待下次启动的「已拉取」值，只含皮肤参数；以及页面的两个开关。
 */
enum CYLRemoteConfigSkinStore {
    private static var storage: UserDefaults { UserDefaults(suiteName: "CYLRemoteConfigSkinDemo") ?? .standard }

    static var active: [String: Any]? { storage.dictionary(forKey: "active") }
    static var pending: [String: Any]? { storage.dictionary(forKey: "pending") }
    static func saveActive(_ overlay: [String: Any]) { storage.set(overlay, forKey: "active") }
    static func savePending(_ overlay: [String: Any]) { storage.set(overlay, forKey: "pending") }

    /// [EN] The pending values become the active ones (a cold start). Returns whether there were any. [CN] 待生效的值变为已激活（冷启动）。返回是否存在。
    @discardableResult
    static func promotePending() -> Bool {
        guard let pending else { return false }
        saveActive(pending)
        storage.removeObject(forKey: "pending")
        return true
    }

    /// [EN] The console's "Follow system" switch: a publish also carries `CYLDemoThemeFollowsSystem`. [CN] 控制台的“跟随系统”开关。
    static var publishFollows: Bool {
        get { storage.bool(forKey: "publishFollows") }
        set { storage.set(newValue, forKey: "publishFollows") }
    }

    /// [EN] The real-time switch, on by default. [CN] 实时开关，默认开启。
    static var realtime: Bool {
        get { storage.object(forKey: "realtime") as? Bool ?? true }
        set { storage.set(newValue, forKey: "realtime") }
    }

    static func clear() {
        storage.removeObject(forKey: "active")
        storage.removeObject(forKey: "pending")
    }

    /// [EN] The skin parameters of the loader's configuration (typed: the themes a dictionary, the switch a boolean), with the version.
    /// [CN] loader 给出的配置中的皮肤参数（已有类型：主题为字典，开关为布尔值），加上版本。
    static func overlay(of values: [String: Any]) -> [String: Any] {
        var overlay: [String: Any] = [:]
        for key in CYLRemoteConfigSkinKeys.skinKeys + [CYLRemoteConfigSkinKeys.fetchedVersion] {
            overlay[key] = values[key]
        }
        return overlay
    }
}

/**
 * [EN] A skin that only a remote `CYLTabBarControllerThemes` brings (`campaign`): made from its colors, so a skin the app never shipped
 *      still switches in place (Android `Skins.register`).
 * [CN] 只有远程 `CYLTabBarControllerThemes` 带来的皮肤（`campaign`）：由其颜色生成，因此 App 从未随包的皮肤也能原地切换（Android `Skins.register`）。
 */
final class CYLRemoteConfigRemoteSkin: NSObject, CYLTabBarTheme {
    let identifier: String
    let tint: UIColor?
    let bar: UIColor?
    let normal: UIColor?
    let accent: UIColor?
    let style: UIUserInterfaceStyle

    init(identifier: String, values: [String: Any]) {
        self.identifier = identifier
        tint = CYLRemoteConfigSkins.color(values["CYLTabBarItemSelectedTitleColor"])
        bar = CYLRemoteConfigSkins.color(values["CYLTabBarBackgroundColor"])
        normal = CYLRemoteConfigSkins.color(values["CYLTabBarItemTitleColor"])
        accent = CYLRemoteConfigSkins.color(values["accent"])
        switch (values["CYLTabBarUserInterfaceStyle"] as? String)?.lowercased() {
        case "dark": style = .dark
        case "light": style = .light
        default: style = .unspecified
        }
    }

    /// [EN] On Liquid Glass (outside FlatDesign) the bar color is not drawn and the glass follows the system, so the skin's pale
    ///      titles (made for its dark bar) would vanish on light glass: there only the accent tints the selected tab.
    /// [CN] 液态玻璃下（扁平样式除外）不绘制 TabBar 背景色，玻璃跟随系统，皮肤为深色 TabBar 设计的浅色标题在浅色玻璃上会看不见：
    ///      此时只用 accent 为选中 Tab 着色。
    private func onGlass(_ tabBarController: CYLTabBarController) -> Bool {
        tabBarController.tabBarStyleType != .flatDesign && CYLConstants.isLiquidGlassActive()
    }

    func cyl_tabBarAppearance(for tabBarController: CYLTabBarController) -> UITabBarAppearance? { // NOSONAR swift:S100: the name is required by the library's public protocol CYLTabBarTheme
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

    func cyl_userInterfaceStyle(for _: CYLTabBarController) -> UIUserInterfaceStyle { style } // NOSONAR swift:S100: the name is required by the library's public protocol CYLTabBarTheme

    func cyl_customize(_ tabBarController: CYLTabBarController) { // NOSONAR swift:S100: the name is required by the library's public protocol CYLTabBarTheme
        tabBarController.view.tintColor = onGlass(tabBarController) ? (accent ?? tint) : tint
    }
}

/// [EN] Registering and choosing skins on the default theme manager (Android `Skins`). [CN] 在默认主题管理器上注册与选择皮肤（Android `Skins`）。
enum CYLRemoteConfigSkins {
    static let defaultIdentifier = "Default"
    static let darkIdentifier = "Dark"
    static let remoteOnly = "campaign"

    static var manager: CYLThemeManager { CYLThemeManagerCenter.defaultThemeManager }

    /**
     * [EN] The 17 skins of the library's demo settings, in the picker's order. The library's skin type is internal, so the names are listed
     *      here; only the ones the manager really has are offered.
     * [CN] 库的演示设置中的 17 个皮肤，按选择器顺序。库的皮肤类型是 internal，因此在这里列出名字；只提供管理器中确实存在的。
     */
    static var appSkins: [String] {
        UIViewController.cylSetUpThemeSettings()
        return [defaultIdentifier, "Grapefruit", "Grass", "Pink Rose", darkIdentifier, "Spring Festival", "Christmas", "Halloween",
                "Valentine's Day", "Mid-Autumn", "Easter", "New Year", "Summer", "Birthday", "Space", "Ocean", "Network"]
            .filter { manager.theme(forIdentifier: $0 as NSString) != nil }
    }

    /// [EN] What the fake console offers: the app's own skins and the remote-only one. [CN] fake 控制台提供的皮肤：App 自己的与仅远程的。
    static var consoleSkins: [String] { appSkins + [remoteOnly] }

    /// [EN] Registers the skins a remote `CYLTabBarControllerThemes` brings (a JSON object id -> named values). [CN] 注册远程 `CYLTabBarControllerThemes` 带来的皮肤。
    static func register(remoteThemes: Any?) {
        UIViewController.cylSetUpThemeSettings()
        var themes = remoteThemes as? [String: Any]
        if let text = remoteThemes as? String, let data = text.data(using: .utf8) {
            themes = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        }
        for (identifier, values) in themes ?? [:] {
            guard let values = values as? [String: Any] else { continue }
            let existing = manager.theme(forIdentifier: identifier as NSString)
            // [EN] Never replace one of the app's skins; a remote skin is replaced by its newer colors. [CN] 不替换 App 自己的皮肤；远程皮肤用新颜色替换。
            guard existing == nil || existing is CYLRemoteConfigRemoteSkin else { continue }
            manager.addThemeIdentifier(identifier as NSString, theme: CYLRemoteConfigRemoteSkin(identifier: identifier, values: values))
        }
    }

    /**
     * [EN] Switches to `name` (an unknown one gives Default). With `followsSystem`, dark mode picks Dark and light mode the chosen skin (the
     *      library demo's "follow system"); without it the choice is final. The library's own setUp may have restored another skin or turned
     *      on its follow-system flag from the standard defaults: both are overwritten here.
     * [CN] 切换到 `name`（未知时为 Default）。`followsSystem` 时深色模式选用 Dark，浅色模式选用所选皮肤（库演示的“跟随系统”）；否则选择即最终结果。
     *      库自己的 setUp 可能已从标准 defaults 恢复了其他皮肤或打开了跟随系统：这里都会被覆盖。
     */
    static func apply(_ name: String, followsSystem: Bool, dark: Bool) {
        UIViewController.cylSetUpThemeSettings()
        let chosen = manager.theme(forIdentifier: name as NSString) != nil ? name : defaultIdentifier
        manager.respondsSystemStyleAutomatically = false
        manager.identifierForTrait = followsSystem ? { trait in (trait.userInterfaceStyle == .dark ? darkIdentifier : chosen) as NSString } : nil
        manager.currentThemeIdentifier = (followsSystem && dark ? darkIdentifier : chosen) as NSString
        manager.respondsSystemStyleAutomatically = followsSystem
    }

    static var currentIdentifier: String { manager.currentThemeIdentifier as? String ?? defaultIdentifier }

    /// [EN] The skin's bar and tint colors, read from the look it gives a tab bar (the app's skin types are the library's). [CN] 皮肤的 TabBar 色与强调色，取自它给 TabBar 的外观。
    static func colors(for tabBarController: CYLTabBarController?) -> (bar: UIColor, tint: UIColor)? {
        guard let tabBarController, let theme = manager.currentTheme as? CYLTabBarTheme,
              let appearance = theme.cyl_tabBarAppearance?(for: tabBarController) else { return nil }
        let tint = appearance.stackedLayoutAppearance.selected.iconColor ?? .systemBlue
        return (appearance.backgroundColor ?? tint.withAlphaComponent(0.15), tint)
    }

    static func color(_ value: Any?) -> UIColor? {
        guard var hex = (value as? String)?.trimmingCharacters(in: .whitespaces), hex.hasPrefix("#") else { return nil }
        hex.removeFirst()
        guard hex.count == 6, let number = UInt32(hex, radix: 16) else { return nil }
        return UIColor(red: CGFloat((number >> 16) & 0xFF) / 255, green: CGFloat((number >> 8) & 0xFF) / 255, blue: CGFloat(number & 0xFF) / 255, alpha: 1)
    }
}
