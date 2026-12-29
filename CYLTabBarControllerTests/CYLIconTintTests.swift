//
//  CYLIconTintTests.swift
//  CYLTabBarControllerTests
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import UIKit
import XCTest
import CYLTabBarController

/**
 [EN] How a tab icon takes a tint (docs/Icon-Tint.md). Fixtures drawn in code go through a real tab bar; the icon image view the bar made is
      rendered into a bitmap and read at fixed points. Every measured row is printed with the prefix `ICONTINT`.
 [CN] Tab 图标如何着色（docs/Icon-Tint.md）。代码绘制的测试图标经由真实的 TabBar 显示；把 TabBar 创建的图标视图渲染到位图中，在固定点取色。
      每一行测量结果以 `ICONTINT` 前缀打印。
 */
final class CYLIconTintTests: XCTestCase {

    // MARK: Fixtures 测试图标

    private enum Fixture: String, CaseIterable {
        case ring = "F1", disc = "F2", holedDisc = "F3", opaqueSquare = "F4", softDisc = "F5", twoColors = "F6"
    }

    /// [EN] Straight (not premultiplied) sRGB values, 0...255. [CN] 非预乘的 sRGB 值，0...255。
    private struct RGBA: Equatable, CustomStringConvertible {
        let r: Int, g: Int, b: Int, a: Int
        var description: String { "(\(r),\(g),\(b),\(a))" }

        func isClose(to other: RGBA) -> Bool {
            // [EN] A transparent pixel has no color. [CN] 透明像素没有颜色。
            if a == 0 || other.a == 0 { return abs(a - other.a) <= 3 }
            return abs(r - other.r) <= 4 && abs(g - other.g) <= 4 && abs(b - other.b) <= 4 && abs(a - other.a) <= 3
        }
    }

    private static let side: CGFloat = 48

    /// [EN] Sample pixels on the 48 x 48 canvas, top-left origin. [CN] 48 x 48 画布上的取样像素，左上角为原点。
    private static let samples: [(name: String, x: Int, y: Int)] = [
        ("centre", 24, 24), ("inside", 24, 13), ("ring", 24, 6), ("outside", 6, 6), ("corner", 1, 1), ("left", 14, 24), ("right", 34, 24)
    ]

    private static func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> UIColor {
        UIColor(red: r, green: g, blue: b, alpha: a)
    }

    private static let red = color(1, 0, 0)
    private static let blue = color(0, 0, 1)

    private static func circle(_ radius: CGFloat) -> UIBezierPath {
        UIBezierPath(ovalIn: CGRect(x: side / 2 - radius, y: side / 2 - radius, width: radius * 2, height: radius * 2))
    }

