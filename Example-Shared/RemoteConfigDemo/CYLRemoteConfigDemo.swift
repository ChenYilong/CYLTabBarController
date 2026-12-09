//
//  CYLRemoteConfigDemo.swift
//
//  [EN] The Remote Config skin demo for iOS, the twin of the Android demo (Example-Android/example-remoteconfig/.../MainActivity.kt;
//       docs/Remote-Config-Example.md, "The skin scenario"). What Remote Config is for: changing how the app looks without a release. The skins
//       are the library demo's 17 (`UIViewController.cylSetUpThemeSettings()`), plus `campaign`, which only the remote `CYLTabBarControllerThemes`
//       brings. WHICH one shows, and whether dark mode picks "Dark", is decided by the remote parameters `CYLTabBarControllerThemeIdentifier`
//       and `CYLDemoThemeFollowsSystem`. There is no skin picker in the app: the page's lower half is a FAKE CONSOLE that only publishes to a
//       fake server on the device (`CYLFakeRemoteConfigBackend`); the app changes when it FETCHES and ACTIVATES. Three ways a skin arrives:
//       A. At launch: the last activated values (pending ones are activated first) decide the skin before the first frame; nothing is fetched,
//          unless the launch argument `-CYLRemoteConfigMode live|pending` asks for it (for scripts).
//       B. Live: "Fetch & apply now", or a real-time update (the server tells the app after a publish): activated at once, same tab bar.
//       C. "Fetch, apply at next launch": stored, activated at the next cold start; the screen does not change now.
//       Started when the process has `CYL_REMOTE_CONFIG_DEMO=1` (`SIMCTL_CHILD_CYL_REMOTE_CONFIG_DEMO=1` with simctl) or the launch argument
//       `-CYLRemoteConfigDemo YES`, or from the "Remote Config" button of the Message tab (the third). Source, first match:
//       `CYL_REMOTE_CONFIG_TEMPLATE_URL` (TemplateUrl), a bundled `GoogleService-Info.plist` (FirebaseSDK, the standard setup), `CYL_FIREBASE_PROJECT_ID` + `CYL_FIREBASE_API_KEY` + `CYL_FIREBASE_APP_ID_IOS`
//       (FirebaseSDK when the example links firebase-ios-sdk, else FirebaseRest; `CYL_FIREBASE_TRANSPORT=rest` forces REST;
//       `CYL_FIREBASE_BUNDLE_ID` optional), else the fake server (FakeServer). Launch arguments for scripts, read before
//       anything else: `-CYLFakeOffline YES|NO`, `-CYLFakePublish <skin>` (with `-CYLFakeFollows YES|NO`), `-CYLRemoteConfigMode live|pending`.
//       The result line goes to stdout, NSLog and `tmp/remote-config-demo.log` in the data container:
//       `CYLRemoteConfigDemo: source=<name> remote=<true|false> skin=<id> version=<n> applied=<launch|live|pending|reset|throttled|none> error=<message|null>`.
//  [CN] iOS 的 Remote Config 换肤演示，与 Android 演示对应（Example-Android/example-remoteconfig/.../MainActivity.kt；docs/Remote-Config-Example.md，“换肤场景”）。
//       Remote Config 的用途：不发版就改变 App 的外观。皮肤是库演示的 17 个（`UIViewController.cylSetUpThemeSettings()`），加上只有远程
//       `CYLTabBarControllerThemes` 才带来的 `campaign`。显示「哪一个」、深色模式是否选用 "Dark"，由远程参数 `CYLTabBarControllerThemeIdentifier`
//       与 `CYLDemoThemeFollowsSystem` 决定。App 里没有换肤选择器：页面下半部分是 fake 控制台，只向设备上的 fake 服务器（`CYLFakeRemoteConfigBackend`）
//       发布；App 在「拉取」并「激活」后才变化。皮肤到达的三种方式：
//       A. 启动时：最近一次已激活的值（待生效的先激活）在第一帧之前决定皮肤；不拉取，除非启动参数 `-CYLRemoteConfigMode live|pending` 要求（供脚本使用）。
//       B. 实时：“Fetch & apply now”或实时更新（服务器发布后通知 App）：立即激活，TabBar 不变。
//       C. “Fetch, apply at next launch”：保存，下次冷启动时激活；当前屏幕不变。
//       进程带 `CYL_REMOTE_CONFIG_DEMO=1`（simctl 时为 `SIMCTL_CHILD_CYL_REMOTE_CONFIG_DEMO=1`）或启动参数 `-CYLRemoteConfigDemo YES` 时启动，
//       也可从“消息” Tab（第三个）的 “Remote Config” 按钮进入。来源按顺序取第一个匹配的：
//       `CYL_REMOTE_CONFIG_TEMPLATE_URL`（TemplateUrl）、打包的 `GoogleService-Info.plist`（FirebaseSDK，标准设置）、`CYL_FIREBASE_PROJECT_ID` + `CYL_FIREBASE_API_KEY` + `CYL_FIREBASE_APP_ID_IOS`（示例链接 firebase-ios-sdk 时为 FirebaseSDK，否则为 FirebaseRest；
//       `CYL_FIREBASE_TRANSPORT=rest` 强制使用 REST；`CYL_FIREBASE_BUNDLE_ID` 可选），否则为 fake 服务器（FakeServer）。供脚本使用的启动参数（最先读取）：`-CYLFakeOffline YES|NO`、
//       `-CYLFakePublish <皮肤>`（可加 `-CYLFakeFollows YES|NO`）、`-CYLRemoteConfigMode live|pending`。结果行写到 stdout、NSLog 与数据容器中的
//       `tmp/remote-config-demo.log`（格式见上）。
//

