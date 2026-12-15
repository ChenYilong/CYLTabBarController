//
//  CYLRemoteConfig.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//
//  [EN] The remote configuration interfaces on iOS, ported from Android's `CYLRemoteConfig.kt` with the same names and rules
//       (docs/Configuration-File.md, "Remote configuration interfaces"). The library's own configuration (the file that
//       initializes the tab bar) is always what the tab bar is built from. A remote configuration service (Firebase Remote
//       Config today, others later) only delivers values; the code below is programmed to interfaces, so a service is added
//       without touching the tab bar:
//         CYLRemoteConfigSource  fetches raw values from a service (the optional adapter of a service implements it);
//         CYLRemoteConfigMapper  maps what a service delivered into the library's configuration dictionary, the same
//                                dictionary every file format gives;
//         CYLRemoteConfigLoader  the fetch policy: the defaults first, the fetched values over them, never a broken tab bar.
//       The core never links a service SDK.
//  [CN] iOS 上的远程配置接口，按 Android 的 `CYLRemoteConfig.kt` 移植，名称与规则相同（docs/Configuration-File.md，“Remote configuration interfaces”）。
//       本库自己的配置（初始化 TabBar 的文件）始终是构建 TabBar 的依据。远程配置服务（目前是 Firebase Remote Config，以后会有其他服务）只负责下发值；
//       下面的代码面向接口编程，增加一个服务无需修改 TabBar：
//         CYLRemoteConfigSource  从服务拉取原始值（服务的可选适配器实现它）；
//         CYLRemoteConfigMapper  把服务下发的内容映射为本库的配置字典，即各种文件格式给出的同一种字典；
//         CYLRemoteConfigLoader  拉取策略：先用默认值，拉取到的值覆盖其上，永远不会得到坏掉的 TabBar。
//       核心库从不链接服务的 SDK。
//

import Foundation

/**
 * [EN] The value types of a Remote Config parameter, as the template names them (`valueType`). In a payload's `valueTypes`
 *      they travel boxed (`@(CYLRemoteConfigValueTypeString)` in Objective-C).
 * [CN] Remote Config 参数的值类型，与模板中的 `valueType` 同名。在内容的 `valueTypes` 中以装箱形式传递（Objective-C 中为 `@(CYLRemoteConfigValueTypeString)`）。
 */
@objc(CYLRemoteConfigValueType)
public enum CYLRemoteConfigValueType: Int {
    /** [EN] STRING. [CN] STRING。 */
    case string = 0
    /** [EN] NUMBER. [CN] NUMBER。 */
    case number = 1
    /** [EN] BOOLEAN. [CN] BOOLEAN。 */
    case boolean = 2
    /** [EN] JSON. [CN] JSON。 */
    case json = 3

    /**
     * [EN] The type a template or a service names ("STRING", "NUMBER", "BOOLEAN", "JSON"; case-insensitive), or nil.
     * [CN] 模板或服务给出的类型名称（"STRING"、"NUMBER"、"BOOLEAN"、"JSON"，不区分大小写），否则为 nil。
     */
    public init?(name: String?) {
        switch name?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() {
        case "STRING": self = .string
        case "NUMBER": self = .number
        case "BOOLEAN": self = .boolean
        case "JSON": self = .json
        default: return nil
        }
    }
}

/**
 * [EN] What a remote configuration service delivered: the service's identifier, the values by key (strings, as the Firebase
 *      SDKs give them; numbers and booleans are accepted), and the value type of each key when the service names one.
 * [CN] 远程配置服务下发的内容：服务标识、按 key 的值（字符串，与 Firebase SDK 给出的相同；也接受数字与布尔值），以及服务给出的每个 key 的值类型。
 */
@objc(CYLRemoteConfigPayload)
public final class CYLRemoteConfigPayload: NSObject {

    /** [EN] The service's identifier ("firebase"), which selects its mapper. [CN] 服务标识（"firebase"），用于选择其映射器。 */
    @objc public let sourceIdentifier: String

