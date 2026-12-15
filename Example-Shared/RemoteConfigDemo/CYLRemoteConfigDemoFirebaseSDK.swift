//
//  CYLRemoteConfigDemoFirebaseSDK.swift
//
//  [EN] The Firebase SDK source of the Remote Config demo (owner, 2026-12-09: the core does not depend on Firebase, the example
//       integrates the Firebase SDK). Only the example links `FirebaseRemoteConfig` (Swift package firebase-ios-sdk); the library
//       still sees nothing but a `CYLRemoteConfigSource` that answers with Firebase-shaped string values, which its
//       `CYLRemoteConfigLoader` maps and merges like every other source. Two ways to configure Firebase: the standard one, a bundled
//       `GoogleService-Info.plist` (`configureFromBundledPlist`, never committed, written from a secret), and, without a plist, the same
//       `CYL_FIREBASE_*` variables the REST source reads, passed at launch (`SIMCTL_CHILD_` with simctl).
//       A target that compiles this folder without the package builds without this source (`canImport`), and the demo falls back to REST.
//  [CN] Remote Config 演示的 Firebase SDK 来源（负责人，2026-12-09：核心库不依赖 Firebase，示例集成 Firebase SDK）。只有示例链接
//       `FirebaseRemoteConfig`（Swift 包 firebase-ios-sdk）；库看到的仍只是一个 `CYLRemoteConfigSource`，返回 Firebase 形式的字符串值，
//       由库的 `CYLRemoteConfigLoader` 像其他来源一样映射并合并。配置 Firebase 有两种方式：标准方式，即打包的 `GoogleService-Info.plist`
//       （`configureFromBundledPlist`，从不提交，由 secret 写出）；没有 plist 时，使用 REST 来源读取的同一组 `CYL_FIREBASE_*` 变量，
//       在启动时传入（simctl 时加 `SIMCTL_CHILD_` 前缀）。编译此目录但没有该包的 target 不包含此来源（`canImport`），
//       演示回退到 REST。
//

#if canImport(FirebaseRemoteConfig) && canImport(FirebaseCore)
import Foundation
import FirebaseCore
import FirebaseRemoteConfig
import CYLTabBarController

/**
 * [EN] Fetches with the Firebase SDK and hands the remote values (strings) to the library. Firebase's own minimum fetch interval is 0:
 *      the demo keeps its own throttle, as with the other sources.
 * [CN] 用 Firebase SDK 拉取，把远程值（字符串）交给库。Firebase 自身的最小拉取间隔设为 0：与其他来源一样，演示保留自己的节流。
 */
final class CYLRemoteConfigDemoFirebaseSDK: CYLRemoteConfigDemoSource, @unchecked Sendable {
    override var name: String { "FirebaseSDK" }
    let projectId: String
    let apiKey: String
    let appId: String
    let bundleId: String

    init(projectId: String, apiKey: String, appId: String, bundleId: String) {
        self.projectId = projectId
        self.apiKey = apiKey
        self.appId = appId
        self.bundleId = bundleId
    }

    /**
     * [EN] The sender ID is the project number, the second field of an app ID (`1:<number>:ios:<hex>`). [CN] 发送者 ID 即项目编号，是应用 ID 的第二段。
     */
    static func senderId(fromAppId appId: String) -> String? {
        let fields = appId.split(separator: ":")
        guard fields.count >= 4, fields[2] == "ios", !fields[1].isEmpty, fields[1].allSatisfy(\.isNumber) else { return nil }
        return String(fields[1])
    }

    /// [EN] The format Firebase Installations accepts. [CN] Firebase Installations 接受的格式。
    static func isWellFormedAPIKey(_ key: String) -> Bool {
        key.count == 39 && key.hasPrefix("A")
    }

    /// [EN] The options read from the bundled `GoogleService-Info.plist`, once the default app was configured from them.
    /// [CN] 默认 App 由打包的 `GoogleService-Info.plist` 配置后，从中读取的选项。
    nonisolated(unsafe) private static var bundledOptions: FirebaseOptions?

    /**
     * [EN] The standard Firebase setup, called by the app delegate at launch: when the app bundles `GoogleService-Info.plist` (the build
     *      phase copies `Example-Swift/GoogleService-Info.plist`, written by `scripts/write-firebase-settings.py swift` and never committed),
     *      the default app is configured from it. Unlike `FirebaseApp.configure()`, a plist with a malformed `API_KEY` is refused instead of
     *      crashing in Firebase Installations (I-FIS008000). Returns the problem, or nil when the app was configured or no plist is bundled.
     * [CN] 标准的 Firebase 设置，由 App delegate 在启动时调用：App 打包了 `GoogleService-Info.plist` 时（构建阶段复制
     *      `Example-Swift/GoogleService-Info.plist`，由 `scripts/write-firebase-settings.py swift` 写出，从不提交），用它配置默认 App。与
     *      `FirebaseApp.configure()` 不同，`API_KEY` 格式错误的 plist 会被拒绝，而不是在 Firebase Installations 中崩溃（I-FIS008000）。
     *      返回问题；已配置或没有打包 plist 时返回 nil。
     */
    @discardableResult
    static func configureFromBundledPlist(in bundle: Bundle = .main) -> String? {
        guard FirebaseApp.app() == nil, let path = bundle.path(forResource: "GoogleService-Info", ofType: "plist") else { return nil }
        guard let options = FirebaseOptions(contentsOfFile: path) else {
            return "GoogleService-Info.plist could not be read."
        }
        guard isWellFormedAPIKey(options.apiKey ?? "") else {
            return "GoogleService-Info.plist has no Firebase API key (API_KEY: 39 characters, starting with A)."
        }
        FirebaseApp.configure(options: options)
        bundledOptions = options
        return nil
    }

