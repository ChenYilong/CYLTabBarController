package com.cyl.animateditem

import android.content.Context
import android.os.SystemClock
import android.view.View
import android.widget.ImageView
import java.lang.reflect.Proxy

/**
 * [EN] `CYLSVGATabBarItemAnimator`: SVGA tab icons with SVGAPlayer-Android (`com.opensource.svgaplayer.SVGAImageView`,
 *      `com.github.yyued:SVGAPlayer-Android`), registered when that library is in the app, like PAG and Rive (iOS
 *      `CYLSVGATabBarItemAnimator`, issue #415). ".svga" files; selecting the tab plays once and keeps the last frame,
 *      deselecting shows the first frame. Parsing is asynchronous: play or stop asked before it ends runs afterwards.
 * [CN] 使用 SVGAPlayer-Android（`com.opensource.svgaplayer.SVGAImageView`，`com.github.yyued:SVGAPlayer-Android`）的 SVGA Tab 图标，
 *      App 中有该库时注册，与 PAG、Rive 相同（iOS `CYLSVGATabBarItemAnimator`，issue #415）。".svga" 文件；选中 Tab 时播放一次并停在最后一帧，
 *      取消选中时显示第一帧。解析是异步的：解析完成前的播放或停止请求在解析后执行。
 */
object CYLSVGATabBarItemAnimator : CYLTabBarItemAnimator {
    internal const val VIEW_CLASS = "com.opensource.svgaplayer.SVGAImageView"
    private const val PARSER_CLASS = "com.opensource.svgaplayer.SVGAParser"
    private const val COMPLETION_CLASS = "com.opensource.svgaplayer.SVGAParser\$ParseCompletion"
    private const val FILL_MODE_CLASS = "com.opensource.svgaplayer.SVGAImageView\$FillMode"

    /**
     * [EN] Whether SVGAPlayer-Android is in the app. [CN] App 中是否有 SVGAPlayer-Android。
     */
    val isAvailable: Boolean get() = CYLReflection.type(VIEW_CLASS) != null

    override val identifier: String = "SVGA"
    override val fileExtensions: List<String> = listOf("svga")
    override val attributeKeys: Map<String, String> = mapOf(
        CYLTabBarItemAnimationKeys.CYLTabBarAnimationURL to CYLTabBarItemAnimationKeys.CYLTabBarSVGAURL,
        CYLTabBarItemAnimationKeys.CYLTabBarAnimationFilePath to CYLTabBarItemAnimationKeys.CYLTabBarSVGAFilePath,
        CYLTabBarItemAnimationKeys.CYLTabBarAnimationSize to CYLTabBarItemAnimationKeys.CYLTabBarSVGASize,
        CYLTabBarItemAnimationKeys.CYLTabBarAnimationDarkURL to CYLTabBarItemAnimationKeys.CYLTabBarSVGADarkURL,
        CYLTabBarItemAnimationKeys.CYLTabBarAnimationDarkFilePath to CYLTabBarItemAnimationKeys.CYLTabBarSVGADarkFilePath,
    )

    override fun canAnimateFileAtURL(url: String): Boolean = CYLTabBarAnimationFileExtension(url) == "svga"

    override fun animationViewWithURL(context: Context, url: String, size: CYLSize, contentMode: ImageView.ScaleType): View? {
        val view = CYLReflection.newInstance(VIEW_CLASS, context) as? ImageView ?: return null
        view.scaleType = contentMode
        // [EN] Played once, kept on its last frame, never cleared. [CN] 播放一次、停在最后一帧、不清空。
        CYLReflection.call(view, "setLoops", 1)
        CYLReflection.call(view, "setClearsAfterStop", false)
        CYLReflection.call(view, "setClearsAfterDetached", false)
        CYLReflection.enumConstant(FILL_MODE_CLASS, "Forward")?.let { CYLReflection.call(view, "setFillMode", it) }
        val state = SVGAState()
        view.cyl_setTag("cyl_svga_state", state)
        val appContext = context.applicationContext
        // [EN] Until the file is parsed (a download), the host shows its static image or placeholder. [CN] 文件解析完成之前（下载中），宿主显示其静态图片或占位图。
        CYLTabBarItemAnimationFailure.markLoading(view)
        CYLTabBarItemAnimationFiles.localFile(context, url.substringBefore('#')) { file ->
            // [EN] A missing file or a failed download: reported, so the host falls back. [CN] 文件不存在或下载失败：报告失败，宿主回退显示。
            if (file != null) decode(appContext, file, view, state) else CYLTabBarItemAnimationFailure.reportLater(view, CYLResourceMissingReason.NOT_FOUND)
        }
        return view
    }

    override fun playerForAnimationView(view: View): CYLTabBarItemAnimationPlayer? =
        if (CYLReflection.type(VIEW_CLASS)?.isInstance(view) == true) SVGAPlayer(view) else null