    /** [EN] The values by key. [CN] 按 key 的值。 */
    @objc public let values: [String: Any]

    /**
     * [EN] The value type of a key, a boxed `CYLRemoteConfigValueType`; keys with no type are typed by their look.
     * [CN] 某个 key 的值类型，装箱的 `CYLRemoteConfigValueType`；没有类型的 key 按其外观判断类型。
     */
    @objc public let valueTypes: [String: NSNumber]

    /**
     * [EN] A payload with value types. [CN] 带值类型的内容。
     */
    @objc(initWithSourceIdentifier:values:valueTypes:)
    public init(sourceIdentifier: String, values: [String: Any], valueTypes: [String: NSNumber]) {
        self.sourceIdentifier = sourceIdentifier
        self.values = values
        self.valueTypes = valueTypes
        super.init()
    }

    /**
     * [EN] A payload without value types. [CN] 不带值类型的内容。
     */
    @objc(initWithSourceIdentifier:values:)
    public convenience init(sourceIdentifier: String, values: [String: Any]) {
        self.init(sourceIdentifier: sourceIdentifier, values: values, valueTypes: [:])
    }

    /**
     * [EN] The value type of `key`, nil when the service named none. [CN] `key` 的值类型；服务没有给出时为 nil。
     */
    public func valueType(forKey key: String) -> CYLRemoteConfigValueType? {
        valueTypes[key].flatMap { CYLRemoteConfigValueType(rawValue: $0.intValue) }
    }
}

/**
 * [EN] A remote configuration service: fetches its values. The Firebase adapter, or any other service's, implements this;
 *      the core never links a service SDK. `completion` runs on the thread the service completes on, exactly once, with the
 *      payload or the failure (network, throttling, a service error).
 * [CN] 远程配置服务：拉取其值。Firebase 适配器或其他服务的适配器实现本协议；核心库从不链接服务的 SDK。`completion` 在服务完成时所在的线程执行，且只执行一次，
 *      传入内容或失败原因（网络、限流、服务错误）。
 */
@objc(CYLRemoteConfigSource)
public protocol CYLRemoteConfigSource: NSObjectProtocol {

    /** [EN] The service's identifier ("firebase"), which selects its mapper. [CN] 服务标识（"firebase"），用于选择其映射器。 */
    var identifier: String { get }

    /** [EN] Fetches the values. [CN] 拉取值。 */
    @objc(fetchWithCompletion:)
    func fetch(completion: @escaping (CYLRemoteConfigPayload?, Error?) -> Void)
}

/**
 * [EN] Maps what a service delivered into the library's configuration dictionary. Throws for a value that cannot be read, so
 *      the caller keeps its defaults. A mapper only converts: conditions, percentages and A/B tests were decided by the
 *      service, and are never evaluated again.
 * [CN] 把服务下发的内容映射为本库的配置字典。遇到无法读取的值时抛出错误，调用方因此保留默认值。映射器只做转换：条件、百分比与 A/B 测试已由服务决定，不会再次计算。
 */
@objc(CYLRemoteConfigMapper)
public protocol CYLRemoteConfigMapper: NSObjectProtocol {

    /** [EN] The identifier of the service this mapper reads (`CYLRemoteConfigSource.identifier`). [CN] 本映射器读取的服务标识。 */
    var sourceIdentifier: String { get }

    /** [EN] The configuration in `payload`. [CN] `payload` 中的配置。 */
    @objc(configurationWithPayload:error:)
    func configuration(with payload: CYLRemoteConfigPayload) throws -> [String: Any]
}

/**
 * [EN] The mappers by service identifier. "firebase" is registered; register another service's mapper to support it.
 *      Thread-safe.
 * [CN] 按服务标识保存的映射器。已注册 "firebase"；注册其他服务的映射器即可支持该服务。线程安全。
 */
@objc(CYLRemoteConfigMappers)
public final class CYLRemoteConfigMappers: NSObject {

    private static let lock = NSLock()
    private static var mappers: [String: CYLRemoteConfigMapper] = [
        CYLFirebaseRemoteConfigMapper.identifier: CYLFirebaseRemoteConfigMapper.shared,
    ]