    /**
     * [EN] The source for the default app configured from the bundled plist; nil when the app bundles none.
     * [CN] 由打包的 plist 配置的默认 App 所对应的来源；App 没有打包 plist 时为 nil。
     */
    static func bundled() -> CYLRemoteConfigDemoFirebaseSDK? {
        guard let options = bundledOptions else { return nil }
        return CYLRemoteConfigDemoFirebaseSDK(projectId: options.projectID ?? "", apiKey: options.apiKey ?? "", appId: options.googleAppID,
                                              bundleId: options.bundleID)
    }

    /**
     * [EN] Configures the default Firebase app once, from options, never with `FirebaseApp.configure()` (which raises without a plist).
     * [CN] 用选项配置默认的 Firebase App，只配置一次；从不调用 `FirebaseApp.configure()`（没有 plist 时会抛出异常）。
     */
    @MainActor
    private func configuredApp() throws -> FirebaseApp {
        if let app = FirebaseApp.app() { return app }
        guard let senderId = Self.senderId(fromAppId: appId) else {
            throw CYLRemoteConfigDemoError(message: "CYL_FIREBASE_APP_ID_IOS is not an iOS app ID (1:<number>:ios:<hex>).")
        }
        // [EN] Firebase Installations raises an uncaught exception (I-FIS008000) on a malformed key: checked here, so a bad value
        //      fails the fetch and the defaults stay. [CN] 密钥格式错误时 Firebase Installations 会抛出未捕获的异常（I-FIS008000）：
        //      在此检查，错误的值只会让拉取失败，默认值保持不变。
        guard Self.isWellFormedAPIKey(apiKey) else {
            throw CYLRemoteConfigDemoError(message: "CYL_FIREBASE_API_KEY is not a Firebase API key (39 characters, starting with A).")
        }
        guard !projectId.isEmpty else {
            throw CYLRemoteConfigDemoError(message: "CYL_FIREBASE_PROJECT_ID is empty.")
        }
        let options = FirebaseOptions(googleAppID: appId, gcmSenderID: senderId)
        options.apiKey = apiKey
        options.projectID = projectId
        options.bundleID = bundleId
        FirebaseApp.configure(options: options)
        guard let app = FirebaseApp.app() else {
            throw CYLRemoteConfigDemoError(message: "Firebase did not configure the default app.")
        }
        return app
    }

    private var realtimeRegistration: ConfigUpdateListenerRegistration?

    /**
     * [EN] Firebase's real-time Remote Config: the listener fires after a publish; the demo then fetches and applies live, as with the fake
     *      server's notice. Needs the "Firebase Remote Config Realtime API" in the Google Cloud project; an error is logged, the demo goes on.
     * [CN] Firebase 的实时 Remote Config：发布后监听器触发；演示随后拉取并实时应用，与 fake 服务器的通知相同。需要在 Google Cloud 项目中启用
     *      “Firebase Remote Config Realtime API”；出错时记录日志，演示继续运行。
     */
    @MainActor
    override func startRealtimeUpdates(_ onUpdate: @escaping @MainActor () -> Void) {
        guard realtimeRegistration == nil else { return }
        do {
            let remoteConfig = RemoteConfig.remoteConfig(app: try configuredApp())
            realtimeRegistration = remoteConfig.addOnConfigUpdateListener { update, error in
                if let error {
                    NSLog("CYLRemoteConfigDemo: realtime error=%@", error.localizedDescription)
                    return
                }
                NSLog("CYLRemoteConfigDemo: realtime updated keys=%ld", update?.updatedKeys.count ?? 0)
                Task { @MainActor in onUpdate() }
            }
        } catch {
            NSLog("CYLRemoteConfigDemo: realtime error=%@", error.localizedDescription)
        }
    }

    @MainActor
    override func fetchPayload() async throws -> CYLRemoteConfigPayload {
        let remoteConfig = RemoteConfig.remoteConfig(app: try configuredApp())
        let settings = RemoteConfigSettings()
        settings.minimumFetchInterval = 0
        remoteConfig.configSettings = settings
        _ = try await remoteConfig.fetchAndActivate()
        var values: [String: String] = [:]
        for key in remoteConfig.allKeys(from: .remote) {
            values[key] = remoteConfig.configValue(forKey: key, source: .remote).stringValue
        }
        guard !values.isEmpty else {
            // [EN] Nothing published: a failure, so the defaults stay (as the REST source's NO_TEMPLATE). [CN] 没有发布内容：按失败处理，默认值保持不变（同 REST 来源的 NO_TEMPLATE）。
            throw CYLRemoteConfigDemoError(message: "Remote Config returned no values (Firebase SDK).")
        }
        return CYLRemoteConfigPayload(sourceIdentifier: CYLFirebaseRemoteConfigMapper.identifier, values: values)
    }
}
#endif