    /**
     * [EN] `SVGAParser(context).decodeFromInputStream(stream, cacheKey, completion, closeInputStream = true)`, the
     *      completion made with a dynamic proxy of `SVGAParser.ParseCompletion`; it calls back on the main thread.
     * [CN] `SVGAParser(context).decodeFromInputStream(stream, cacheKey, completion, closeInputStream = true)`，completion 由
     *      `SVGAParser.ParseCompletion` 的动态代理实现；在主线程回调。
     */
    private fun decode(context: Context, file: java.io.File, view: View, state: SVGAState) {
        val parserType = CYLReflection.type(PARSER_CLASS) ?: return
        val completionType = CYLReflection.type(COMPLETION_CLASS) ?: return
        val parser = try { parserType.getConstructor(Context::class.java).newInstance(context) } catch (error: ReflectiveOperationException) { return }
        val completion = Proxy.newProxyInstance(completionType.classLoader, arrayOf(completionType)) { proxy, method, args ->
            when (method.name) {
                "onComplete" -> { CYLReflection.call(view, "setVideoItem", args?.firstOrNull()); state.parsed(view); CYLTabBarItemAnimationFailure.reportLoaded(view) }
                // [EN] A file SVGAPlayer cannot read (corrupted): reported, so the host shows its image or placeholder; the log names it.
                // [CN] SVGAPlayer 无法读取的文件（已损坏）：报告失败，宿主显示其图片或占位图；日志中注明文件。
                "onError" -> { android.util.Log.w("CYLSVGA", "cannot parse " + file.name); CYLTabBarItemAnimationFailure.reportLater(view) }
                "hashCode" -> System.identityHashCode(proxy)
                "equals" -> proxy === args?.firstOrNull()
                "toString" -> "CYLSVGAParseCompletion"
                else -> null
            }
        }
        val stream = file.inputStream()
        val decoded = CYLReflection.callKotlin(parser, "decodeFromInputStream", stream, file.absolutePath, completion, true, CYLReflection.DEFAULT, CYLReflection.DEFAULT)
            ?: CYLReflection.call(parser, "decodeFromInputStream", stream, file.absolutePath, completion, true)
        if (decoded == null) stream.close()
    }

    /**
     * [EN] The request made before the file was parsed, run once it is. [CN] 文件解析完成前的请求，解析后执行。
     */
    private class SVGAState {
        var isParsed = false
        var pending: ((View) -> Unit)? = null
        fun parsed(view: View) { isParsed = true; pending?.invoke(view); pending = null }
        fun run(view: View, action: (View) -> Unit) { if (isParsed) action(view) else pending = action }
    }

    /**
     * [EN] Steps the frames of an SVGA view at a speed, on the display's frame clock, as the GIF view does: frame =
     *      elapsed × FPS × speed (iOS `CYLSVGATabBarItemAnimationView`). `stepToFrame(frame, false)` draws each frame.
     * [CN] 在显示帧时钟上按速度推进 SVGA 视图的帧，与 GIF 视图相同：帧 = 经过时间 × FPS × 速度（iOS 的
     *      `CYLSVGATabBarItemAnimationView`）。每帧用 `stepToFrame(frame, false)` 绘制。
     */
    private class SVGAClock(private val view: View) : Runnable {
        var isRunning = false
            private set
        private var startFrame = 0
        private var startUptime = 0L
        private var loops = false

        fun start(frame: Int, loops: Boolean) {
            view.removeCallbacks(this)
            startFrame = frame
            startUptime = SystemClock.uptimeMillis()
            this.loops = loops
            isRunning = true
            CYLReflection.call(view, "stepToFrame", frame, false)
            view.postOnAnimationDelayed(this, FRAME_GAP_MS)
        }

        fun cancel() {
            isRunning = false
            view.removeCallbacks(this)
        }

        override fun run() {
            if (!isRunning) return
            val video = (view as? ImageView)?.drawable?.let { CYLReflection.call(it, "getVideoItem") }
            val fps = video?.let { CYLReflection.call(it, "getFPS") as? Int } ?: 0
            val frames = video?.let { CYLReflection.call(it, "getFrames") as? Int } ?: 0
            // [EN] Detached (the library stops there too) or nothing to play. [CN] 已分离（库在此时同样停止）或没有可播放内容。
            if (!view.isAttachedToWindow || fps <= 0 || frames <= 0) {
                isRunning = false
                return
            }
            val speed = view.cyl_getTag(SPEED_TAG) as? Float ?: 1f
            var frame = (startFrame + (SystemClock.uptimeMillis() - startUptime) * fps.toDouble() * speed / 1000.0).toLong()
            if (loops) {
                frame %= frames
            } else if (frame >= frames) {
                frame = frames - 1L
                isRunning = false
            }
            CYLReflection.call(view, "stepToFrame", frame.toInt(), false)
            if (isRunning) view.postOnAnimationDelayed(this, FRAME_GAP_MS)
        }
    }