import UIKit
import CYLTabBarController

enum CYLRemoteConfigDemo {

    enum Mode: String { case live, pending }

    /// [EN] Posted on the main queue when the line, the skin or a switch changed; the pages repaint. [CN] 结果行、皮肤或开关变化时在主队列发送；页面重绘。
    static let didUpdate = Notification.Name("CYLRemoteConfigDemoDidUpdate")

    /// [EN] True when the process was started for this demo: the variable `CYL_REMOTE_CONFIG_DEMO=1` (the scripts) or the launch argument
    ///      `-CYLRemoteConfigDemo YES` (an Xcode scheme, simctl). [CN] 进程是为本演示启动的：变量 `CYL_REMOTE_CONFIG_DEMO=1`（脚本）或启动参数
    ///      `-CYLRemoteConfigDemo YES`（Xcode scheme、simctl）。
    static var isRequested: Bool {
        ProcessInfo.processInfo.environment["CYL_REMOTE_CONFIG_DEMO"] == "1" || UserDefaults.standard.bool(forKey: "CYLRemoteConfigDemo")
    }

    private static var isStarted = false

    private static let pageIdentifiers = ["home", "message", "me"]
    private static let minimumFetchInterval: TimeInterval = 3

    private static var window: UIWindow?
    private static var source: CYLRemoteConfigDemoSource = CYLRemoteConfigDemoFakeServer()
    private static var activeOverlay: [String: Any] = [:]
    private static var lastFetch: Date?
    private(set) static var activeVersion = 0
    private(set) static var statusLine = ""

    static var isFakeServer: Bool { source is CYLRemoteConfigDemoFakeServer }
    static var tabBarController: CYLTabBarController? { window?.rootViewController as? CYLTabBarController }

    /// [EN] What the fake server publishes next to what the app has, so the gap is visible. [CN] fake 服务器发布的内容与 App 已有的内容并排，差距可见。
    static var serverLine: String {
        let offline = CYLFakeRemoteConfigBackend.isOffline ? " (offline)" : ""
        return "server v\(CYLFakeRemoteConfigBackend.version()) skin=\(CYLFakeRemoteConfigBackend.skin())\(offline) | app v\(activeVersion) skin=\(CYLRemoteConfigSkins.currentIdentifier)"
    }

    /// [EN] The defaults: three tabs with local titles, Liquid Glass first (docs/instructions/examples.md). [CN] 默认值：三个本地标题的 Tab，液态玻璃优先。
    static func defaults() -> [String: Any] {
        func tab(_ title: String, _ image: String, _ identifier: String) -> [String: Any] {
            [cylTabBarItemTitle: title, cylTabBarItemImage: "system:\(image)", cylTabBarItemSelectedImage: "system:\(image).fill",
             cylTabBarItemIdentifier: identifier]
        }
        return [cylTabBarControllerTabBarItemsAttributes: [tab("Local Home", "house", "home"), tab("Local Message", "message", "message"),
                                                              tab("Local Me", "person", "me")],
                cylTabBarControllerStyleType: CYLDemoTagList.usesFlatStyle ? "flatDesign" : "liquidGlass"]
    }

