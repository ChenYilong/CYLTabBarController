//
//  CYLFlatDesignDelegateTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import XCTest
import CYLTabBarController

/**
 [EN] The FlatDesign plus button (docs/PlusButton.md, 2026-11-21): the controller must be its flat-design tab bar's delegate,
      or the bar counts as a standalone bar and leaves the plus slot empty.
 [CN] 扁平样式的 PlusButton（docs/PlusButton.md，2026-11-21）：控制器必须是其扁平样式 TabBar 的代理，否则 TabBar 被当作独立 TabBar，
      PlusButton 的位置留空。
 */
final class CYLFlatDesignDelegateTests: XCTestCase {
    private func icon() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
    }

    private func flatDesignTabBar(in view: UIView) -> UIView? {
        guard let barClass = NSClassFromString("CYLFlatDesignTabBar") else { return nil }
        var queue = [view]
        while !queue.isEmpty {
            let next = queue.removeFirst()
            if next.isKind(of: barClass) {
                return next
            }
            queue.append(contentsOf: next.subviews)
        }
        return nil
    }

    func testTheControllerIsItsFlatDesignTabBarsDelegateAndShowsThePlusButton() throws {
        guard let delegateProtocol = NSProtocolFromString("CYLFlatDesignTabBarDelegate"),
              NSClassFromString("CYLFlatDesignTabBar") != nil else {
            throw XCTSkip("FlatDesign is not compiled into this target")
        }
        XCTAssertTrue(CYLTabBarController.conforms(to: delegateProtocol), "CYLTabBarController adopts CYLFlatDesignTabBarDelegate")

        let context = UUID().uuidString
        CYLPlusButton.cyl_register(attributes: [cylTabBarItemTitle: "Post", cylTabBarItemImage: icon()], action: nil, context: context)
        let attributes: [[AnyHashable: Any]] = [
            [cylTabBarItemTitle: "A", cylTabBarItemImage: icon()],
            [cylTabBarItemTitle: "B", cylTabBarItemImage: icon()],
        ]
        let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController()],
                                             tabBarItemsAttributes: attributes, styleType: .flatDesign, context: context)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()

        let bar = try XCTUnwrap(flatDesignTabBar(in: controller.view), "the FlatDesign tab bar is installed")
        XCTAssertTrue((bar.value(forKey: "delegate") as AnyObject?) === controller, "the controller is the bar's delegate")
        XCTAssertEqual(bar.value(forKey: "cyl_isStandaloneTabBar") as? Bool, false, "the controller's own bar is not standalone")
        XCTAssertEqual(bar.value(forKey: "cyl_flatDesignHasPlusButton") as? Bool, true, "so it shows the registered plus button")
        window.isHidden = true
    }
}

#if compiler(>=6.2)
/**
 [EN] Issue 904: the title of a raised FlatDesign plus button made from a configuration was cut along the rounded bottom corners
      of the button's content view. The tests compare geometry, not pixels: a title corner is cut when a clipping view between the
      title and the plus button has it outside a rounded corner, taken here as a circle with that corner's effective radius.
 [CN] Issue 904：由配置生成的扁平样式凸起 PlusButton，标题沿按钮内容视图底部的圆角被裁掉。测试比较几何关系而非像素：标题与 PlusButton 之间某个
      会裁剪的视图使标题的某个角落在其圆角之外时，即为被裁；这里把圆角视为以该角有效半径为半径的圆弧。
 */
final class CYLFlatDesignPlusButtonTitleClipTests: XCTestCase {
    private var window: UIWindow?
    private var context = ""

    override func tearDown() {
        dismiss()
        super.tearDown()
    }

    private func dismiss() {
        window?.isHidden = true
        window = nil
        if !context.isEmpty {
            CYLPlusButton.remove(forTabBarContext: context)
        }
    }

