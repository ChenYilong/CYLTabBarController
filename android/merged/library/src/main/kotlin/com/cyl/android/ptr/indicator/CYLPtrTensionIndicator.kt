// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.indicator.PtrTensionIndicator. The unused private offsetToTarget() is dropped.
// [CN] 译自 PtrTensionIndicator；未被使用的私有方法 offsetToTarget() 不再保留。
package com.cyl.android.ptr.indicator

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

/** Original: PtrTensionIndicator. */
class CYLPtrTensionIndicator : CYLPtrIndicator() {
    private val dragRate = 0.5f
    private var downY = 0f
    private var downPos = 0f
    private var oneHeight = 0f
    private var currentDragPercent = 0f
    private var releasePos = 0
    private var releasePercent = -1f

    override fun onPressDown(x: Float, y: Float) {
        super.onPressDown(x, y)
        downY = y
        downPos = getCurrentPosY().toFloat()
    }

    override fun onRelease() {
        super.onRelease()
        releasePos = getCurrentPosY()
        releasePercent = currentDragPercent
    }

    override fun onUIRefreshComplete() {
        releasePos = getCurrentPosY()
        releasePercent = getOverDragPercent()
    }

    override fun setHeaderHeight(height: Int) {
        super.setHeaderHeight(height)
        oneHeight = height * 4f / 5
    }

    override fun processOnMove(currentX: Float, currentY: Float, offsetX: Float, offsetY: Float) {
        if (currentY < downY) {
            super.processOnMove(currentX, currentY, offsetX, offsetY)
            return
        }
        // [EN] distance from the top [CN] 距离顶部的距离
        val scrollTop = (currentY - downY) * dragRate + downPos
        val dragPercent = scrollTop / oneHeight
        if (dragPercent < 0) {
            setOffset(offsetX, 0f)
            return
        }
        currentDragPercent = dragPercent
        val boundedDragPercent = min(1f, abs(dragPercent)) // 0 ~ 1
        val extraOS = scrollTop - oneHeight
        // 0 ~ 2; 0 when scrollTop is below oneHeight
        val tensionSlingshotPercent = max(0f, min(extraOS, oneHeight * 2) / oneHeight)
        val tensionPercent = ((tensionSlingshotPercent / 4) - (tensionSlingshotPercent / 4).pow(2)) * 2f
        val extraMove = oneHeight * tensionPercent / 2
        val targetY = (oneHeight * boundedDragPercent + extraMove).toInt()
        setOffset(currentX, (targetY - getCurrentPosY()).toFloat())
    }

    override fun getOffsetToKeepHeaderWhileLoading(): Int = getOffsetToRefresh()

    override fun getOffsetToRefresh(): Int = oneHeight.toInt()

    fun getOverDragPercent(): Float {
        if (isUnderTouch()) return currentDragPercent
        if (releasePercent <= 0) return 1.0f * getCurrentPosY() / getOffsetToKeepHeaderWhileLoading()
        // after release
        return releasePercent * getCurrentPosY() / releasePos
    }
}