    private const val CLOCK_TAG = "cyl_svga_clock"
    private const val SPEED_TAG = "cyl_svga_speed"
    private const val FRAME_GAP_MS = 10L

    private class SVGAPlayer(view: View) : CYLTabBarItemAnimationBasePlayer(view) {
        override val supportsSpeed: Boolean get() = true
        override val supportsLoops: Boolean get() = true
        override val supportsProgress: Boolean get() = true
        override val supportsColors: Boolean get() = false
        private val state: SVGAState? get() = animationView?.cyl_getTag("cyl_svga_state") as? SVGAState

        // [EN] SVGAImageView.loops: 0 repeats without end, 1 plays once. [CN] SVGAImageView.loops：0 为无限重复，1 为播放一次。
        override var loops: Boolean = false
            set(value) {
                val changed = field != value
                field = value
                val view = animationView ?: return
                CYLReflection.call(view, "setLoops", if (value) 0 else 1)
                val clock = view.cyl_getTag(CLOCK_TAG) as? SVGAClock ?: return
                if (changed && clock.isRunning) clock.start(currentFrame(view), value)
            }

        // [EN] SVGAImageView has no speed: at 1x the library's own animator plays (as on iOS), at any other speed the frames
        //      are stepped here (`SVGAClock`).
        // [CN] SVGAImageView 没有速度接口：1 倍速时用库自身的 animator 播放（与 iOS 一致），其他速度在此逐帧推进（`SVGAClock`）。
        override var animationSpeed: Float
            get() = animationView?.cyl_getTag(SPEED_TAG) as? Float ?: 1f
            set(value) {
                val view = animationView ?: return
                val next = if (value > 0f && value.isFinite()) value else 1f
                if (next == animationSpeed) return
                val playing = isPlaying == true
                view.cyl_setTag(SPEED_TAG, next)
                if (!playing) return
                val frame = currentFrame(view)
                halt(view)
                playFrom(view, frame)
            }

        override fun play() = perform { view ->
            halt(view)
            playFrom(view, 0)
        }

        override fun showLastFrame() = perform { view ->
            halt(view)
            CYLReflection.call(view, "stepToPercentage", 1.0, false)
        }

        override fun stop() = perform { view ->
            halt(view)
            CYLReflection.call(view, "stepToFrame", 0, false)
        }

        // [EN] `halt` keeps the frame; resuming steps to it and plays on. [CN] `halt` 保留当前帧；恢复时跳到该帧并继续播放。
        override fun pause() = perform { view -> halt(view) }

        override fun resume() = perform { view ->
            halt(view)
            playFrom(view, currentFrame(view))
        }

        // [EN] The frame clock, else SVGAImageView.isAnimating; false before the file is parsed. [CN] 帧时钟，否则为 SVGAImageView.isAnimating；文件解析前为 false。
        override val isPlaying: Boolean?
            get() = animationView?.let { view ->
                if ((view.cyl_getTag(CLOCK_TAG) as? SVGAClock)?.isRunning == true) true else CYLReflection.call(view, "isAnimating") as? Boolean
            }

        override var progress: Float
            get() = 0f
            set(value) {
                perform { view ->
                    halt(view)
                    CYLReflection.call(view, "stepToPercentage", value.toDouble(), false)
                }
            }

        private fun playFrom(view: View, frame: Int) {
            CYLReflection.call(view, "setLoops", if (loops) 0 else 1)
            if (animationSpeed == 1f) {
                CYLReflection.call(view, "stepToFrame", frame, true)
                return
            }
            val clock = view.cyl_getTag(CLOCK_TAG) as? SVGAClock ?: SVGAClock(view).also { view.cyl_setTag(CLOCK_TAG, it) }
            clock.start(frame, loops)
        }

        // [EN] Stops whichever plays (the frame clock or the library's animator), keeping the frame. [CN] 停止正在播放的一方（帧时钟或库的 animator），保留当前帧。
        private fun halt(view: View) {
            (view.cyl_getTag(CLOCK_TAG) as? SVGAClock)?.cancel()
            // [EN] 2.6.1 `pauseAnimation` cancels the animator while its listener is still on: the listener's end handler moves to
            //      the end frame (fill mode Forward), so the frame shown is put back.
            // [CN] 2.6.1 的 `pauseAnimation` 在监听器未移除时取消 animator：结束回调会跳到末帧（填充模式 Forward），因此把原来的帧放回去。
            val frame = currentFrame(view)
            CYLReflection.call(view, "pauseAnimation")
            if (currentFrame(view) != frame) CYLReflection.call(view, "stepToFrame", frame, false)
        }

        private fun drawable(view: View): Any? = (view as? ImageView)?.drawable

        private fun currentFrame(view: View): Int = drawable(view)?.let { CYLReflection.call(it, "getCurrentFrame") as? Int } ?: 0

        private fun perform(action: (View) -> Unit) {
            val view = animationView ?: return
            state?.run(view, action) ?: action(view)
        }
    }
}
