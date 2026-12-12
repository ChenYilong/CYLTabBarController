//
//  CYLRemoteConfigInterfacesTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import XCTest
import CYLTabBarController

/**
 [EN] The interfaces of the remote configuration on iOS (docs/Configuration-File.md, "Remote configuration interfaces"): a
      source fetches, a mapper maps into the library's own configuration, the loader merges over the defaults. Ported one to
      one from Android's `CYLRemoteConfigInterfacesTest` and the version cases of `CYLConfigurationVersionAndRoutesTest`, so
      the two platforms are held to the same cases. A made-up second service ("acme") proves that a new service needs a
      source and a mapper only.
 [CN] iOS 上远程配置的接口（docs/Configuration-File.md，“Remote configuration interfaces”）：source 负责拉取，mapper 映射为本库自己的配置，
      loader 合并到默认值之上。逐条移植自 Android 的 `CYLRemoteConfigInterfacesTest` 与 `CYLConfigurationVersionAndRoutesTest` 中的版本用例，
      两个平台因此遵守同样的用例。虚构的第二个服务（“acme”）证明：新增服务只需要一个 source 和一个 mapper。
 */
final class CYLRemoteConfigInterfacesTests: XCTestCase {

    private let defaults: [String: Any] = [
        "CYLTabBarControllerStyleType": "default",
        "CYLTabBarControllerTabBarItemsAttributes": [
            ["CYLTabBarItemIdentifier": "home", "CYLTabBarItemTitle": "Home"],
            ["CYLTabBarItemIdentifier": "me", "CYLTabBarItemTitle": "Me"],
        ],
    ]

    private final class FakeSource: NSObject, CYLRemoteConfigSource {
        let identifier: String
        private let payload: CYLRemoteConfigPayload?
        private let failure: Error?
        private(set) var fetches = 0

        init(_ identifier: String, _ payload: CYLRemoteConfigPayload?, failure: Error? = nil) {
            self.identifier = identifier
            self.payload = payload
            self.failure = failure
        }

        func fetch(completion: @escaping (CYLRemoteConfigPayload?, Error?) -> Void) {
            fetches += 1
            completion(payload, failure)
        }
    }

    private final class BlockMapper: NSObject, CYLRemoteConfigMapper {
        let sourceIdentifier: String
        private let block: (CYLRemoteConfigPayload) throws -> [String: Any]

        init(_ sourceIdentifier: String, _ block: @escaping (CYLRemoteConfigPayload) throws -> [String: Any]) {
            self.sourceIdentifier = sourceIdentifier
            self.block = block
        }

        func configuration(with payload: CYLRemoteConfigPayload) throws -> [String: Any] {
            try block(payload)
        }
    }

    private func load(_ source: CYLRemoteConfigSource, mapper: CYLRemoteConfigMapper? = nil,
                      defaults: [String: Any]? = nil) -> CYLRemoteConfigResult {
        var result: CYLRemoteConfigResult?
        var calls = 0
        CYLRemoteConfigLoader(source: source, mapper: mapper).load(defaults: defaults ?? self.defaults) {
            result = $0
            calls += 1
        }
        XCTAssertEqual(calls, 1, "the loader calls back once")
        return result!
    }

    private func code(_ error: Error?) -> Int? {
        (error as NSError?).map { $0.domain == cylTabBarConfigurationErrorDomain ? $0.code : -1 }
    }

    override func tearDown() {
        CYLRemoteConfigMappers.unregister(sourceIdentifier: "acme")
        CYLRemoteConfigMappers.register(CYLFirebaseRemoteConfigMapper.shared)
        super.tearDown()
    }

    // MARK: - Mapper 映射器

    func testFirebaseMapperIsRegisteredAndMapsFlatParameters() throws {
        XCTAssertTrue(CYLRemoteConfigMappers.mapper(forSourceIdentifier: "firebase") === CYLFirebaseRemoteConfigMapper.shared)
        let payload = CYLRemoteConfigPayload(sourceIdentifier: "firebase", values: [
            "CYLTabBarControllerStyleType": "flatDesign",
            "welcome_message": "Hello",
            "CYLTabBarControllerTitlePositionAdjustment": "[0,-2]",
        ])
        let configuration = try CYLFirebaseRemoteConfigMapper.shared.configuration(with: payload)
        XCTAssertEqual(configuration["CYLTabBarControllerStyleType"] as? String, "flatDesign")
        XCTAssertEqual(configuration["CYLTabBarControllerTitlePositionAdjustment"] as? [Int], [0, -2])
        XCTAssertNil(configuration["welcome_message"], "the app's other parameters are not read")
    }