    /**
     [EN] Where the tab titles' line lands in the button differs by platform, so the test shows the button as it is first and, only
          when the title is not already in the bottom corners, shows it again moved there (its box 1.5 pt above the content view's
          bottom). The choice reads geometry only, so it is the same with and without the fix.
     [CN] Tab 标题线在按钮中的位置因平台而异，因此先按原样显示；仅当标题尚未进入底部圆角时，才移动按钮后重新显示（标题框底边距内容视图
          底部 1.5pt）。该选择只看几何关系，有无修复都一样。

     Run in an app host on Mac Catalyst, "Search ba" / 在 Mac Catalyst 的应用宿主中运行:

     | start offset | title box, y | offset used | without the fix | with the fix |
     | 0            | 50.5 to 63.5 | -17         | fails, cut      | passes       |
     | -16.5        | 67 to 80     | -16.5       | fails, cut      | passes       |
     */
    func testAPlusButtonTitleInTheRoundedCornersIsShownWhole() throws {
        // [EN] "Search ba", not "Search bar": a title that widens the button is unclipped by the older rectangle check too, and
        //      would prove nothing.
        // [CN] 用 "Search ba" 而非 "Search bar"：使按钮变宽的标题，旧的矩形判断也会关闭裁剪，无法说明问题。
        var offset: CGFloat = 0
        var plusButton = try shownPlusButton(title: "Search ba", centerYOffset: offset)
        var content = try contentView(of: plusButton)
        var box = try titleBox(of: plusButton, in: content)
        if !content.bounds.contains(box) || !isTitleBoxOutsideARoundedCorner(plusButton) {
            // [EN] A lower offset raises the button, so the title, on its line, sits lower in it.
            // [CN] 偏移越小按钮越高，位于固定标题线上的标题在按钮中就越靠下。
            offset += box.maxY - (content.bounds.maxY - 1.5)
            plusButton = try shownPlusButton(title: "Search ba", centerYOffset: offset)
            content = try contentView(of: plusButton)
            box = try titleBox(of: plusButton, in: content)
        }
        XCTAssertEqual(plusButton.bounds.width, 55, accuracy: 0.5, "the title did not widen the button")
        // [EN] Preconditions, or a pass would prove nothing: a title that leaves the content view's rectangle is unclipped by the
        //      older check too.
        // [CN] 前置条件：不满足时即使通过也说明不了问题；超出内容视图矩形的标题，旧判断同样会关闭裁剪。
        XCTAssertTrue(content.bounds.contains(box),
                      "the title box \(box) is inside the content view \(content.bounds), offset \(offset)")
        XCTAssertTrue(isTitleBoxOutsideARoundedCorner(plusButton),
                      "a title corner is outside a rounded corner: \(box) in \(content.bounds), offset \(offset)")
        // [EN] First, as the button was first shown: no layout forced. [CN] 先检查首次显示的结果：不强制布局。
        XCTAssertFalse(content.clipsToBounds, "as first shown")
        assertTitleIsShownWhole(plusButton, "as first shown")
        assertImageKeepsTheContentCorners(plusButton, "as first shown")

        plusButton.isSelected = true
        layOut(plusButton)
        assertTitleIsShownWhole(plusButton, "selected")
        assertImageKeepsTheContentCorners(plusButton, "selected")
        plusButton.isSelected = false
        layOut(plusButton)
        assertTitleIsShownWhole(plusButton, "unselected again")
        assertImageKeepsTheContentCorners(plusButton, "unselected again")
        // [EN] The check runs on every layout, not only when the title moves. [CN] 每次布局都检查，而不只是在标题移动时。
        content.clipsToBounds = true
        layOut(plusButton)
        assertTitleIsShownWhole(plusButton, "after the clip was turned on again")
        assertImageKeepsTheContentCorners(plusButton, "after the clip was turned on again")
    }

    func testAPlusButtonTitleThatIsNotAlignedIsShownWholeToo() throws {
        let plusButton = try shownPlusButton(title: "Search bar", alignsTitle: false)
        XCTAssertTrue(isTitleBoxOutsideARoundedCorner(plusButton), "a title corner is outside a rounded corner")
        XCTAssertFalse(try contentView(of: plusButton).clipsToBounds, "as first shown")
        assertTitleIsShownWhole(plusButton, "not aligned")
        assertImageKeepsTheContentCorners(plusButton, "not aligned")
    }

