//
//  CYLRiveLegacyTabBarItemAnimationView.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

// [EN] Rive files made before data binding have no view model: they are played through state machine inputs or linear
//      animations, which Rive (6.29+) keeps only in its legacy, deprecated API. This view is a second implementation of
//      the same shared interfaces (`CYLTabBarItemAnimationPlayableView`, `CYLTabBarItemAnimationViewProviding`), chosen
//      by `CYLRiveTabBarItemAnimationView` when a tab's options name an input or an animation. The class is deprecated
//      together with the API it wraps, so its uses of that API add no warning, and no other code names it (it is
//      resolved by its Objective-C name). Compiled only with the Rive runtime.
// [CN] 数据绑定出现之前制作的 Rive 文件没有 view model：它们通过状态机输入或线性动画播放，而 Rive（6.29+）只在旧版、已废弃的 API 中
//      保留了这些功能。本视图是同一组共用接口（`CYLTabBarItemAnimationPlayableView`、`CYLTabBarItemAnimationViewProviding`）的第二个实现，
//      当 Tab 的选项指定了输入或动画时，由 `CYLRiveTabBarItemAnimationView` 选用。该类与其包装的 API 一起标记为废弃，因此使用该 API 不会产生
//      警告，且没有其他代码直接引用它（按其 Objective-C 名称解析）。仅在引入 Rive 运行时时编译。
#if canImport(RiveRuntime)
import UIKit
#if canImport(CYLUtilsKit)
import CYLUtilsKit
#endif
#if canImport(CYLBadge)
import CYLBadge
#endif
import RiveRuntime
#if SWIFT_PACKAGE
import CYLAnimatedItem
import CYLAnimatedItemSwift
import CYLAnimatedItemViews
#endif

@available(*, deprecated, message: "Wraps Rive's legacy API for .riv files without a view model; created only through CYLTabBarItemAnimationViewProviding.")
@objc(CYLRiveLegacyTabBarItemAnimationView)
public final class CYLRiveLegacyTabBarItemAnimationView: UIView, CYLTabBarItemAnimationPlayableView, CYLTabBarItemAnimationViewProviding, CYLRiveFileInspecting {

    private let configuration: CYLRiveTabBarItemAnimationConfiguration
    private let viewModel: RiveViewModel
    private var deactivateTask: Task<Void, Never>?
    /// [EN] Plays again after each pass (`cyl_setAnimationViewLoops:`). [CN] 每次播放后再次播放（`cyl_setAnimationViewLoops:`）。
    private var loops = false
    private var loopTask: Task<Void, Never>?
    private var endHandler: (() -> Void)?
    /// [EN] Whether the state machine input is held YES now. [CN] 状态机输入当前是否保持为 YES。
    private var isActive = false

    // MARK: - [EN] CYLRiveFileInspecting [CN] 文件检查接口

    /// [EN] A local file without a view model: `CYLRiveTabBarItemAnimationView` plays it here (house.riv), not through data binding.
    /// [CN] 没有 view model 的本地文件：由 `CYLRiveTabBarItemAnimationView` 交给本视图播放（house.riv），而不是通过数据绑定。
    public static func cylFileHasNoViewModel(_ fileURL: URL) -> Bool {
        guard let file = CYLRiveLegacyFileCache.shared.file(at: fileURL) else {
            return false
        }
        return file.viewModelCount == 0
    }

    // MARK: - [EN] CYLTabBarItemAnimationViewProviding [CN] 视图工厂接口

    public static func makeAnimationView(fileURL: URL, options: [String: String], contentMode: UIView.ContentMode) -> (UIView & CYLTabBarItemAnimationPlayableView)? {
        let configuration = CYLRiveTabBarItemAnimationConfiguration(fileURL: fileURL, options: options)
        guard let file = CYLRiveLegacyFileCache.shared.file(at: fileURL),
              isValid(configuration, in: file) else {
            #if DEBUG
            print("[CYLTabBarController] Could not load the Rive tab animation \(fileURL.lastPathComponent) with \(options)")
            #endif
            return nil
        }
        let view = CYLRiveLegacyTabBarItemAnimationView(configuration: configuration, file: file)
        view.contentMode = contentMode
        return view
    }

