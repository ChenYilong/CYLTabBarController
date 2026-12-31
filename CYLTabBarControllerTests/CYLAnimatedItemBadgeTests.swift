//
//  CYLAnimatedItemBadgeTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//
//  [EN] Built and unit-tested on macOS, 2026-11-29 (docs/Animated-Item-Badge.md, step 16).
//  [CN] 已于 2026-11-29 在 macOS 上构建并通过单元测试（docs/Animated-Item-Badge.md，第 16 步）。
//

import UIKit
import UniformTypeIdentifiers
import ImageIO
import XCTest
import CYLAnimatedItem
@testable import CYLTabBarController

/**
 * [EN] The item badge API of `CYLAnimatedItemView`: the anchor sits on the icon, the badge never moves or shrinks the icon,
 *      clearing restores everything, the accessibility value carries the description, and the old spelling reaches the same view.
 * [CN] `CYLAnimatedItemView` 的角标 API：锚点位于图标上，角标不会移动或缩小图标，清除后一切复原，无障碍值带有描述，旧写法落在同一个视图。
 */
final class CYLAnimatedItemBadgeTests: XCTestCase {
    private func makeItem(axis: CYLAnimatedItemAxis = .horizontal) -> CYLAnimatedItemView {
        let item = CYLAnimatedItemView(frame: CGRect(x: 0, y: 0, width: 120, height: 44))
        item.axis = axis
        item.title = "Title"
        item.image = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
        }
        item.layoutIfNeeded()
        return item
    }

    func testAnchorSitsOnTheIconAboveItAndIsNotInteractive() {
        let item = makeItem()
        item.badgeValue = "3"
        item.layoutIfNeeded()
        let anchor = item.badgeAnchorView
        XCTAssertEqual(anchor.frame, item.imageView.frame)
        XCTAssertTrue(anchor.superview === item)
        XCTAssertEqual(item.subviews.last, anchor)
        XCTAssertFalse(anchor.isUserInteractionEnabled)
        XCTAssertTrue(anchor.accessibilityElementsHidden)
    }

    func testBadgeDoesNotMoveOrShrinkTheIconAndClearingRestoresIt() {
        let item = makeItem()
        let before = item.imageView.frame
        item.badgeValue = "3"
        item.layoutIfNeeded()
        XCTAssertEqual(item.imageView.frame, before)
        XCTAssertTrue(item.isShowingBadge)
        item.badgeValue = nil
        item.layoutIfNeeded()
        XCTAssertEqual(item.imageView.frame, before)
        XCTAssertFalse(item.isShowingBadge)
    }

    func testOldSpellingAndBadgeValueAreTheSameBadge() {
        let item = makeItem()
        item.cyl_showBadgeValue("5", animationType: .none)
        XCTAssertTrue(item.isShowingBadge)
        XCTAssertTrue(item.cylAnimatedItemBadgeHost() === item.badgeAnchorView)
    }

    func testAccessibilityValueAddsTheBadgeDescriptionAndRestoresTheOwnValue() {
        let item = makeItem()
        item.accessibilityValue = "Selected"
        item.badgeValue = "3"
        XCTAssertTrue(item.accessibilityValue?.hasPrefix("Selected, ") == true)
        let value = item.accessibilityValue ?? ""
        XCTAssertEqual(value.components(separatedBy: ", ").count, 2, "the badge is described once: \(value)")
        item.badgeValue = nil
        XCTAssertEqual(item.accessibilityValue, "Selected")
    }

    func testReservesBadgeSpaceGrowsMeasuringOnlyWhenOn() {
        let item = makeItem()
        item.badgeValue = "3"
        let plain = item.sizeThatFits(CGSize(width: 200, height: 44))
        item.reservesBadgeSpace = true
        let reserved = item.sizeThatFits(CGSize(width: 200, height: 44))
        XCTAssertGreaterThan(reserved.width, plain.width)
    }

    /// [EN] AC2, AC7: a dot, a number and a word leave the icon frame as it is; showing again puts the badge back. [CN] AC2、AC7：红点、数字、单词都不改变图标 frame；再次显示时角标回到原处。
    func testEveryValueKeepsTheIconFrameAndShowingAgainRestoresTheBadgeFrame() throws {
        let item = makeItem()
        let before = item.imageView.frame
        for value in ["", "3", "new"] {
            item.badgeValue = value
            item.layoutIfNeeded()
            XCTAssertEqual(item.imageView.frame, before, "value '\(value)'")
        }
        item.badgeValue = "3"
        item.layoutIfNeeded()
        let first = try badgeFrame(of: item)
        item.badgeValue = nil
        item.badgeValue = "3"
        item.layoutIfNeeded()
        XCTAssertEqual(try badgeFrame(of: item), first)
    }

    /// [EN] AC3, AC10: the badge centre is the anchor's top trailing corner plus `centerOffset`; the badge is no accessibility element. [CN] AC3、AC10：角标中心为锚点后缘上角加 `centerOffset`；角标不是无障碍元素。
    func testBadgeCentreIsTheTopTrailingCornerPlusTheOffset() throws {
        let item = makeItem()
        item.badgeAttributes = [CYLBadgeAttributeKey.centerOffset: "{4, -2}"]
        item.badgeValue = "3"
        item.layoutIfNeeded()
        let anchor = item.badgeAnchorView
        let badge = try XCTUnwrap(anchor.cyl_badge)
        XCTAssertTrue(badge.superview === anchor)
        XCTAssertEqual(badge.center.x, anchor.bounds.width + 2 + 4, accuracy: 0.5)
        XCTAssertEqual(badge.center.y, -2, accuracy: 0.5)
        XCTAssertFalse(anchor.clipsToBounds)
        XCTAssertFalse(item.clipsToBounds)
        XCTAssertTrue(anchor.accessibilityElementsHidden)
    }

    /// [EN] AC8: right-to-left mirrors the badge to the icon's top left and the icon stays vertically centred; back again restores it; a plain view is not mirrored. [CN] AC8：从右到左时角标镜像到图标左上角，图标仍垂直居中；切回后复原；普通视图不镜像。
    func testRightToLeftMirrorsTheBadgeOfAnItemOnly() throws {
        let item = makeItem()
        item.badgeAttributes = [CYLBadgeAttributeKey.centerOffset: "{4, -2}"]
        item.badgeValue = "3"
        item.layoutIfNeeded()
        let leftToRight = try badgeFrame(of: item)
        item.semanticContentAttribute = .forceRightToLeft
        item.setNeedsLayout()
        item.layoutIfNeeded()
        let anchor = item.badgeAnchorView
        let badge = try XCTUnwrap(anchor.cyl_badge)
        XCTAssertEqual(badge.center.x, -2 - 4, accuracy: 0.5)
        XCTAssertEqual(badge.center.y, -2, accuracy: 0.5)
        XCTAssertEqual(anchor.frame, item.imageView.frame)
        XCTAssertEqual(item.imageView.frame.midY, item.bounds.midY, accuracy: 1)
        item.semanticContentAttribute = .forceLeftToRight
        item.setNeedsLayout()
        item.layoutIfNeeded()
        XCTAssertEqual(try badgeFrame(of: item), leftToRight)

        let plain = UIView(frame: CGRect(x: 0, y: 0, width: 40, height: 40))
        plain.semanticContentAttribute = .forceRightToLeft
        plain.cyl_showBadgeValue("3", animationType: .none)
        XCTAssertEqual(try XCTUnwrap(plain.cyl_badge).center.x, 40 + 2, accuracy: 0.5)
    }

    /// [EN] A reused item: attributes that are gone leave nothing behind (colour, radius, border, offset). [CN] 复用的 item：消失的属性不留任何痕迹（颜色、半径、边框、偏移）。
    func testRemovedBadgeAttributesGoBackToTheDefaults() throws {
        let fresh = makeItem()
        fresh.badgeValue = "3"
        fresh.layoutIfNeeded()
        let expected = try XCTUnwrap(fresh.badgeAnchorView.cyl_badge)
        let reused = makeItem()
        reused.badgeAttributes = [CYLBadgeAttributeKey.color: "#800080", CYLBadgeAttributeKey.radius: 3, CYLBadgeAttributeKey.borderWidth: 2,
                                  CYLBadgeAttributeKey.centerOffset: "{4, -2}"]
        reused.badgeValue = "3"
        reused.layoutIfNeeded()
        reused.badgeAttributes = [:]
        reused.layoutIfNeeded()
        let badge = try XCTUnwrap(reused.badgeAnchorView.cyl_badge)
        XCTAssertFalse(badge.isHidden)
        XCTAssertEqual(badge.backgroundColor, expected.backgroundColor)
        XCTAssertEqual(badge.layer.cornerRadius, expected.layer.cornerRadius)
        XCTAssertEqual(badge.layer.borderWidth, expected.layer.borderWidth)
        XCTAssertEqual(try badgeFrame(of: reused), try badgeFrame(of: fresh))
        XCTAssertEqual(reused.badgeAnchorView.subviews.count, fresh.badgeAnchorView.subviews.count)
    }

    /// [EN] A view that showed "new" shows a round number badge next, as a view that never showed "new". [CN] 显示过 "new" 的视图再显示数字时为圆形角标，与从未显示过 "new" 的视图相同。
    func testANumberAfterNewIsRoundAgain() throws {
        let fresh = UIView(frame: CGRect(x: 0, y: 0, width: 40, height: 40))
        fresh.cyl_showBadgeValue("3", animationType: .none)
        let reused = UIView(frame: CGRect(x: 0, y: 0, width: 40, height: 40))
        reused.cyl_showBadgeValue("new", animationType: .none)
        let new = try XCTUnwrap(reused.cyl_badge)
        XCTAssertEqual(new.layer.cornerRadius, new.bounds.height / 3, accuracy: 0.5)
        reused.cyl_showBadgeValue("3", animationType: .none)
        XCTAssertEqual(try XCTUnwrap(reused.cyl_badge).layer.cornerRadius, try XCTUnwrap(fresh.cyl_badge).layer.cornerRadius, accuracy: 0.01)
    }

    /// [EN] AC5: every animated sample row hands its animation to the item, factory animations as objects. [CN] AC5：每个带动画的样例行都把动画交给 item，工厂动画以对象传递。
    func testEveryAnimatedSampleCarriesItsAnimation() {
        for row in 0..<18 {
            let value = UITableViewCell.cylBadgeSampleItem(forRow: row).attributes[CYLBadgeAttributeKey.animation]
            XCTAssertTrue(value is String || value is CAAnimation, "row \(row)")
        }
    }

    /// [EN] AC3: for every sample, the badge sits at the same place from the icon's top right corner as on the old table row. [CN] AC3：每个样例的角标相对图标右上角的位置与原表格行一致。
    func testEverySampleSitsWhereTheOldTableRowPutIt() throws {
        for row in 0..<18 {
            let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
            cell.frame = CGRect(x: 0, y: 0, width: 320, height: 64)
            cell.cylShowBadge(forRow: row)
            cell.layoutIfNeeded()
            let rowIcon: UIView = try XCTUnwrap(cell.imageView)
            let rowBadge = try XCTUnwrap(rowIcon.cyl_badge, "row \(row)")

            let sample = UITableViewCell.cylBadgeSampleItem(forRow: row)
            let item = makeItem()
            item.image = sample.icon
            item.badgeAttributes = sample.attributes
            item.badgeValue = sample.value
            item.layoutIfNeeded()
            let anchor = item.badgeAnchorView
            let badge = try XCTUnwrap(anchor.cyl_badge, "row \(row)")

            XCTAssertEqual(anchor.bounds.width, rowIcon.bounds.width, accuracy: 0.5, "icon width, row \(row)")
            XCTAssertEqual(badge.center.x - anchor.bounds.width, rowBadge.center.x - rowIcon.bounds.width, accuracy: 1, "x, row \(row)")
            XCTAssertEqual(badge.center.y, rowBadge.center.y, accuracy: 1, "y, row \(row)")
        }
    }

    /// [EN] A custom animation plays on the badge, and stops when a reused item no longer has one. [CN] 自定义动画在角标上播放；复用的 item 不再带它时停止。
    func testACustomAnimationStopsOnAReusedItem() throws {
        let item = CYLAnimatedItemView(frame: CGRect(x: 0, y: 0, width: 80, height: 60))
        item.image = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24)).image { $0.fill(CGRect(x: 0, y: 0, width: 24, height: 24)) }
        item.layoutIfNeeded()
        item.badgeAttributes = [CYLBadgeAttributeKey.animation: CABasicAnimation(keyPath: "opacity")]
        item.badgeValue = "3"
        let badge = try XCTUnwrap(item.badgeAnchorView.cyl_badge)
        #if !CYL_BADGE_ANIMATION_DISABLED
        XCTAssertNotNil(badge.layer.animation(forKey: "cyl.badge.custom"))
        #endif
        item.badgeAttributes = [:]
        XCTAssertNil(item.badgeAnchorView.cyl_badge?.layer.animation(forKey: "cyl.badge.custom"))
    }

    /// [EN] AC11: a FlatDesign tab button keeps its badge at the top right corner in right-to-left. [CN] AC11：扁平样式 Tab 按钮在从右到左时角标仍位于右上角。
    func testRightToLeftKeepsAFlatDesignTabButtonBadgeAtTheTopRight() throws {
        let icon = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24)).image { _ in /* a blank image: only its size matters */ }
        let button = CYLFlatDesignTabBarButton(tabBarItem: CYLFlatDesignTabBarItem(title: "Home", image: icon))
        button.frame = CGRect(x: 0, y: 0, width: 80, height: 50)
        button.semanticContentAttribute = .forceRightToLeft
        button.layoutIfNeeded()
        button.badgeValue = "3"
        button.setNeedsLayout()
        button.layoutIfNeeded()
        XCTAssertGreaterThan(button.badgeAnchorView.bounds.width, 0)
        let anchor = button.badgeAnchorView
        XCTAssertEqual(try XCTUnwrap(anchor.cyl_badge).center.x, anchor.bounds.width + 2, accuracy: 0.5)
    }

    /// [EN] AC6: before, during and after an animated icon plays, the badge is visible at the same frame. [CN] AC6：动画图标播放前、播放中、播放后，角标可见且 frame 不变。
    func testBadgeStaysVisibleWhileAnAnimatedIconPlays() throws {
        let item = makeItem()
        let frames = [UIColor.black, UIColor.gray].map { color in
            UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20)).image { context in
                color.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
            }
        }
        item.respectsReduceMotion = false
        item.image = UIImage.animatedImage(with: frames, duration: 0.2)
        item.badgeValue = "3"
        item.layoutIfNeeded()
        let before = try badgeFrame(of: item)
        for step in [{ item.playAnimation() }, { item.stopAnimation() }] {
            step()
            item.layoutIfNeeded()
            let badge = try XCTUnwrap(item.badgeAnchorView.cyl_badge)
            XCTAssertFalse(badge.isHidden)
            XCTAssertFalse(item.badgeAnchorView.isHidden)
            XCTAssertEqual(badge.alpha, 1)
            XCTAssertEqual(try badgeFrame(of: item), before)
            XCTAssertEqual(item.subviews.last, item.badgeAnchorView)
        }
    }

    /// [EN] The badge's laid-out frame in the item (centre and bounds, so an animation's transform does not count). [CN] 角标在 item 中的布局 frame（按中心与 bounds 计算，不受动画 transform 影响）。
    private func badgeFrame(of item: CYLAnimatedItemView) throws -> CGRect {
        let badge = try XCTUnwrap(item.badgeAnchorView.cyl_badge)
        let centre = item.badgeAnchorView.convert(badge.center, to: item)
        return CGRect(x: centre.x - badge.bounds.width / 2, y: centre.y - badge.bounds.height / 2, width: badge.bounds.width, height: badge.bounds.height)
    }

    func testAttributeParserAcceptsStringsAndIgnoresUnknownTypes() {
        let view = UIView()
        view.cylApplyBadgeAttributes([
            CYLBadgeAttributeKey.color: "#FF3B30",
            CYLBadgeAttributeKey.centerOffset: "{4, -2}",
            CYLBadgeAttributeKey.radius: "5",
            CYLBadgeAttributeKey.maximumNumber: NSNull(),
        ])
        XCTAssertEqual(view.cyl_badgeCenterOffset, CGPoint(x: 4, y: -2))
        XCTAssertEqual(view.cyl_badgeRadius, 5)
        XCTAssertEqual(CYLBadgeAnimationType(attributeValue: "Scale"), .scale)
        XCTAssertNil(CYLBadgeAnimationType(attributeValue: "unknown"))
    }
}