    func testAShortPlusButtonTitleKeepsTheContentViewClipping() throws {
        let plusButton = try shownPlusButton(title: "Go")
        let content = try contentView(of: plusButton)
        XCTAssertFalse(isTitleBoxOutsideARoundedCorner(plusButton), "nothing is cut")
        XCTAssertTrue(content.clipsToBounds, "as first shown")
        layOut(plusButton)
        XCTAssertTrue(content.clipsToBounds, "after more layouts")
        XCTAssertNil(plusButton.imageView?.layer.mask, "the clip is on: the image needs no mask")
    }

    func testAWideTitleClearOfTheCornersKeepsTheContentViewClipping() throws {
        // [EN] Not aligned: the title is near the bottom, beside the corners, so a check that is too eager would cut in here.
        // [CN] 不对齐：标题靠近底部、紧邻圆角，判断过宽时会在此处出错。
        let plusButton = try shownPlusButton(title: "Search", alignsTitle: false)
        let content = try contentView(of: plusButton)
        XCTAssertGreaterThan(plusButton.titleLabel?.bounds.width ?? 0, plusButton.bounds.width / 2, "a wide title")
        XCTAssertFalse(isTitleBoxOutsideARoundedCorner(plusButton), "clear of the corners")
        XCTAssertTrue(isTitleBoxClearOfTheCorners(plusButton, by: 2), "2 pt clear of the corners, as a circle and as a UIBezierPath")
        XCTAssertTrue(content.clipsToBounds, "as first shown")
        layOut(plusButton)
        XCTAssertTrue(content.clipsToBounds, "after more layouts")
    }

    func testTheClipComesBackWithATitleThatIsNotCutAndGoesAgain() throws {
        // [EN] Not aligned: the title stays where UIKit puts it, near the bottom, whatever the tab bar's title line.
        // [CN] 不对齐：标题停留在 UIKit 放置的位置（靠近底部），与 TabBar 的标题线无关。
        let plusButton = try shownPlusButton(title: "Search bar", alignsTitle: false)
        let content = try contentView(of: plusButton)
        XCTAssertTrue(isTitleBoxOutsideARoundedCorner(plusButton), "a title corner is outside a rounded corner")
        XCTAssertFalse(content.clipsToBounds, "a long title")
        plusButton.cyl_updateTitle("Go", image: nil, selectedImage: nil)
        layOut(plusButton)
        XCTAssertTrue(content.clipsToBounds, "a short title: clipping again")
        XCTAssertNil(plusButton.imageView?.layer.mask, "and the mask is gone")
        plusButton.cyl_updateTitle("Search bar", image: nil, selectedImage: nil)
        layOut(plusButton)
        XCTAssertFalse(content.clipsToBounds, "a long title again")
        assertTitleIsShownWhole(plusButton, "a long title again")
        assertImageKeepsTheContentCorners(plusButton, "a long title again")
    }

    func testAClipTheLibraryDidNotTurnOffStaysOff() throws {
        let plusButton = try shownPlusButton(title: "Go")
        let content = try contentView(of: plusButton)
        content.clipsToBounds = false
        layOut(plusButton)
        XCTAssertFalse(content.clipsToBounds, "set by the app, not turned on by the library")
        XCTAssertNil(plusButton.imageView?.layer.mask, "and the image is not masked for it")
    }

    func testAMaskTheAppSetOnTheImageViewIsKept() throws {
        // [EN] Not aligned: the long title is cut for certain, so the library would mask the image. [CN] 不对齐：长标题必然被裁，库会给图片加遮罩。
        let plusButton = try shownPlusButton(title: "Go", alignsTitle: false)
        let imageView = try XCTUnwrap(plusButton.imageView)
        let mask = CALayer()
        mask.backgroundColor = UIColor.black.cgColor
        mask.frame = imageView.bounds
        imageView.layer.mask = mask
        plusButton.cyl_updateTitle("Search bar", image: nil, selectedImage: nil)
        layOut(plusButton)
        XCTAssertFalse(try contentView(of: plusButton).clipsToBounds, "a long title")
        XCTAssertTrue(imageView.layer.mask === mask, "the app's mask, not replaced")
        plusButton.cyl_updateTitle("Go", image: nil, selectedImage: nil)
        layOut(plusButton)
        XCTAssertTrue(imageView.layer.mask === mask, "and not removed")
    }