    private static func source(from environment: [String: String]) -> CYLRemoteConfigDemoSource {
        func value(_ key: String) -> String { (environment[key] ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
        if !value("CYL_REMOTE_CONFIG_TEMPLATE_URL").isEmpty {
            return CYLRemoteConfigDemoTemplateURL(url: value("CYL_REMOTE_CONFIG_TEMPLATE_URL"))
        }
        #if canImport(FirebaseRemoteConfig) && canImport(FirebaseCore)
        // [EN] The standard setup first: a bundled GoogleService-Info.plist configured the default app at launch (AppDelegate), so the
        //      CYL_FIREBASE_* variables below are not used. [CN] 先用标准设置：启动时打包的 GoogleService-Info.plist 已配置默认 App（AppDelegate），
        //      因此不使用下面的 CYL_FIREBASE_* 变量。
        if let bundled = CYLRemoteConfigDemoFirebaseSDK.bundled() {
            return bundled
        }
        #endif
        if !value("CYL_FIREBASE_PROJECT_ID").isEmpty, !value("CYL_FIREBASE_API_KEY").isEmpty, !value("CYL_FIREBASE_APP_ID_IOS").isEmpty {
            let bundleId = value("CYL_FIREBASE_BUNDLE_ID").isEmpty ? (Bundle.main.bundleIdentifier ?? "") : value("CYL_FIREBASE_BUNDLE_ID")
            #if canImport(FirebaseRemoteConfig) && canImport(FirebaseCore)
            // [EN] The Firebase SDK when the example links it; `CYL_FIREBASE_TRANSPORT=rest` keeps the REST call. [CN] 示例链接了 Firebase SDK 时使用 SDK；`CYL_FIREBASE_TRANSPORT=rest` 保留 REST 调用。
            if value("CYL_FIREBASE_TRANSPORT") != "rest" {
                return CYLRemoteConfigDemoFirebaseSDK(projectId: value("CYL_FIREBASE_PROJECT_ID"), apiKey: value("CYL_FIREBASE_API_KEY"),
                                                      appId: value("CYL_FIREBASE_APP_ID_IOS"), bundleId: bundleId)
            }
            #endif
            return CYLRemoteConfigDemoFirebaseRest(projectId: value("CYL_FIREBASE_PROJECT_ID"), apiKey: value("CYL_FIREBASE_API_KEY"),
                                                   appId: value("CYL_FIREBASE_APP_ID_IOS"), bundleId: bundleId)
        }
        return CYLRemoteConfigDemoFakeServer()
    }

    /// [EN] Every tab shows the skin page, in a navigation controller (its bar holds the flat / Liquid Glass switch). [CN] 每个 Tab 显示皮肤页面，放在导航控制器中（导航栏有扁平 / 液态玻璃切换）。
    private static func registerPages() {
        CYLTabBarPageRegistry.shared.register(factory: { request in
            UINavigationController(rootViewController: CYLRemoteConfigSkinPage(tab: request.pageIdentifier))
        }, forPageIdentifiers: pageIdentifiers)
    }

    /// [EN] Builds the tab bar with the activated skin and shows it in `window`. Call on the main thread, before the window is visible.
    /// [CN] 用已激活的皮肤创建 TabBar 并显示在 `window` 中。须在主线程、window 显示之前调用。
    @MainActor
    static func start(in window: UIWindow, environment: [String: String] = ProcessInfo.processInfo.environment) {
        // [EN] stdout is a pipe under `simctl launch --console-pty`: line buffered, so the result line is not held back.
        // [CN] 在 `simctl launch --console-pty` 下 stdout 是管道：设为行缓冲，结果行不会被延迟。
        setvbuf(stdout, nil, _IOLBF, 0)
        // [EN] Once per process: the pages, the observers and the real-time listener are set up a single time (the in-app entry replaces
        //      the window's root, so there is no way back to call it again). [CN] 每个进程一次：页面、观察者与实时监听器只设置一次
        //      （App 内入口替换了 window 的根控制器，无法返回再次调用）。
        guard !isStarted else { return }
        isStarted = true
        self.window = window
        source = source(from: environment)
        // [EN] The scripts' hand on the fake server, before anything reads it. [CN] 脚本对 fake 服务器的操作，在任何读取之前。
        let arguments = UserDefaults.standard
        if arguments.object(forKey: "CYLFakeOffline") != nil {
            CYLFakeRemoteConfigBackend.isOffline = arguments.bool(forKey: "CYLFakeOffline")
        }
        if arguments.object(forKey: "CYLFakeFollows") != nil {
            // [EN] The console's switch shows what the script published. [CN] 控制台开关显示脚本发布的值。
            CYLRemoteConfigSkinStore.publishFollows = arguments.bool(forKey: "CYLFakeFollows")
        }
        if let skin = arguments.string(forKey: "CYLFakePublish"), !skin.isEmpty {
            CYLFakeRemoteConfigBackend.publish(skin: skin, followsSystem: arguments.object(forKey: "CYLFakeFollows") != nil ? arguments.bool(forKey: "CYLFakeFollows") : nil, notify: false)
        }
        // [EN] Only a cold start activates what an earlier session fetched for it. [CN] 只有冷启动才会激活之前会话为它拉取的内容。
        CYLRemoteConfigSkinStore.promotePending()
        let active = CYLRemoteConfigSkinStore.active
        activeOverlay = active ?? [:]
        activeVersion = version(of: activeOverlay)
        registerPages()
        rebuild()
        report(source: active == nil ? "Bundled" : "Activated", remote: active != nil, applied: "launch", error: nil)
        NotificationCenter.default.addObserver(forName: CYLFakeRemoteConfigBackend.didPublish, object: nil, queue: .main) { _ in
            Task { @MainActor in
                if CYLRemoteConfigSkinStore.realtime && isFakeServer {
                    fetch(.live, viaRealtime: true)
                } else {
                    notify()
                }
            }
        }
        // [EN] A real source with real-time updates (the Firebase SDK) is applied live while the real-time switch is on.
        // [CN] 带实时更新的真实来源（Firebase SDK）在实时开关打开时实时应用。
        source.startRealtimeUpdates {
            if CYLRemoteConfigSkinStore.realtime { fetch(.live, viaRealtime: true) }
        }
        if let mode = arguments.string(forKey: "CYLRemoteConfigMode").flatMap({ Mode(rawValue: $0.lowercased()) }) {
            fetch(mode)
        }
    }

    /// [EN] A new tab bar with the active skin: at launch, and when the flat / Liquid Glass switch changes the style. [CN] 带已激活皮肤的新 TabBar：启动时，以及切换扁平 / 液态玻璃样式时。
    @MainActor
    static func rebuild() {
        let selectedIndex = tabBarController?.selectedIndex
        // [EN] The skin is on the manager before the tab bar exists, so its first frame already shows it. [CN] TabBar 创建之前皮肤已在管理器上，第一帧即为该皮肤。
        applySkin(activeOverlay)
        let controller = CYLTabBarController.tabBarController(withConfiguration: defaults())
        window?.rootViewController = controller
        if let selectedIndex { controller.selectedIndex = selectedIndex }
    }

    /// [EN] The version kept with an overlay (the library's version key); 0 when it has none. [CN] 与覆盖值一起保存的版本（库的版本键）；没有时为 0。
    private static func version(of overlay: [String: Any]) -> Int {
        CYLTabBarConfigurationParser.versionNumber(ofConfiguration: overlay)?.intValue ?? 0
    }

    private static func applySkin(_ overlay: [String: Any]) {
        CYLRemoteConfigSkins.register(remoteThemes: overlay[CYLRemoteConfigSkinKeys.themes])
        // [EN] A boolean from the loader; the text "true" of an overlay stored before 2026-12-09. [CN] 来自 loader 的布尔值；2026-12-09 之前保存的覆盖值中为文本 "true"。
        let raw = overlay[CYLRemoteConfigSkinKeys.followsSystem]
        let follows = (raw as? Bool) ?? ("\(raw ?? "false")".lowercased() == "true")
        let dark = (window?.traitCollection ?? UITraitCollection.current).userInterfaceStyle == .dark
        CYLRemoteConfigSkins.apply(overlay[CYLRemoteConfigSkinKeys.themeIdentifier] as? String ?? CYLRemoteConfigSkins.defaultIdentifier,
                                   followsSystem: follows, dark: dark)
    }

    /// [EN] Asks the source and activates the values now (live) or at the next launch (pending). [CN] 向来源请求值，并立即（live）或在下次启动时（pending）激活。
    @MainActor
    static func fetch(_ mode: Mode, viaRealtime: Bool = false) {
        let source = source
        // [EN] Firebase's minimum fetch interval: a button pressed again at once is refused; a real-time update is not a fetch the app asked for.
        // [CN] Firebase 的最小拉取间隔：紧接着再按按钮会被拒绝；实时更新不是 App 主动发起的拉取。
        if isFakeServer, !viaRealtime, let lastFetch, Date().timeIntervalSince(lastFetch) < minimumFetchInterval {
            report(source: source.name, remote: false, applied: "throttled", error: "Throttled: the minimum fetch interval is \(Int(minimumFetchInterval))s.")
            return
        }
        lastFetch = Date()
        // [EN] The library's fetch policy (`CYLRemoteConfigLoader`, the same as Android's): the source fetches, the Firebase mapper maps, the
        //      values replace the defaults key by key; a failed fetch, an invalid value, no tab or an older version keeps the defaults.
        // [CN] 库的拉取策略（`CYLRemoteConfigLoader`，与 Android 相同）：来源拉取、Firebase 映射器映射、值按 key 覆盖默认值；拉取失败、值无效、没有 Tab 或版本更旧时保留默认值。
        CYLRemoteConfigLoader(source: source).load(defaults: defaults()) { result in
            Task { @MainActor in
                guard result.isRemote else {
                    report(source: source.name, remote: false, applied: "none", error: (result.error as NSError?)?.localizedDescription ?? "unknown")
                    return
                }
                let overlay = CYLRemoteConfigSkinStore.overlay(of: result.configuration)
                let version = version(of: overlay)
                if mode == .pending {
                    CYLRemoteConfigSkinStore.savePending(overlay)
                    // [EN] The skin on screen stays; the line names the skin that waits. [CN] 屏幕上的皮肤不变；该行写出等待生效的皮肤。
                    report(source: source.name, remote: true, applied: "pending", error: nil,
                           skin: overlay[CYLRemoteConfigSkinKeys.themeIdentifier] as? String ?? CYLRemoteConfigSkins.defaultIdentifier, version: version)
                } else {
                    CYLRemoteConfigSkinStore.saveActive(overlay)
                    activeOverlay = overlay
                    activeVersion = version
                    applySkin(overlay)
                    log("CYLRemoteConfigDemo: rebuilt=false")
                    report(source: source.name, remote: true, applied: "live", error: nil)
                }
            }
        }
    }

    /// [EN] Forgets everything fetched and goes back to the app's own look; the server keeps what it published. [CN] 忘记所有已拉取的内容，回到 App 自己的外观；服务器保留已发布的内容。
    @MainActor
    static func reset() {
        CYLRemoteConfigSkinStore.clear()
        activeOverlay = [:]
        activeVersion = 0
        applySkin(activeOverlay)
        report(source: "Bundled", remote: false, applied: "reset", error: nil)
    }

    static func notify() {
        NotificationCenter.default.post(name: didUpdate, object: nil)
    }

    private static func report(source: String, remote: Bool, applied: String, error: String?,
                               skin: String = CYLRemoteConfigSkins.currentIdentifier, version: Int = activeVersion) {
        statusLine = "source=\(source) remote=\(remote) skin=\(skin) version=\(version) applied=\(applied) error=\(error ?? "null")"
        log("CYLRemoteConfigDemo: " + statusLine)
        notify()
    }

    /**
     * [EN] One line to stdout, NSLog and `tmp/remote-config-demo.log` (a script reads the file at once; the console stream of
     *      `simctl launch --console-pty` can arrive late).
     * [CN] 一行输出到 stdout、NSLog 与 `tmp/remote-config-demo.log`（脚本立即读取该文件；`simctl launch --console-pty` 的控制台输出可能延迟）。
     */
    private static func log(_ line: String) {
        print(line)
        NSLog("%@", line)
        let path = (NSTemporaryDirectory() as NSString).appendingPathComponent("remote-config-demo.log")
        if !FileManager.default.fileExists(atPath: path) {
            FileManager.default.createFile(atPath: path, contents: nil)
        }
        guard let file = FileHandle(forWritingAtPath: path) else { return }
        file.seekToEndOfFile()
        file.write(Data((line + "\n").utf8))
        file.closeFile()
    }
}
