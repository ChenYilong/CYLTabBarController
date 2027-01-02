//
//  CYLLegacyGlassView.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//
//  [EN] A glass look for iOS 15 to 25, built from public UIKit only (docs/Liquid-Glass-Robustness.md, "Fluid style parity").
//       It is a blur with a tint and a lit rim; it does not refract what is behind it. Compiled only with the SwiftPM trait `LegacyGlass`.
//  [CN] iOS 15 至 25 的玻璃外观，只使用 UIKit 公开接口（docs/Liquid-Glass-Robustness.md，"Fluid style parity"）。它是带着色与亮边的模糊，
//       不折射背后的内容。仅在开启 SwiftPM trait `LegacyGlass` 时编译。
//

#if CYL_LEGACY_GLASS
import UIKit
#if canImport(CYLAnimatedItem)
import CYLAnimatedItem
#endif
#if canImport(CYLAnimatedItemViews)
import CYLAnimatedItemViews
#endif

/**
 * [EN] A glass background: blur, tint and a uniform 1 pt lit rim; a capsule unless `cornerRadius` is set. It takes no touches and is
 *      hidden from accessibility. With Reduce Transparency it is a solid fill.
 * [CN] 玻璃背景：模糊、着色与均匀 1 pt 亮边；未设置 `cornerRadius` 时为胶囊形。不接收触摸，对辅助功能隐藏。开启「降低透明度」时为纯色填充。
 */
@objc(CYLLegacyGlassView)
public final class CYLLegacyGlassView: UIView {

    /**
     * [EN] `regular` (default) or `clear` (almost only the rim and a faint blur), the same values as `CYLAnimatedItemView.itemGlassStyle`.
     * [CN] `regular`（默认）或 `clear`（几乎只有亮边与轻微模糊），与 `CYLAnimatedItemView.itemGlassStyle` 取值相同。
     */
    @objc public var glassStyle: CYLAnimatedItemGlassStyle = .regular {
        didSet { applyStyle() }
    }

    /**
     * [EN] The tint over the blur, used with its own alpha; nil for none.
     * [CN] 模糊之上的着色，按其自身透明度使用；nil 表示不着色。
     */
    @objc public var glassTintColor: UIColor? {
        didSet { applyStyle() }
    }

    /**
     * [EN] The corner radius; nil (or a negative value) is half the height. Swift only.
     * [CN] 圆角半径；nil（或负值）表示高度的一半。仅限 Swift。
     */
    public var cornerRadius: CGFloat? {
        didSet { setNeedsLayout() }
    }

    private let effectView = UIVisualEffectView(effect: nil)
    private lazy var blur = CYLLegacyGlassHeldBlur(effectView)
    private let tintView = UIView()
    private let rimLayer = CAGradientLayer()
    private let rimMask = CAShapeLayer()