    /**
     * [EN] Registers `mapper` for its `sourceIdentifier`, replacing an earlier one. [CN] 为 `mapper` 的 `sourceIdentifier` 注册，替换之前的映射器。
     */
    @objc(registerMapper:)
    public class func register(_ mapper: CYLRemoteConfigMapper) {
        lock.lock()
        defer { lock.unlock() }
        mappers[mapper.sourceIdentifier] = mapper
    }

    /**
     * [EN] Removes the mapper of `sourceIdentifier`; the Firebase one comes back with `register(CYLFirebaseRemoteConfigMapper.shared)`.
     * [CN] 移除 `sourceIdentifier` 的映射器；Firebase 的可通过 `register(CYLFirebaseRemoteConfigMapper.shared)` 恢复。
     */
    @objc(unregisterMapperForSourceIdentifier:)
    public class func unregister(sourceIdentifier: String) {
        lock.lock()
        defer { lock.unlock() }
        mappers[sourceIdentifier] = nil
    }

    /**
     * [EN] The mapper of `sourceIdentifier`, or nil. [CN] `sourceIdentifier` 的映射器，没有时为 nil。
     */
    @objc(mapperForSourceIdentifier:)
    public class func mapper(forSourceIdentifier sourceIdentifier: String) -> CYLRemoteConfigMapper? {
        lock.lock()
        defer { lock.unlock() }
        return mappers[sourceIdentifier]
    }
}

/**
 * [EN] The mapper of Firebase Remote Config: flat parameters (one per top-level key), the `CYLTabBarConfiguration` whole-file
 *      parameter, JSON parameters for nested values, and the value type when the payload has one (a STRING stays a string,
 *      so a title "12" is not read as a number; JSON object or array text stays parsed, so a tab list typed STRING in the
 *      console still works).
 * [CN] Firebase Remote Config 的映射器：扁平参数（每个顶层 key 一个）、`CYLTabBarConfiguration` 整个文件参数、嵌套值使用的 JSON 参数，以及内容带有值类型时按
 *      该类型处理（STRING 保持字符串，因此标题 "12" 不会被读成数字；JSON 对象或数组文本仍会被解析，因此控制台中标为 STRING 的 Tab 列表照常可用）。
 */
@objc(CYLFirebaseRemoteConfigMapper)
public final class CYLFirebaseRemoteConfigMapper: NSObject, CYLRemoteConfigMapper {

    /** [EN] The one instance. [CN] 唯一的实例。 */
    @objc(sharedMapper) public static let shared = CYLFirebaseRemoteConfigMapper()

    /** [EN] "firebase": the identifier of Firebase Remote Config's source and mapper. [CN] "firebase"：Firebase Remote Config 的来源与映射器的标识。 */
    @objc public static let identifier = "firebase"

    override private init() {
        super.init()
    }

    /** [EN] "firebase". [CN] "firebase"。 */
    public var sourceIdentifier: String { CYLFirebaseRemoteConfigMapper.identifier }

    /** [EN] The configuration in `payload`. [CN] `payload` 中的配置。 */
    @objc(configurationWithPayload:error:)
    public func configuration(with payload: CYLRemoteConfigPayload) throws -> [String: Any] {
        let stringKeys = Set(payload.valueTypes.keys.filter { payload.valueType(forKey: $0) == .string })
        return try CYLRemoteConfigReader.configuration(fromValues: payload.values, stringKeys: stringKeys)
    }
}

/**
 * [EN] The outcome of `CYLRemoteConfigLoader.load`: the configuration to build the tab bar from, whether the fetched values
 *      are in it, and why they are not (`error` is nil when they are).
 * [CN] `CYLRemoteConfigLoader.load` 的结果：用于构建 TabBar 的配置、其中是否包含拉取到的值，以及没有包含的原因（包含时 `error` 为 nil）。
 */
@objc(CYLRemoteConfigResult)
public final class CYLRemoteConfigResult: NSObject {

