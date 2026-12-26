//
//  CYLRiveOptionKeysTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import XCTest

@testable import CYLAnimatedItem

/**
 [EN] Which option of a Rive URL sets which value of the tab's configuration; no RiveRuntime needed. The options are the
      strings of `CYLAnimationKeys.m`, so a changed key value fails here too. Every value differs, so two swapped keys fail.
 [CN] Rive URL 的哪个选项设置配置中的哪个值；无需 RiveRuntime。选项使用 `CYLAnimationKeys.m` 中的字符串，因此 key 的值被改动也会在此失败。
      各值互不相同，因此两个 key 互换会失败。
 */
final class CYLRiveOptionKeysTests: XCTestCase {
    private let fileURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("tab.riv")

    func testEachOptionSetsItsOwnValue() {
        let configuration = CYLRiveTabBarItemAnimationConfiguration(fileURL: fileURL, options: [
            "artboard": "artboard value",
            "stateMachine": "state machine value",
            "active": "active property value",
            "duration": "2.5",
            "trigger": "trigger property value",
            "color": "#FF0000",
            "input": "input value",
            "triggerInput": "trigger input value",
            "animation": "animation value",
            "legacy": "1",
            "numberInput": "number input value",
            "values": "3, 5",
            "viewModelInstance": "light instance value",
            "darkViewModelInstance": "dark instance value",
        ])
        XCTAssertEqual(configuration.artboardName, "artboard value")
        XCTAssertEqual(configuration.stateMachineName, "state machine value")
        XCTAssertEqual(configuration.activePropertyPath, "active property value")
        XCTAssertEqual(configuration.activeDuration, 2.5)
        XCTAssertEqual(configuration.triggerPropertyPath, "trigger property value")
        XCTAssertEqual(configuration.lightColor, UIColor(red: 1, green: 0, blue: 0, alpha: 1))
        XCTAssertEqual(configuration.stateMachineInput, "input value")
        XCTAssertEqual(configuration.triggerInput, "trigger input value")
        XCTAssertEqual(configuration.animationName, "animation value")
        XCTAssertTrue(configuration.forcesLegacyRuntime)
        XCTAssertEqual(configuration.numberInput, "number input value")
        XCTAssertEqual(configuration.numberValues, [3, 5])
        XCTAssertEqual(configuration.viewModelInstanceName, "light instance value")
        XCTAssertEqual(configuration.darkViewModelInstanceName, "dark instance value")
    }

    func testNoOptionsGiveTheDefaults() {
        let configuration = CYLRiveTabBarItemAnimationConfiguration(fileURL: fileURL, options: [:])
        XCTAssertNil(configuration.artboardName)
        XCTAssertNil(configuration.stateMachineName)
        XCTAssertEqual(configuration.activePropertyPath, "active")
        XCTAssertEqual(configuration.activeDuration, 1)
        XCTAssertNil(configuration.triggerPropertyPath)
        XCTAssertNil(configuration.lightColor)
        XCTAssertNil(configuration.viewModelInstanceName)
        XCTAssertNil(configuration.darkViewModelInstanceName)
        XCTAssertTrue(configuration.numberValues.isEmpty)
        XCTAssertFalse(configuration.usesLegacyRuntime)
    }
}
