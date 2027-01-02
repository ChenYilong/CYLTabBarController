//
//  CYLLegacyGlassEffects.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//
//  [EN] The lens magnification and the progressive blur of the legacy glass, built from public UIKit only. Compiled only with the
//       SwiftPM trait `LegacyGlass`.
//  [CN] 旧系统玻璃的透镜放大与渐进模糊，只使用 UIKit 公开接口。仅在开启 SwiftPM trait `LegacyGlass` 时编译。
//

#if CYL_LEGACY_GLASS
import UIKit

/// [EN] Shows enlarged pictures of the controls inside the lens, and hides their originals there.
/// [CN] 在透镜内显示控件放大后的图像，并在该区域隐藏原控件。
@MainActor
final class CYLLegacyGlassMagnifier {

    private static let scale: CGFloat = 1.25

    let lensView = UIView()
    private let stage = UIView()
    private var masked: [(control: UIControl, mask: CALayer?)] = []

    init() {
        lensView.isUserInteractionEnabled = false
        lensView.accessibilityElementsHidden = true
        lensView.clipsToBounds = true
        lensView.addSubview(stage)
    }

    /// [EN] `lens` is in the tab bar's coordinates. [CN] `lens` 为 TabBar 坐标。
    func show(_ lens: CGRect, over controls: [UIControl], in tabBar: UIView) {
        if lensView.superview !== tabBar {
            end()
            // [EN] Pictures are taken before anything is masked. [CN] 在添加遮罩之前截取图像。
            for control in controls where !control.isHidden && control.alpha > 0 {
                guard let picture = control.snapshotView(afterScreenUpdates: false) else { continue }
                picture.frame = control.frame
                stage.addSubview(picture)
                masked.append((control, control.layer.mask))
            }
            tabBar.addSubview(lensView)
        }
        lensView.frame = lens
        lensView.layer.cornerRadius = lens.height / 2
        stage.bounds = tabBar.bounds
        stage.transform = CGAffineTransform(scaleX: Self.scale, y: Self.scale)
        stage.center = CGPoint(x: lens.width / 2 + Self.scale * (tabBar.bounds.midX - lens.midX),
                               y: lens.height / 2 + Self.scale * (tabBar.bounds.midY - lens.midY))
        for entry in masked {
            let hole = entry.control.convert(lens, from: tabBar)
            let path = UIBezierPath(rect: entry.control.bounds.insetBy(dx: -100, dy: -100))
            path.append(UIBezierPath(roundedRect: hole, cornerRadius: hole.height / 2))
            let mask = CAShapeLayer()
            mask.fillRule = .evenOdd
            mask.path = path.cgPath
            entry.control.layer.mask = mask
        }
    }

    func end() {
        for entry in masked { entry.control.layer.mask = entry.mask }
        masked = []
        stage.subviews.forEach { $0.removeFromSuperview() }
        lensView.removeFromSuperview()
    }
}

/// [EN] A blur that grows toward the bottom: three light blurs, each starting lower, so more of them overlap further down.
/// [CN] 越靠下越强的模糊：三层轻度模糊依次从更低处开始，越往下叠加越多。
final class CYLLegacyGlassProgressiveBlur: UIView {

    private let layers: [(view: UIVisualEffectView, mask: CYLLegacyGlassMaskView, start: CGFloat)] =
        [0.0, 0.3, 0.6].map { (UIVisualEffectView(effect: nil), CYLLegacyGlassMaskView(), CGFloat($0)) }
    private lazy var blurs = layers.map { CYLLegacyGlassHeldBlur($0.view) }
    private static let intensity: CGFloat = 0.12

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        for layer in layers {
            addSubview(layer.view)
            layer.view.mask = layer.mask
        }
        let center = NotificationCenter.default
        for name in [UIApplication.didBecomeActiveNotification, UIAccessibility.reduceTransparencyStatusDidChangeNotification] {
            center.addObserver(self, selector: #selector(restart), name: name, object: nil)
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        for layer in layers {
            layer.view.frame = bounds
            layer.mask.frame = bounds
            (layer.mask.layer as? CAGradientLayer)?.locations = [NSNumber(value: Double(layer.start)), NSNumber(value: Double(layer.start) + 0.4)]
        }
    }

    override func willMove(toWindow window: UIWindow?) {
        super.willMove(toWindow: window)
        if window == nil { stop() }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        restart()
    }

    @objc private func restart() {
        stop()
        guard window != nil, !UIAccessibility.isReduceTransparencyEnabled else { return }
        blurs.forEach { $0.start(.regular, intensity: Self.intensity) }
    }

    private func stop() {
        blurs.forEach { $0.stop() }
    }
}

/// [EN] A blur held at a fraction of its strength: each animation UIKit adds from no effect to the blur is stopped at that fraction
///      (speed 0 and a time offset). Without them the view shows the full blur, so `start` again after anything that may drop them.
///      Layout animations of the view are separate and keep running.
/// [CN] 让模糊保持部分强度：UIKit 从「无效果」过渡到模糊时添加的每个动画，都停在该比例处（speed 为 0，并设置 timeOffset）。失去这些动画后
///      视图会显示满强度模糊，因此在可能丢弃它们的事件之后需再次 `start`。视图的布局动画与之独立，照常进行。
@MainActor final class CYLLegacyGlassHeldBlur {
    private let view: UIVisualEffectView
    private var frozen: [(layer: CALayer, key: String)] = []
    private var held: (style: UIBlurEffect.Style, intensity: CGFloat)?