    func testTheImageKeepsItsCornersWhenTheTitleGoes() throws {
        // [EN] With no title nothing is checked, so the clip stays off, while the image moves: the mask has to follow it.
        // [CN] 没有标题时不做检查，裁剪保持关闭，而图片会移动：遮罩必须跟随。
        let plusButton = try shownPlusButton(title: "Search bar", alignsTitle: false)
        let content = try contentView(of: plusButton)
        XCTAssertFalse(content.clipsToBounds, "a long title")
        plusButton.setTitle("", for: .normal)
        plusButton.configuration?.title = nil
        plusButton.configuration?.attributedTitle = nil
        layOut(plusButton)
        XCTAssertFalse(content.clipsToBounds, "without a title the clip stays off")
        assertImageKeepsTheContentCorners(plusButton, "without a title", in: content)
    }

    /** [EN] The button as a window first lays it out; no layout is forced on it. [CN] 窗口首次布局出的按钮；不对其强制布局。 */
    private func shownPlusButton(title: String, alignsTitle: Bool = true, centerYOffset: CGFloat = 0) throws -> CYLPlusButton {
        // [EN] Here, not `@available` on the class: XCTest runs an unavailable class anyway.
        // [CN] 在此判断，而不是在类上用 `@available`：XCTest 仍会运行不可用的类。
        guard #available(iOS 26.0, *) else {
            throw XCTSkip("the rounded-corner check runs on iOS 26 and later")
        }
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else {
            throw XCTSkip("FlatDesign is not compiled into this target")
        }
        // [EN] A test may show the button a second time. [CN] 一个测试可能第二次显示按钮。
        dismiss()
        context = UUID().uuidString
        CYLPlusButton.cyl_register(attributes: [cylTabBarItemTitle: title, cylTabBarItemImage: image(side: 55),
                                                cylPlusButtonImageSize: "{55, 55}", cylPlusButtonAlignsTitle: alignsTitle,
                                                cylPlusButtonCenterYOffset: centerYOffset],
                                   action: nil, context: context)
        let attributes: [[AnyHashable: Any]] = [
            [cylTabBarItemTitle: "A", cylTabBarItemImage: image(side: 24)],
            [cylTabBarItemTitle: "B", cylTabBarItemImage: image(side: 24)],
        ]
        let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController()],
                                             tabBarItemsAttributes: attributes, styleType: .flatDesign, context: context)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        self.window = window
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        var queue: [UIView] = [controller.view]
        while !queue.isEmpty {
            let next = queue.removeFirst()
            if let plusButton = next as? CYLPlusButton {
                return plusButton
            }
            queue.append(contentsOf: next.subviews)
        }
        return try XCTUnwrap(nil as CYLPlusButton?, "the bar shows the registered plus button")
    }

    /** [EN] The title label's box in the content view's coordinates. [CN] 标题 label 的矩形框（内容视图坐标系）。 */
    private func titleBox(of plusButton: UIButton, in content: UIView) throws -> CGRect {
        let titleLabel = try XCTUnwrap(plusButton.titleLabel)
        return titleLabel.convert(titleLabel.bounds, to: content)
    }

    /** [EN] The configuration's content view: rounded and, by itself, clipping. [CN] configuration 的内容视图：带圆角，默认裁剪。 */
    private func contentView(of plusButton: UIButton) throws -> UIView {
        let content = try XCTUnwrap(plusButton.titleLabel?.superview)
        XCTAssertTrue(content !== plusButton, "the title sits in the configuration's content view")
        XCTAssertGreaterThan(radius(of: content, .bottomLeft), 0, "the content view has rounded corners")
        return content
    }

    /** [EN] Two passes with the run loop between them: the title is aligned after the tab titles are laid out. [CN] 布局两次，中间运行一次 run loop。 */
    private func layOut(_ plusButton: UIButton) {
        for _ in 0..<2 {
            plusButton.setNeedsLayout()
            plusButton.layer.setNeedsLayout()
            window?.layoutIfNeeded()
            plusButton.layoutIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        }
    }

    /** [EN] Whether a corner of the title box is outside a rounded corner of `container`, clipping or not. [CN] 标题框的某个角是否在 `container` 的圆角之外。 */
    private func isTitleBox(_ titleLabel: UILabel, outsideACornerOf container: UIView) -> Bool {
        isFrame(titleLabel.convert(titleLabel.bounds, to: container).insetBy(dx: 0.25, dy: 0.25), outsideACornerOf: container)
    }

    private func isFrame(_ frame: CGRect, outsideACornerOf container: UIView) -> Bool {
        let bounds = container.bounds
        let corners: [(UIRectCorner, CGPoint, CGFloat, CGFloat)] = [
            (.topLeft, CGPoint(x: frame.minX, y: frame.minY), 1, 1),
            (.topRight, CGPoint(x: frame.maxX, y: frame.minY), -1, 1),
            (.bottomLeft, CGPoint(x: frame.minX, y: frame.maxY), 1, -1),
            (.bottomRight, CGPoint(x: frame.maxX, y: frame.maxY), -1, -1),
        ]
        return corners.contains { corner, point, inwardX, inwardY in
            let radius = self.radius(of: container, corner)
            let center = CGPoint(x: (inwardX > 0 ? bounds.minX : bounds.maxX) + inwardX * radius,
                                 y: (inwardY > 0 ? bounds.minY : bounds.maxY) + inwardY * radius)
            let beyond = CGPoint(x: (center.x - point.x) * inwardX, y: (center.y - point.y) * inwardY)
            return !bounds.contains(point) || (beyond.x > 0 && beyond.y > 0 && hypot(beyond.x, beyond.y) > radius)
        }
    }

    /** [EN] The larger of the two radii a corner can have, as the library takes it. [CN] 一个角可能的两个半径中较大者，与核心库取法一致。 */
    private func radius(of view: UIView, _ corner: UIRectCorner) -> CGFloat {
        guard #available(iOS 26.0, *) else { return view.layer.cornerRadius }
        return max(view.layer.cornerRadius, view.effectiveRadius(corner: corner))
    }

    /** [EN] Whether the title box, grown by `margin`, stays inside the content view's rounded rectangle. [CN] 标题框外扩 `margin` 后是否仍在内容视图的圆角矩形内。 */
    private func isTitleBoxClearOfTheCorners(_ plusButton: UIButton, by margin: CGFloat) -> Bool {
        guard let titleLabel = plusButton.titleLabel, let content = titleLabel.superview else { return false }
        let frame = titleLabel.convert(titleLabel.bounds, to: content).insetBy(dx: -margin, dy: -margin)
        let path = UIBezierPath(roundedRect: content.bounds, cornerRadius: radius(of: content, .bottomLeft))
        return !isFrame(frame, outsideACornerOf: content) && [CGPoint(x: frame.minX, y: frame.minY), CGPoint(x: frame.maxX, y: frame.minY),
                CGPoint(x: frame.minX, y: frame.maxY), CGPoint(x: frame.maxX, y: frame.maxY)].allSatisfy { point in
            content.bounds.contains(point) && path.contains(point)
        }
    }

    private func isTitleBoxOutsideARoundedCorner(_ plusButton: UIButton) -> Bool {
        guard let titleLabel = plusButton.titleLabel, let content = titleLabel.superview else { return false }
        return isTitleBox(titleLabel, outsideACornerOf: content)
    }

    private func assertTitleIsShownWhole(_ plusButton: UIButton, _ moment: String, file: StaticString = #filePath, line: UInt = #line) {
        guard let titleLabel = plusButton.titleLabel, !(titleLabel.text ?? "").isEmpty else {
            return XCTFail("the plus button shows its title (\(moment))", file: file, line: line)
        }
        var view = titleLabel.superview
        while let container = view {
            XCTAssertNil(container.layer.mask, "no mask expected (\(moment))", file: file, line: line)
            if container.clipsToBounds {
                XCTAssertFalse(isTitleBox(titleLabel, outsideACornerOf: container),
                               "title is cut by \(type(of: container)) \(container.bounds) (\(moment))", file: file, line: line)
            }
            if container === plusButton {
                break
            }
            view = container.superview
        }
    }

    /**
     [EN] The image is trimmed by the content view's rounded rectangle: by that view's clip, or, with the clip off, by a mask on
          the image view with the same rectangle, radius and curve.
     [CN] 图片被内容视图的圆角矩形修剪：由该视图的裁剪完成；裁剪关闭时，由图片视图上矩形、半径与曲线相同的遮罩完成。
     */
    private func assertImageKeepsTheContentCorners(_ plusButton: UIButton, _ moment: String, in contentView: UIView? = nil,
                                                   file: StaticString = #filePath, line: UInt = #line) {
        guard let imageView = plusButton.imageView, let content = contentView ?? plusButton.titleLabel?.superview else {
            return XCTFail("the plus button shows its image (\(moment))", file: file, line: line)
        }
        if content.clipsToBounds {
            return
        }
        guard let mask = imageView.layer.mask else {
            return XCTFail("the image keeps the content view's rounded corners (\(moment))", file: file, line: line)
        }
        let frame = imageView.convert(mask.frame, to: content)
        XCTAssertEqual(frame.minX, content.bounds.minX, accuracy: 0.5, "mask left (\(moment))", file: file, line: line)
        XCTAssertEqual(frame.minY, content.bounds.minY, accuracy: 0.5, "mask top (\(moment))", file: file, line: line)
        XCTAssertEqual(frame.width, content.bounds.width, accuracy: 0.5, "mask width (\(moment))", file: file, line: line)
        XCTAssertEqual(frame.height, content.bounds.height, accuracy: 0.5, "mask height (\(moment))", file: file, line: line)
        XCTAssertEqual(mask.cornerRadius, radius(of: content, .topLeft), accuracy: 0.5, "mask radius (\(moment))", file: file, line: line)
        XCTAssertEqual(mask.cornerCurve, content.layer.cornerCurve, "mask curve (\(moment))", file: file, line: line)
        XCTAssertNil(plusButton.titleLabel?.layer.mask, "the title is not masked (\(moment))", file: file, line: line)
    }

    private func image(side: CGFloat) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { context in
            UIColor.blue.setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: side, height: side))
        }
    }
}
#endif