    /// [EN] `RiveViewModel` traps on a wrong name, so the names are checked first. [CN] `RiveViewModel` 遇到错误的名称会崩溃，因此先检查名称。
    private static func isValid(_ configuration: CYLRiveTabBarItemAnimationConfiguration, in file: RiveFile) -> Bool {
        guard let artboard = try? (configuration.artboardName.map { try file.artboard(fromName: $0) } ?? file.artboard()) else {
            return false
        }
        if let animationName = configuration.animationName {
            return (try? artboard.animation(fromName: animationName)) != nil
        }
        if let stateMachineName = configuration.stateMachineName {
            return (try? artboard.stateMachine(fromName: stateMachineName)) != nil
        }
        return true
    }

    /// [EN] The template tint (`CYLTabBarAnimationOptionTint`). [CN] 模板着色（`CYLTabBarAnimationOptionTint`）。
    private let tintOverlay = CYLRiveTintOverlay()
    /// [EN] The last title color, kept for a file that loads later. [CN] 最近的标题颜色，供稍后加载的文件使用。
    private var titleTintColor: UIColor?
    /// [EN] The tab's selected state, nil until a caller tells it. [CN] Tab 的选中状态，调用方告知之前为 nil。
    private var tintSelected: Bool?

    /// [EN] The tint for the current title color and state. [CN] 当前标题颜色与状态下的着色。
    private var currentTintColor: UIColor? {
        if hasResolvedTint { return resolvedTintColor }
        return configuration.tintColor(titleColor: titleTintColor, selected: tintSelected) ?? (rendersAsTemplate ? titleTintColor : nil)
    }

    /// [EN] Set once a `CYLAnimatedItemView` hands over its final color (`animationTint` / `animationDarkTint`, the URL options and the truth table
    ///      already applied), so this view stops resolving its own: a state machine file without a view model (menu_button.riv) is tinted too.
    /// [CN] 当 `CYLAnimatedItemView` 交来最终颜色（已应用 `animationTint` / `animationDarkTint`、URL 选项与真值表）后设置，本视图不再自行解析：
    ///      没有 view model 的状态机文件（menu_button.riv）同样会被着色。
    private var hasResolvedTint = false
    private var resolvedTintColor: UIColor?

    /// [EN] `cyl_applyAnimationViewResolvedTintColor:`: the final color (nil: no tint), from `CYLAnimatedItemView`. [CN] 来自 `CYLAnimatedItemView` 的最终颜色（nil 表示不着色）。
    @objc(cyl_applyAnimationViewResolvedTintColor:)
    public func applyResolvedAnimationTintColor(_ color: UIColor?) {
        hasResolvedTint = true
        resolvedTintColor = color
        tintOverlay.apply(color, in: self)
    }