    /** [EN] The configuration to build the tab bar from. [CN] 用于构建 TabBar 的配置。 */
    @objc public let configuration: [String: Any]

    /** [EN] YES when the fetched values are in `configuration`. [CN] `configuration` 中包含拉取到的值时为 YES。 */
    @objc public let isRemote: Bool

    /** [EN] Why the fetched values are not in it; with `isRemote` YES, the part of them that was left out (a `CYLTabBarManifest`
     *      parameter on iOS). [CN] 没有包含拉取到的值的原因；`isRemote` 为 YES 时，是其中被略过的部分（iOS 上的 `CYLTabBarManifest` 参数）。 */
    @objc public let error: Error?

    /** [EN] A result. [CN] 一个结果。 */
    @objc(initWithConfiguration:remote:error:)
    public init(configuration: [String: Any], isRemote: Bool, error: Error?) {
        self.configuration = configuration
        self.isRemote = isRemote
        self.error = error
        super.init()
    }
}

/**
 * [EN] The fetch policy, over the interfaces: the defaults (the configuration file shipped in the app) are the answer at once
 *      when the fetch fails or the values are invalid; otherwise the mapped values replace the defaults key by key, as
 *      Remote Config's fetched values replace its in-app defaults. The result must have a tab, so a bad console edit never
 *      breaks the tab bar; a remote version number lower than the defaults' (`CYLTabBarControllerConfigurationVersion`) is
 *      refused as stale. `mapper` defaults to the one registered for the source (`CYLRemoteConfigMappers`).
 *      A `CYLTabBarManifest` parameter is not applied on iOS yet (Android downloads its images): it is left out, the other
 *      fetched values are applied and the result carries `CYLTabBarConfigurationErrorUnsupportedManifest` with `isRemote` YES
 *      (the defaults stay, `isRemote` NO, when the manifest is the only fetched value; TODO in docs/Configuration-File.md).
 * [CN] 面向接口的拉取策略：拉取失败或值无效时，直接使用默认值（随 App 打包的配置文件）；否则映射后的值按 key 覆盖默认值，与 Remote Config 拉取的值覆盖应用内默认值
 *      的方式相同。结果必须有 Tab，因此控制台的错误编辑不会破坏 TabBar；远程版本号低于默认值的版本号（`CYLTabBarControllerConfigurationVersion`）时视为过期并拒绝。
 *      `mapper` 默认使用为该服务注册的映射器（`CYLRemoteConfigMappers`）。`CYLTabBarManifest` 参数在 iOS 上暂不应用（Android 会下载其图片）：略过该参数，
 *      应用其余拉取到的值，结果带有 `CYLTabBarConfigurationErrorUnsupportedManifest` 且 `isRemote` 为 YES（清单是唯一拉取到的值时保留默认值，
 *      `isRemote` 为 NO；TODO 见 docs/Configuration-File.md）。
 */
@objc(CYLRemoteConfigLoader)
public final class CYLRemoteConfigLoader: NSObject {

    /** [EN] The parameter that holds a whole tab bar manifest as JSON (docs/Configuration-Manifest.md). [CN] 以 JSON 保存完整 TabBar 清单的参数。 */
    @objc public static let manifestKey = "CYLTabBarManifest"

    private let source: CYLRemoteConfigSource
    private let mapper: CYLRemoteConfigMapper?

    /**
     * [EN] A loader of `source`; `mapper` nil uses the one registered for the payload's source. [CN] `source` 的加载器；`mapper` 为 nil 时使用为内容来源注册的映射器。
     */
    @objc(initWithSource:mapper:)
    public init(source: CYLRemoteConfigSource, mapper: CYLRemoteConfigMapper?) {
        self.source = source
        self.mapper = mapper
        super.init()
    }

    /** [EN] A loader of `source` with the registered mapper. [CN] 使用已注册映射器的 `source` 加载器。 */
    @objc(initWithSource:)
    public convenience init(source: CYLRemoteConfigSource) {
        self.init(source: source, mapper: nil)
    }