/**
 [EN] Issue 855: on Liquid Glass UIKit ignores `UITabBar.unselectedItemTintColor`, so the unselected titles stayed black. `CYLTabBar` writes
      that color (and only that one) into the item appearances on glass too; before glass it writes all the classic styles.
 [CN] Issue 855：液态玻璃下 UIKit 会忽略 `UITabBar.unselectedItemTintColor`，未选中标题一直是黑色。`CYLTabBar` 在玻璃下也把该颜色（且只写该颜色）
      写入 item appearance；玻璃之前则写入全部经典样式。
 */
final class CYLUnselectedTintLiquidGlassTests: XCTestCase {

    override func tearDown() {
        CYLUtils.liquidGlassActiveOverride = nil
        super.tearDown()
    }

    private func itemAppearances(_ appearance: UITabBarAppearance) -> [UITabBarItemAppearance] {
        [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance, appearance.compactInlineLayoutAppearance]
    }

    func testTheUnselectedColorReachesTheAppearanceOnLiquidGlassAndNothingElseDoes() {
        CYLUtils.liquidGlassActiveOverride = true
        let tabBar = CYLTabBar(frame: CGRect(x: 0, y: 0, width: 390, height: 83))
        let backgroundBefore = tabBar.standardAppearance.backgroundColor

        tabBar.unselectedItemTintColor = .systemRed
        tabBar.tintColor = .systemOrange
        tabBar.barTintColor = .systemYellow

        for itemAppearance in itemAppearances(tabBar.standardAppearance) {
            XCTAssertEqual(itemAppearance.normal.titleTextAttributes[.foregroundColor] as? UIColor, .systemRed, "the unselected title")
            XCTAssertEqual(itemAppearance.normal.iconColor, .systemRed, "the unselected icon")
            XCTAssertNotEqual(itemAppearance.selected.iconColor, .systemOrange, "the selected tint stays the system's on glass")
        }
        XCTAssertEqual(tabBar.standardAppearance.backgroundColor, backgroundBefore, "the bar background stays the system's on glass")

        // [EN] Both appearances carry it: the glass bar uses `scrollEdgeAppearance` at the scroll edge, whose default ignores the color.
        // [CN] 两个 appearance 都带有该颜色：玻璃 TabBar 在滚动边缘使用 `scrollEdgeAppearance`，其默认值不含该颜色。
        let edge = tabBar.scrollEdgeAppearance
        XCTAssertNotNil(edge, "a scroll edge appearance exists on glass")
        for itemAppearance in itemAppearances(edge ?? UITabBarAppearance()) {
            XCTAssertEqual(itemAppearance.normal.titleTextAttributes[.foregroundColor] as? UIColor, .systemRed, "the unselected title at the scroll edge")
        }

        // [EN] UIKit reads the getter while it draws the glass bar, and a color read there makes the titles black: the getter stays UIKit's
        //      value, `cyl_unselectedItemTintColor` returns what the app set.
        // [CN] UIKit 绘制玻璃 TabBar 时会读取 getter，读到的颜色会让标题变黑：getter 保持 UIKit 的值，`cyl_unselectedItemTintColor` 返回 App 设置的值。
        XCTAssertNil(tabBar.unselectedItemTintColor)
        XCTAssertEqual(tabBar.cylUnselectedItemTintColor, .systemRed)
    }