    private init(configuration: CYLRiveTabBarItemAnimationConfiguration, file: RiveFile) {
        self.configuration = configuration
        let model = RiveModel(riveFile: file)
        if let animationName = configuration.animationName {
            // [EN] A linear animation, played on demand. [CN] 线性动画，按需播放。
            viewModel = RiveViewModel(model, animationName: animationName, fit: .contain, alignment: .center,
                                      autoPlay: false, artboardName: configuration.artboardName)
        } else {
            // [EN] A state machine, resting on its first frame until it is played (docs/Animated-Item.md): a file that moves
            //      by itself (shapes.riv, truck.riv) no longer runs from launch. Every play calls `play()`.
            // [CN] 状态机，在被播放之前停在第一帧：会自行运动的文件（shapes.riv、truck.riv）不再从启动起就运动。每次播放都会调用 `play()`。
            viewModel = RiveViewModel(model, stateMachineName: configuration.stateMachineName, fit: .contain, alignment: .center,
                                      autoPlay: false, artboardName: configuration.artboardName)
        }
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        // [EN] The tab button describes itself to VoiceOver. [CN] 由 Tab 按钮向 VoiceOver 描述自己。
        accessibilityElementsHidden = true
        let riveView = CYLRiveStillRiveView()
        viewModel.setView(riveView)
        riveView.frame = bounds
        riveView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        riveView.isUserInteractionEnabled = false
        riveView.backgroundColor = .clear
        addSubview(riveView)
        tintOverlay.apply(configuration.fixedTintColor, in: self)
        if #available(iOS 17.0, *) {
            registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: CYLRiveLegacyTabBarItemAnimationView, _: UITraitCollection) in
                view.appearanceDidChange()
            }
        }
    }

    /// [EN] Before iOS 17: the light / dark switch. [CN] iOS 17 之前：浅色 / 深色切换。
    override public func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if #available(iOS 17.0, *) {
            return
        }
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            appearanceDidChange()
        }
    }

    /// [EN] A dynamic tint (a fixed tint with `darkTint`, or the title color) resolved again with this view's new appearance.
    /// [CN] 按本视图的新外观重新解析动态着色（带 `darkTint` 的固定着色或标题颜色）。
    private func appearanceDidChange() {
        if let tint = currentTintColor {
            tintOverlay.apply(tint, in: self)
        }
    }

    /// [EN] `renderingMode=alwaysTemplate` (the URL option or the tab bar's default) without a `tint`: the title color. [CN] 没有 `tint` 时的 `renderingMode=alwaysTemplate`（URL 选项或 TabBar 默认值）：使用标题颜色。
    private var rendersAsTemplate = false

    /// [EN] `cyl_setAnimationViewTintFollowsTitle:`, from the tab flow. [CN] 由 Tab 流程调用。
    @objc(cyl_setAnimationViewTintFollowsTitle:)
    func setAnimationTintFollowsTitle(_ follows: Bool) {
        guard rendersAsTemplate != follows else { return }
        rendersAsTemplate = follows
        if hasResolvedTint { return }
        tintOverlay.apply(currentTintColor, in: self)
    }

    /// [EN] `cyl_applyAnimationViewTintColor:`: the tab's title color, without its state. [CN] Tab 的标题颜色，不含状态。
    public func applyAnimationTintColor(_ color: UIColor?) {
        titleTintColor = color
        tintOverlay.apply(currentTintColor, in: self)
    }

    /// [EN] `cyl_applyAnimationViewTintColor:selected:`: the title color and the tab's state; a fixed tint only when unselected.
    /// [CN] `cyl_applyAnimationViewTintColor:selected:`：标题颜色与 Tab 状态；固定着色只用于未选中状态。
    public func applyAnimationTintColor(_ color: UIColor?, selected: Bool) {
        tintSelected = selected
        applyAnimationTintColor(color)
    }

    /// [EN] Keeps the tint over the Rive view. [CN] 让着色覆盖 Rive 视图。
    override public func layoutSubviews() {
        super.layoutSubviews()
        tintOverlay.layout(in: self)
    }


    /// [EN] Not used from Interface Builder. [CN] 不支持从 Interface Builder 创建。
    public required init?(coder _: NSCoder) {
        return nil
    }

    /// [EN] `tabBarItemAnimationViewContentMode` -> Rive's fit. [CN] `tabBarItemAnimationViewContentMode` 对应 Rive 的 fit。
    override public var contentMode: UIView.ContentMode {
        didSet {
            switch contentMode {
            case .scaleToFill: viewModel.fit = .fill
            case .scaleAspectFill: viewModel.fit = .cover
            default: viewModel.fit = .contain
            }
        }
    }

    // MARK: - [EN] CYLTabBarItemAnimationPlayableView [CN] 可播放视图接口

    /// [EN] Plays from the start (docs/Animated-Item.md, the Rive loop): a linear animation restarts; a trigger fires; an input
    ///      the state machine has goes to NO, then YES on a later frame, so every play is a transition (a held input,
    ///      duration 0, used to play once), and back to NO after the duration; a state machine whose input is missing or
    ///      not named restarts (house.riv, shapes.riv). With looping on, it plays again after each pass.
    /// [CN] 从头播放（docs/Animated-Item.md，Rive 循环）：线性动画重新开始；trigger 触发；状态机中存在的输入先设为 NO，在之后的帧再设为 YES，每次
    ///      播放都是一次状态切换（保持的输入、时长为 0 时以前只播放一次），经过时长后恢复为 NO；缺少或未指定输入的状态机重新开始（house.riv、shapes.riv）。
    ///      开启循环时，每次播放后再次播放。
    public func playAnimation() {
        play(fromLoop: false)
    }

    /// [EN] `fromLoop`: a loop pass, which leaves a file that is still moving on its own alone (shapes.riv, truck.riv loop by
    ///      themselves; resetting them every pass cut them short). [CN] `fromLoop`：一次循环，不打断仍在自行运动的文件（shapes.riv、truck.riv
    ///      自身循环；每次循环重置会打断它们）。
    private func play(fromLoop: Bool) {
        let usableInput = configuration.stateMachineInput.map(hasInput) ?? false
        if fromLoop, configuration.animationName == nil, configuration.triggerInput == nil, configuration.numberInput == nil, !usableInput,
           viewModel.isPlaying {
            scheduleLoop()
            return
        }
        deactivateTask?.cancel()
        loopTask?.cancel()
        if let animationName = configuration.animationName {
            // [EN] stop() goes back to the start, so a finished one-shot plays again. [CN] stop() 回到开头，播放完毕的单次动画可以再次播放。
            viewModel.stop()
            viewModel.play(animationName: animationName)
        } else if let triggerInput = configuration.triggerInput {
            // [EN] A trigger does nothing once its state machine has reached the end (check.riv stayed on its finished check):
            //      restart the state machine, then fire it a frame later.
            // [CN] 状态机到达结束状态后 trigger 不再起作用（check.riv 停在完成的对勾上）：先重新开始状态机，一帧之后再触发。
            viewModel.reset()
            viewModel.play()
            deactivateTask = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 50_000_000)
                guard !Task.isCancelled, let self else {
                    return
                }
                self.viewModel.triggerInput(triggerInput)
                self.viewModel.play()
            }
        } else if let name = configuration.numberInput, let number = numberInput(name) {
            // [EN] The next value: a state machine that moves only when a number changes (house.riv's Rooms) plays each time.
            // [CN] 下一个值：只在数字变化时运动的状态机（house.riv 的 Rooms）每次都会播放。
            viewModel.setInput(name, value: configuration.nextNumber(after: number.value()))
            viewModel.play()
        } else if let input = configuration.stateMachineInput, usableInput {
            viewModel.setInput(input, value: false)
            // [EN] Play with NO, so the state machine advances and runs its NO pass (menu_button.riv: hamburger -> X); a machine
            //      that is not playing only sees NO and YES in one advance and stays where it was (docs/Animated-Item.md).
            // [CN] 带着 NO 播放，使状态机前进并运行 NO 的那一遍（menu_button.riv：汉堡 -> X）；不在播放的状态机会在同一次前进中同时看到 NO 与 YES，
            //      停在原处（docs/Animated-Item.md）。
            viewModel.play()
            let duration = configuration.activeDuration
            deactivateTask = Task { @MainActor [weak self] in
                // [EN] Until the NO pass has settled (at least a frame, at most `CYLRiveInputPass.offWindowCap`: the input's
                //      `activeDuration`, up to `maximumOffSeconds`), then YES.
                // [CN] 等到 NO 的那一遍稳定（至少一帧，至多 `CYLRiveInputPass.offWindowCap`：输入的 `activeDuration`，不超过 `maximumOffSeconds`），再设为 YES。
                var elapsed: TimeInterval = 0
                repeat {
                    try? await Task.sleep(nanoseconds: 16_000_000)
                    elapsed += 0.016
                    guard !Task.isCancelled, let self else {
                        return
                    }
                    if CYLRiveInputPass.offWindowEnds(elapsed: elapsed, isSettled: !self.viewModel.isPlaying, activeDuration: duration) {
                        break
                    }
                } while true
                guard !Task.isCancelled, let self else {
                    return
                }
                self.viewModel.setInput(input, value: true)
                self.viewModel.play()
                self.isActive = true
                guard CYLRiveInputPass.hasEnd(activeDuration: duration) else {
                    return
                }
                try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
                // [EN] The end rule is the pure function `CYLRiveInputPass.ending` (unit-tested without RiveRuntime).
                // [CN] 结束规则是纯函数 `CYLRiveInputPass.ending`（无需 RiveRuntime 即可单元测试）。
                guard case .ended(let notifiesEnd) = CYLRiveInputPass.ending(activeDuration: duration, isCancelled: Task.isCancelled, loops: self.loops) else {
                    return
                }
                self.viewModel.setInput(input, value: false)
                self.isActive = false
                if notifiesEnd {
                    self.endHandler?()
                }
            }
        } else {
            viewModel.reset()
            viewModel.play()
        }
        scheduleLoop()
    }

    /// [EN] Called when a pass of a state machine input with an `activeDuration` ends and looping is off, as the current
    ///      renderer does; a trigger, a number input, a linear animation or an input held YES (`activeDuration` 0) has no end
    ///      to tell. [CN] 带 `activeDuration` 的状态机输入的一遍播放结束且循环关闭时调用，与当前渲染器相同；trigger、数字输入、
    ///      线性动画或保持为 YES 的输入（`activeDuration` 为 0）没有可判断的结束。
    public func setAnimationEndHandler(_ handler: (() -> Void)?) {
        endHandler = handler
    }

    /// [EN] Whether the input is held YES now (the other kinds have no state to read). [CN] 输入当前是否保持为 YES（其他类型没有可读取的状态）。
    public func isAnimationPlaying() -> Bool {
        isActive
    }

    /// [EN] `cyl_setAnimationViewLoops:`. [CN] `cyl_setAnimationViewLoops:`。
    public func setAnimationLoops(_ loops: Bool) {
        self.loops = loops
        if !loops {
            loopTask?.cancel()
            loopTask = nil
        }
    }

    /// [EN] The next pass while looping: after the input goes back to NO (plus a pause), the animation's length, or 1.5 s.
    /// [CN] 循环时的下一次播放：输入恢复为 NO 之后（再停顿一下）、动画时长，或 1.5 秒。
    private func scheduleLoop() {
        guard loops else {
            return
        }
        var seconds = CYLRiveTabBarItemAnimationConfiguration.loopSeconds
        if configuration.stateMachineInput != nil, configuration.activeDuration > 0 {
            seconds = configuration.activeDuration + CYLRiveTabBarItemAnimationConfiguration.loopPauseSeconds
        } else if configuration.animationName != nil, let animation = viewModel.riveModel?.animation,
                  animation.effectiveDurationInSeconds() > 0 {
            seconds = TimeInterval(animation.effectiveDurationInSeconds())
        }
        loopTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled, let self, self.loops else {
                return
            }
            self.play(fromLoop: true)
        }
    }

    /// [EN] Whether the state machine has the input (RiveRuntime only logs a missing one). [CN] 状态机是否有该输入（RiveRuntime 对不存在的输入只打印日志）。
    private func hasInput(_ name: String) -> Bool {
        guard let stateMachine = viewModel.riveModel?.stateMachine else {
            return false
        }
        return (try? stateMachine.input(fromName: name)) != nil
    }

    /// [EN] The state machine's number input, nil when it has none or it is not a number. [CN] 状态机的数字输入；没有或不是数字时为 nil。
    private func numberInput(_ name: String) -> RiveSMINumber? {
        return (try? viewModel.riveModel?.stateMachine?.input(fromName: name)) as? RiveSMINumber
    }

    /// [EN] The resting state, without playing (#389). [CN] 静止状态，不播放（#389）。
    public func showAnimationLastFrame() {
        stopAnimation()
    }

    /// [EN] The input goes back to NO; an animation stops. [CN] 输入恢复为 NO；动画停止。
    public func stopAnimation() {
        deactivateTask?.cancel()
        deactivateTask = nil
        loopTask?.cancel()
        loopTask = nil
        isActive = false
        if configuration.animationName != nil {
            viewModel.stop()
        } else if let input = configuration.stateMachineInput {
            viewModel.setInput(input, value: false)
        }
    }

    // MARK: - [EN] Still capture [CN] 静帧绘制

    /// [EN] The frame shown now, read back from the GPU for `CYLAnimatedItemView`'s cached stills (CollectionViewClassifyMenu issue #9):
    ///      the Rive view draws it once more into a drawable of an offscreen `CAMetalLayer` (`CYLRiveStillRiveView`), a blit copies it
    ///      to memory when Rive's frame has finished, and the tint is drawn over it like `CYLRiveTintOverlay`. Nothing is presented and
    ///      nothing goes through the render server (`drawHierarchy` cost 45–200 ms on the simulator). The image arrives on the main
    ///      thread, nil on failure. Returns whether it started.
    /// [CN] 当前画面，从 GPU 读回，用于 `CYLAnimatedItemView` 的静帧缓存（CollectionViewClassifyMenu issue #9）：Rive 视图把它再绘制一次到离屏
    ///      `CAMetalLayer` 的 drawable（`CYLRiveStillRiveView`），Rive 的画面完成后由 blit 复制到内存，再像 `CYLRiveTintOverlay` 一样绘制着色。
    ///      不呈现到屏幕，也不经过渲染服务（`drawHierarchy` 在模拟器上需 45–200 ms）。图像在主线程送达，失败时为 nil。返回是否已启动。
    @objc(cyl_captureAnimationStill:)
    func captureAnimationStill(_ completion: @escaping (CGImage?) -> Void) -> Bool {
        guard let riveView = subviews.first(where: { $0 is CYLRiveStillRiveView }) as? CYLRiveStillRiveView, let device = riveView.device,
              let queue = CYLRiveStillReadback.queue, queue.device === device,
              riveView.colorPixelFormat == .bgra8Unorm || riveView.colorPixelFormat == .bgra8Unorm_srgb else { return false }
        let size = riveView.drawableSize
        guard size.width >= 1, size.height >= 1 else { return false }
        let metalLayer = CAMetalLayer()
        metalLayer.device = device
        metalLayer.pixelFormat = riveView.colorPixelFormat
        metalLayer.framebufferOnly = false
        metalLayer.drawableSize = size
        guard let drawable = metalLayer.nextDrawable() else { return false }
        let readback = CYLRiveStillReadback(drawable: drawable, queue: queue, tint: tintOverlay.color, completion: completion)
        riveView.captureDrawable = drawable
        riveView.draw(in: riveView.bounds) { _ in readback.copy() }
        riveView.captureDrawable = nil
        return true
    }
}

