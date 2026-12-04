// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.PtrFrameLayout. Public method names, constants and attributes are unchanged.
//      Debug log statements of the original (guarded by DEBUG) are not translated: see docs. Private fields keep the original `m` names so no accessor can clash with the Java-style methods.
// [CN] 译自 PtrFrameLayout；公开方法名、常量与属性不变；私有字段保留原来的 m 前缀，避免与 Java 风格方法冲突。
package com.cyl.android.ptr

import android.content.Context
import android.util.AttributeSet
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.ViewGroup
import android.widget.Scroller
import android.widget.TextView
import com.cyl.android.merged.R
import com.cyl.android.ptr.indicator.CYLPtrIndicator
import kotlin.math.abs

/**
 * Original: PtrFrameLayout.
 *
 * [EN] "Pull to Refresh" layout for any content view: pull to refresh / release to refresh / auto refresh /
 * keep or hide the header while refreshing. [CYLPtrUIHandler] customizes the UI.
 * [CN] 通用的下拉刷新容器：下拉刷新、释放刷新、自动刷新、刷新时保留或隐藏头部。用 [CYLPtrUIHandler] 自定义界面。
 */
open class CYLPtrFrameLayout @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyle: Int = 0,
) : ViewGroup(context, attrs, defStyle) {

    private var mStatus: Byte = PTR_STATUS_INIT

    protected val LOG_TAG: String = "ptr-frame-" + ++ID

    protected var mContent: View? = null

    // [EN] optional ids that define header and content in XML [CN] 可在 XML 中指定头部和内容
    private var mHeaderId = 0
    private var mContainerId = 0

    private var mDurationToClose = 200
    private var mDurationToCloseHeader = 1000
    private var mKeepHeaderWhenRefresh = true
    private var mPullToRefresh = false
    private var mHeaderView: View? = null
    private var mPtrUIHandlerHolder: CYLPtrUIHandlerHolder? = CYLPtrUIHandlerHolder.create()
    private var mPtrHandler: CYLPtrHandler? = null

    private val mScrollChecker: ScrollChecker
    private val mPagingTouchSlop: Int
    private var mHeaderHeight = 0
    private var mDisableWhenHorizontalMove = false
    private var mFlag = 0x00
    private var mPreventForHorizontal = false
    private var mLastMoveEvent: MotionEvent? = null
    private var mRefreshCompleteHook: CYLPtrUIHandlerHook? = null
    private var mLoadingMinTime = 500
    private var mLoadingStartTime = 0L
    private var mPtrIndicator: CYLPtrIndicator = CYLPtrIndicator()
    private var mHasSendCancelEvent = false
    private val mPerformRefreshCompleteDelay = Runnable { performRefreshComplete() }

    init {
        val arr = context.obtainStyledAttributes(attrs, R.styleable.PtrFrameLayout, 0, 0)
        mHeaderId = arr.getResourceId(R.styleable.PtrFrameLayout_ptr_header, mHeaderId)
        mContainerId = arr.getResourceId(R.styleable.PtrFrameLayout_ptr_content, mContainerId)
        mPtrIndicator.setResistance(arr.getFloat(R.styleable.PtrFrameLayout_ptr_resistance, mPtrIndicator.getResistance()))
        mDurationToClose = arr.getInt(R.styleable.PtrFrameLayout_ptr_duration_to_close, mDurationToClose)
        mDurationToCloseHeader = arr.getInt(R.styleable.PtrFrameLayout_ptr_duration_to_close_header, mDurationToCloseHeader)
        val ratio = arr.getFloat(
            R.styleable.PtrFrameLayout_ptr_ratio_of_header_height_to_refresh,
            mPtrIndicator.getRatioOfHeaderToHeightRefresh(),
        )
        mPtrIndicator.setRatioOfHeaderHeightToRefresh(ratio)
        mKeepHeaderWhenRefresh = arr.getBoolean(R.styleable.PtrFrameLayout_ptr_keep_header_when_refresh, mKeepHeaderWhenRefresh)
        mPullToRefresh = arr.getBoolean(R.styleable.PtrFrameLayout_ptr_pull_to_fresh, mPullToRefresh)
        arr.recycle()

        mScrollChecker = ScrollChecker()
        mPagingTouchSlop = ViewConfiguration.get(getContext()).scaledTouchSlop * 2
    }

    override fun onFinishInflate() {
        val childCount = childCount
        if (childCount > 2) {
            throw IllegalStateException("PtrFrameLayout can only contains 2 children")
        } else if (childCount == 2) {
            if (mHeaderId != 0 && mHeaderView == null) mHeaderView = findViewById(mHeaderId)
            if (mContainerId != 0 && mContent == null) mContent = findViewById(mContainerId)

            // [EN] header or content not specified [CN] 未指定头部或内容
            if (mContent == null || mHeaderView == null) {
                val child1 = getChildAt(0)
                val child2 = getChildAt(1)
                if (child1 is CYLPtrUIHandler) {
                    mHeaderView = child1
                    mContent = child2
                } else if (child2 is CYLPtrUIHandler) {
                    mHeaderView = child2
                    mContent = child1
                } else if (mContent == null && mHeaderView == null) {
                    // both are not specified
                    mHeaderView = child1
                    mContent = child2
                } else if (mHeaderView == null) {
                    // only one is specified
                    mHeaderView = if (mContent === child1) child2 else child1
                } else {
                    mContent = if (mHeaderView === child1) child2 else child1
                }
            }
        } else if (childCount == 1) {
            mContent = getChildAt(0)
        } else {
            val errorView = TextView(getContext())
            errorView.isClickable = true
            errorView.setTextColor(0xffff6600.toInt())
            errorView.gravity = Gravity.CENTER
            errorView.textSize = 20f
            errorView.text = "The content view in PtrFrameLayout is empty. Do you forget to specify its id in xml layout file?"
            mContent = errorView
            addView(errorView)
        }
        mHeaderView?.bringToFront()
        super.onFinishInflate()
    }

    override fun onDetachedFromWindow() {
        super.onDetachedFromWindow()
        mScrollChecker.destroy()
        removeCallbacks(mPerformRefreshCompleteDelay)
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        super.onMeasure(widthMeasureSpec, heightMeasureSpec)
        val header = mHeaderView
        if (header != null) {
            measureChildWithMargins(header, widthMeasureSpec, 0, heightMeasureSpec, 0)
            val lp = header.layoutParams as MarginLayoutParams
            mHeaderHeight = header.measuredHeight + lp.topMargin + lp.bottomMargin
            mPtrIndicator.setHeaderHeight(mHeaderHeight)
        }
        mContent?.let { measureContentView(it, widthMeasureSpec, heightMeasureSpec) }
    }

    private fun measureContentView(child: View, parentWidthMeasureSpec: Int, parentHeightMeasureSpec: Int) {
        val lp = child.layoutParams as MarginLayoutParams
        val childWidthMeasureSpec = getChildMeasureSpec(
            parentWidthMeasureSpec, paddingLeft + paddingRight + lp.leftMargin + lp.rightMargin, lp.width,
        )
        val childHeightMeasureSpec = getChildMeasureSpec(
            parentHeightMeasureSpec, paddingTop + paddingBottom + lp.topMargin, lp.height,
        )
        child.measure(childWidthMeasureSpec, childHeightMeasureSpec)
    }

    override fun onLayout(flag: Boolean, i: Int, j: Int, k: Int, l: Int) = layoutChildren()

    private fun layoutChildren() {
        var offset = mPtrIndicator.getCurrentPosY()
        val paddingLeft = paddingLeft
        val paddingTop = paddingTop
        mHeaderView?.let { header ->
            val lp = header.layoutParams as MarginLayoutParams
            val left = paddingLeft + lp.leftMargin
            // [EN] the header is laid out above the screen at first [CN] 初始时头部位于屏幕上方
            val top = -(mHeaderHeight - paddingTop - lp.topMargin - offset)
            header.layout(left, top, left + header.measuredWidth, top + header.measuredHeight)
        }
        mContent?.let { content ->
            if (isPinContent()) offset = 0
            val lp = content.layoutParams as MarginLayoutParams
            val left = paddingLeft + lp.leftMargin
            val top = paddingTop + lp.topMargin + offset
            content.layout(left, top, left + content.measuredWidth, top + content.measuredHeight)
        }
    }

    fun dispatchTouchEventSupper(e: MotionEvent): Boolean = super.dispatchTouchEvent(e)

    override fun dispatchTouchEvent(e: MotionEvent): Boolean {
        if (!isEnabled || mContent == null || mHeaderView == null) return dispatchTouchEventSupper(e)
        when (e.action) {
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                mPtrIndicator.onRelease()
                if (mPtrIndicator.hasLeftStartPosition()) {
                    onRelease(false)
                    if (mPtrIndicator.hasMovedAfterPressedDown()) {
                        sendCancelEvent()
                        return true
                    }
                }
                return dispatchTouchEventSupper(e)
            }
            MotionEvent.ACTION_DOWN -> {
                mHasSendCancelEvent = false
                mPtrIndicator.onPressDown(e.x, e.y)
                mScrollChecker.abortIfWorking()
                mPreventForHorizontal = false
                // [EN] The cancel event is sent once the position moves, so let the event pass to the children (fix #93, #102).
                // [CN] 位置移动后才发送取消事件，所以先把事件交给子视图（fix #93, #102）。
                dispatchTouchEventSupper(e)
                return true
            }
            MotionEvent.ACTION_MOVE -> {
                mLastMoveEvent = e
                mPtrIndicator.onMove(e.x, e.y)
                val offsetX = mPtrIndicator.getOffsetX()
                val offsetY = mPtrIndicator.getOffsetY()
                if (mDisableWhenHorizontalMove && !mPreventForHorizontal &&
                    abs(offsetX) > mPagingTouchSlop && abs(offsetX) > abs(offsetY)
                ) {
                    if (mPtrIndicator.isInStartPosition()) mPreventForHorizontal = true
                }
                if (mPreventForHorizontal) return dispatchTouchEventSupper(e)

                val moveDown = offsetY > 0
                val moveUp = !moveDown
                val canMoveUp = mPtrIndicator.hasLeftStartPosition()

                // [EN] disable the move while the header has not reached the top [CN] 内容未到顶时不处理
                if (moveDown && mPtrHandler?.checkCanDoRefresh(this, mContent, mHeaderView) == false) {
                    return dispatchTouchEventSupper(e)
                }
                if ((moveUp && canMoveUp) || moveDown) {
                    movePos(offsetY)
                    return true
                }
            }
        }
        return dispatchTouchEventSupper(e)
    }

    /** [EN] If deltaY > 0, move the content down. [CN] deltaY 大于 0 时向下移动内容。 */
    private fun movePos(deltaY: Float) {
        // has reached the top
        if (deltaY < 0 && mPtrIndicator.isInStartPosition()) return
        var to = mPtrIndicator.getCurrentPosY() + deltaY.toInt()
        // over top
        if (mPtrIndicator.willOverTop(to)) to = CYLPtrIndicator.POS_START
        mPtrIndicator.setCurrentPos(to)
        updatePos(to - mPtrIndicator.getLastPosY())
    }

    private fun updatePos(change: Int) {
        if (change == 0) return
        val isUnderTouch = mPtrIndicator.isUnderTouch()

        // [EN] once moved, a cancel event is sent to the child [CN] 一旦移动，向子视图发送取消事件
        if (isUnderTouch && !mHasSendCancelEvent && mPtrIndicator.hasMovedAfterPressedDown()) {
            mHasSendCancelEvent = true
            sendCancelEvent()
        }

        // leave the initial position, or just refresh complete
        if ((mPtrIndicator.hasJustLeftStartPosition() && mStatus == PTR_STATUS_INIT) ||
            (mPtrIndicator.goDownCrossFinishPosition() && mStatus == PTR_STATUS_COMPLETE && isEnabledNextPtrAtOnce())
        ) {
            mStatus = PTR_STATUS_PREPARE
            mPtrUIHandlerHolder?.onUIRefreshPrepare(this)
        }

        // back to the initial position
        if (mPtrIndicator.hasJustBackToStartPosition()) {
            tryToNotifyReset()
            // recover the event for the children
            if (isUnderTouch) sendDownEvent()
        }

        // Pull to Refresh
        if (mStatus == PTR_STATUS_PREPARE) {
            // reach the refresh height while moving from top to bottom
            if (isUnderTouch && !isAutoRefresh() && mPullToRefresh && mPtrIndicator.crossRefreshLineFromTopToBottom()) {
                tryToPerformRefresh()
            }
            // reach the header height while auto refresh
            if (performAutoRefreshButLater() && mPtrIndicator.hasJustReachedHeaderHeightFromTopToBottom()) {
                tryToPerformRefresh()
            }
        }

        mHeaderView?.offsetTopAndBottom(change)
        if (!isPinContent()) mContent?.offsetTopAndBottom(change)
        invalidate()

        mPtrUIHandlerHolder?.takeIf { it.hasHandler() }?.onUIPositionChange(this, isUnderTouch, mStatus, mPtrIndicator)
        onPositionChange(isUnderTouch, mStatus, mPtrIndicator)
    }

    protected open fun onPositionChange(isInTouching: Boolean, status: Byte, mPtrIndicator: CYLPtrIndicator) = Unit

    fun getHeaderHeight(): Int = mHeaderHeight

    private fun onRelease(stayForLoading: Boolean) {
        tryToPerformRefresh()
        if (mStatus == PTR_STATUS_LOADING) {
            // keep the header while refreshing
            if (mKeepHeaderWhenRefresh) {
                // scroll the header back
                if (mPtrIndicator.isOverOffsetToKeepHeaderWhileLoading() && !stayForLoading) {
                    mScrollChecker.tryToScrollTo(mPtrIndicator.getOffsetToKeepHeaderWhileLoading(), mDurationToClose)
                }
            } else {
                tryScrollBackToTop()
            }
        } else if (mStatus == PTR_STATUS_COMPLETE) {
            notifyUIRefreshComplete(false)
        } else {
            tryScrollBackToTop()
        }
    }

    /** [EN] Do remember to resume the hook. [CN] 务必记得恢复钩子。 */
    fun setRefreshCompleteHook(hook: CYLPtrUIHandlerHook) {
        mRefreshCompleteHook = hook
        hook.setResumeAction { notifyUIRefreshComplete(true) }
    }

    /** [EN] Scroll back to the top if not under touch. [CN] 不在触摸中时滚回顶部。 */
    private fun tryScrollBackToTop() {
        if (!mPtrIndicator.isUnderTouch()) {
            mScrollChecker.tryToScrollTo(CYLPtrIndicator.POS_START, mDurationToCloseHeader)
        }
    }

    private fun tryToPerformRefresh(): Boolean {
        if (mStatus != PTR_STATUS_PREPARE) return false
        if ((mPtrIndicator.isOverOffsetToKeepHeaderWhileLoading() && isAutoRefresh()) || mPtrIndicator.isOverOffsetToRefresh()) {
            mStatus = PTR_STATUS_LOADING
            performRefresh()
        }
        return false
    }

    private fun performRefresh() {
        mLoadingStartTime = System.currentTimeMillis()
        mPtrUIHandlerHolder?.takeIf { it.hasHandler() }?.onUIRefreshBegin(this)
        mPtrHandler?.onRefreshBegin(this)
    }

    /** [EN] If at the top and not loading, reset. [CN] 在顶部且不在加载中时复位。 */
    private fun tryToNotifyReset(): Boolean {
        if ((mStatus == PTR_STATUS_COMPLETE || mStatus == PTR_STATUS_PREPARE) && mPtrIndicator.isInStartPosition()) {
            mPtrUIHandlerHolder?.takeIf { it.hasHandler() }?.onUIReset(this)
            mStatus = PTR_STATUS_INIT
            clearFlag()
            return true
        }
        return false
    }

    protected open fun onPtrScrollAbort() {
        if (mPtrIndicator.hasLeftStartPosition() && isAutoRefresh()) onRelease(true)
    }

    protected open fun onPtrScrollFinish() {
        if (mPtrIndicator.hasLeftStartPosition() && isAutoRefresh()) onRelease(true)
    }

    /** [EN] Added in the translation (not in the original): the current PTR_STATUS_*. [CN] 翻译时新增（原版没有）：当前 PTR_STATUS_*。 */
    fun getStatus(): Byte = mStatus

    /** [EN] Whether it is refreshing. [CN] 是否正在刷新。 */
    fun isRefreshing(): Boolean = mStatus == PTR_STATUS_LOADING

    /**
     * [EN] Call this when the data is loaded. The UI completes at once or after a delay, depending on whether the
     * loading time exceeds the minimum set by [setLoadingMinTime].
     * [CN] 数据加载完成后调用；根据是否超过最短加载时间，立即或延迟完成。
     */
    fun refreshComplete() {
        mRefreshCompleteHook?.reset()
        val delay = (mLoadingMinTime - (System.currentTimeMillis() - mLoadingStartTime)).toInt()
        if (delay <= 0) {
            performRefreshComplete()
        } else {
            postDelayed(mPerformRefreshCompleteDelay, delay.toLong())
        }
    }

    private fun performRefreshComplete() {
        mStatus = PTR_STATUS_COMPLETE
        // [EN] auto refresh: wait for the scroller to stop [CN] 自动刷新时等待滚动结束
        if (mScrollChecker.mIsRunning && isAutoRefresh()) return
        notifyUIRefreshComplete(false)
    }

    /** [EN] Do the real completion work; a hook runs first if present. [CN] 执行真正的完成逻辑，有钩子时先执行钩子。 */
    private fun notifyUIRefreshComplete(ignoreHook: Boolean) {
        val hook = mRefreshCompleteHook
        if (mPtrIndicator.hasLeftStartPosition() && !ignoreHook && hook != null) {
            hook.takeOver()
            return
        }
        mPtrUIHandlerHolder?.takeIf { it.hasHandler() }?.onUIRefreshComplete(this)
        mPtrIndicator.onUIRefreshComplete()
        tryScrollBackToTop()
        tryToNotifyReset()
    }

    fun autoRefresh() = autoRefresh(true, mDurationToCloseHeader)

    fun autoRefresh(atOnce: Boolean) = autoRefresh(atOnce, mDurationToCloseHeader)

    private fun clearFlag() {
        // remove the auto refresh flag
        mFlag = mFlag and MASK_AUTO_REFRESH.toInt().inv()
    }

    fun autoRefresh(atOnce: Boolean, duration: Int) {
        if (mStatus != PTR_STATUS_INIT) return
        mFlag = mFlag or (if (atOnce) FLAG_AUTO_REFRESH_AT_ONCE.toInt() else FLAG_AUTO_REFRESH_BUT_LATER.toInt())
        mStatus = PTR_STATUS_PREPARE
        mPtrUIHandlerHolder?.takeIf { it.hasHandler() }?.onUIRefreshPrepare(this)
        mScrollChecker.tryToScrollTo(mPtrIndicator.getOffsetToRefresh(), duration)
        if (atOnce) {
            mStatus = PTR_STATUS_LOADING
            performRefresh()
        }
    }

    fun isAutoRefresh(): Boolean = (mFlag and MASK_AUTO_REFRESH.toInt()) > 0

    private fun performAutoRefreshButLater(): Boolean =
        (mFlag and MASK_AUTO_REFRESH.toInt()) == FLAG_AUTO_REFRESH_BUT_LATER.toInt()

    fun isEnabledNextPtrAtOnce(): Boolean = (mFlag and FLAG_ENABLE_NEXT_PTR_AT_ONCE.toInt()) > 0

    /** [EN] When true, the user can start the next refresh at once. [CN] 为 true 时用户可立即开始下一次刷新。 */
    fun setEnabledNextPtrAtOnce(enable: Boolean) {
        mFlag = if (enable) mFlag or FLAG_ENABLE_NEXT_PTR_AT_ONCE.toInt() else mFlag and FLAG_ENABLE_NEXT_PTR_AT_ONCE.toInt().inv()
    }

    fun isPinContent(): Boolean = (mFlag and FLAG_PIN_CONTENT.toInt()) > 0

    /** [EN] When true, the content view does not move. [CN] 为 true 时内容视图不移动。 */
    fun setPinContent(pinContent: Boolean) {
        mFlag = if (pinContent) mFlag or FLAG_PIN_CONTENT.toInt() else mFlag and FLAG_PIN_CONTENT.toInt().inv()
    }

    /** [EN] Useful with a ViewPager. [CN] 与 ViewPager 一起使用时有用。 */
    fun disableWhenHorizontalMove(disable: Boolean) {
        mDisableWhenHorizontalMove = disable
    }

    /** [EN] Loading lasts at least this long (ms). [CN] 加载至少持续这么久（毫秒）。 */
    fun setLoadingMinTime(time: Int) {
        mLoadingMinTime = time
    }

    @Deprecated("Not necessary any longer. Once moved, a cancel event is sent to the child.")
    fun setInterceptEventWhileWorking(yes: Boolean) = Unit

    fun getContentView(): View? = mContent

    fun setPtrHandler(ptrHandler: CYLPtrHandler?) {
        mPtrHandler = ptrHandler
    }

    fun addPtrUIHandler(ptrUIHandler: CYLPtrUIHandler?) {
        CYLPtrUIHandlerHolder.addHandler(mPtrUIHandlerHolder, ptrUIHandler)
    }

    fun removePtrUIHandler(ptrUIHandler: CYLPtrUIHandler?) {
        mPtrUIHandlerHolder = CYLPtrUIHandlerHolder.removeHandler(mPtrUIHandlerHolder, ptrUIHandler)
    }

    fun setPtrIndicator(slider: CYLPtrIndicator) {
        if (mPtrIndicator !== slider) slider.convertFrom(mPtrIndicator)
        mPtrIndicator = slider
    }

    fun getResistance(): Float = mPtrIndicator.getResistance()

    fun setResistance(resistance: Float) = mPtrIndicator.setResistance(resistance)

    /** [EN] Returns Float like the original. [CN] 与原版一样返回 Float。 */
    fun getDurationToClose(): Float = mDurationToClose.toFloat()

    /** [EN] Duration to return to the refresh position. [CN] 回到刷新位置的时长。 */
    fun setDurationToClose(duration: Int) {
        mDurationToClose = duration
    }

    /** [EN] Returns Long like the original. [CN] 与原版一样返回 Long。 */
    fun getDurationToCloseHeader(): Long = mDurationToCloseHeader.toLong()

    fun setDurationToCloseHeader(duration: Int) {
        mDurationToCloseHeader = duration
    }

    fun setRatioOfHeaderHeightToRefresh(ratio: Float) = mPtrIndicator.setRatioOfHeaderHeightToRefresh(ratio)

    fun getOffsetToRefresh(): Int = mPtrIndicator.getOffsetToRefresh()

    fun setOffsetToRefresh(offset: Int) = mPtrIndicator.setOffsetToRefresh(offset)

    fun getRatioOfHeaderToHeightRefresh(): Float = mPtrIndicator.getRatioOfHeaderToHeightRefresh()

    fun getOffsetToKeepHeaderWhileLoading(): Int = mPtrIndicator.getOffsetToKeepHeaderWhileLoading()

    fun setOffsetToKeepHeaderWhileLoading(offset: Int) = mPtrIndicator.setOffsetToKeepHeaderWhileLoading(offset)

    fun isKeepHeaderWhenRefresh(): Boolean = mKeepHeaderWhenRefresh

    fun setKeepHeaderWhenRefresh(keepOrNot: Boolean) {
        mKeepHeaderWhenRefresh = keepOrNot
    }

    fun isPullToRefresh(): Boolean = mPullToRefresh

    fun setPullToRefresh(pullToRefresh: Boolean) {
        mPullToRefresh = pullToRefresh
    }

    fun getHeaderView(): View? = mHeaderView

    fun setHeaderView(header: View) {
        val old = mHeaderView
        if (old != null && old !== header) removeView(old)
        if (header.layoutParams == null) header.layoutParams = LayoutParams(-1, -2)
        mHeaderView = header
        addView(header)
    }

    override fun checkLayoutParams(p: ViewGroup.LayoutParams?): Boolean = p is LayoutParams

    override fun generateDefaultLayoutParams(): ViewGroup.LayoutParams =
        LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)

    override fun generateLayoutParams(p: ViewGroup.LayoutParams): ViewGroup.LayoutParams = LayoutParams(p)

    override fun generateLayoutParams(attrs: AttributeSet): ViewGroup.LayoutParams = LayoutParams(getContext(), attrs)

    private fun sendCancelEvent() {
        // [EN] ScrollChecker updates the position and sends cancel when mLastMoveEvent is null: skip (fix #104, #80, #92).
        // [CN] mLastMoveEvent 为空时由 ScrollChecker 更新位置并触发取消，这里直接返回。
        val last = mLastMoveEvent ?: return
        val e = MotionEvent.obtain(
            last.downTime, last.eventTime + ViewConfiguration.getLongPressTimeout(),
            MotionEvent.ACTION_CANCEL, last.x, last.y, last.metaState,
        )
        dispatchTouchEventSupper(e)
    }

    private fun sendDownEvent() {
        val last = mLastMoveEvent ?: return
        val e = MotionEvent.obtain(last.downTime, last.eventTime, MotionEvent.ACTION_DOWN, last.x, last.y, last.metaState)
        dispatchTouchEventSupper(e)
    }

    /** Original: PtrFrameLayout.LayoutParams. */
    open class LayoutParams : MarginLayoutParams {
        constructor(c: Context, attrs: AttributeSet?) : super(c, attrs)
        constructor(width: Int, height: Int) : super(width, height)
        constructor(source: MarginLayoutParams) : super(source)
        constructor(source: ViewGroup.LayoutParams) : super(source)
    }

    private inner class ScrollChecker : Runnable {
        private var mLastFlingY = 0
        private val mScroller = Scroller(getContext())
        var mIsRunning = false
        private var mStart = 0
        private var mTo = 0

        override fun run() {
            val finish = !mScroller.computeScrollOffset() || mScroller.isFinished
            val curY = mScroller.currY
            val deltaY = curY - mLastFlingY
            if (!finish) {
                mLastFlingY = curY
                movePos(deltaY.toFloat())
                post(this)
            } else {
                finish()
            }
        }

        private fun finish() {
            reset()
            onPtrScrollFinish()
        }

        private fun reset() {
            mIsRunning = false
            mLastFlingY = 0
            removeCallbacks(this)
        }

        fun destroy() {
            reset()
            if (!mScroller.isFinished) mScroller.forceFinished(true)
        }

        fun abortIfWorking() {
            if (mIsRunning) {
                if (!mScroller.isFinished) mScroller.forceFinished(true)
                onPtrScrollAbort()
                reset()
            }
        }

        fun tryToScrollTo(to: Int, duration: Int) {
            if (mPtrIndicator.isAlreadyHere(to)) return
            mStart = mPtrIndicator.getCurrentPosY()
            mTo = to
            val distance = to - mStart
            removeCallbacks(this)
            mLastFlingY = 0
            // [EN] fix #47: the Scroller is reused [CN] 复用 Scroller
            if (!mScroller.isFinished) mScroller.forceFinished(true)
            mScroller.startScroll(0, 0, 0, distance, duration)
            post(this)
            mIsRunning = true
        }
    }

    companion object {
        const val PTR_STATUS_INIT: Byte = 1
        const val PTR_STATUS_PREPARE: Byte = 2
        const val PTR_STATUS_LOADING: Byte = 3
        const val PTR_STATUS_COMPLETE: Byte = 4

        @JvmField
        var DEBUG = false

        private var ID = 1

        private const val FLAG_AUTO_REFRESH_AT_ONCE: Byte = 0x01
        private const val FLAG_AUTO_REFRESH_BUT_LATER: Byte = 0x02
        private const val FLAG_ENABLE_NEXT_PTR_AT_ONCE: Byte = 0x04
        private const val FLAG_PIN_CONTENT: Byte = 0x08
        private const val MASK_AUTO_REFRESH: Byte = 0x03
    }
}