    func testBeforeGlassTheGetterReturnsTheColorAsSet() {
        CYLUtils.liquidGlassActiveOverride = false
        let tabBar = CYLTabBar(frame: CGRect(x: 0, y: 0, width: 390, height: 83))

        tabBar.unselectedItemTintColor = .systemRed

        XCTAssertEqual(tabBar.unselectedItemTintColor, .systemRed)
        XCTAssertEqual(tabBar.cylUnselectedItemTintColor, .systemRed)
    }

    func testTheSwitchStillTurnsItOffOnLiquidGlass() {
        CYLUtils.liquidGlassActiveOverride = true
        let tabBar = CYLTabBar(frame: CGRect(x: 0, y: 0, width: 390, height: 83))
        tabBar.syncsClassicStylesToAppearance = false

        tabBar.unselectedItemTintColor = .systemRed

        for itemAppearance in itemAppearances(tabBar.standardAppearance) {
            XCTAssertNotEqual(itemAppearance.normal.titleTextAttributes[.foregroundColor] as? UIColor, .systemRed)
        }
    }
}

/**
 [EN] An Objective-C caller can set `UITabBarItem`s on the FlatDesign tab bar (docs/FlatDesign-StandardAppearance.md): they become
      FlatDesign items instead of trapping. Called through the Objective-C selector, as Swift's typed `items` cannot pass them.
 [CN] Objective-C 调用方可以向扁平样式 TabBar 传入 `UITabBarItem`（docs/FlatDesign-StandardAppearance.md）：它们被转为扁平样式 item，不再崩溃。
      Swift 的带类型 `items` 传不了它们，因此通过 Objective-C selector 调用。
 */