/// [EN] The Rive view of `CYLRiveLegacyTabBarItemAnimationView`: while a still is captured, Rive's draw targets the capture's offscreen
///      drawable (Rive asks `currentDrawable` for its target; `currentDrawableOverride` is not read by RiveRuntime 6.31), so the
///      view's own drawables are left alone. Otherwise it is a plain `RiveView`.
/// [CN] `CYLRiveLegacyTabBarItemAnimationView` 的 Rive 视图：绘制静帧期间，Rive 的绘制目标是本次绘制的离屏 drawable（Rive 通过
///      `currentDrawable` 取得绘制目标；RiveRuntime 6.31 不读取 `currentDrawableOverride`），视图自身的 drawable 不受影响。其余情况与
///      `RiveView` 相同。
@available(*, deprecated, message: "Draws with Rive's legacy API for CYLRiveLegacyTabBarItemAnimationView.")
private final class CYLRiveStillRiveView: RiveView {
    var captureDrawable: CAMetalDrawable?

    override var currentDrawable: CAMetalDrawable? { captureDrawable ?? super.currentDrawable }
}

/// [EN] One GPU readback of a Rive frame: texture to a shared buffer, then a tinted `CGImage`, delivered on the main thread.
/// [CN] 一次 Rive 画面的 GPU 读回：纹理复制到共享缓冲区，再生成着色后的 `CGImage`，在主线程送达。
private final class CYLRiveStillReadback: @unchecked Sendable {
    static let queue: MTLCommandQueue? = MTLCreateSystemDefaultDevice()?.makeCommandQueue()
    /// [EN] Held until the copy has finished, so its texture stays valid. [CN] 保留到复制完成，保证其纹理有效。
    private let drawable: CAMetalDrawable
    private var texture: MTLTexture { drawable.texture }
    private let queue: MTLCommandQueue
    private let tint: CGColor?
    private let completion: (CGImage?) -> Void