    public override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true
        effectView.clipsToBounds = true
        addSubview(effectView)
        effectView.contentView.addSubview(tintView)
        rimMask.fillColor = nil
        rimMask.strokeColor = UIColor.black.cgColor
        rimMask.lineWidth = 1
        rimLayer.mask = rimMask
        layer.addSublayer(rimLayer)
        for name in [UIAccessibility.reduceTransparencyStatusDidChangeNotification, UIApplication.didBecomeActiveNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(applyStyle), name: name, object: nil)
        }
        applyStyle()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        let radius = min(cornerRadius.flatMap { $0 < 0 ? nil : $0 } ?? bounds.height / 2, bounds.height / 2)
        effectView.frame = bounds
        effectView.layer.cornerRadius = radius
        effectView.layer.cornerCurve = .continuous
        tintView.frame = effectView.bounds
        rimLayer.frame = bounds
        rimMask.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), cornerRadius: radius).cgPath
    }

    public override func willMove(toWindow newWindow: UIWindow?) {
        super.willMove(toWindow: newWindow)
        if newWindow == nil { blur.stop() }
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        applyStyle()
    }

    public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        applyStyle()
    }

    @objc private func applyStyle() {
        let isDark = traitCollection.userInterfaceStyle == .dark
        let isClear = glassStyle == .clear
        if UIAccessibility.isReduceTransparencyEnabled {
            blur.stop()
            effectView.backgroundColor = .secondarySystemBackground
            tintView.backgroundColor = glassTintColor
        } else {
            // [EN] Regular glass blurs what is behind it fully, as the iOS 27 example does; clear glass keeps the stripes visible with a light blur.
            // [CN] 常规玻璃完全模糊背后的内容，与 iOS 27 示例一致；透明玻璃用轻度模糊保留背后的条纹可见。
            if window != nil {
                if isClear {
                    blur.start(.regular, intensity: 0.04)
                } else {
                    // [EN] Full strength is set directly: a held animation at 1.0 left almost no blur. [CN] 直接设为满强度：保持在 1.0 的动画几乎没有模糊。
                    blur.stop()
                    UIView.performWithoutAnimation { effectView.effect = UIBlurEffect(style: .regular) }
                }
            }
            effectView.backgroundColor = nil
            let wash = isClear ? nil : UIColor(white: isDark ? 0 : 1, alpha: isDark ? 0.35 : 0.45)
            tintView.backgroundColor = glassTintColor ?? wash
        }
        // [EN] A uniform 1 pt rim, as in the iOS 27 example (row F). [CN] 与 iOS 27 示例（F 行）一致的均匀 1 pt 亮边。
        let rim: CGFloat = isDark ? 0.30 : 0.70
        rimLayer.colors = [UIColor(white: 1, alpha: rim).cgColor, UIColor(white: 1, alpha: rim).cgColor]
        rimLayer.locations = [0, 1]
        rimMask.lineWidth = 1
    }
}

/**
 * [EN] A `CYLAnimatedItemView` whose `itemBackgroundStyle = .liquidGlass` is also drawn on iOS 15 to 25. It reads the same
 *      `itemGlassStyle`, `itemBackgroundColor`, `itemHighlightedBackgroundColor`, `itemGlassTintAlpha` and `itemCornerRadius`.
 *      On iOS 26 and later it behaves exactly as `CYLAnimatedItemView`.
 * [CN] `itemBackgroundStyle = .liquidGlass` 在 iOS 15 至 25 上也绘制的 `CYLAnimatedItemView`。读取相同的 `itemGlassStyle`、
 *      `itemBackgroundColor`、`itemHighlightedBackgroundColor`、`itemGlassTintAlpha` 与 `itemCornerRadius`。iOS 26 及以上与父类完全一致。
 */
@objc(CYLLegacyGlassItemView)
open class CYLLegacyGlassItemView: CYLAnimatedItemView, CYLLegacyGlassHost {

    private let legacyBackground = CYLLegacyGlassBackground()

    // [EN] The superclass writes its flat color here; with legacy glass it becomes the glass's tint instead.
    // [CN] 父类把扁平颜色写到这里；使用旧系统玻璃时它改为玻璃的着色。
    open override var backgroundColor: UIColor? {
        get { super.backgroundColor }
        set {
            super.backgroundColor = legacyBackground.setRequestedColor(newValue, in: self)
            legacyBackground.refresh(self)
        }
    }

    open override func layoutSubviews() {
        super.layoutSubviews()
        legacyBackground.refresh(self)
    }
}

/**
 * [EN] A `CYLAnimatedItemStackView` whose `itemBackgroundStyle = .liquidGlass` is also drawn on iOS 15 to 25, by the rules of
 *      `CYLLegacyGlassItemView`. On iOS 26 and later it behaves exactly as `CYLAnimatedItemStackView`.
 * [CN] `itemBackgroundStyle = .liquidGlass` 在 iOS 15 至 25 上也绘制的 `CYLAnimatedItemStackView`，规则同 `CYLLegacyGlassItemView`。
 *      iOS 26 及以上与父类完全一致。
 */
@objc(CYLLegacyGlassStackView)
open class CYLLegacyGlassStackView: CYLAnimatedItemStackView, CYLLegacyGlassHost {

    private let legacyBackground = CYLLegacyGlassBackground()

    // [EN] The superclass writes its flat color here; with legacy glass it becomes the glass's tint instead.
    // [CN] 父类把扁平颜色写到这里；使用旧系统玻璃时它改为玻璃的着色。
    open override var backgroundColor: UIColor? {
        get { super.backgroundColor }
        set {
            super.backgroundColor = legacyBackground.setRequestedColor(newValue, in: self)
            legacyBackground.refresh(self)
        }
    }