    func testAStringValueTypeKeepsTheTextAsText() throws {
        let values = ["CYLTabBarControllerContext": "12", "CYLTabBarControllerStyleType": "default"]
        let untyped = try CYLFirebaseRemoteConfigMapper.shared.configuration(
            with: CYLRemoteConfigPayload(sourceIdentifier: "firebase", values: values))
        XCTAssertTrue(untyped["CYLTabBarControllerContext"] is NSNumber, "without a type the scalar is typed by its look")
        let typed = try CYLFirebaseRemoteConfigMapper.shared.configuration(
            with: CYLRemoteConfigPayload(sourceIdentifier: "firebase", values: values,
                                         valueTypes: ["CYLTabBarControllerContext": CYLRemoteConfigValueType.string.rawValue as NSNumber]))
        XCTAssertEqual(typed["CYLTabBarControllerContext"] as? String, "12")
        XCTAssertEqual(CYLRemoteConfigValueType(name: " json "), .json)
        XCTAssertNil(CYLRemoteConfigValueType(name: "DATE"))
        XCTAssertNil(CYLRemoteConfigValueType(name: nil))
    }

    // [EN] Verified on iOS (the Android twin is marked UNVERIFIED): a tab list typed STRING in the console stays a list.
    // [CN] 已在 iOS 上验证（Android 的对应测试标为未验证）：控制台中标为 STRING 的 Tab 列表仍是列表。
    func testAStringTypedTabListStaysParsed() throws {
        let payload = CYLRemoteConfigPayload(
            sourceIdentifier: "firebase",
            values: ["CYLTabBarControllerTabBarItemsAttributes": #"[{"CYLTabBarItemIdentifier":"home","CYLTabBarItemTitle":"Home"}]"#],
            valueTypes: ["CYLTabBarControllerTabBarItemsAttributes": CYLRemoteConfigValueType.string.rawValue as NSNumber])
        let configuration = try CYLFirebaseRemoteConfigMapper.shared.configuration(with: payload)
        XCTAssertTrue(configuration["CYLTabBarControllerTabBarItemsAttributes"] is [Any])
    }

    // MARK: - Loader 加载器

    func testLoaderPutsTheFetchedValuesOverTheDefaults() {
        let source = FakeSource("firebase", CYLRemoteConfigPayload(sourceIdentifier: "firebase",
                                                                   values: ["CYLTabBarControllerStyleType": "flatDesign"]))
        let result = load(source)
        XCTAssertTrue(result.isRemote)
        XCTAssertNil(result.error)
        XCTAssertEqual(result.configuration["CYLTabBarControllerStyleType"] as? String, "flatDesign")
        // [EN] Only the style came from the service: the tabs are still the ones of the defaults. [CN] 只有样式来自服务：Tab 仍是默认值中的。
        XCTAssertEqual(result.configuration["CYLTabBarControllerTabBarItemsAttributes"] as? NSArray,
                       defaults["CYLTabBarControllerTabBarItemsAttributes"] as? NSArray)
        XCTAssertEqual(source.fetches, 1)
    }

    // [EN] A manifest that is not a dictionary is left out like any manifest; the other values here leave no tab, so the defaults
    //      stay with that error. [CN] 非字典的清单与任何清单一样被略过；这里其余的值没有留下任何 Tab，因此保留默认值并报告该错误。
    func testAManifestThatIsNotADictionaryIsLeftOut() {
        let noTabs = load(FakeSource("firebase", CYLRemoteConfigPayload(sourceIdentifier: "firebase", values: [
            "CYLTabBarManifest": "not a manifest", "CYLTabBarControllerTabBarItemsAttributes": "[]"])))
        XCTAssertFalse(noTabs.isRemote)
        XCTAssertNotNil(noTabs.error)
        XCTAssertNotEqual(code(noTabs.error), CYLTabBarConfigurationErrorCode.unsupportedManifest.rawValue, "the missing tabs are the reason")
        XCTAssertEqual(noTabs.configuration as NSDictionary, defaults as NSDictionary)
        let result = load(FakeSource("firebase", CYLRemoteConfigPayload(sourceIdentifier: "firebase", values: [
            "CYLTabBarManifest": "not a manifest", "CYLTabBarControllerStyleType": "flatDesign"])))
        XCTAssertTrue(result.isRemote)
        XCTAssertEqual(code(result.error), CYLTabBarConfigurationErrorCode.unsupportedManifest.rawValue)
        XCTAssertEqual(result.configuration["CYLTabBarControllerStyleType"] as? String, "flatDesign")
        XCTAssertNil(result.configuration["CYLTabBarManifest"])
    }

    // [EN] iOS has no dictionary entry point on its manifest loader yet (Android downloads the manifest's images). One project serves
    //      both apps, so the manifest is left out, the other fetched values are applied and the error names the manifest (owner,
    //      2026-12-11). A manifest alone keeps the defaults. The open item is in docs/Configuration-File.md.
    // [CN] iOS 的清单加载器还没有字典入口（Android 会下载清单的图片）。同一个项目同时服务两端，因此略过清单，应用其余拉取到的值，错误指明清单（所有者，
    //      2026-12-11）。只有清单时保留默认值。未完成项见 docs/Configuration-File.md。
    func testAManifestParameterIsLeftOutAndTheOtherValuesApply() {
        let manifest = #"{"schemaVersion": 1, "configuration": {}}"#
        let result = load(FakeSource("firebase", CYLRemoteConfigPayload(sourceIdentifier: "firebase", values: [
            "CYLTabBarManifest": manifest, "CYLTabBarControllerStyleType": "flatDesign"])))
        XCTAssertTrue(result.isRemote)
        XCTAssertEqual(code(result.error), CYLTabBarConfigurationErrorCode.unsupportedManifest.rawValue)
        XCTAssertEqual(result.configuration["CYLTabBarControllerStyleType"] as? String, "flatDesign")
        XCTAssertNil(result.configuration["CYLTabBarManifest"], "the manifest is not passed on")
        XCTAssertEqual(result.configuration["CYLTabBarControllerTabBarItemsAttributes"] as? NSArray,
                       defaults["CYLTabBarControllerTabBarItemsAttributes"] as? NSArray)
        let alone = load(FakeSource("firebase", CYLRemoteConfigPayload(sourceIdentifier: "firebase", values: ["CYLTabBarManifest": manifest])))
        XCTAssertFalse(alone.isRemote)
        XCTAssertEqual(code(alone.error), CYLTabBarConfigurationErrorCode.unsupportedManifest.rawValue)
        XCTAssertEqual(alone.configuration as NSDictionary, defaults as NSDictionary)
    }

    func testAMapperThatThrowsAnythingKeepsTheDefaults() {
        let broken = BlockMapper("acme") { _ in throw NSError(domain: "acme", code: 42) }
        let result = load(FakeSource("acme", CYLRemoteConfigPayload(sourceIdentifier: "acme", values: [:])), mapper: broken)
        XCTAssertFalse(result.isRemote)
        XCTAssertEqual((result.error as NSError?)?.domain, "acme")
        XCTAssertEqual(result.configuration as NSDictionary, defaults as NSDictionary)
    }

    func testAFailedFetchKeepsTheDefaults() {
        let failure = NSError(domain: NSURLErrorDomain, code: NSURLErrorNotConnectedToInternet)
        let result = load(FakeSource("firebase", nil, failure: failure))
        XCTAssertFalse(result.isRemote)
        XCTAssertTrue((result.error as NSError?) === failure)
        XCTAssertEqual(result.configuration as NSDictionary, defaults as NSDictionary)
        // [EN] No payload and no error: still a failure, never a silent success. [CN] 没有内容也没有错误：仍是失败，绝不是静默的成功。
        let nothing = load(FakeSource("firebase", nil))
        XCTAssertFalse(nothing.isRemote)
        XCTAssertEqual(code(nothing.error), CYLTabBarConfigurationErrorCode.network.rawValue)
    }

    func testInvalidValuesAndMissingMappersKeepTheDefaults() {
        let invalid = load(FakeSource("firebase", CYLRemoteConfigPayload(sourceIdentifier: "firebase", values: [
            "CYLTabBarControllerTabBarItemsAttributes": #"[{"broken""#])))
        XCTAssertFalse(invalid.isRemote)
        XCTAssertEqual(invalid.configuration as NSDictionary, defaults as NSDictionary)
        XCTAssertEqual(code(invalid.error), CYLTabBarConfigurationErrorCode.invalidSyntax.rawValue)

        let unknown = load(FakeSource("nobody", CYLRemoteConfigPayload(sourceIdentifier: "nobody",
                                                                       values: ["CYLTabBarControllerStyleType": "x"])))
        XCTAssertFalse(unknown.isRemote)
        XCTAssertEqual(code(unknown.error), CYLTabBarConfigurationErrorCode.unsupportedFormat.rawValue)

        // [EN] A console edit that leaves no tab never reaches the tab bar. [CN] 导致没有 Tab 的控制台编辑不会到达 TabBar。
        let noTabs = load(FakeSource("firebase", CYLRemoteConfigPayload(sourceIdentifier: "firebase", values: [
            "CYLTabBarControllerTabBarItemsAttributes": "[]"])))
        XCTAssertFalse(noTabs.isRemote)
        XCTAssertEqual(code(noTabs.error), CYLTabBarConfigurationErrorCode.noTabs.rawValue)
        XCTAssertEqual(noTabs.configuration as NSDictionary, defaults as NSDictionary)

        // [EN] Nor does an item with no key: `{}` and `[{}]` are no tab (as on Android). [CN] 没有任何 key 的条目同样如此：`{}` 与 `[{}]` 不是 Tab（与 Android 一致）。
        for text in ["{}", "[{}]"] {
            let empty = load(FakeSource("firebase", CYLRemoteConfigPayload(sourceIdentifier: "firebase", values: [
                "CYLTabBarControllerTabBarItemsAttributes": text])))
            XCTAssertFalse(empty.isRemote, text)
            XCTAssertEqual(code(empty.error), CYLTabBarConfigurationErrorCode.noTabs.rawValue, text)
            XCTAssertEqual(empty.configuration as NSDictionary, defaults as NSDictionary, text)
        }
    }

    func testANewServiceNeedsOnlyASourceAndAMapper() {
        // [EN] "acme" delivers its own shape: {"tabs": ["shop:Shop", "me:Me"], "skin": "flatDesign"}. Its mapper turns that into the
        //      library's keys; nothing else of the library changes. [CN] “acme” 下发自己的格式；其映射器把它转换为本库的 key，库的其他部分都不用改。
        let acme = BlockMapper("acme") { payload in
            let tabs = (payload.values["tabs"] as? [String] ?? []).map { entry -> [String: Any] in
                let parts = entry.split(separator: ":").map(String.init)
                return ["CYLTabBarItemIdentifier": parts[0], "CYLTabBarItemTitle": parts[1]]
            }
            return ["CYLTabBarControllerTabBarItemsAttributes": tabs, "CYLTabBarControllerStyleType": payload.values["skin"] ?? ""]
        }
        CYLRemoteConfigMappers.register(acme)
        let payload = CYLRemoteConfigPayload(sourceIdentifier: "acme", values: ["tabs": ["shop:Shop", "me:Me"], "skin": "flatDesign"])
        let result = load(FakeSource("acme", payload))
        XCTAssertTrue(result.isRemote)
        XCTAssertEqual(result.configuration["CYLTabBarControllerStyleType"] as? String, "flatDesign")
        let identifiers = (result.configuration["CYLTabBarControllerTabBarItemsAttributes"] as? [[String: Any]])?
            .map { $0["CYLTabBarItemIdentifier"] as? String }
        XCTAssertEqual(identifiers, ["shop", "me"])
        // [EN] An explicit mapper wins over the registry. [CN] 显式传入的映射器优先于注册表。
        CYLRemoteConfigMappers.unregister(sourceIdentifier: "acme")
        XCTAssertTrue(load(FakeSource("acme", payload), mapper: acme).isRemote)
    }

    // MARK: - Versions 版本

    private func configuration(version: Any?) -> [String: Any] {
        var configuration: [String: Any] = ["CYLTabBarControllerStyleType": "default",
                                            "CYLTabBarControllerTabBarItemsAttributes": [["CYLTabBarItemIdentifier": "home", "CYLTabBarItemTitle": "Home"]]]
        if let version {
            configuration[cylTabBarControllerConfigurationVersion] = ["versionNumber": version]
        }
        return configuration
    }

    private func load(defaults: [String: Any], remoteVersion: Int?) -> CYLRemoteConfigResult {
        var values: [String: Any] = ["CYLTabBarControllerStyleType": "flatDesign"]
        if let remoteVersion {
            values[cylTabBarControllerConfigurationVersion] = #"{"versionNumber": \#(remoteVersion)}"#
        }
        return load(FakeSource("firebase", CYLRemoteConfigPayload(sourceIdentifier: "firebase", values: values)), defaults: defaults)
    }

    func testATemplatesVersionBecomesTheVersionOfTheConfiguration() throws {
        // [EN] The REST API writes the int64 versionNumber as a string. [CN] REST API 把 int64 的 versionNumber 写成字符串。
        let template = #"""
        {"version": {"versionNumber": "12", "updateTime": "2026-11-20T01:02:03Z", "description": "winter skin",
          "updateOrigin": "CONSOLE", "updateType": "INCREMENTAL_UPDATE", "updateUser": {"email": "someone@example.com"}},
         "parameters": {"CYLTabBarControllerStyleType": {"defaultValue": {"value": "flatDesign"}, "valueType": "STRING"},
          "CYLTabBarControllerTabBarItemsAttributes": {"defaultValue": {"value": "[{\"CYLTabBarItemTitle\": \"Home\"}]"}, "valueType": "JSON"}}}
        """#
        let configuration = try CYLTabBarConfigurationParser.dictionary(with: Data(template.utf8), format: .JSON)
        XCTAssertEqual(CYLTabBarConfigurationParser.versionNumber(ofConfiguration: configuration), 12)
        let version = try XCTUnwrap(configuration[cylTabBarControllerConfigurationVersion] as? [String: Any])
        XCTAssertEqual(version["description"] as? String, "winter skin")
        XCTAssertEqual(version["updateOrigin"] as? String, "CONSOLE")
        XCTAssertNil(version["updateUser"], "who published it is not copied into the app")
        XCTAssertEqual(configuration["CYLTabBarControllerStyleType"] as? String, "flatDesign")
        // [EN] A version alone, with no "CYL…" parameter, is still an empty template. [CN] 只有版本、没有 "CYL…" 参数的模板仍是空模板。
        let empty = #"{"version": {"versionNumber": "3"}, "parameters": {"welcome_message": {"defaultValue": {"value": "Hi"}}}}"#
        XCTAssertThrowsError(try CYLTabBarConfigurationParser.dictionary(with: Data(empty.utf8), format: .JSON)) { error in
            XCTAssertEqual((error as NSError).code, CYLTabBarConfigurationErrorCode.empty.rawValue)
        }
    }

    func testVersionNumberReadsNumbersAndNumericStrings() {
        XCTAssertEqual(CYLTabBarConfigurationParser.versionNumber(ofConfiguration: configuration(version: 7)), 7)
        XCTAssertEqual(CYLTabBarConfigurationParser.versionNumber(ofConfiguration: configuration(version: " 8 ")), 8)
        XCTAssertNil(CYLTabBarConfigurationParser.versionNumber(ofConfiguration: configuration(version: "x")))
        XCTAssertNil(CYLTabBarConfigurationParser.versionNumber(ofConfiguration: configuration(version: nil)))
    }

    func testARemoteConfigurationOlderThanTheAppsOwnIsRefused() {
        let defaults = configuration(version: 10)
        XCTAssertTrue(load(defaults: defaults, remoteVersion: 11).isRemote, "higher")
        XCTAssertTrue(load(defaults: defaults, remoteVersion: 10).isRemote, "the same number: the fetched values apply")
        let stale = load(defaults: defaults, remoteVersion: 9)
        XCTAssertFalse(stale.isRemote)
        XCTAssertEqual(stale.configuration as NSDictionary, defaults as NSDictionary)
        XCTAssertEqual(code(stale.error), CYLTabBarConfigurationErrorCode.notEligible.rawValue)
        XCTAssertTrue(load(defaults: defaults, remoteVersion: nil).isRemote, "no number in the remote values: they apply")
        XCTAssertTrue(load(defaults: configuration(version: nil), remoteVersion: 1).isRemote, "no number in the defaults: they apply")
        // [EN] A rollback is a new, higher number with old content, so it applies. [CN] 回滚是带旧内容的新的更大编号，因此会被应用。
        XCTAssertEqual(CYLTabBarConfigurationParser.versionNumber(ofConfiguration: load(defaults: defaults, remoteVersion: 12).configuration), 12)
    }
}
