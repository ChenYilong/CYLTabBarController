//
//  CYLRemoteConfigDemoSources.swift
//
//  Written 2026-12-07 on Windows; built and run on macOS 2026-12-08 with the bundled template and the fake server (Firebase REST on
//  iOS not run yet, see below). The Android twin is
//  Example-Android/example-remoteconfig/.../RemoteConfigSources.kt (verified in CI run 47758639010).
//
//  [EN] The three places the Remote Config demo reads values from: the template in the app, a template at an https URL, and
//       Firebase Remote Config's client REST endpoint (the call the SDK makes, without the SDK; since 2026-12-09 the example links the
//       Firebase SDK and uses `CYLRemoteConfigDemoFirebaseSDK` instead, REST stays for `CYL_FIREBASE_TRANSPORT=rest`). Each is a `CYLRemoteConfigSource` of the library (since 2026-12-09) that
//       answers with a "firebase" payload (`key` → string, plus the template's value types), so the library's
//       `CYLRemoteConfigLoader` maps and merges it, as on Android.
//  [CN] Remote Config 演示读取值的三个来源：App 内的模板、https URL 上的模板，以及 Firebase Remote Config 的客户端 REST 接口
//       （即 SDK 所调用的接口，但不使用 SDK；自 2026-12-09 起示例链接 Firebase SDK 并改用 `CYLRemoteConfigDemoFirebaseSDK`，
//       `CYL_FIREBASE_TRANSPORT=rest` 时仍用 REST）。每个来源都是库的 `CYLRemoteConfigSource`
//       （自 2026-12-09 起），返回 "firebase" 内容（`key` → 字符串，加上模板中的值类型），由库的 `CYLRemoteConfigLoader` 映射并合并，与 Android 相同。
//

import Foundation
import CYLTabBarController

struct CYLRemoteConfigDemoError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

/**
 * [EN] A library source whose fetch is written with async/await: a subclass overrides `name` and `fetchPayload()`; `fetch(completion:)`
 *      runs it and calls back once, on the main actor.
 * [CN] 用 async/await 编写拉取的库来源：子类重写 `name` 与 `fetchPayload()`；`fetch(completion:)` 执行它并只回调一次，在主 actor 上。
 */
class CYLRemoteConfigDemoSource: NSObject, CYLRemoteConfigSource, @unchecked Sendable {
    /// [EN] The name written to the result line, the same names as the Android demo. [CN] 写入结果行的名称，与 Android 演示相同。
    var name: String { "" }
    /// [EN] Every demo source delivers Firebase-shaped values. [CN] 每个演示来源都下发 Firebase 形式的值。
    var identifier: String { CYLFirebaseRemoteConfigMapper.identifier }

    func fetchPayload() async throws -> CYLRemoteConfigPayload {
        throw CYLRemoteConfigDemoError(message: "\(type(of: self)) does not fetch.")
    }

    /**
     * [EN] Real-time updates: a source that has them calls `onUpdate` after the server published (the Firebase SDK's listener);
     *      the others do nothing. [CN] 实时更新：支持的来源在服务器发布后调用 `onUpdate`（Firebase SDK 的监听器）；其他来源什么也不做。
     */
    @MainActor
    func startRealtimeUpdates(_ _: @escaping @MainActor () -> Void) {
        // [EN] No real-time channel: the template sources and the REST call only answer a fetch. [CN] 没有实时通道：模板来源与 REST 调用只响应拉取。
    }

    func fetch(completion: @escaping (CYLRemoteConfigPayload?, Error?) -> Void) {
        Task { @MainActor in
            do {
                completion(try await self.fetchPayload(), nil)
            } catch {
                completion(nil, error)
            }
        }
    }
}

enum CYLRemoteConfigDemoSources {

    /**
     * [EN] A Remote Config template (`{"parameters": {...}}`, what `scripts/remote-config.py to-template` writes and the console's
     *      "Publish from a file" takes) as values. A parameter that uses the in-app default is left out.
     * [CN] 把 Remote Config 模板（`{"parameters": {...}}`，即 `scripts/remote-config.py to-template` 的输出、控制台“从文件发布”的输入）
     *      转换为值。使用 App 内默认值的参数会被忽略。
     */
    static func payload(fromTemplate data: Data, extraValues: [String: String] = [:]) throws -> CYLRemoteConfigPayload {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let parameters = root["parameters"] as? [String: Any] else {
            throw CYLRemoteConfigDemoError(message: "The template has no \"parameters\" object.")
        }
        var values = extraValues
        var valueTypes: [String: NSNumber] = [:]
        for (key, raw) in parameters {
            guard let parameter = raw as? [String: Any], let defaultValue = parameter["defaultValue"] as? [String: Any] else { continue }
            if (defaultValue["useInAppDefault"] as? Bool) == true { continue }
            if let value = defaultValue["value"] as? String { values[key] = value }
            // [EN] The template's value type travels with the value (a STRING stays text in the library's mapper). [CN] 模板的值类型随值一起传递（STRING 在库的映射器中保持文本）。
            if let type = CYLRemoteConfigValueType(name: parameter["valueType"] as? String) { valueTypes[key] = NSNumber(value: type.rawValue) }
        }
        return CYLRemoteConfigPayload(sourceIdentifier: CYLFirebaseRemoteConfigMapper.identifier, values: values, valueTypes: valueTypes)
    }