    init(_ view: UIVisualEffectView) {
        self.view = view
    }

    func start(_ style: UIBlurEffect.Style, intensity: CGFloat) {
        // [EN] Callers start on every layout pass: nothing to do while the same blur is still held.
        // [CN] 调用方在每次布局时都会调用：同一模糊仍保持着时无需任何操作。
        if held?.style == style, held?.intensity == intensity,
           frozen.allSatisfy({ $0.layer.superlayer != nil && $0.layer.animation(forKey: $0.key)?.speed == 0 }) { return }
        stop()
        let others = Self.animations(in: view.layer).map { $0.animation }
        // [EN] UIKit must add the animations even if the caller turned animations or layer actions off, or is in its own block.
        //      The transaction is linear because a caller's transaction curve would replace ours and change the held strength.
        // [CN] 即使调用方关闭了动画或图层动作，或正处于它自己的动画块中，也要让 UIKit 添加动画。事务指定线性时间曲线，否则调用方事务的
        //      曲线会替换我们的曲线，使保持的强度改变。
        let enabled = UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(true)
        CATransaction.begin()
        CATransaction.setDisableActions(false)
        CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .linear))
        UIView.animate(withDuration: 1, delay: 0, options: [.curveLinear, .overrideInheritedDuration, .overrideInheritedCurve,
                                                            .overrideInheritedOptions, .allowUserInteraction]) { [view] in
            view.effect = UIBlurEffect(style: style)
        }
        var isPartial = false
        for (layer, key, animation) in Self.animations(in: view.layer) where !others.contains(where: { $0 === animation }) {
            // [EN] Only a property animation can be relied on to hold where it is stopped (a transition does not): with any other
            //      kind, part of the blur is not held.
            // [CN] 只有属性动画能可靠地停在指定位置（过渡动画做不到）：出现其他类型时，有部分模糊没有停住。
            guard let still = animation.copy() as? CAPropertyAnimation, let path = still.keyPath else {
                isPartial = true
                continue
            }
            // [EN] A running resize, which UIKit also puts on its new subviews, is left to run.
            // [CN] 正在进行中的尺寸动画（UIKit 也会把它加到新建的子视图上）保持运行。
            if ["position", "bounds"].contains(where: path.hasPrefix) { continue }
            still.speed = 0
            still.timeOffset = still.duration * CFTimeInterval(intensity)
            still.fillMode = .both
            still.isRemovedOnCompletion = false
            still.delegate = nil
            layer.add(still, forKey: key)
            frozen.append((layer, key))
        }
        // [EN] With nothing or only part of it frozen, the blur would be stronger than asked, up to full: better none, before the
        //      transaction is committed. A part that cannot be frozen will not be next time either, so it is remembered like a held
        //      blur and not rebuilt on every layout pass; with nothing frozen the next `start` tries again.
        // [CN] 一个动画都没停住或只停住一部分时，模糊会强于要求、直至满强度：宁可不显示，且在事务提交之前撤掉。停不住的部分下次同样停不住，因此
        //      像已保持的模糊一样记录下来，不在每次布局时重建；一个都没停住时，下次 `start` 会再尝试。
        if isPartial || frozen.isEmpty { stop() }
        if isPartial || !frozen.isEmpty { held = (style, intensity) }
        CATransaction.commit()
        UIView.setAnimationsEnabled(enabled)
    }

    func stop() {
        frozen.forEach { $0.layer.removeAnimation(forKey: $0.key) }
        frozen = []
        held = nil
        UIView.performWithoutAnimation { view.effect = nil }
    }

    private static func animations(in layer: CALayer) -> [(layer: CALayer, key: String, animation: CAAnimation)] {
        let own = (layer.animationKeys() ?? []).compactMap { key in layer.animation(forKey: key).map { (layer: layer, key: key, animation: $0) } }
        return own + (layer.sublayers ?? []).flatMap { animations(in: $0) }
    }
}

/// [EN] A vertical alpha ramp used as a mask. [CN] 用作遮罩的纵向透明度渐变。
final class CYLLegacyGlassMaskView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        (layer as? CAGradientLayer)?.colors = [UIColor.clear.cgColor, UIColor.black.cgColor]
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }
}
#endif
