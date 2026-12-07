//
//  CYLRemoteConfigDemo.swift
//
//  UNVERIFIED: written statically on 2026-12-07, never built or run (Windows session; no Xcode). The Android twin is
//  Example-Android/example-remoteconfig/.../MainActivity.kt (verified in CI run 47758639010).
//
//  [EN] The standalone Remote Config demo for iOS (docs/Remote-Config-Example.md). The window first shows a tab bar made from the defaults
//       in this file (titles "Local ..."); then one remote source is asked for its values. When they are valid they replace the defaults
//       key by key and the window's root becomes a new tab bar controller (titles "Remote ..."); otherwise the defaults stay. The result
//       is printed as one line for the test: `CYLRemoteConfigDemo: source=<name> remote=<true|false> error=<message|null>`.
//       Everything is read from the process environment, so nothing secret is in the app (the tester passes it as
//       `SIMCTL_CHILD_<NAME>` to `xcrun simctl launch`):
//         CYL_REMOTE_CONFIG_TEMPLATE_URL   an https template                            → source TemplateUrl
//         CYL_FIREBASE_PROJECT_ID, CYL_FIREBASE_API_KEY, CYL_FIREBASE_APP_ID_IOS         → source FirebaseRest
//         CYL_FIREBASE_BUNDLE_ID           optional, else the app's bundle ID
//       First match wins; none set: the template in the app (BundledTemplate, no network).
//  [CN] iOS 的独立 Remote Config 演示（docs/Remote-Config-Example.md）。窗口先显示由本文件默认值创建的 TabBar（标题为 “Local ...”）；随后向一个远程来源
//       请求值。值有效时按 key 覆盖默认值，窗口的根控制器换成新的 TabBarController（标题为 “Remote ...”）；否则保留默认值。结果以一行输出，供测试使用：
//       `CYLRemoteConfigDemo: source=<名称> remote=<true|false> error=<信息|null>`。所有配置都取自进程环境变量，App 中没有任何密钥
//       （测试时以 `SIMCTL_CHILD_<名称>` 传给 `xcrun simctl launch`）。变量与来源的对应见上；按顺序取第一个匹配的；都没有设置时使用 App 内的模板（无需网络）。
//

import UIKit
import CYLTabBarController

enum CYLRemoteConfigDemo {

    /// [EN] True when the process was started for this demo (`CYL_REMOTE_CONFIG_DEMO=1`, `SIMCTL_CHILD_CYL_REMOTE_CONFIG_DEMO=1` with simctl).
    /// [CN] 进程是为本演示启动的（`CYL_REMOTE_CONFIG_DEMO=1`；simctl 时为 `SIMCTL_CHILD_CYL_REMOTE_CONFIG_DEMO=1`）。
    static var isRequested: Bool {
        ProcessInfo.processInfo.environment["CYL_REMOTE_CONFIG_DEMO"] == "1"
    }

    private static let pageIdentifiers = ["home", "message", "me"]

    /// [EN] The defaults: the same three tabs as the template, with local titles. [CN] 默认值：与模板相同的三个 Tab，标题为本地标题。
    static func defaults() -> [String: Any] {
        func tab(_ title: String, _ image: String, _ identifier: String) -> [String: Any] {
            [cylTabBarItemTitle: title, cylTabBarItemImage: "system:\(image)", cylTabBarItemSelectedImage: "system:\(image).fill",
             cylTabBarItemIdentifier: identifier]
        }
        return [cylTabBarControllerTabBarItemsAttributes: [tab("Local Home", "house", "home"), tab("Local Message", "message", "message"),
                                                              tab("Local Me", "person", "me")]]
    }

    private static func source(from environment: [String: String]) -> CYLRemoteConfigDemoSource {
        func value(_ key: String) -> String { (environment[key] ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
        if !value("CYL_REMOTE_CONFIG_TEMPLATE_URL").isEmpty {
            return CYLRemoteConfigDemoTemplateURL(url: value("CYL_REMOTE_CONFIG_TEMPLATE_URL"))
        }
        if !value("CYL_FIREBASE_PROJECT_ID").isEmpty, !value("CYL_FIREBASE_API_KEY").isEmpty, !value("CYL_FIREBASE_APP_ID_IOS").isEmpty {
            let bundleId = value("CYL_FIREBASE_BUNDLE_ID").isEmpty ? (Bundle.main.bundleIdentifier ?? "") : value("CYL_FIREBASE_BUNDLE_ID")
            return CYLRemoteConfigDemoFirebaseRest(projectId: value("CYL_FIREBASE_PROJECT_ID"), apiKey: value("CYL_FIREBASE_API_KEY"),
                                                   appId: value("CYL_FIREBASE_APP_ID_IOS"), bundleId: bundleId)
        }
        return CYLRemoteConfigDemoBundledTemplate()
    }

    /// [EN] A simple page for every tab. [CN] 每个 Tab 的简单页面。
    private static func registerPages() {
        CYLTabBarPageRegistry.shared.register(factory: { request in
            let page = UIViewController()
            page.view.backgroundColor = .systemBackground
            let label = UILabel()
            label.text = request.title ?? request.pageIdentifier
            label.font = .preferredFont(forTextStyle: .title1)
            label.translatesAutoresizingMaskIntoConstraints = false
            page.view.addSubview(label)
            NSLayoutConstraint.activate([label.centerXAnchor.constraint(equalTo: page.view.centerXAnchor),
                                         label.centerYAnchor.constraint(equalTo: page.view.centerYAnchor)])
            return page
        }, forPageIdentifiers: pageIdentifiers)
    }

    /// [EN] Shows the defaults in `window`, asks the source, and swaps the root when the values are valid. Call on the main thread.
    /// [CN] 在 `window` 中显示默认值，向来源请求值，值有效时替换根控制器。须在主线程调用。
    @MainActor
    static func start(in window: UIWindow, environment: [String: String] = ProcessInfo.processInfo.environment) {
        // [EN] stdout is a pipe under `simctl launch --console-pty`: without line buffering the result line would come late.
        // [CN] 在 `simctl launch --console-pty` 下 stdout 是管道：不设行缓冲，结果行会延迟输出。
        setvbuf(stdout, nil, _IOLBF, 0)
        registerPages()
        let defaults = defaults()
        window.rootViewController = CYLTabBarController.tabBarController(withConfiguration: defaults)
        let source = source(from: environment)
        Task { @MainActor in
            do {
                let remote = try CYLTabBarController.configuration(withRemoteConfigValues: try await source.fetch())
                var merged = defaults
                for (key, value) in remote { merged[key] = value }
                window.rootViewController = CYLTabBarController.tabBarController(withConfiguration: merged)
                report(source: source.name, remote: true, error: nil)
            } catch {
                report(source: source.name, remote: false, error: error)
            }
        }
    }

    private static func report(source: String, remote: Bool, error: Error?) {
        let message = error.map { ($0 as NSError).localizedDescription } ?? "null"
        print("CYLRemoteConfigDemo: source=\(source) remote=\(remote) error=\(message)")
        NSLog("CYLRemoteConfigDemo: source=%@ remote=%@ error=%@", source, remote ? "true" : "false", message)
    }
}