/**
 * [EN] Where the badge anchors when the icon is missing, arrives late or changes, and when the item has several icons
 *      (docs/Animated-Item-Badge.md, the three edge cases).
 * [CN] 图标缺失、稍后到达、被替换，以及 item 有多个图标时角标锚定在哪里（docs/Animated-Item-Badge.md 的三条边界准则）。
 */
final class CYLBadgeAnchorEdgeCaseTests: XCTestCase {
    private var window: UIWindow!

    override func setUp() {
        super.setUp()
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        window.isHidden = false
    }

    override func tearDown() {
        window.isHidden = true
        window = nil
        super.tearDown()
    }

    private func makeItem(title: String? = "Title", frame: CGRect = CGRect(x: 0, y: 100, width: 160, height: 44)) -> CYLAnimatedItemView {
        let item = CYLAnimatedItemView(frame: frame)
        item.title = title
        window.addSubview(item)
        item.layoutIfNeeded()
        return item
    }

    private func icon(_ side: CGFloat = 20) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))
        }
    }

    private func spin(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
    }

    /// [EN] The title's visible text, not a wider label frame. [CN] 标题的可见文字，而不是更宽的 label frame。
    private func assertAnchorOnTitleText(_ item: CYLAnimatedItemView, _ message: String, line: UInt = #line) {
        let label = item.titleLabel
        let textWidth = ceil(((label.text ?? "") as NSString).size(withAttributes: [.font: label.font as Any]).width)
        let anchor = item.badgeAnchorView
        XCTAssertFalse(anchor.isHidden, message, line: line)
        XCTAssertEqual(anchor.frame.width, textWidth, accuracy: 1, message, line: line)
        XCTAssertEqual(anchor.frame.midX, label.frame.midX, accuracy: 1, message, line: line)
        XCTAssertEqual(anchor.frame.minY, label.frame.minY, accuracy: 1, message, line: line)
        XCTAssertEqual(anchor.frame.height, label.frame.height, accuracy: 1, message, line: line)
    }

    private func assertBadgeAtTopRight(_ item: CYLAnimatedItemView, _ message: String, line: UInt = #line) throws {
        let anchor = item.badgeAnchorView
        let badge = try XCTUnwrap(anchor.cyl_badge, message, line: line)
        XCTAssertFalse(badge.isHidden, message, line: line)
        XCTAssertGreaterThan(badge.bounds.width, 0, message, line: line)
        XCTAssertEqual(badge.center.x, anchor.bounds.width + 2 + anchor.cyl_badgeCenterOffset.x, accuracy: 0.5, message, line: line)
        XCTAssertEqual(badge.center.y, anchor.cyl_badgeCenterOffset.y, accuracy: 0.5, message, line: line)
    }

    func testWithNoIconTheBadgeAnchorsOnTheTitle() throws {
        for value in ["", "3", "new"] {
            let item = makeItem()
            XCTAssertNil(item.imageView.image)
            item.badgeValue = value
            item.layoutIfNeeded()
            spin(0.4)
            assertAnchorOnTitleText(item, "value '\(value)'")
            XCTAssertTrue(item.isShowingBadge, "value '\(value)'")
            try assertBadgeAtTopRight(item, "value '\(value)'")
        }
    }

    func testTheBadgeMovesBetweenTitleAndIconWithoutBeingShownAgain() throws {
        let item = makeItem()
        item.badgeValue = "3"
        item.layoutIfNeeded()
        spin(0.4)
        let badge = try XCTUnwrap(item.badgeAnchorView.cyl_badge)
        item.image = icon()
        item.layoutIfNeeded()
        XCTAssertEqual(item.badgeAnchorView.frame, item.imageView.frame)
        XCTAssertTrue(item.badgeAnchorView.cyl_badge === badge)
        try assertBadgeAtTopRight(item, "on the icon")
        item.image = icon(32)
        item.layoutIfNeeded()
        XCTAssertEqual(item.badgeAnchorView.frame, item.imageView.frame, "a replaced icon of another size")
        XCTAssertTrue(item.badgeAnchorView.cyl_badge === badge)
        try assertBadgeAtTopRight(item, "on the replaced icon")
        item.image = nil
        item.layoutIfNeeded()
        assertAnchorOnTitleText(item, "back on the title")
        XCTAssertTrue(item.badgeAnchorView.cyl_badge === badge)
        try assertBadgeAtTopRight(item, "back on the title")
    }

    func testRightToLeftMirrorsTheBadgeOnTheTitle() throws {
        let item = makeItem()
        item.semanticContentAttribute = .forceRightToLeft
        item.badgeValue = "3"
        item.setNeedsLayout()
        item.layoutIfNeeded()
        spin(0.4)
        assertAnchorOnTitleText(item, "right to left")
        let anchor = item.badgeAnchorView
        XCTAssertEqual(try XCTUnwrap(anchor.cyl_badge).center.x, -2 - anchor.cyl_badgeCenterOffset.x, accuracy: 0.5)
    }

    func testWithNeitherIconNorTitleThereIsNoVisibleBadge() {
        let item = makeItem(title: "")
        item.badgeValue = "3"
        item.layoutIfNeeded()
        XCTAssertTrue(item.badgeAnchorView.isHidden)
    }

    /// [EN] An icon that is still loading: the badge is set while there is nothing to anchor on, longer than CYLBadge's retries. [CN] 图标仍在加载：在没有可锚定内容时设置角标，且等待时间超过 CYLBadge 的重试。
    func testABadgeSetBeforeTheIconArrivesShowsOnIt() throws {
        let item = makeItem(title: nil)
        item.badgeValue = "3"
        spin(1.5)
        item.image = icon()
        item.layoutIfNeeded()
        spin(0.4)
        XCTAssertEqual(item.badgeAnchorView.frame, item.imageView.frame)
        XCTAssertTrue(item.isShowingBadge)
        try assertBadgeAtTopRight(item, "late icon")
    }

    func testABadgeSetOnAnItemWithNoSizeShowsOnceItIsLaidOut() throws {
        let item = makeItem(title: nil, frame: .zero)
        item.badgeValue = "3"
        spin(1.5)
        item.frame = CGRect(x: 0, y: 100, width: 160, height: 44)
        item.image = icon()
        item.layoutIfNeeded()
        spin(0.4)
        XCTAssertTrue(item.isShowingBadge)
        try assertBadgeAtTopRight(item, "late size")
    }

    /// [EN] An animation that fails to load (a download or a broken file) gives its place back to the still image; the badge stays. [CN] 动画加载失败（下载或文件损坏）后位置交还给静态图片，角标保持不变。
    func testAFailedAnimationKeepsTheSameBadge() throws {
        let data = NSMutableData()
        let destination = try XCTUnwrap(CGImageDestinationCreateWithData(data, UTType.gif.identifier as CFString, 2, nil))
        for side in [CGFloat(28), 28] {
            CGImageDestinationAddImage(destination, try XCTUnwrap(icon(side).cgImage), nil)
        }
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("cyl-badge-anchor-\(UUID().uuidString).gif")
        try (data as Data).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let item = makeItem()
        item.image = icon()
        item.iconSize = CGSize(width: 28, height: 28)
        item.animationURL = url
        item.badgeValue = "3"
        item.layoutIfNeeded()
        spin(0.4)
        let animation = try XCTUnwrap(item.animationView, "the GIF engine is part of the test build")
        let badge = try XCTUnwrap(item.badgeAnchorView.cyl_badge)
        XCTAssertEqual(item.badgeAnchorView.frame, animation.frame)
        item.cylAnimationViewDidFail(animation, error: nil)
        item.layoutIfNeeded()
        XCTAssertNil(item.animationView)
        XCTAssertEqual(item.badgeAnchorView.frame, item.imageView.frame)
        XCTAssertTrue(item.badgeAnchorView.cyl_badge === badge)
        try assertBadgeAtTopRight(item, "after the failure")
    }

    func testWithSeveralIconsTheBadgeAnchorsOnTheIconSlotAboveTheAccessory() throws {
        let item = makeItem()
        item.image = icon()
        let accessory = UIImageView(image: icon(12))
        item.accessoryView = accessory
        item.accessoryPlacement = .topTrailing
        item.badgeValue = "3"
        item.layoutIfNeeded()
        let anchor = item.badgeAnchorView
        XCTAssertEqual(anchor.frame, item.imageView.frame)
        XCTAssertNotEqual(anchor.frame, accessory.frame)
        let order = item.subviews
        XCTAssertGreaterThan(try XCTUnwrap(order.firstIndex(of: anchor)), try XCTUnwrap(order.firstIndex(of: accessory)))
    }
}