final class CYLFlatDesignSystemItemsTests: XCTestCase {
    private func icon(_ color: UIColor) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
    }

    func testSystemTabBarItemsSetFromObjectiveCBecomeFlatDesignItems() throws {
        let setItems = NSSelectorFromString("cyl_flatDesignSetItems:")
        let systemItems = [
            UITabBarItem(title: "A", image: icon(.blue), selectedImage: icon(.red)),
            UITabBarItem(title: "B", image: icon(.green), selectedImage: icon(.yellow)),
        ]
        let bar = CYLFlatDesignTabBar()
        XCTAssertTrue(bar.responds(to: setItems))

        bar.perform(setItems, with: systemItems as NSArray)

        let converted = try XCTUnwrap(bar.items)
        XCTAssertEqual(converted.count, systemItems.count)
        XCTAssertEqual(bar.tabBarButtons.count, systemItems.count)
        for (item, systemItem) in zip(converted, systemItems) {
            XCTAssertEqual(item.title, systemItem.title)
            XCTAssertTrue(item.image === systemItem.image)
            XCTAssertTrue(item.selectedImage === systemItem.selectedImage)
        }

        let flatItems = [
            CYLFlatDesignTabBarItem(title: "C", image: icon(.blue)),
            CYLFlatDesignTabBarItem(title: "D", image: icon(.red)),
        ]
        bar.perform(setItems, with: flatItems as NSArray)

        let passed = try XCTUnwrap(bar.items)
        XCTAssertEqual(passed.count, flatItems.count)
        for (item, flatItem) in zip(passed, flatItems) {
            XCTAssertTrue(item === flatItem, "an all-FlatDesign array passes through unchanged")
        }
    }
}