    /**
     * [EN] Fetches and merges. `completion` runs once, on the thread the source completes on.
     * [CN] 拉取并合并。`completion` 只执行一次，在服务完成时所在的线程。
     */
    @objc(loadWithDefaults:completion:)
    public func load(defaults: [String: Any], completion: @escaping (CYLRemoteConfigResult) -> Void) {
        source.fetch { [mapper] payload, failure in
            completion(CYLRemoteConfigLoader.merged(defaults: defaults, payload: payload, failure: failure, mapper: mapper))
        }
    }

    private static func error(_ code: CYLTabBarConfigurationErrorCode, _ description: String) -> NSError {
        CYLConfigurationValues.error(code, description)
    }

    private static func merged(defaults: [String: Any], payload: CYLRemoteConfigPayload?, failure: Error?,
                               mapper explicitMapper: CYLRemoteConfigMapper?) -> CYLRemoteConfigResult {
        func keep(_ error: Error) -> CYLRemoteConfigResult {
            CYLRemoteConfigResult(configuration: defaults, isRemote: false, error: error)
        }
        guard let payload else {
            return keep(failure ?? error(.network, "The source returned no values."))
        }
        guard let mapper = explicitMapper ?? CYLRemoteConfigMappers.mapper(forSourceIdentifier: payload.sourceIdentifier) else {
            return keep(error(.unsupportedFormat, "No mapper is registered for the remote configuration source \"\(payload.sourceIdentifier)\"."))
        }
        let mapped: [String: Any]
        do {
            mapped = try mapper.configuration(with: payload)
        } catch {
            // [EN] Any failure of a mapper, also another service's, keeps the defaults. [CN] 映射器（包括其他服务的）的任何失败都保留默认值。
            return keep(error)
        }
        // [EN] Version numbers only grow (Remote Config publishes a rollback under a new, higher number), so a lower number than
        //      the defaults' own is a stale or foreign template, never applied. No number on either side: the values apply.
        // [CN] 版本号只增不减（Remote Config 会以新的更大的编号发布回滚），因此低于默认值自身编号的是过期或不相干的模板，不会被应用。任何一方没有编号时，值照常应用。
        if let remoteVersion = CYLTabBarConfigurationParser.versionNumber(ofConfiguration: mapped)?.int64Value,
           let currentVersion = CYLTabBarConfigurationParser.versionNumber(ofConfiguration: defaults)?.int64Value,
           remoteVersion < currentVersion {
            return keep(error(.notEligible, "The remote configuration is version \(remoteVersion), older than the version \(currentVersion) in use."))
        }
        // [EN] A manifest that is not a dictionary (e.g. typed STRING in the console) is invalid; a dictionary needs the manifest
        //      loader's dictionary entry point, which iOS does not have yet. Either way the manifest is left out and the other values
        //      are applied with the error, as Android applies them when its manifest fails: one project can serve both apps without
        //      a platform condition (owner, 2026-12-11). With nothing else fetched the defaults stay.
        // [CN] 非字典的清单（例如控制台中标为 STRING）无效；字典形式的清单需要清单加载器的字典入口，iOS 还没有。两种情况都略过清单，应用其余的值并带上错误，
        //      与 Android 清单失败时的做法相同：同一个项目无需平台条件即可同时服务两端（所有者，2026-12-11）。没有拉取到其他值时保留默认值。
        var remote = mapped
        var manifestError: Error?
        if let manifest = remote.removeValue(forKey: manifestKey) {
            manifestError = error(.unsupportedManifest, manifest is [String: Any]
                ? "The values have a \(manifestKey) parameter, which iOS does not apply yet (docs/Configuration-File.md, TODO)."
                : "The \(manifestKey) parameter is not a dictionary.")
        }
        if let manifestError, remote.isEmpty {
            return keep(manifestError)
        }
        var result = defaults
        result.merge(remote) { _, fetched in fetched }
        if let tabsError = CYLConfigurationValues.tabsError(result) {
            return keep(tabsError)
        }
        return CYLRemoteConfigResult(configuration: result, isRemote: true, error: manifestError)
    }
}