    private static func image(_ fixture: Fixture, scale: CGFloat) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = false
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { context in
            let black = color(0, 0, 0)
            switch fixture {
            case .ring:
                black.setFill()
                let path = circle(20)
                path.append(circle(16))
                path.usesEvenOddFillRule = true
                path.fill()
            case .disc:
                black.setFill()
                circle(20).fill()
            case .holedDisc:
                black.setFill()
                let path = circle(20)
                path.append(circle(8))
                path.usesEvenOddFillRule = true
                path.fill()
            case .opaqueSquare:
                color(1, 1, 1).setFill()
                context.fill(CGRect(x: 0, y: 0, width: side, height: side))
                black.setFill()
                circle(12).fill()
            case .softDisc:
                color(0, 0, 0, 0.5).setFill()
                circle(20).fill()
            case .twoColors:
                for (fill, originX) in [(color(1, 0, 0), CGFloat(0)), (color(0, 1, 0), side / 2)] {
                    context.cgContext.saveGState()
                    context.cgContext.clip(to: CGRect(x: originX, y: 0, width: side / 2, height: side))
                    fill.setFill()
                    circle(20).fill()
                    context.cgContext.restoreGState()
                }
            }
        }
    }

    // MARK: Bitmaps 位图

    private struct Bitmap {
        let width: Int
        let height: Int
        let pixels: [UInt8]

        init(size: CGSize, scale: CGFloat, draw: (CGContext) -> Void) {
            let width = Int((size.width * scale).rounded())
            let height = Int((size.height * scale).rounded())
            var data = [UInt8](repeating: 0, count: max(width * height * 4, 4))
            data.withUnsafeMutableBytes { buffer in
                guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                      let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                              bytesPerRow: width * 4, space: space,
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
                // [EN] Top-left origin, in points. [CN] 左上角为原点，单位为 point。
                context.translateBy(x: 0, y: CGFloat(height))
                context.scaleBy(x: scale, y: -scale)
                draw(context)
            }
            self.width = width
            self.height = height
            pixels = data
        }

        subscript(x x: Int, y y: Int) -> RGBA {
            let index = (y * width + x) * 4
            let alpha = Int(pixels[index + 3])
            let straight = { (value: UInt8) -> Int in alpha == 0 ? 0 : min(255, (Int(value) * 255 + alpha / 2) / alpha) }
            return RGBA(r: straight(pixels[index]), g: straight(pixels[index + 1]), b: straight(pixels[index + 2]), a: alpha)
        }

        /// [EN] The pixel at canvas point (`x`, `y`) of a 48 x 48 canvas. [CN] 48 x 48 画布上 (`x`, `y`) 处的像素。
        func sample(_ x: Int, _ y: Int) -> RGBA {
            self[x: Int((CGFloat(x) + 0.5) / CYLIconTintTests.side * CGFloat(width)),
                 y: Int((CGFloat(y) + 0.5) / CYLIconTintTests.side * CGFloat(height))]
        }
    }

    private func bitmap(of image: UIImage) -> Bitmap {
        Bitmap(size: image.size, scale: image.scale) { context in
            UIGraphicsPushContext(context)
            image.withRenderingMode(.alwaysOriginal).draw(at: .zero)
            UIGraphicsPopContext()
        }
    }

    private func bitmap(of view: UIView, scale: CGFloat) -> Bitmap {
        Bitmap(size: view.bounds.size, scale: scale) { context in
            context.translateBy(x: -view.bounds.minX, y: -view.bounds.minY)
            view.layer.render(in: context)
        }
    }

    private func samples(_ bitmap: Bitmap) -> [RGBA] {
        Self.samples.map { bitmap.sample($0.x, $0.y) }
    }

    private func rgba(_ color: UIColor, in view: UIView) -> RGBA {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        color.resolvedColor(with: view.traitCollection).getRed(&r, green: &g, blue: &b, alpha: &a)
        return RGBA(r: Int((r * 255).rounded()), g: Int((g * 255).rounded()), b: Int((b * 255).rounded()), a: Int((a * 255).rounded()))
    }

    // MARK: Tab bar TabBar

    /// [EN] How an app hands the icon to the library. [CN] App 把图标交给库的方式。
    private enum Input: String, CaseIterable {
        case name = "image name", automatic = "UIImage automatic", template = "UIImage template", original = "UIImage original"
        case nameAsTemplate = "name + key template", imageAsOriginal = "automatic + key original"
    }

    private var windows: [UIWindow] = []
    private var temporaryFiles: [URL] = []

    override func tearDown() {
        windows.forEach { $0.isHidden = true }
        windows = []
        temporaryFiles.forEach { try? FileManager.default.removeItem(at: $0) }
        temporaryFiles = []
        super.tearDown()
    }

    private func pngPath(_ image: UIImage) throws -> String {
        let suffix = image.scale == 1 ? "" : "@\(Int(image.scale))x"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("cyl-icon-\(UUID().uuidString)\(suffix).png")
        try XCTUnwrap(image.pngData()).write(to: url)
        temporaryFiles.append(url)
        return url.path
    }

    private func attributes(_ image: UIImage, _ input: Input) throws -> [AnyHashable: Any] {
        var item: [AnyHashable: Any] = [cylTabBarItemIconColor: Self.blue, cylTabBarItemSelectedIconColor: Self.red]
        switch input {
        case .name: item[cylTabBarItemImage] = try pngPath(image)
        case .automatic: item[cylTabBarItemImage] = image
        case .template: item[cylTabBarItemImage] = image.withRenderingMode(.alwaysTemplate)
        case .original: item[cylTabBarItemImage] = image.withRenderingMode(.alwaysOriginal)
        case .nameAsTemplate:
            item[cylTabBarItemImage] = try pngPath(image)
            item[cylTabBarItemIconRenderingMode] = "template"
        case .imageAsOriginal:
            item[cylTabBarItemImage] = image
            item[cylTabBarItemIconRenderingMode] = "original"
        }
        item[cylTabBarItemSelectedImage] = item[cylTabBarItemImage]
        return item
    }

    private func subviews(of view: UIView) -> [UIView] {
        view.subviews.flatMap { [$0] + subviews(of: $0) }
    }

    /// [EN] Whether `view` and all its superviews are shown: a hidden system tab bar stays under FlatDesign.
    /// [CN] `view` 及其所有父视图是否都可见：扁平样式下面仍有一个隐藏的系统 TabBar。
    private func isShown(_ view: UIView) -> Bool {
        sequence(first: view, next: \.superview).allSatisfy { !$0.isHidden && $0.alpha > 0 }
    }

    private func settle(_ view: UIView, seconds: TimeInterval = 0.05) {
        view.setNeedsLayout()
        view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
        view.layoutIfNeeded()
    }

    /// [EN] The bar's icons: the unselected tab's (tab 1) and the selected tab's (tab 0). [CN] TabBar 的图标：未选中（Tab 1）与选中（Tab 0）。
    private func icons(_ items: [[AnyHashable: Any]], style: CYLTabBarStyleType, dark: Bool,
                       where matches: (UIImage) -> Bool) throws -> (selected: UIImageView, unselected: UIImageView) {
        let attributes = items.enumerated().map { index, item -> [AnyHashable: Any] in
            item.merging([cylTabBarItemTitle: "T\(index)"]) { first, _ in first }
        }
        let controller = CYLTabBarController(viewControllers: attributes.map { _ in UIViewController() },
                                             tabBarItemsAttributes: attributes, styleType: style, context: UUID().uuidString)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.overrideUserInterfaceStyle = dark ? .dark : .light
        window.rootViewController = controller
        window.isHidden = false
        windows.append(window)
        var found: [UIImageView] = []
        for _ in 0..<40 {
            settle(controller.view)
            found = subviews(of: controller.view).compactMap { $0 as? UIImageView }
                .filter { view in view.image.map(matches) == true && !view.bounds.isEmpty && isShown(view) }
            let positions = Set(found.map { $0.convert($0.bounds, to: controller.view).midX < controller.view.bounds.midX })
            if positions.count == 2 { break }
        }
        // [EN] Liquid Glass keeps two copies of each icon: the selected layer's and the content's. [CN] 液态玻璃为每个图标保留两份：选中层与内容层。
        func isInSelectedLayer(_ view: UIView) -> Bool {
            var next: UIView? = view
            while let current = next {
                if String(describing: type(of: current)).contains("Selected") { return true }
                next = current.superview
            }
            return false
        }
        let left = found.filter { $0.convert($0.bounds, to: controller.view).midX < controller.view.bounds.midX }
        let right = found.filter { $0.convert($0.bounds, to: controller.view).midX >= controller.view.bounds.midX }
        let selected = try XCTUnwrap(left.first(where: isInSelectedLayer) ?? left.first, "no icon on the selected tab")
        let unselected = try XCTUnwrap(right.first { !isInSelectedLayer($0) } ?? right.first, "no icon on the unselected tab")
        return (selected, unselected)
    }

    // MARK: The control 对照

    /// [EN] The readback itself: a red template disc reads red, so `layer.render` shows the template tint.
    /// [CN] 读取方式本身：红色模板圆读出为红色，说明 `layer.render` 能反映模板着色。
    func testLayerRenderShowsTheTemplateTint() {
        let view = UIImageView(image: Self.image(.disc, scale: 1).withRenderingMode(.alwaysTemplate))
        view.tintColor = Self.red
        view.frame = CGRect(x: 0, y: 0, width: 48, height: 48)
        XCTAssertEqual(bitmap(of: view, scale: 1).sample(24, 24), RGBA(r: 255, g: 0, b: 0, a: 255))
        XCTAssertEqual(bitmap(of: view, scale: 1).sample(1, 1).a, 0)
    }

    /// [EN] The fixtures' own pixels, the table of docs/Icon-Tint.md. [CN] 测试图标自身的像素，即 docs/Icon-Tint.md 中的表。
    func testTheFixturesDrawTheDocumentedPixels() throws {
        let black = RGBA(r: 0, g: 0, b: 0, a: 255)
        let clear = RGBA(r: 0, g: 0, b: 0, a: 0)
        let white = RGBA(r: 255, g: 255, b: 255, a: 255)
        let soft = RGBA(r: 0, g: 0, b: 0, a: 128)
        let red = RGBA(r: 255, g: 0, b: 0, a: 255)
        let green = RGBA(r: 0, g: 255, b: 0, a: 255)
        // [EN] centre, inside, ring, outside, corner, left, right. [CN] 中心、环内、环上、外部、角、左、右。
        let expected: [Fixture: [RGBA]] = [
            .ring: [clear, clear, black, clear, clear, clear, clear],
            .disc: [black, black, black, clear, clear, black, black],
            .holedDisc: [clear, black, black, clear, clear, black, black],
            .opaqueSquare: [black, black, white, white, white, black, black],
            .softDisc: [soft, soft, soft, clear, clear, soft, soft],
            .twoColors: [green, green, green, clear, clear, red, green]
        ]
        for scale in [CGFloat(1), 3] {
            for fixture in Fixture.allCases {
                let pixels = samples(bitmap(of: Self.image(fixture, scale: scale)))
                for (index, pixel) in pixels.enumerated() {
                    let wanted = try XCTUnwrap(expected[fixture])[index]
                    XCTAssertTrue(pixel.isClose(to: wanted), "\(fixture.rawValue) @\(Int(scale))x \(Self.samples[index].name): \(pixel), wanted \(wanted)")
                }
            }
        }
    }

    // MARK: The rule 规则

    private enum Outcome: String {
        /// [EN] The pixels are the image's own. [CN] 像素为图片自身的颜色。
        case kept
        /// [EN] The image's alpha filled with one color; its own colors are ignored. [CN] 按图片透明度填充同一颜色，忽略图片自身颜色。
        case mask
    }

    /// [EN] Liquid Glass draws the system bar: the icon view holds a mask and the system colors it on screen (docs/Icon-Tint.md).
    /// [CN] 系统 TabBar 由液态玻璃绘制：图标视图只保存蒙版，颜色由系统在屏幕上着色（docs/Icon-Tint.md）。
    private var isGlass: Bool {
        if #available(iOS 26.0, *) { return true }
        return false
    }

    private func assertRule(_ outcome: Outcome, rendered: [RGBA], source: [RGBA], color: RGBA?, row: String) {
        for (index, pixel) in rendered.enumerated() {
            let name = Self.samples[index].name
            switch outcome {
            case .kept:
                XCTAssertTrue(pixel.isClose(to: source[index]), "\(row) | \(name): \(pixel), wanted the source \(source[index])")
            case .mask:
                XCTAssertEqual(pixel.a, source[index].a, accuracy: 3, "\(row) | \(name): alpha \(pixel.a), wanted \(source[index].a)")
            }
        }
        guard outcome == .mask else { return }
        // [EN] One color wherever something is drawn, also where the source is red, green or white.
        // [CN] 有内容的位置只有一种颜色，即使原图该处是红、绿或白色。
        let drawn = rendered.filter { $0.a > 0 }
        for pixel in drawn {
            let wanted = color ?? drawn[0]
            XCTAssertTrue(pixel.isClose(to: RGBA(r: wanted.r, g: wanted.g, b: wanted.b, a: pixel.a)), "\(row) | \(pixel), wanted the color \(wanted)")
        }
    }

    private func measure(style: CYLTabBarStyleType, fixtures: [Fixture], inputs: [Input], dark: Bool, scale: CGFloat,
                         outcome: (Input) -> Outcome) throws {
        let styleName = style == .flatDesign ? "flat" : "system"
        for input in inputs {
            for fixture in fixtures {
                let image = Self.image(fixture, scale: scale)
                let item = try attributes(image, input)
                let pair = try icons([item, item], style: style, dark: dark) { $0.size == image.size }
                let source = samples(bitmap(of: image))
                for (state, view, wanted) in [("unselected", pair.unselected, Self.blue), ("selected", pair.selected, Self.red)] {
                    let rendered = samples(bitmap(of: view, scale: scale))
                    let row = "\(styleName) | \(dark ? "dark" : "light") | @\(Int(scale))x | \(fixture.rawValue) | \(input.rawValue) | \(state)"
                        + " | \(outcome(input).rawValue) | tintColor \(rgba(view.tintColor, in: view)) | "
                        + rendered.map(\.description).joined(separator: " ")
                    print("ICONTINT | \(row)")
                    // [EN] On Liquid Glass the color is not in the view: only the mask is checked here. [CN] 液态玻璃下颜色不在视图中：此处只检查蒙版。
                    let color = style == .default && isGlass ? nil : rgba(wanted, in: view)
                    assertRule(outcome(input), rendered: rendered, source: source, color: color, row: row)
                }
            }
        }
    }

    /// [EN] UIKit's tab bar treats an `automatic` image as a template. [CN] UIKit 的 TabBar 把 `automatic` 图片当作模板。
    private func systemOutcome(_ input: Input) -> Outcome {
        input == .automatic || input == .template || input == .nameAsTemplate ? .mask : .kept
    }

    /// [EN] FlatDesign draws the icon in a plain image view: an `automatic` image keeps its colors.
    /// [CN] FlatDesign 用普通图片视图绘制图标：`automatic` 图片保持原色。
    private func flatOutcome(_ input: Input) -> Outcome {
        input == .template || input == .nameAsTemplate ? .mask : .kept
    }

    private static let plainInputs: [Input] = [.name, .automatic, .template, .original]
    /// [EN] With `CYLTabBarItemIconRenderingMode`; its image sizes are in `testTheRenderingModeKeyKeepsThePointSize`.
    /// [CN] 使用 `CYLTabBarItemIconRenderingMode`；图片尺寸见 `testTheRenderingModeKeyKeepsThePointSize`。
    private static let keyInputs: [Input] = [.nameAsTemplate, .imageAsOriginal]

    func testSystemBarUsesTheAlphaOfATemplateIcon() throws {
        for dark in [false, true] {
            try measure(style: .default, fixtures: Fixture.allCases, inputs: Self.plainInputs, dark: dark, scale: 1, outcome: systemOutcome)
        }
        try measure(style: .default, fixtures: Fixture.allCases, inputs: [.automatic], dark: false, scale: 3, outcome: systemOutcome)
        try measure(style: .default, fixtures: Fixture.allCases, inputs: Self.keyInputs, dark: false, scale: 3, outcome: systemOutcome)
    }

    func testFlatDesignBarTintsOnlyTemplateIcons() throws {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else { throw XCTSkip("FlatDesign is not compiled into this target") }
        for dark in [false, true] {
            try measure(style: .flatDesign, fixtures: Fixture.allCases, inputs: Self.plainInputs, dark: dark, scale: 1, outcome: flatOutcome)
        }
        try measure(style: .flatDesign, fixtures: Fixture.allCases, inputs: Self.keyInputs, dark: false, scale: 3, outcome: flatOutcome)
    }

    /// [EN] `CYLTabBarItemIconRenderingMode` keeps the icon's size in points, also for an image below the screen scale.
    /// [CN] `CYLTabBarItemIconRenderingMode` 保持图标的 point 尺寸，低于屏幕缩放倍数的图片也一样。
    func testTheRenderingModeKeyKeepsThePointSize() throws {
        try XCTSkipIf(UIScreen.main.scale < 2, "needs a screen scale above the image's")
        let image = Self.image(.disc, scale: 1)
        let cases: [(row: String, input: Input, mode: String, dark: Bool)] = [
            ("name + template", .name, "template", false), ("name + original", .name, "original", false),
            ("UIImage + template", .automatic, "template", false), ("UIImage + original", .automatic, "original", false),
            ("name and dark name + template", .name, "template", true)
        ]
        for (row, input, mode, hasDarkImage) in cases {
            var item = try attributes(image, input)
            item[cylTabBarItemIconRenderingMode] = mode
            if hasDarkImage {
                item[cylTabBarItemDarkImage] = try pngPath(Self.image(.ring, scale: 1))
                item[cylTabBarItemSelectedDarkImage] = item[cylTabBarItemDarkImage]
            }
            let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController()],
                                                 tabBarItemsAttributes: [item, item], styleType: .default, context: UUID().uuidString)
            controller.loadViewIfNeeded()
            settle(controller.view)
            let tabBarItem = try XCTUnwrap(controller.viewControllers?.first?.tabBarItem)
            let normal = try XCTUnwrap(tabBarItem.image, row)
            let selected = try XCTUnwrap(tabBarItem.selectedImage, row)
            print("ICONTINT | size with the key, 48 x 48 at scale 1 | \(row) | \(normal.size) | \(selected.size)")
            XCTAssertEqual(normal.size, image.size, row)
            XCTAssertEqual(selected.size, image.size, "\(row), selected")
        }
    }

    // MARK: Per-tab icon colors in FlatDesign 扁平样式单个 Tab 的图标颜色

    private static func dynamic(_ light: UIColor, _ dark: UIColor) -> UIColor {
        UIColor { $0.userInterfaceStyle == .dark ? dark : light }
    }

    private func assertIcon(_ view: UIImageView, _ color: UIColor, _ row: String, line: UInt = #line) {
        let pixel = bitmap(of: view, scale: 3).sample(24, 24)
        let wanted = rgba(color, in: view)
        print("ICONTINT | flat per-tab colour | \(row) | \(pixel) | wanted \(wanted)")
        XCTAssertTrue(pixel.isClose(to: wanted), "\(row): \(pixel), wanted \(wanted)", line: line)
    }

    /// [EN] `CYLTabBarItemIconColor` and `CYLTabBarItemSelectedIconColor` colour each FlatDesign tab, over the bar appearance.
    /// [CN] `CYLTabBarItemIconColor` 与 `CYLTabBarItemSelectedIconColor` 为每个扁平样式 Tab 着色，优先于 TabBar appearance。
    func testFlatDesignHonoursThePerTabIconColorKeys() throws {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else { throw XCTSkip("FlatDesign is not compiled into this target") }
        let image = Self.image(.disc, scale: 3).withRenderingMode(.alwaysTemplate)
        let base: [AnyHashable: Any] = [cylTabBarItemImage: image, cylTabBarItemSelectedImage: image]
        let green = Self.color(0, 1, 0)
        let magenta = Self.color(1, 0, 1)
        let selectedFirst = Self.dynamic(Self.red, Self.color(1, 1, 0))
        let unselectedSecond = Self.dynamic(Self.blue, Self.color(0, 1, 1))
        let first = base.merging([cylTabBarItemIconColor: green, cylTabBarItemSelectedIconColor: selectedFirst]) { $1 }
        let second = base.merging([cylTabBarItemIconColor: unselectedSecond, cylTabBarItemSelectedIconColor: magenta]) { $1 }
        for dark in [false, true] {
            for barHasAppearance in [false, true] {
                let row = "\(dark ? "dark" : "light") | \(barHasAppearance ? "bar appearance" : "no appearance")"
                let pair = try icons([first, second], style: .flatDesign, dark: dark) { $0.size == image.size }
                let controller = try XCTUnwrap(windows.last?.rootViewController as? CYLTabBarController)
                if barHasAppearance {
                    let appearance = UITabBarAppearance()
                    appearance.stackedLayoutAppearance.normal.iconColor = Self.color(0.5, 0.5, 0)
                    appearance.stackedLayoutAppearance.selected.iconColor = Self.color(0, 0.5, 0.5)
                    controller.tabBar.standardAppearance = appearance
                    settle(controller.view)
                }
                assertIcon(pair.selected, selectedFirst, "\(row) | tab 0 selected")
                assertIcon(pair.unselected, unselectedSecond, "\(row) | tab 1 unselected")
                controller.selectedIndex = 1
                settle(controller.view, seconds: 0.2)
                assertIcon(pair.selected, green, "\(row) | tab 0 unselected")
                assertIcon(pair.unselected, magenta, "\(row) | tab 1 selected")
                // [EN] A later change of the key reaches the bar. [CN] 之后修改该键会反映到 TabBar。
                let changed = try XCTUnwrap(controller.viewControllers?.first)
                XCTAssertTrue(controller.updateTabBarItem(for: changed, attributes: [cylTabBarItemIconColor: unselectedSecond]))
                settle(controller.view, seconds: 0.2)
                assertIcon(pair.selected, unselectedSecond, "\(row) | tab 0 unselected, changed")
            }
        }
    }

    /// [EN] Without the keys FlatDesign looks as before: `tintColor` when selected, `systemGray` otherwise.
    /// [CN] 不设置这两个键时扁平样式外观不变：选中为 `tintColor`，未选中为 `systemGray`。
    func testFlatDesignWithoutIconColorKeysKeepsItsDefaultColors() throws {
        guard NSClassFromString("CYLFlatDesignTabBar") != nil else { throw XCTSkip("FlatDesign is not compiled into this target") }
        let image = Self.image(.disc, scale: 3).withRenderingMode(.alwaysTemplate)
        let item: [AnyHashable: Any] = [cylTabBarItemImage: image, cylTabBarItemSelectedImage: image]
        for dark in [false, true] {
            let row = "\(dark ? "dark" : "light") | no keys"
            let pair = try icons([item, item], style: .flatDesign, dark: dark) { $0.size == image.size }
            assertIcon(pair.selected, pair.selected.tintColor, "\(row) | selected")
            assertIcon(pair.unselected, .systemGray, "\(row) | unselected")
        }
        // [EN] One key colors its own state only. [CN] 单个键只影响对应状态。
        let green = Self.color(0, 1, 0)
        let one = item.merging([cylTabBarItemIconColor: green]) { $1 }
        let pair = try icons([one, one], style: .flatDesign, dark: false) { $0.size == image.size }
        assertIcon(pair.selected, pair.selected.tintColor, "light | normal key only | selected")
        assertIcon(pair.unselected, green, "light | normal key only | unselected")
    }

    // MARK: SF Symbols

    func testSFSymbols() throws {
        let red = Self.color(1, 0, 0)
        let blue = Self.color(0, 0, 1)
        let size = UIImage.SymbolConfiguration(pointSize: 24)
        var configurations: [(String, String, UIImage.SymbolConfiguration)] = [
            ("monochrome", "heart", size), ("monochrome", "heart.fill", size),
            ("hierarchical", "cloud.sun.rain.fill", size.applying(UIImage.SymbolConfiguration(hierarchicalColor: red))),
            ("palette", "cloud.sun.rain.fill", size.applying(UIImage.SymbolConfiguration(paletteColors: [red, blue]))),
            ("plain multicolor-capable", "cloud.sun.rain.fill", size)
        ]
        configurations.append(("multicolor", "cloud.sun.rain.fill", size.applying(UIImage.SymbolConfiguration.preferringMulticolor())))
        for style in [(CYLTabBarStyleType.default, "system"), (.flatDesign, "flat")] {
            if style.0 == .flatDesign, NSClassFromString("CYLFlatDesignTabBar") == nil { continue }
            for (kind, name, configuration) in configurations {
                let image = try XCTUnwrap(UIImage(systemName: name, withConfiguration: configuration), name)
                let item: [AnyHashable: Any] = [cylTabBarItemImage: image, cylTabBarItemSelectedImage: image,
                                                cylTabBarItemIconColor: blue, cylTabBarItemSelectedIconColor: Self.color(0, 1, 0)]
                let pair = try icons([item, item], style: style.0, dark: false) { $0.isSymbolImage }
                for (state, view) in [("unselected", pair.unselected), ("selected", pair.selected)] {
                    let pixels = bitmap(of: view, scale: 3)
                    var colors: [String: Int] = [:]
                    for y in 0..<pixels.height {
                        for x in 0..<pixels.width {
                            let pixel = pixels[x: x, y: y]
                            if pixel.a >= 200 {
                                colors["\(pixel.r / 16 * 16),\(pixel.g / 16 * 16),\(pixel.b / 16 * 16)", default: 0] += 1
                            }
                        }
                    }
                    let top = colors.sorted { $0.value > $1.value }.prefix(4).map { "\($0.key)x\($0.value)" }.joined(separator: " ")
                    let centre = pixels[x: pixels.width / 2, y: pixels.height / 2]
                    let tint = rgba(view.tintColor, in: view)
                    let row = "\(style.1) | symbol \(kind) \(name) | \(state) | tint \(tint) | imageMode \(view.image?.renderingMode.rawValue ?? -1)"
                        + " | centre \(centre) | corner \(pixels[x: 0, y: 0]) | colors \(top)"
                    print("ICONTINT | \(row)")
                    XCTAssertFalse(colors.isEmpty, "\(row) | nothing was drawn")
                    if kind == "palette" {
                        XCTAssertGreaterThan(colors.count, 1, "\(row) | a palette symbol keeps its colors")
                    }
                    // [EN] FlatDesign keeps a multicolor symbol's colors; UIKit's tab bar makes it one color.
                    // [CN] FlatDesign 保留多色符号的颜色；UIKit 的 TabBar 将其变为单色。
                    if kind == "multicolor" {
                        XCTAssertEqual(colors.count > 1, style.0 == .flatDesign, row)
                    }
                    if kind == "monochrome" {
                        // [EN] Every opaque pixel is the tint; an outline symbol stays empty inside. [CN] 不透明像素都是着色；线框符号内部保持透明。
                        XCTAssertEqual(colors.count, 1, row)
                        XCTAssertEqual(centre.a == 0, name == "heart", row)
                    }
                }
            }
        }
    }

    // MARK: Paths that force original colors 强制原色的路径

    /// [EN] The plus button and an icon from a URL draw as they are, whatever the image's rendering mode.
    /// [CN] PlusButton 与来自 URL 的图标按原图绘制，与图片的渲染模式无关。
    func testThePlusButtonAndURLIconsKeepTheirColors() throws {
        let image = Self.image(.twoColors, scale: 3)
        let template = image.withRenderingMode(.alwaysTemplate)
        let button = CYLPlusButton(frame: CGRect(x: 0, y: 0, width: 48, height: 48))
        button.setImage(template, for: .normal)
        XCTAssertEqual(button.image(for: .normal)?.renderingMode, .alwaysOriginal)

        let item = try attributes(image, .template)
        let controller = CYLTabBarController(viewControllers: [UIViewController(), UIViewController()],
                                             tabBarItemsAttributes: [item, item], styleType: .default, context: UUID().uuidString)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        windows.append(window)
        settle(controller.view, seconds: 0.2)
        let url = URL(fileURLWithPath: try pngPath(image))
        XCTAssertTrue(controller.setTabBarItemIconWith(url, selectedURL: nil, size: CGSize(width: 48, height: 48), at: 1))
        var drawn: UIImageView?
        for _ in 0..<100 where drawn == nil {
            settle(controller.view, seconds: 0.1)
            drawn = subviews(of: controller.view).compactMap { $0 as? UIImageView }
                .first { $0.image?.renderingMode == .alwaysOriginal && $0.image?.size == image.size && isShown($0) }
        }
        let view = try XCTUnwrap(drawn, "the URL icon is shown as an original image")
        XCTAssertEqual(samples(bitmap(of: view, scale: 3)), samples(bitmap(of: image)))
    }
}
