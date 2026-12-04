// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.indicator.PtrIndicator; method names are kept (Java and Kotlin callers see the same API).
// [CN] 译自 in.srain.cube.views.ptr.indicator.PtrIndicator；方法名保持不变。
package com.cyl.android.ptr.indicator

import android.graphics.PointF

/** Original: PtrIndicator. */
open class CYLPtrIndicator {
    @JvmField
    protected var mOffsetToRefresh = 0
    private val ptLastMove = PointF()
    private var offsetX = 0f
    private var offsetY = 0f
    private var currentPos = 0
    private var lastPos = 0
    private var headerHeight = 0
    private var pressedPos = 0
    private var ratioOfHeaderHeightToRefresh = 1.2f
    private var resistance = 1.7f
    private var underTouch = false
    private var offsetToKeepHeaderWhileLoading = -1

    /** [EN] The position at which the refresh completed. [CN] 刷新完成时的位置。 */
    private var refreshCompleteY = 0

    fun isUnderTouch(): Boolean = underTouch

    fun getResistance(): Float = resistance

    fun setResistance(resistance: Float) {
        this.resistance = resistance
    }

    open fun onRelease() {
        underTouch = false
    }

    open fun onUIRefreshComplete() {
        refreshCompleteY = currentPos
    }

    fun goDownCrossFinishPosition(): Boolean = currentPos >= refreshCompleteY

    protected open fun processOnMove(currentX: Float, currentY: Float, offsetX: Float, offsetY: Float) {
        setOffset(offsetX, offsetY / resistance)
    }

    fun setRatioOfHeaderHeightToRefresh(ratio: Float) {
        ratioOfHeaderHeightToRefresh = ratio
        mOffsetToRefresh = (headerHeight * ratio).toInt()
    }

    /** [EN] The original spelling `getRatioOfHeaderToHeightRefresh` is kept. [CN] 保留原拼写。 */
    fun getRatioOfHeaderToHeightRefresh(): Float = ratioOfHeaderHeightToRefresh

    open fun getOffsetToRefresh(): Int = mOffsetToRefresh

    fun setOffsetToRefresh(offset: Int) {
        ratioOfHeaderHeightToRefresh = headerHeight * 1f / offset
        mOffsetToRefresh = offset
    }

    open fun onPressDown(x: Float, y: Float) {
        underTouch = true
        pressedPos = currentPos
        ptLastMove.set(x, y)
    }

    fun onMove(x: Float, y: Float) {
        processOnMove(x, y, x - ptLastMove.x, y - ptLastMove.y)
        ptLastMove.set(x, y)
    }

    protected fun setOffset(x: Float, y: Float) {
        offsetX = x
        offsetY = y
    }

    fun getOffsetX(): Float = offsetX

    fun getOffsetY(): Float = offsetY

    fun getLastPosY(): Int = lastPos

    fun getCurrentPosY(): Int = currentPos

    /** [EN] Update the current position before the UI is updated. [CN] 更新界面前先更新当前位置。 */
    fun setCurrentPos(current: Int) {
        lastPos = currentPos
        currentPos = current
        onUpdatePos(current, lastPos)
    }

    protected open fun onUpdatePos(current: Int, last: Int) = Unit

    fun getHeaderHeight(): Int = headerHeight

    open fun setHeaderHeight(height: Int) {
        headerHeight = height
        updateHeight()
    }

    protected open fun updateHeight() {
        mOffsetToRefresh = (ratioOfHeaderHeightToRefresh * headerHeight).toInt()
    }

    fun convertFrom(ptrSlider: CYLPtrIndicator) {
        currentPos = ptrSlider.currentPos
        lastPos = ptrSlider.lastPos
        headerHeight = ptrSlider.headerHeight
    }

    fun hasLeftStartPosition(): Boolean = currentPos > POS_START

    fun hasJustLeftStartPosition(): Boolean = lastPos == POS_START && hasLeftStartPosition()

    fun hasJustBackToStartPosition(): Boolean = lastPos != POS_START && isInStartPosition()

    fun isOverOffsetToRefresh(): Boolean = currentPos >= getOffsetToRefresh()

    fun hasMovedAfterPressedDown(): Boolean = currentPos != pressedPos

    fun isInStartPosition(): Boolean = currentPos == POS_START

    fun crossRefreshLineFromTopToBottom(): Boolean = lastPos < getOffsetToRefresh() && currentPos >= getOffsetToRefresh()

    fun hasJustReachedHeaderHeightFromTopToBottom(): Boolean = lastPos < headerHeight && currentPos >= headerHeight

    fun isOverOffsetToKeepHeaderWhileLoading(): Boolean = currentPos > getOffsetToKeepHeaderWhileLoading()

    fun setOffsetToKeepHeaderWhileLoading(offset: Int) {
        offsetToKeepHeaderWhileLoading = offset
    }

    open fun getOffsetToKeepHeaderWhileLoading(): Int =
        if (offsetToKeepHeaderWhileLoading >= 0) offsetToKeepHeaderWhileLoading else headerHeight

    fun isAlreadyHere(to: Int): Boolean = currentPos == to

    fun getLastPercent(): Float = if (headerHeight == 0) 0f else lastPos * 1f / headerHeight

    fun getCurrentPercent(): Float = if (headerHeight == 0) 0f else currentPos * 1f / headerHeight

    fun willOverTop(to: Int): Boolean = to < POS_START

    companion object {
        const val POS_START = 0
    }
}