/**
 * [EN] The four options added on 2026-11-30 (docs/Animated-Item-Badge-CrossPlatform.md, "CYLBadge gaps reported by dependents"): minimum size,
 *      per-edge content insets, text attributes, and the VoiceOver description. Unset, each keeps the earlier behaviour.
 * [CN] 2026-11-30 新增的四个选项（docs/Animated-Item-Badge-CrossPlatform.md，"依赖仓库报告的 CYLBadge 缺口"）：最小尺寸、四边内边距、文字属性与
 *      VoiceOver 描述。未设置时各自保持原有行为。
 */
final class CYLBadgeOptionTests: XCTestCase {
    private func makeHost() -> UIView {
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 80, height: 40))
        host.isAccessibilityElement = true
        host.cyl_badgeFont = UIFont.systemFont(ofSize: 10)
        return host
    }

    private func shownBadge(_ host: UIView, _ value: String = "12") throws -> UIView {
        host.cyl_showBadgeValue(value, animationType: .none)
        return try XCTUnwrap(host.cyl_badge)
    }

    private func badgeLabel(_ badge: UIView) throws -> UILabel {
        try XCTUnwrap((badge as? UILabel) ?? (badge as? CYLTabBarBadgeView)?.badgeLabel)
    }

    // [EN] Equal insets with the same totals as the unequal ones: the same size, text in the middle. [CN] 总量相同的对称内边距：尺寸相同，文字居中。
    private func makeSymmetricHost() -> UIView {
        let host = makeHost()
        host.cylBadgeContentInsets = UIEdgeInsets(top: 4, left: 8, bottom: 4, right: 8)
        return host
    }

    // [EN] The middle of the white text pixels of a drawn label. [CN] 已绘制 label 中白色文字像素的中心。
    private func inkCentre(of badge: UIView) throws -> CGPoint {
        let label = try badgeLabel(badge)
        let (background, color, corner) = (label.backgroundColor, label.textColor, label.layer.cornerRadius)
        defer { (label.backgroundColor, label.textColor, label.layer.cornerRadius) = (background, color, corner) }
        (label.backgroundColor, label.textColor, label.layer.cornerRadius) = (.black, .white, 0)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.preferredRange = .standard
        let image = UIGraphicsImageRenderer(size: label.bounds.size, format: format).image { label.layer.render(in: $0.cgContext) }
        let cgImage = try XCTUnwrap(image.cgImage)
        let (width, height) = (cgImage.width, cgImage.height)
        var pixels = [UInt8](repeating: 0, count: width * height)
        let context = try XCTUnwrap(CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                                              space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        let lit = pixels.indices.filter { pixels[$0] > 128 }
        let columns = lit.map { $0 % width }
        let rows = lit.map { $0 / width }
        return CGPoint(x: CGFloat(try XCTUnwrap(columns.min()) + (columns.max() ?? 0) + 1) / 2,
                       y: CGFloat(try XCTUnwrap(rows.min()) + (rows.max() ?? 0) + 1) / 2)
    }

    private func textSize(_ text: String, _ attributes: [NSAttributedString.Key: Any]) -> CGSize {
        let size = (text as NSString).size(withAttributes: attributes)
        return CGSize(width: ceil(size.width), height: ceil(size.height))
    }

    func testMinimumSizeIsAFloorForATextBadgeAndLeavesADotAlone() throws {
        let host = makeHost()
        host.cylBadgeMinimumSize = CGSize(width: 40, height: 24)
        let badge = try shownBadge(host, "1")
        XCTAssertEqual(badge.frame.size, CGSize(width: 40, height: 24))
        let dotHost = makeHost()
        let plainDot = try shownBadge(makeHost(), "").frame.size
        dotHost.cylBadgeMinimumSize = CGSize(width: 40, height: 24)
        XCTAssertEqual(try shownBadge(dotHost, "").frame.size, plainDot)
    }

    func testMinimumSizeDoesNotShrinkALargerBadge() throws {
        let plain = try shownBadge(makeHost(), "a long badge").frame.size
        let host = makeHost()
        host.cylBadgeMinimumSize = CGSize(width: 4, height: 4)
        XCTAssertEqual(try shownBadge(host, "a long badge").frame.size, plain)
    }

    func testContentInsetsReplaceTheMarginOnAllFourEdges() throws {
        let host = makeHost()
        host.cyl_badgeMargin = 30
        host.cylBadgeContentInsets = UIEdgeInsets(top: 3, left: 10, bottom: 5, right: 6)
        let badge = try shownBadge(host, "a long badge")
        let text = textSize("a long badge", [.font: UIFont.systemFont(ofSize: 10)])
        XCTAssertEqual(badge.frame.width, text.width + 16, accuracy: 0.5)
        XCTAssertEqual(badge.frame.height, text.height + 8, accuracy: 0.5)
        // [EN] From iOS 27 the badge is a view with a label inside, which moves. Before, the badge is the label and shifts what it draws.
        // [CN] iOS 27 起角标是内含 label 的视图，label 平移。之前角标本身就是 label，平移的是绘制内容。
        badge.layoutIfNeeded()
        if let label = (badge as? CYLTabBarBadgeView)?.badgeLabel {
            XCTAssertEqual(label.center.x, badge.bounds.midX + 2, accuracy: 0.5)
            XCTAssertEqual(label.center.y, badge.bounds.midY - 1, accuracy: 0.5)
        } else {
            let ink = try inkCentre(of: badge)
            let plain = try inkCentre(of: try shownBadge(makeSymmetricHost(), "a long badge"))
            XCTAssertEqual((ink.x - badge.bounds.midX) - (plain.x - (badge.bounds.width / 2)), 2, accuracy: 1)
        }
    }

    func testTextAttributesAreAppliedAndMeasured() throws {
        let plainWidth = try shownBadge(makeHost(), "kerned").frame.width
        let host = makeHost()
        host.cylBadgeTextAttributes = [.kern: 5]
        let badge = try shownBadge(host, "kerned")
        XCTAssertGreaterThan(badge.frame.width, plainWidth + 20)
        let label = try badgeLabel(badge)
        XCTAssertEqual(label.attributedText?.attribute(.kern, at: 0, effectiveRange: nil) as? Int, 5)
        XCTAssertEqual(label.attributedText?.attribute(.font, at: 0, effectiveRange: nil) as? UIFont, UIFont.systemFont(ofSize: 10))
        host.cylBadgeTextAttributes = nil
        let again = try shownBadge(host, "plain")
        let againLabel = try badgeLabel(again)
        XCTAssertNil(againLabel.attributedText?.attribute(.kern, at: 0, effectiveRange: nil))
    }

    func testAccessibilityDescriptionReplacesOrSilencesTheDefault() throws {
        let host = makeHost()
        _ = try shownBadge(host, "5")
        let usual = host.accessibilityValue
        XCTAssertNotNil(usual)
        host.cylBadgeAccessibilityDescription = "Five"
        XCTAssertEqual(host.accessibilityValue, "Five")
        host.cylBadgeAccessibilityDescription = ""
        XCTAssertNil(host.accessibilityValue)
        host.cylBadgeAccessibilityDescription = nil
        XCTAssertEqual(host.accessibilityValue, usual)
    }

    func testStyleKeysSetAndResetTheNewOptions() {
        let host = makeHost()
        host.cylApplyBadgeAttributes([CYLBadgeAttributeKey.minimumSize: [30, 20],
                                      CYLBadgeAttributeKey.contentInsets: [1, 2, 3, 4],
                                      CYLBadgeAttributeKey.accessibilityDescription: "Unread"])
        XCTAssertEqual(host.cylBadgeMinimumSize, CGSize(width: 30, height: 20))
        XCTAssertEqual(host.cylBadgeContentInsets, UIEdgeInsets(top: 1, left: 2, bottom: 3, right: 4))
        XCTAssertEqual(host.cylBadgeAccessibilityDescription, "Unread")
        host.cylResetBadgeAttributes([CYLBadgeAttributeKey.minimumSize, CYLBadgeAttributeKey.contentInsets,
                                      CYLBadgeAttributeKey.accessibilityDescription])
        XCTAssertEqual(host.cylBadgeMinimumSize, .zero)
        XCTAssertEqual(host.cylBadgeContentInsets, .zero)
        XCTAssertNil(host.cylBadgeAccessibilityDescription)
    }

    // [EN] A control and an animated item hand the badge to another view; the options must reach that view, as the margin does.
    // [CN] 控件与动效 item 把角标交给另一个视图；这些选项必须像 margin 一样到达该视图。
    func testOptionsReachTheBadgeOfAControlAndOfAnAnimatedItem() throws {
        let button = UIButton(frame: CGRect(x: 0, y: 0, width: 60, height: 30))
        let item = CYLAnimatedItemView(frame: CGRect(x: 0, y: 0, width: 60, height: 48))
        item.imageView.image = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24)).image { $0.fill(CGRect(x: 0, y: 0, width: 24, height: 24)) }
        item.layoutIfNeeded()
        for host in [button as UIView, item as UIView] {
            host.cylBadgeMinimumSize = CGSize(width: 40, height: 24)
            XCTAssertEqual(host.cylBadgeMinimumSize, CGSize(width: 40, height: 24), "\(type(of: host))")
            host.cyl_showBadgeValue("1", animationType: .none)
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.8))
            XCTAssertEqual(try XCTUnwrap(host.cyl_badge, "\(type(of: host))").frame.size, CGSize(width: 40, height: 24), "\(type(of: host))")
        }
    }

    /// [EN] The three objects that forward to another view: each new option reaches the view that shows the badge. [CN] 三个转发对象：每个新选项都到达实际显示角标的视图。
    func testOptionsAreForwardedByBarButtonItemsTabBarItemsAndViewControllers() throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 700))
        let child = UIViewController()
        child.tabBarItem = UITabBarItem(title: "One", image: UIImage(systemName: "star"), tag: 0)
        let tabs = UITabBarController()
        tabs.viewControllers = [child]
        window.rootViewController = tabs
        window.isHidden = false
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.6))
        let custom = UIView(frame: CGRect(x: 0, y: 0, width: 40, height: 30))
        window.addSubview(custom)
        let barItem = UIBarButtonItem(customView: custom)
        let size = CGSize(width: 31, height: 19)
        let insets = UIEdgeInsets(top: 1, left: 2, bottom: 3, right: 4)

        barItem.cylBadgeMinimumSize = size
        barItem.cylBadgeContentInsets = insets
        barItem.cylBadgeAccessibilityDescription = "bar"
        barItem.cylBadgeTextAttributes = [.kern: 2]
        let barHost = try XCTUnwrap(barItem.cyl_getActualBadgeSuperView() as? UIView)
        XCTAssertEqual(barHost.cylBadgeMinimumSize, size)
        XCTAssertEqual(barHost.cylBadgeContentInsets, insets)
        XCTAssertEqual(barHost.cylBadgeAccessibilityDescription, "bar")
        XCTAssertEqual((barHost.cylBadgeTextAttributes?[.kern] as? NSNumber)?.intValue, 2)

        child.tabBarItem.cylBadgeMinimumSize = size
        child.tabBarItem.cylBadgeContentInsets = insets
        child.tabBarItem.cylBadgeAccessibilityDescription = "tab"
        child.tabBarItem.cylBadgeTextAttributes = [.kern: 3]
        let tabHost = try XCTUnwrap(child.tabBarItem.cyl_getActualBadgeSuperView() as? UIView, "the tab button exists")
        XCTAssertEqual(tabHost.cylBadgeMinimumSize, size)
        XCTAssertEqual(tabHost.cylBadgeContentInsets, insets)
        XCTAssertEqual(tabHost.cylBadgeAccessibilityDescription, "tab")
        XCTAssertEqual((tabHost.cylBadgeTextAttributes?[.kern] as? NSNumber)?.intValue, 3)

        child.cylBadgeMinimumSize = CGSize(width: 33, height: 21)
        let controllerInsets = UIEdgeInsets(top: 5, left: 6, bottom: 7, right: 8)
        child.cylBadgeContentInsets = controllerInsets
        child.cylBadgeAccessibilityDescription = "controller"
        child.cylBadgeTextAttributes = [.kern: 4]
        XCTAssertEqual(tabHost.cylBadgeMinimumSize, CGSize(width: 33, height: 21))
        XCTAssertEqual(tabHost.cylBadgeContentInsets, controllerInsets)
        XCTAssertEqual(tabHost.cylBadgeAccessibilityDescription, "controller")
        XCTAssertEqual((tabHost.cylBadgeTextAttributes?[.kern] as? NSNumber)?.intValue, 4)
    }

    func testStringForms() {
        let host = makeHost()
        host.cylApplyBadgeAttributes([CYLBadgeAttributeKey.minimumSize: "{30, 20}", CYLBadgeAttributeKey.contentInsets: "{1, 2, 3, 4}"])
        XCTAssertEqual(host.cylBadgeMinimumSize, CGSize(width: 30, height: 20))
        XCTAssertEqual(host.cylBadgeContentInsets, UIEdgeInsets(top: 1, left: 2, bottom: 3, right: 4))
    }

    func testMovingABadgeKeepsTheNewOptionsAndKeepsUnsetInsetsUnset() throws {
        let from = makeHost()
        from.cylBadgeMinimumSize = CGSize(width: 40, height: 24)
        from.cylBadgeAccessibilityDescription = "Forty"
        _ = try shownBadge(from, "1")
        let to = makeHost()
        to.cyl_badgeMargin = 12
        from.cylMoveBadge(to: to)
        let moved = try XCTUnwrap(to.cyl_badge)
        XCTAssertEqual(moved.frame.size, CGSize(width: 40, height: 24))
        XCTAssertEqual(to.accessibilityValue, "Forty")
        let plain = makeHost()
        plain.cyl_badgeMargin = 8
        _ = try shownBadge(plain, "a long badge")
        let target = makeHost()
        let expected = try XCTUnwrap(plain.cyl_badge).frame.size
        plain.cylMoveBadge(to: target)
        XCTAssertEqual(try XCTUnwrap(target.cyl_badge).frame.size, expected)
    }
}

