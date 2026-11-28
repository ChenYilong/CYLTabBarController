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
import XCTest
import CYLAnimatedItem
import CYLTabBarController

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
        let icon = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24)).image { _ in }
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