    init(drawable: CAMetalDrawable, queue: MTLCommandQueue, tint: CGColor?, completion: @escaping (CGImage?) -> Void) {
        self.drawable = drawable
        self.queue = queue
        self.tint = tint
        self.completion = completion
    }

    /// [EN] Called when Rive's frame has finished on the GPU. [CN] Rive 的画面在 GPU 上完成后调用。
    func copy() {
        let width = texture.width
        let height = texture.height
        let bytesPerRow = width * 4
        guard let buffer = queue.device.makeBuffer(length: bytesPerRow * height, options: .storageModeShared),
              let commandBuffer = queue.makeCommandBuffer(), let blit = commandBuffer.makeBlitCommandEncoder() else {
            finish(nil)
            return
        }
        blit.copy(from: texture, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0),
                  sourceSize: MTLSize(width: width, height: height, depth: 1), to: buffer, destinationOffset: 0,
                  destinationBytesPerRow: bytesPerRow, destinationBytesPerImage: bytesPerRow * height)
        blit.endEncoding()
        commandBuffer.addCompletedHandler { [self] completed in
            guard completed.status == .completed else {
                finish(nil)
                return
            }
            finish(makeImage(Data(bytes: buffer.contents(), count: bytesPerRow * height), width: width, height: height, bytesPerRow: bytesPerRow))
        }
        commandBuffer.commit()
    }

    private func makeImage(_ data: Data, width: Int, height: Int, bytesPerRow: Int) -> CGImage? {
        let bitmapInfo = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        let space = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: data as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: bytesPerRow, space: space,
                                  bitmapInfo: CGBitmapInfo(rawValue: bitmapInfo), provider: provider, decode: nil,
                                  shouldInterpolate: false, intent: .defaultIntent) else { return nil }
        guard let tint else { return image }
        // [EN] The tint keeps only the icon's own pixels ("sourceAtop"), as the overlay layer does on screen.
        // [CN] 着色只作用于图标本身的像素（"sourceAtop"），与屏幕上的着色图层一致。
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: bytesPerRow, space: space,
                                      bitmapInfo: bitmapInfo) else { return nil }
        let rect = CGRect(x: 0, y: 0, width: width, height: height)
        context.draw(image, in: rect)
        context.setBlendMode(.sourceAtop)
        context.setFillColor(tint)
        context.fill(rect)
        return context.makeImage()
    }

    private func finish(_ image: CGImage?) {
        DispatchQueue.main.async { [self] in completion(image) }
    }
}