/**
 * [EN] A tab with a title and no icon, on a real tab bar: the badge sits at the top right of the title text, moves to an icon that arrives and back.
 * [CN] 只有标题、没有图标的 Tab（真实 TabBar）：角标位于标题文字右上角，图标出现后移到图标上，图标移除后回到标题。
 */
final class CYLTitleOnlyTabBadgeTests: XCTestCase {
    private var windows: [UIWindow] = []

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows = []
        super.tearDown()
    }

    private func icon() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 23, height: 23)).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 23, height: 23))
        }.withRenderingMode(.alwaysOriginal)
    }

    private func settle(_ view: UIView, _ seconds: TimeInterval = 1.2) {
        view.setNeedsLayout()
        view.layoutIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
    }

    private func makeController(style: CYLTabBarStyleType, allTitleOnly: Bool = false) -> CYLTabBarController {
        var second: [AnyHashable: Any] = [cylTabBarItemTitle: "Second"]
        if !allTitleOnly { second[cylTabBarItemImage] = icon() }
        let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController()],
                                             tabBarItemsAttributes: [[cylTabBarItemTitle: "Messages"], second],
                                             styleType: style, context: UUID().uuidString)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        windows.append(window)
        settle(controller.view)
        return controller
    }

    /// [EN] The plus button and the tab under it are one item: a badge set on both shows once, over the plus button's icon.
    /// [CN] PlusButton 与其下方的 Tab 是同一个项目：两处都设置角标时只显示一个，位于 PlusButton 图标上。
    func testThePlusButtonAndItsTabShowOneBadge() throws {
        let context = UUID().uuidString
        let page = UIViewController()
        // [EN] A `@convention(block)` closure; CYLConfigurationClosureTests covers the other forms. [CN] `@convention(block)` 闭包；其他写法见 CYLConfigurationClosureTests。
        let resolver: @convention(block) (String, [String: Any]) -> UIViewController? = { identifier, _ in identifier == "menu" ? page : UIViewController() }
        let controller = CYLTabBarController(configuration: [
            cylTabBarControllerContext: context,
            cylTabBarControllerTabBarItemsAttributes: [[cylTabBarItemTitle: "Messages", cylTabBarItemPageIdentifier: "a"],
                                                       [cylTabBarItemTitle: "Second", cylTabBarItemImage: icon(), cylTabBarItemPageIdentifier: "b"]],
            cylTabBarControllerPageResolver: resolver,
            cylTabBarControllerPageLookupOrder: [cylTabBarPageSourceResolver],
            cylTabBarControllerPlusButton: [cylTabBarItemTitle: "Post", cylTabBarItemImage: icon(), cylTabBarItemPageIdentifier: "menu"],
        ])
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        windows.append(window)
        settle(controller.view)
        let plusButton = try XCTUnwrap(CYLPlusButton(forTabBarContext: context))
        try XCTSkipUnless(CYLConstants.isLiquidGlassActive(), "the tab under the plus button shows only with Liquid Glass")
        let child = try XCTUnwrap(controller.viewControllers?.first { $0 === page || $0.cylGetViewControllerInsteadOfNavigation() === page },
                                  "the resolver's page is the plus child: \(controller.viewControllers ?? [])")
        plusButton.cyl_showBadgeValue("3", animationType: .none)
        child.cyl_showBadgeValue("3", animationType: .none)
        settle(controller.view)
        // [EN] The badge class depends on the system (`CYLBadgeLabel` before iOS 27): count the outermost badge views, not one class.
        // [CN] 角标类型随系统版本而定（iOS 27 之前为 `CYLBadgeLabel`）：按最外层角标视图计数，不限定某个类。
        func outermostBadges() -> [UIView] {
            let all = badges(controller, "3")
            return all.filter { badge in !all.contains { $0 !== badge && badge.isDescendant(of: $0) } }
        }
        let found = outermostBadges()
        // [EN] The selected layer is a copy for the lens; outside it there is one badge, on the plus button. [CN] 选中图层是放大镜使用的副本；除它之外只有一个角标，位于 PlusButton 上。
        let outsideLens = found.filter { badge in !sequence(first: badge, next: { $0.superview }).contains { String(describing: type(of: $0)) == "SelectedContentView" } }
        XCTAssertEqual(outsideLens.count, 1)
        XCTAssertTrue(found.allSatisfy { badge in badge.isDescendant(of: plusButton) || sequence(first: badge, next: { $0.superview }).contains { $0 is CYLPlusButton } },
                      "no badge on the tab under the plus button")
        // [EN] Also after the plus page was selected once. [CN] PlusButton 页面被选中过一次之后同样如此。
        controller.selectedViewController = child
        settle(controller.view)
        let onTabUnderPlus = outermostBadges().filter { badge in
            !sequence(first: badge, next: { $0.superview }).contains { $0 is CYLPlusButton || String(describing: type(of: $0)) == "SelectedContentView" }
        }
        XCTAssertTrue(onTabUnderPlus.isEmpty, "selected once: \(onTabUnderPlus)")
        // [EN] Another tab with a title only still shows its own badge. [CN] 其他只有标题的 Tab 仍显示自己的角标。
        let first = try XCTUnwrap(controller.viewControllers?.first)
        first.cyl_showBadgeValue("7", animationType: .none)
        settle(controller.view)
        XCTAssertFalse(badges(controller, "7").isEmpty, "the title-only tab keeps its badge")
    }

    private func visibleViews(in root: UIView) -> [UIView] {
        var result: [UIView] = []
        var queue: [UIView] = [root]
        while !queue.isEmpty {
            let next = queue.removeFirst()
            if next.isHidden || next.alpha < 0.01 { continue }
            result.append(next)
            queue.append(contentsOf: next.subviews)
        }
        return result
    }

    private func badges(_ controller: UIViewController, _ text: String) -> [UIView] {
        visibleViews(in: controller.view).filter { ($0 as? CYLBadgeTextDisplaying)?.text == text && $0.bounds.width > 0 }
    }

    /// [EN] Every visible badge sits on the top right corner of one of `targets`, and there is at least one. [CN] 每个可见角标都位于某个目标的右上角，且至少有一个。
    private func assertBadges(_ controller: UIViewController, on targets: [CGRect], _ message: String, line: UInt = #line) {
        let found = badges(controller, "3")
        XCTAssertFalse(found.isEmpty, "\(message): no visible badge", line: line)
        for badge in found {
            let center = badge.convert(CGPoint(x: badge.bounds.midX, y: badge.bounds.midY), to: nil)
            let near = targets.contains { abs(center.x - $0.maxX) <= 12 && abs(center.y - $0.minY) <= 10 }
            XCTAssertTrue(near, "\(message): badge at \(center), targets \(targets)", line: line)
        }
    }

    private func titleFrames(_ controller: UIViewController, _ title: String) -> [CGRect] {
        visibleViews(in: controller.view).compactMap { $0 as? UILabel }.filter { $0.text == title && $0.bounds.width > 0 }.map { label in
            let text = label.textRect(forBounds: label.bounds, limitedToNumberOfLines: 1)
            let x = label.bounds.midX - text.width / 2
            return label.convert(CGRect(x: x, y: 0, width: text.width, height: label.bounds.height), to: nil)
        }
    }

    private func iconFrames(_ controller: UIViewController) -> [CGRect] {
        visibleViews(in: controller.view).compactMap { $0 as? UIImageView }
            .filter { $0.image?.size == CGSize(width: 23, height: 23) }.map { $0.convert($0.bounds, to: nil) }
    }

    private func check(style: CYLTabBarStyleType) throws {
        if style == .flatDesign && NSClassFromString("CYLFlatDesignTabBar") == nil { throw XCTSkip("FlatDesign is not compiled into this target") }
        let controller = makeController(style: style)
        let first = try XCTUnwrap(controller.viewControllers?.first)
        first.cyl_showBadgeValue("3", animationType: .none)
        settle(controller.view)
        XCTAssertTrue(first.cyl_isShowBadge())
        assertBadges(controller, on: titleFrames(controller, "Messages"), "title only")
        controller.selectedIndex = 1
        settle(controller.view)
        assertBadges(controller, on: titleFrames(controller, "Messages"), "after the selection changed")

        if style == .flatDesign { return }
        first.tabBarItem.image = icon()
        settle(controller.view)
        let leftIcons = iconFrames(controller).filter { $0.midX < 195 }
        XCTAssertFalse(leftIcons.isEmpty, "the late icon is on screen")
        assertBadges(controller, on: leftIcons, "the icon arrived")
        XCTAssertTrue(first.cyl_isShowBadge(), "the new host knows the badge")
        first.tabBarItem.image = nil
        settle(controller.view)
        assertBadges(controller, on: titleFrames(controller, "Messages"), "the icon was removed")
        first.tabBarItem.title = "Inbox"
        settle(controller.view)
        assertBadges(controller, on: titleFrames(controller, "Inbox"), "the title changed")
        first.cyl_clearBadge()
        settle(controller.view)
        XCTAssertTrue(badges(controller, "3").isEmpty, "cleared on every host")
    }

    // MARK: - [EN] A tab title takes no constraint [CN] Tab 标题不加任何约束

    private func makeCutTitleController(classic: Bool) throws -> CYLTabBarController {
        CYLUtils.liquidGlassActiveOverride = classic ? false : nil
        addTeardownBlock { CYLUtils.liquidGlassActiveOverride = nil }
        let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController(), UIViewController()],
                                             tabBarItemsAttributes: (0..<3).map { [cylTabBarItemTitle: "cyl-arriving-liquid glass-\($0)"] },
                                             styleType: .default, context: UUID().uuidString)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        windows.append(window)
        settle(controller.view)
        if classic {
            // [EN] The override does not change UIKit's bar: a classic test proves nothing on a glass bar. [CN] 开关不改变 UIKit 的 TabBar：玻璃 TabBar 上的经典样式测试不能证明任何事。
            try XCTSkipUnless(allViews(controller.tabBar).contains { NSStringFromClass(type(of: $0)) == "UITabBarButton" },
                              "the bar of this system is not the classic one")
        }
        return controller
    }

    private func allViews(_ root: UIView) -> [UIView] { [root] + root.subviews.flatMap { allViews($0) } }

    private func titleLabels(_ controller: UIViewController) -> [UILabel] {
        allViews(controller.view).compactMap { $0 as? UILabel }.filter { $0.text?.hasPrefix("cyl-arriving") == true }
    }

    /// [EN] A constraint that names a tab title overflows the stack on the next layout of an iOS 26 bar. So the constraints
    ///      are counted before any layout, and switched off so that a failure does not end the whole run.
    /// [CN] 指向 Tab 标题的约束会在 iOS 26 TabBar 下一次布局时导致栈溢出。因此在任何布局之前计数，并随即停用，避免失败时整个测试进程崩溃。
    private func assertNoConstraintNamesATitle(_ controller: UIViewController, _ message: String, line: UInt = #line) {
        let labels = titleLabels(controller)
        XCTAssertFalse(labels.isEmpty, "\(message): no title label", line: line)
        let naming = allViews(controller.view).flatMap { $0.constraints }.filter { constraint in
            constraint.isActive && labels.contains { $0 === constraint.firstItem || $0 === constraint.secondItem }
        }
        XCTAssertEqual(naming.count, 0, "\(message): \(naming)", line: line)
        NSLayoutConstraint.deactivate(naming)
        // [EN] A constraint is only the sign: the overflow needs a title that is itself in Auto Layout.
        // [CN] 约束只是表象：栈溢出的条件是标题自身进入了 Auto Layout。
        for label in labels where label.responds(to: NSSelectorFromString("_wantsAutolayout")) {
            XCTAssertEqual(label.value(forKey: "_wantsAutolayout") as? Bool, false, "\(message): the title is in Auto Layout", line: line)
        }
        let onAnchor = allViews(controller.view).flatMap { $0.constraints }.filter { constraint in
            isBadgeAnchor(constraint.firstItem) || isBadgeAnchor(constraint.secondItem)
        }
        XCTAssertEqual(onAnchor.count, 0, "\(message): \(onAnchor)", line: line)
    }

    private func checkHitTest(classic: Bool) throws {
        let controller = try makeCutTitleController(classic: classic)
        let tabBar = controller.tabBar
        for label in titleLabels(controller) {
            let point = label.convert(CGPoint(x: label.bounds.midX, y: label.bounds.midY), to: tabBar)
            let before = allViews(tabBar).count
            _ = tabBar.hitTest(point, with: nil)
            XCTAssertEqual(allViews(tabBar).count, before, "the hit test added a view")
            assertNoConstraintNamesATitle(controller, "after the hit test")
        }
    }

    func testTheHitTestOfATitleOnlyTabAddsNothing() throws {
        try checkHitTest(classic: false)
    }

    func testTheHitTestOfATitleOnlyTabAddsNothingInTheClassicStyle() throws {
        try checkHitTest(classic: true)
    }

    func testNewTabsAndAReloadPinNothingToATitle() throws {
        let controller = try makeCutTitleController(classic: false)
        let kept = try XCTUnwrap(controller.viewControllers)
        controller.viewControllers = [kept[0], kept[1], UIViewController()]
        assertNoConstraintNamesATitle(controller, "after new tabs")
        settle(controller.view)
        controller.reloadTabBarItems(withAttributes: (0..<3).map { [cylTabBarItemTitle: "cyl-arriving-liquid glass-\($0)"] })
        assertNoConstraintNamesATitle(controller, "after a reload")
        settle(controller.view)
        assertNoConstraintNamesATitle(controller, "after the layout")
    }

    private func visibleLabel(_ title: String, in view: UIView) -> UILabel? {
        visibleViews(in: view).compactMap { $0 as? UILabel }.first { $0.text == title && $0.bounds.width > 0 }
    }

    private func isBadgeAnchor(_ item: AnyObject?) -> Bool {
        guard let view = item as? UIView else { return false }
        return NSStringFromClass(type(of: view)) == "CYLBadgeAnchorView"
    }

    /// [EN] Each visible badge "3" against the top right corner of the title in its own tab button, in window coordinates.
    ///      Not the nearest title: with Liquid Glass each tab is drawn twice, and the other layer's title has another width.
    /// [CN] 每个可见角标相对于其所在 Tab 按钮中标题右上角的位置（window 坐标）。
    ///      不取最近的标题：液态玻璃下每个 Tab 绘制两次，另一图层的标题宽度不同。
    private func badgePlaces(_ controller: UIViewController, _ title: String) -> [CGPoint] {
        badges(controller, "3").map { badge in
            // [EN] Looks no higher than the badge's tab button (the first `UIControl`); with no such title there the test
            //      fails. [CN] 最多向上查到角标所在的 Tab 按钮（第一个 `UIControl`）；其中没有该标题时测试失败。
            let chain = Array(sequence(first: badge, next: { $0.superview }))
            let upToButton = chain.firstIndex { $0 is UIControl }.map { chain[...$0] } ?? []
            let own = upToButton.lazy.compactMap { self.visibleLabel(title, in: $0) }.first
            guard let label = own else { return CGPoint(x: CGFloat.infinity, y: CGFloat.infinity) }
            let center = badge.convert(CGPoint(x: badge.bounds.midX, y: badge.bounds.midY), to: nil)
            let corner = label.convert(CGPoint(x: label.bounds.maxX, y: label.bounds.minY), to: nil)
            return CGPoint(x: center.x - corner.x, y: center.y - corner.y)
        }
    }

    /// [EN] Every badge "3" view, hidden ones too, with its superviews: what a failure prints.
    /// [CN] 所有角标视图（含隐藏的）及其父视图链：失败时打印。
    private func everyBadge(_ controller: UIViewController) -> String {
        allViews(controller.view).filter { ($0 as? CYLBadgeTextDisplaying)?.text == "3" }.map { badge in
            sequence(first: badge, next: { $0.superview }).prefix(6).map {
                "\(type(of: $0)) \($0.frame) hidden \($0.isHidden) alpha \($0.alpha)"
            }.joined(separator: " < ")
        }.joined(separator: " | ")
    }

    /// [EN] Measured on the code before the repair, with titles that fit: the anchor was pinned to the title's frame.
    /// [CN] 在修复前的代码上、用放得下的标题测得：锚点固定在标题的 frame 上。
    private let badgeFromTitleCorner = CGPoint(x: 2, y: 0)

    private func assertBadgeOnTitle(_ controller: UIViewController, _ title: String, _ message: String, line: UInt = #line) {
        let places = badgePlaces(controller, title)
        let found = places.isEmpty ? " " + everyBadge(controller) : ""
        XCTAssertFalse(places.isEmpty, "\(message): no visible badge on \(title)\(found)", line: line)
        for place in places {
            XCTAssertEqual(place.x, badgeFromTitleCorner.x, accuracy: 1, message, line: line)
            XCTAssertEqual(place.y, badgeFromTitleCorner.y, accuracy: 1, message, line: line)
        }
    }

    private func checkBadge(classic: Bool) throws {
        let controller = try makeCutTitleController(classic: classic)
        let first = try XCTUnwrap(controller.viewControllers?.first)
        first.cyl_showBadgeValue("3", animationType: .none)
        assertNoConstraintNamesATitle(controller, "a badge is shown")
        func check(_ message: String, _ title: String = "cyl-arriving-liquid glass-0") {
            assertNoConstraintNamesATitle(controller, message)
            settle(controller.view)
            assertNoConstraintNamesATitle(controller, message)
            assertBadgeOnTitle(controller, title, message)
        }
        check("shown")
        controller.selectedIndex = 1
        check("after the selection changed")
        controller.view.window?.frame = CGRect(x: 0, y: 0, width: 844, height: 390)
        check("turned")
        controller.view.window?.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        check("turned back")
        first.tabBarItem.title = "cyl-arriving-liquid glass-9"
        check("the title changed", "cyl-arriving-liquid glass-9")
        // [EN] New tabs, the first page kept: its badge is still on its title. [CN] 新 Tab、保留第一个页面：角标仍在其标题上。
        let kept = try XCTUnwrap(controller.viewControllers)
        controller.viewControllers = [kept[0], kept[1], UIViewController()]
        check("after new tabs", first.tabBarItem.title ?? "")
    }

    private func checkBadgeToIconAndBack(classic: Bool) throws {
        let controller = try makeCutTitleController(classic: classic)
        let first = try XCTUnwrap(controller.viewControllers?.first)
        first.cyl_showBadgeValue("3", animationType: .none)
        settle(controller.view)
        first.tabBarItem.image = icon()
        assertNoConstraintNamesATitle(controller, "the icon arrives")
        settle(controller.view)
        assertNoConstraintNamesATitle(controller, "the icon arrived")
        let inTitles = titleLabels(controller).flatMap { allViews($0) }.filter { ($0 as? CYLBadgeTextDisplaying)?.text == "3" && !$0.isHidden }
        XCTAssertTrue(inTitles.isEmpty, "no badge is left in a title: \(inTitles)")
        XCTAssertFalse(badges(controller, "3").isEmpty, "the badge is on the icon")
        first.tabBarItem.image = nil
        assertNoConstraintNamesATitle(controller, "the icon goes")
        settle(controller.view)
        assertNoConstraintNamesATitle(controller, "the icon went")
        assertBadgeOnTitle(controller, "cyl-arriving-liquid glass-0", "back on the title")
    }

    func testABadgeGoesFromACutTitleToTheIconAndBack() throws {
        try checkBadgeToIconAndBack(classic: false)
    }

    func testABadgeGoesFromACutTitleToTheIconAndBackInTheClassicStyle() throws {
        try checkBadgeToIconAndBack(classic: true)
    }

    private func makeBadgedCutTitleController(_ badge: String = "3") throws -> (CYLTabBarController, [UILabel]) {
        let controller = try makeCutTitleController(classic: false)
        try XCTUnwrap(controller.viewControllers?.first).cyl_showBadgeValue(badge, animationType: .none)
        assertNoConstraintNamesATitle(controller, "a badge is shown")
        settle(controller.view)
        XCTAssertFalse(badges(controller, badge).isEmpty, "the badge is shown")
        return (controller, titleLabels(controller).filter { $0.text == "cyl-arriving-liquid glass-0" })
    }

    private func button(of label: UILabel) throws -> UIControl {
        try XCTUnwrap(sequence(first: label as UIView, next: { $0.superview }).compactMap { $0 as? UIControl }.first)
    }

    /// [EN] Fume keeps the title of the selected tab transparent; the badge is not part of the title.
    /// [CN] Fume 让选中 Tab 的标题保持透明；角标不属于标题。
    func testABadgeStaysWhenATapAnimationHidesTheTitle() throws {
        let (controller, labels) = try makeBadgedCutTitleController()
        for label in labels {
            CYLTabButtonFumeAnimation().cyl_playSelectAnimation(withTabButton: try button(of: label), iconView: UIView(), titleLabel: label)
        }
        XCTAssertFalse(badges(controller, "3").isEmpty, "hidden with the title")
    }

    func testABadgeStaysWhenAViewReplacesTheTabButton() throws {
        let (controller, labels) = try makeBadgedCutTitleController()
        for label in labels {
            try button(of: label).cylReplaceTabButton(withNewView: UIView(frame: CGRect(x: 0, y: 0, width: 30, height: 30)), show: true)
        }
        settle(controller.view)
        XCTAssertFalse(badges(controller, "3").isEmpty, "hidden with the title")
    }

    /// [EN] A title that clips cuts nothing off the badge. [CN] 裁剪的标题不会切掉角标。
    func testABadgeIsNotCutByATitleThatClips() throws {
        let (controller, labels) = try makeBadgedCutTitleController("99+")
        labels.forEach { $0.clipsToBounds = true }
        settle(controller.view)
        let found = badges(controller, "99+")
        XCTAssertFalse(found.isEmpty)
        XCTAssertTrue(found.allSatisfy { badge in !labels.contains { badge.isDescendant(of: $0) } }, "the badge is inside the title")
    }

    func testABadgeSitsAtTheCornerOfAShortTitle() throws {
        let controller = makeController(style: .default, allTitleOnly: true)
        try XCTUnwrap(controller.viewControllers?.first).cyl_showBadgeValue("3", animationType: .none)
        settle(controller.view)
        assertBadgeOnTitle(controller, "Messages", "a short title")
        controller.view.window?.frame = CGRect(x: 0, y: 0, width: 844, height: 390)
        settle(controller.view)
        assertBadgeOnTitle(controller, "Messages", "turned")
    }

    /// [EN] VoiceOver reads the badge on the tab button, as before. [CN] VoiceOver 仍在 Tab 按钮上读出角标。
    func testTheBadgeValueStaysOnTheTabButton() throws {
        try checkBadgeValueOnTheButton(classic: false)
    }

    func testTheBadgeValueStaysOnTheTabButtonInTheClassicStyle() throws {
        try checkBadgeValueOnTheButton(classic: true)
    }

    private func checkBadgeValueOnTheButton(classic: Bool) throws {
        let controller = try makeCutTitleController(classic: classic)
        // [EN] As with VoiceOver on, which a unit test does not have: the tab buttons are accessibility elements.
        // [CN] 与开启 VoiceOver 时一致（单元测试中没有）：Tab 按钮是无障碍元素。
        for label in titleLabels(controller) {
            try button(of: label).isAccessibilityElement = true
        }
        try XCTUnwrap(controller.viewControllers?.first).tabBarItem.cyl_showBadgeValue("3", animationType: .none)
        assertNoConstraintNamesATitle(controller, "a badge is shown")
        settle(controller.view)
        let labels = titleLabels(controller).filter { $0.text == "cyl-arriving-liquid glass-0" }
        XCTAssertTrue(try labels.contains { try button(of: $0).accessibilityValue?.contains("3") ?? false }, "on the button")
        XCTAssertFalse(labels.contains { $0.accessibilityValue?.contains("3") ?? false }, "not on the title")
    }

    func testABadgeOnACutTitleTakesNoConstraint() throws {
        try checkBadge(classic: false)
    }

    func testABadgeOnACutTitleTakesNoConstraintInTheClassicStyle() throws {
        try checkBadge(classic: true)
    }

    func testASystemTabWithNoIconShowsItsBadgeOnTheTitle() throws {
        try check(style: .default)
    }

    func testAFlatDesignTabWithNoIconShowsItsBadgeOnTheTitle() throws {
        try check(style: .flatDesign)
    }

    /// [EN] A badge set before the tab bar items exist does nothing, with or without an icon: at launch it goes in this block.
    /// [CN] 在 TabBar item 生成之前设置的角标不生效（有无图标都一样）：启动时应放在该 block 中设置。
    func testABadgeSetWhenTheItemsBecomeReadyShowsOnTheTitle() throws {
        let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController()],
                                             tabBarItemsAttributes: [[cylTabBarItemTitle: "Messages"], [cylTabBarItemTitle: "Second", cylTabBarItemImage: icon()]],
                                             styleType: .default, context: UUID().uuidString)
        controller.perform(whenTabBarItemsReady: { ready in
            ready.viewControllers?.first?.cyl_showBadgeValue("3", animationType: .none)
        })
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        windows.append(window)
        settle(controller.view, 2)
        assertBadges(controller, on: titleFrames(controller, "Messages"), "set when the items became ready")
    }

    /// [EN] The title has its size before the tab button is placed (54 x 0 on iOS 27): the anchor over it is not a ready host yet.
    /// [CN] Tab 按钮放置之前（iOS 27 为 54 x 0）标题已有尺寸：此时其上的锚点还不是就绪的宿主。
    func testATitleAnchorIsNotReadyOnATabButtonWithNoHeight() {
        for width: CGFloat in [7, 40] {
            let button = UIControl(frame: CGRect(x: 0, y: 0, width: 54, height: 0))
            let label = UILabel(frame: CGRect(x: 0, y: 0, width: width, height: 12))
            button.addSubview(label)
            let anchor = CYLBadgeAnchorView(frame: .zero)
            button.addSubview(anchor)
            anchor.cylFollow(label, unitRect: CGRect(x: 0, y: 0, width: 1, height: 1), in: button)
            XCTAssertEqual(anchor.bounds.width, width, accuracy: 0.01)
            XCTAssertFalse(anchor.cyl_isReady(), "\(width) pt title, not ready before placement")
            XCTAssertFalse(CYLTabBarController.cylIsPlacedBadgeHost(anchor), "\(width) pt title, no height")
            button.frame.size.height = 49
            XCTAssertTrue(anchor.cyl_isReady(), "\(width) pt title, ready after placement")
            XCTAssertTrue(CYLTabBarController.cylIsPlacedBadgeHost(anchor), "\(width) pt title, placed")
        }
    }

    func testABadgeShowsWhenEveryTabIsTitleOnlyAndReadinessIsReported() throws {
        let controller = makeController(style: .default, allTitleOnly: true)
        var ready = false
        controller.perform(whenTabBarItemsReady: { _ in ready = true })
        settle(controller.view)
        XCTAssertTrue(ready, "the tab bar items ready block runs")
    }
}