    open override func layoutSubviews() {
        super.layoutSubviews()
        legacyBackground.refresh(self)
    }
}

/// [EN] The item properties the legacy glass reads from its host. [CN] 旧系统玻璃从宿主读取的条目属性。
@MainActor
protocol CYLLegacyGlassHost: UIView {
    var itemBackgroundStyle: CYLAnimatedItemBackgroundStyle { get }
    var itemGlassStyle: CYLAnimatedItemGlassStyle { get }
    var itemGlassTintAlpha: CGFloat? { get }
    var itemCornerRadius: CGFloat? { get }
    var itemContentHorizontalInset: CGFloat? { get set }
}

/// [EN] The glass behind an animated item or stack. [CN] 动画条目或堆叠视图背后的玻璃。
@MainActor
private final class CYLLegacyGlassBackground {

    private var glassView: CYLLegacyGlassView?
    private var setsInset = false
    private var requestedColor: UIColor?

    /// [EN] Records the colour the superclass asked for; returns the colour to give it (clear while the glass is drawn).
    /// [CN] 记下父类请求的颜色；返回应交给父类的颜色（绘制玻璃时为透明）。
    func setRequestedColor(_ color: UIColor?, in host: some CYLLegacyGlassHost) -> UIColor? {
        requestedColor = color
        return drawsGlass(host) ? .clear : color
    }

    /// [EN] Redraws the glass for the host and applies the content inset it reports. [CN] 为宿主重绘玻璃，并应用其报告的内容内缩。
    func refresh(_ host: some CYLLegacyGlassHost) {
        let inset = update(host, isOn: drawsGlass(host), tintAlpha: host.itemGlassTintAlpha, style: host.itemGlassStyle,
                           cornerRadius: host.itemCornerRadius, contentInset: host.itemContentHorizontalInset)
        if inset != host.itemContentHorizontalInset { host.itemContentHorizontalInset = inset }
    }

    /// [EN] This glass is drawn only on iOS 15 to 25, and only for the liquid-glass background style. [CN] 本玻璃仅在 iOS 15 至 25 绘制，且仅用于液态玻璃背景样式。
    private func drawsGlass(_ host: some CYLLegacyGlassHost) -> Bool {
        if #available(iOS 26.0, *) { return false }
        return host.itemBackgroundStyle == .liquidGlass
    }

    /// [EN] Draws or removes the glass; returns the content inset the host should now have. [CN] 绘制或移除玻璃；返回宿主应使用的内容内缩。
    func update(_ host: UIView, isOn: Bool, tintAlpha: CGFloat?, style: CYLAnimatedItemGlassStyle,
                cornerRadius: CGFloat?, contentInset: CGFloat?) -> CGFloat? {
        guard isOn else {
            glassView?.removeFromSuperview()
            glassView = nil
            let restored = setsInset && contentInset == cylAnimatedItemLiquidGlassContentInset ? nil : contentInset
            setsInset = false
            return restored
        }
        // [EN] As on iOS 26, an unset radius on glass is a capsule; the superclass's border uses the same layer.
        // [CN] 与 iOS 26 一致，玻璃上未设置圆角时为胶囊形；父类的边框使用同一图层。
        if cornerRadius == nil { host.layer.cornerRadius = host.bounds.height / 2 }
        let glass = glassView ?? CYLLegacyGlassView()
        glassView = glass
        if glass.superview !== host {
            host.insertSubview(glass, at: 0)
        }
        glass.glassStyle = style
        var alpha: CGFloat = 0
        requestedColor?.resolvedColor(with: host.traitCollection).getRed(nil, green: nil, blue: nil, alpha: &alpha)
        glass.glassTintColor = alpha > 0 ? requestedColor?.withAlphaComponent(alpha * (tintAlpha ?? 0.75)) : CYLAnimatedItemView.defaultGlassTint
        glass.cornerRadius = host.layer.cornerRadius
        glass.frame = host.bounds
        if contentInset == nil {
            setsInset = true
            return cylAnimatedItemLiquidGlassContentInset
        }
        return contentInset
    }
}
#endif