/**
 * [EN] Each local .riv file parsed once (issue #9 of CollectionViewClassifyMenu: a list with many Rive icons parsed the file twice
 *      for every new view, once for `cylFileHasNoViewModel` and once for the view). Views share the parsed `RiveFile`; each view
 *      makes its own `RiveModel` (artboard instance) from it, so playback state stays per view. Keyed by path, size and
 *      modification date, so a file replaced on disk is parsed again; at most `limit` files (least recently used dropped first);
 *      emptied on a memory warning.
 * [CN] 每个本地 .riv 文件只解析一次（CollectionViewClassifyMenu issue #9：有很多 Rive 图标的列表为每个新视图解析两次文件，一次用于
 *      `cylFileHasNoViewModel`，一次用于视图）。视图共用解析后的 `RiveFile`；每个视图由它创建自己的 `RiveModel`（画板实例），播放状态仍属于
 *      各视图。以路径、大小与修改时间为键，磁盘上被替换的文件会重新解析；最多 `limit` 个文件（最久未用的先移除）；收到内存警告时清空。
 */
@available(*, deprecated, message: "Holds files of Rive's legacy API for CYLRiveLegacyTabBarItemAnimationView.")
final class CYLRiveLegacyFileCache: @unchecked Sendable {
    static let shared = CYLRiveLegacyFileCache()
    let limit = 64
    private let lock = NSLock()
    private var files: [String: RiveFile] = [:]
    /// [EN] Keys, least recently used first. [CN] 键，最久未用的在前。
    private var order: [String] = []
    /// [EN] A path's key and when its size and date were read: a list builds many views of the same few files, so the disk is asked at
    ///      most once a second per file (as the still cache does); a file replaced on disk is seen at most one second late.
    /// [CN] 路径对应的键及其大小与日期的读取时间：列表会为同样的几个文件创建许多视图，因此每个文件每秒最多读一次磁盘（与静帧缓存相同）；
    ///      磁盘上被替换的文件最多晚一秒被发现。
    private var keys: [String: (key: String, read: CFTimeInterval)] = [:]