    /**
     * [EN] The `entries` of a Remote Config fetch response (`{"entries": {"key": "value"}, "state": "UPDATE"}`); the state
     *      "NO_TEMPLATE" or "EMPTY_CONFIG" means the project has nothing published, a failure here so that the defaults stay.
     * [CN] Remote Config 拉取响应中的 `entries`；状态为 "NO_TEMPLATE" 或 "EMPTY_CONFIG" 表示项目没有发布内容，这里按失败处理，使默认值保持不变。
     */
    static func values(fromFetchResponse data: Data) throws -> [String: String] {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CYLRemoteConfigDemoError(message: "The Remote Config response is not a JSON object.")
        }
        let state = (root["state"] as? String) ?? ""
        guard let entries = root["entries"] as? [String: Any], !entries.isEmpty else {
            throw CYLRemoteConfigDemoError(message: "Remote Config returned no values (state: \(state.isEmpty ? "none" : state)).")
        }
        var values: [String: String] = [:]
        for (key, value) in entries { values[key] = (value as? String) ?? "\(value)" }
        return values
    }

    /**
     * [EN] A session of its own, never `URLSession.shared`: the library's manifest loader once deadlocked waiting on the shared session's
     *      serial callback queue (commit b7f1cb216), and this demo awaits its requests from the main actor.
     * [CN] 专用的 session，不使用 `URLSession.shared`：库的 manifest 加载器曾因等待共享 session 的串行回调队列而死锁（提交 b7f1cb216），
     *      而本演示在主 actor 上等待请求。
     */
    static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60
        return URLSession(configuration: configuration)
    }()

    static func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else {
            throw CYLRemoteConfigDemoError(message: "HTTP \(code): \(String(decoding: data.prefix(300), as: UTF8.self))")
        }
        return data
    }
}

/// [EN] The template shipped in the app (`template.json`): no network. [CN] 随 App 打包的模板：无需网络。
final class CYLRemoteConfigDemoBundledTemplate: CYLRemoteConfigDemoSource, @unchecked Sendable {
    override var name: String { "BundledTemplate" }
    private let resource = "template"

    override func fetchPayload() async throws -> CYLRemoteConfigPayload {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "json") else {
            throw CYLRemoteConfigDemoError(message: "\(resource).json is not in the app bundle.")
        }
        return try CYLRemoteConfigDemoSources.payload(fromTemplate: try Data(contentsOf: url))
    }
}

/// [EN] A template published at an https URL (Firebase Hosting, Cloud Storage, any CDN). [CN] 发布在 https URL 上的模板。
final class CYLRemoteConfigDemoTemplateURL: CYLRemoteConfigDemoSource, @unchecked Sendable {
    override var name: String { "TemplateUrl" }
    let url: String

    init(url: String) {
        self.url = url
    }

    override func fetchPayload() async throws -> CYLRemoteConfigPayload {
        guard url.hasPrefix("https://"), let target = URL(string: url) else {
            throw CYLRemoteConfigDemoError(message: "The template URL must be https.")
        }
        return try CYLRemoteConfigDemoSources.payload(fromTemplate: try await CYLRemoteConfigDemoSources.send(URLRequest(url: target)))
    }
}

/**
 * [EN] Firebase Remote Config's client REST endpoint (`projects/<id>/namespaces/firebase:fetch`), as the Android demo calls it, with the
 *      iOS header `X-Ios-Bundle-Identifier` for an API key restricted to an iOS app. UNVERIFIED on iOS: `appId` must be the project's
 *      iOS app (`CYL_FIREBASE_APP_ID_IOS`) whose bundle ID is the one sent; an API key restricted to Android only answers HTTP 403.
 * [CN] Firebase Remote Config 的客户端 REST 接口（`projects/<id>/namespaces/firebase:fetch`），调用方式与 Android 演示相同，
 *      API key 限制为 iOS 应用时使用 iOS 请求头 `X-Ios-Bundle-Identifier`。iOS 上未验证：`appId` 必须是项目的 iOS 应用（`CYL_FIREBASE_APP_ID_IOS`），
 *      其 bundle ID 必须与发送的一致；仅限制为 Android 的 API key 会返回 HTTP 403。
 */
final class CYLRemoteConfigDemoFirebaseRest: CYLRemoteConfigDemoSource, @unchecked Sendable {
    override var name: String { "FirebaseRest" }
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

    override func fetchPayload() async throws -> CYLRemoteConfigPayload {
        guard let url = URL(string: "https://firebaseremoteconfig.googleapis.com/v1/projects/\(projectId)/namespaces/firebase:fetch") else {
            throw CYLRemoteConfigDemoError(message: "The Firebase project ID \"\(projectId)\" does not make a URL.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "X-Goog-Api-Key")
        request.setValue(bundleId, forHTTPHeaderField: "X-Ios-Bundle-Identifier")
        let instance = String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(22))
        let body: [String: String] = ["appId": appId, "appInstanceId": instance, "packageName": bundleId, "sdkVersion": "cyl-remote-config-demo"]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let values = try CYLRemoteConfigDemoSources.values(fromFetchResponse: try await CYLRemoteConfigDemoSources.send(request))
        return CYLRemoteConfigPayload(sourceIdentifier: CYLFirebaseRemoteConfigMapper.identifier, values: values)
    }
}
