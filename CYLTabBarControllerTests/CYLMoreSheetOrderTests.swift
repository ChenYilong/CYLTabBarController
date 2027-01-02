//
//  CYLMoreSheetOrderTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import XCTest
@testable import CYLTabBarController

/**
 [EN] The tab order model against docs/More-Sheet-Cases.json, read by path, and the store with a fake reader and writer. The
      `moreBadge` group is not run: iOS keeps its rule, a dot on "More" for any folded badge.
 [CN] 按 docs/More-Sheet-Cases.json（按路径读取）检查 Tab 顺序模型，并用假读写检查存储。不运行 `moreBadge` 组：iOS 保持原规则，
      任一折叠 Tab 有角标时「更多」显示圆点。
 */
final class CYLMoreSheetOrderTests: XCTestCase {

    private typealias Case = [String: Any]

    private func file(_ name: String, path: StaticString = #filePath) throws -> Case {
        let url = URL(fileURLWithPath: "\(path)").deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("docs/\(name)")
        return try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Case)
    }

    private func group(_ name: String) throws -> [Case] {
        let group = try XCTUnwrap(file("More-Sheet-Cases.json")[name] as? [Case], name)
        XCTAssertFalse(group.isEmpty, name)
        return group
    }

    private func int(_ item: Case, _ key: String) throws -> Int {
        try XCTUnwrap(item[key] as? Int, "\(key) of \(item["id"] ?? "")")
    }

    private func strings(_ item: Case, _ key: String) throws -> [String] {
        try XCTUnwrap(item[key] as? [String], "\(key) of \(item["id"] ?? "")")
    }

    private func text(_ rows: [CYLMoreSheetRow]) -> [String] {
        rows.map { row in
            switch row {
            case .locked(let identifier): return "locked:\(identifier)"
            case .bar(let identifier): return "bar:\(identifier)"
            case .split: return "split"
            case .folded(let identifier): return "folded:\(identifier)"
            }
        }
    }

    func testSlotsAndLockedCounts() throws {
        let table = try XCTUnwrap(file("More-Sheet-Cases.json")["slotsFor"] as? [Case])
        XCTAssertFalse(table.isEmpty)
        for item in table {
            let capacity = item["capacity"] as? Int
            let slots = try XCTUnwrap(item["slotsByN"] as? [Int])
            let hasMore = try XCTUnwrap(item["hasMoreByN"] as? [Bool])
            for count in slots.indices {
                let layout = CYLPlusSymmetry.layout(tabCount: count, capacity: capacity)
                XCTAssertEqual(CYLTabOrder.slotsFor(layout: layout), slots[count], "c \(String(describing: capacity)) n \(count)")
                XCTAssertEqual(layout.hasMore, hasMore[count], "c \(String(describing: capacity)) n \(count)")
            }
        }
        for item in try group("effectiveLocked") {
            XCTAssertEqual(CYLTabOrder.effectiveLocked(try int(item, "locked"), slots: try int(item, "slots"), count: try int(item, "n")),
                           try int(item, "expected"), "\(item["id"] ?? "")")
        }
        let symmetric = try XCTUnwrap(file("PlusButton-Symmetry-Cases.json")["expected"] as? [Case])
        XCTAssertFalse(symmetric.isEmpty)
        for row in symmetric {
            let layout = CYLPlusSymmetry.layout(tabCount: try int(row, "n"), capacity: row["capacity"] as? Int)
            let slots = try XCTUnwrap(row["visible"] as? [Int]).count
            XCTAssertEqual(CYLTabOrder.slotsFor(layout: layout), slots, "\(row)")
            XCTAssertEqual(layout.more.count, try XCTUnwrap(row["more"] as? [Int]).count, "\(row)")
            let order = (0..<(try int(row, "n"))).map { "t\($0)" }
            let divider = CYLTabOrder.rows(order, slots: slots, locked: 0).firstIndex(of: .split)
            XCTAssertEqual(divider, layout.hasMore ? slots : nil, "\(row)")
        }
    }

    func testEligibleAndDecode() throws {
        for item in try group("eligible") {
            let current = try XCTUnwrap(item["current"] as? [Any]).map { $0 as? String }
            XCTAssertEqual(CYLTabOrder.eligible(current), try XCTUnwrap(item["expected"] as? Bool), "\(item["id"] ?? "")")
        }
        for item in try group("decode") {
            XCTAssertEqual(CYLTabOrder.decode(saved: item["saved"], current: try strings(item, "current"), locked: try int(item, "locked")),
                           try strings(item, "expected"), "\(item["id"] ?? "")")
        }
        for item in try group("decodeRaw") {
            let raw = item["raw"] as? String
            let store = CYLTabOrderStore(read: { _ in raw }, write: { _, _ in XCTFail("decode writes nothing") })
            XCTAssertEqual(CYLTabOrder.decode(saved: store.savedOrder(forKey: "k"), current: try strings(item, "current"),
                                              locked: try int(item, "locked")),
                           try strings(item, "expected"), "\(item["id"] ?? "")")
        }
    }

    func testRowsAndMoves() throws {
        for item in try group("rows") {
            let rows = CYLTabOrder.rows(try strings(item, "order"), slots: try int(item, "slots"), locked: try int(item, "locked"))
            XCTAssertEqual(text(rows), try strings(item, "expected"), "\(item["id"] ?? "")")
        }
        for item in try group("move") {
            XCTAssertEqual(CYLTabOrder.move(try strings(item, "order"), from: try int(item, "from"), to: try int(item, "to"),
                                            slots: try int(item, "slots"), locked: try int(item, "locked")),
                           item["expected"] as? [String], "\(item["id"] ?? "")")
        }
        for item in try group("moveNative") {
            XCTAssertEqual(CYLTabOrder.moveNative(try strings(item, "order"), from: try int(item, "from"), to: try int(item, "to"),
                                                  slots: try int(item, "slots"), locked: try int(item, "locked")),
                           item["expected"] as? [String], "\(item["id"] ?? "")")
        }
        for item in try group("moveStep") {
            XCTAssertEqual(CYLTabOrder.moveStep(try strings(item, "order"), index: try int(item, "index"), delta: try int(item, "delta"),
                                                locked: try int(item, "locked")),
                           item["expected"] as? [String], "\(item["id"] ?? "")")
        }
    }

    func testTargetDefaultResetAndFolded() throws {
        for item in try group("target") {
            let heights = try XCTUnwrap(item["heights"] as? [NSNumber]).map { $0.doubleValue }
            let from = try int(item, "from")
            // [EN] Null without a divider, never missing. [CN] 没有分隔行时为 null，但不能缺失。
            XCTAssertNotNil(item["splitIndex"], "\(item["id"] ?? "")")
            let to = CYLTabOrder.target(heights: heights, splitIndex: item["splitIndex"] as? Int, locked: try int(item, "locked"),
                                        from: from, top: try XCTUnwrap(item["top"] as? NSNumber).doubleValue)
            XCTAssertEqual(to, try int(item, "expected"), "\(item["id"] ?? "")")
            XCTAssertEqual(CYLTabOrder.move(try strings(item, "order"), from: from, to: to, slots: try int(item, "slots"),
                                            locked: try int(item, "locked")),
                           item["expectedOrder"] as? [String], "\(item["id"] ?? "")")
        }
        for item in try group("isDefault") {
            XCTAssertEqual(CYLTabOrder.isDefault(try strings(item, "order"), current: try strings(item, "current")),
                           try XCTUnwrap(item["expected"] as? Bool), "\(item["id"] ?? "")")
        }
        for item in try group("reset") {
            let current = try strings(item, "current")
            let expected = try strings(item, "expected")
            XCTAssertEqual(!CYLTabOrder.isDefault(try strings(item, "order"), current: current),
                           try XCTUnwrap(item["showsResetBefore"] as? Bool), "\(item["id"] ?? "")")
            XCTAssertEqual(CYLTabOrder.decode(saved: nil, current: current, locked: try int(item, "locked")), expected)
            XCTAssertEqual(!CYLTabOrder.isDefault(expected, current: current), try XCTUnwrap(item["showsResetAfter"] as? Bool))
        }
        for item in try group("isFolded") {
            XCTAssertEqual(CYLTabOrder.isFolded(try strings(item, "order"), identifier: try XCTUnwrap(item["tab"] as? String),
                                                slots: try int(item, "slots")),
                           try XCTUnwrap(item["expected"] as? Bool), "\(item["id"] ?? "")")
        }
    }

    func testStories() throws {
        for story in try group("stories") {
            var current = try strings(story, "current")
            var order: [String] = []
            let locked = try int(story, "locked")
            let slots = try int(story, "slots")
            for (index, step) in try XCTUnwrap(story["steps"] as? [Case]).enumerated() {
                let operation = try XCTUnwrap(step["op"] as? String)
                let label = "\(story["id"] ?? "").\(index + 1) \(operation)"
                switch operation {
                case "decode":
                    order = CYLTabOrder.decode(saved: step["saved"], current: current, locked: locked)
                case "move":
                    order = try XCTUnwrap(CYLTabOrder.move(order, from: try int(step, "from"), to: try int(step, "to"),
                                                           slots: slots, locked: locked), label)
                case "tabSet":
                    current = try strings(step, "current")
                    order = CYLTabOrder.decode(saved: order, current: current, locked: locked)
                case "reset":
                    order = current
                case "rows":
                    XCTAssertEqual(text(CYLTabOrder.rows(order, slots: slots, locked: locked)), try strings(step, "expected"), label)
                    continue
                case "isDefault":
                    XCTAssertEqual(CYLTabOrder.isDefault(order, current: current), step["expected"] as? Bool, label)
                    continue
                case "isFolded":
                    XCTAssertEqual(CYLTabOrder.isFolded(order, identifier: try XCTUnwrap(story["selected"] as? String), slots: slots),
                                   step["expected"] as? Bool, label)
                    continue
                default:
                    XCTFail("unknown step \(label)")
                }
                XCTAssertEqual(order, try strings(step, "expected"), label)
            }
        }
    }

    func testTheStoreWritesAndReadsAndIsOffWithoutAKey() {
        var values: [String: Any] = [:]
        var calls = 0
        let store = CYLTabOrderStore(read: { calls += 1; return values[$0] }, write: { calls += 1; values[$0] = $1 })
        for key in [nil, ""] as [String?] {
            store.save(["A"], forKey: key)
            XCTAssertNil(store.savedOrder(forKey: key))
        }
        XCTAssertEqual(calls, 0)
        store.save(["B", "A"], forKey: "k")
        XCTAssertEqual(store.savedOrder(forKey: "k") as? [String], ["B", "A"])
        values["k"] = 7
        XCTAssertNil(store.savedOrder(forKey: "k"))
        store.save(nil, forKey: "k")
        XCTAssertNil(values["k"])
    }
}