    private init() {
        NotificationCenter.default.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil,
                                               queue: nil) { [weak self] _ in self?.removeAll() }
    }

    /// [EN] The parsed file, or nil for a file that is not local or cannot be read. [CN] 解析后的文件；不是本地文件或无法读取时为 nil。
    func file(at url: URL) -> RiveFile? {
        guard url.isFileURL else { return nil }
        let path = url.path
        let now = CACurrentMediaTime()
        lock.lock()
        let known = keys[path]
        lock.unlock()
        let key: String
        if let known, now - known.read < 1 {
            key = known.key
        } else {
            guard let attributes = try? FileManager.default.attributesOfItem(atPath: path) else {
                lock.lock()
                keys[path] = nil
                lock.unlock()
                return nil
            }
            let size = (attributes[.size] as? NSNumber)?.int64Value ?? -1
            let modified = (attributes[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
            key = "\(path)|\(size)|\(modified)"
        }
        lock.lock()
        if known?.key != key || now - (known?.read ?? 0) >= 1 { keys[path] = (key, now) }
        if let file = files[key] {
            order.removeAll { $0 == key }
            order.append(key)
            lock.unlock()
            return file
        }
        lock.unlock()
        guard let data = try? Data(contentsOf: url), let file = try? RiveFile(data: data, loadCdn: false) else {
            return nil
        }
        lock.lock()
        files[key] = file
        order.removeAll { $0 == key }
        order.append(key)
        while order.count > limit {
            files[order.removeFirst()] = nil
        }
        lock.unlock()
        return file
    }

    func removeAll() {
        lock.lock()
        files.removeAll()
        order.removeAll()
        keys.removeAll()
        lock.unlock()
    }
}
#endif
