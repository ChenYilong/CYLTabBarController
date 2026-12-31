/*
 * [EN] The indicator and title blending while swiping follow QMUI_Android's QMUIBasicTabSegment.updateIndicatorPosition
 *      (https://github.com/Tencent/QMUI_Android), under the MIT License; the drag rules follow ViewPager:
 * [CN] 滑动时指示条与标题的渐变参照 QMUI_Android 的 QMUIBasicTabSegment.updateIndicatorPosition（https://github.com/Tencent/QMUI_Android），
 *      遵循 MIT 许可证；拖动规则参照 ViewPager：
 *
 * Tencent is pleased to support the open source community by making QMUI_Android available.
 * Copyright (C) 2017-2018 THL A29 Limited, a Tencent company. All rights reserved.
 * Licensed under the MIT License (the "License"); you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://opensource.org/licenses/MIT
 * Unless required by applicable law or agreed to in writing, software distributed under the License is distributed on
 * an "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied. See the License for the
 * specific language governing permissions and limitations under the License.
 */
package com.cyl.tabbar

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.ValueAnimator
import android.content.Context
import android.view.MotionEvent
import android.view.VelocityTracker
import android.view.View
import android.view.ViewConfiguration
import android.view.ViewGroup
import android.widget.FrameLayout
import kotlin.math.abs

/**
 * [EN] The pages container of `CYLTabBarController` (`pagesContainer`): a `FrameLayout` that, with
 *      `cyl_swipesBetweenPages` or `cyl_swipeToSwitchTabEnabled`, lets a horizontal drag move to the neighbor tab.
 * [CN] `CYLTabBarController` 的页面容器（`pagesContainer`）：一个 `FrameLayout`，开启 `cyl_swipesBetweenPages` 或 `cyl_swipeToSwitchTabEnabled` 后横向
 *      拖动可切换到相邻 Tab。
 */
@android.annotation.SuppressLint("ViewConstructor") // [EN] Made by the controller, never inflated. [CN] 由控制器创建，不从 XML 加载。
class CYLTabBarPagesContainer internal constructor(context: Context, controller: CYLTabBarController) : FrameLayout(context) {
    private val swipe = CYLTabBarPageSwipe(controller, this)

    override fun onInterceptTouchEvent(event: MotionEvent): Boolean = swipe.onInterceptTouchEvent(event) || super.onInterceptTouchEvent(event)

    @android.annotation.SuppressLint("ClickableViewAccessibility") // [EN] Only drags that move the pages land here. [CN] 只有移动页面的拖动会到这里。
    override fun onTouchEvent(event: MotionEvent): Boolean = swipe.onTouchEvent(event) || super.onTouchEvent(event)

    internal fun cylCancelSwipe() = swipe.cancel()
}

/**
 * [EN] Swiping between the pages, like a `ViewPager`: the selected page and its neighbor follow the finger, the tab bar's
 *      indicator and titles blend between the two tabs, and the neighbor is selected past 40 % of the width or after a
 *      fling. A child that can still scroll in that direction (a horizontal list, a map) keeps the drag. A tab that cannot be
 *      selected (disabled, a placeholder, a custom action, `shouldSelect` false) is passed over. A tab that needs a login keeps
 *      the pages still and asks for the login when the finger lifts after a real swipe.
 * [CN] 像 `ViewPager` 一样在页面间滑动：选中页面与相邻页面跟随手指，TabBar 的指示条与标题在两个 Tab 之间渐变，超过宽度的 40% 或快速滑动后选中相邻
 *      Tab。仍可沿该方向滚动的子视图（横向列表、地图）保留拖动。不能选中的 Tab（禁用、占位页、自定义动作、`shouldSelect` 为 false）被跳过。需要登录的
 *      Tab 保持页面不动，在真正滑动后抬起手指时请求登录。
 */
internal class CYLTabBarPageSwipe(private val controller: CYLTabBarController, private val container: ViewGroup) {
    private val configuration = ViewConfiguration.get(container.context)
    private val touchSlop = configuration.scaledTouchSlop
    private val minimumFlingVelocity = configuration.scaledMinimumFlingVelocity * 4
    private var startX = 0f
    private var startY = 0f
    private var dragging = false
    // [EN] Towards the end of the bar's order (1) or its start (-1), and the side of the screen the neighbor comes from; right to left they differ.
    // [CN] 朝 TabBar 顺序末尾（1）或开头（-1），以及相邻页面从屏幕哪一侧进入；从右到左时两者不同。
    private var step = 0
    private var side = 0
    // [EN] The stop the drag goes to: a tab's index or the plus button. [CN] 拖动的目标停靠点：Tab 下标或 PlusButton。
    private var target: Int? = null
    private var targetPage: androidx.fragment.app.Fragment? = null
    // [EN] A drag towards a tab that needs a login: nothing moves, the login is asked at the lift. [CN] 朝需要登录的 Tab 拖动：不移动任何内容，抬起时请求登录。
    private var login: CYLTabBarController.CYLSwipeTarget.Login? = null
    // [EN] What the app answered during this touch, so that it is asked once. [CN] 本次触摸中 App 的回答，使其只被询问一次。
    private val answers = HashMap<androidx.fragment.app.Fragment, CYLTabBarController.CYLSwipeTarget?>()
    private val enabled: Boolean
        get() = !controller.cyl_hasNoPages && (controller.cyl_swipesBetweenPages || controller.cyl_swipeToSwitchTabEnabled)
    private var fromView: View? = null
    private var targetView: View? = null
    private var targetShownByTransaction = false
    private var targetAddedBySwipe = false
    private var velocityTracker: VelocityTracker? = null
    private var settling: ValueAnimator? = null

    /**
     * [EN] Ends a running drag without selecting: a card or the sheet opened. [CN] 结束进行中的拖动且不选中：卡片或面板已打开。
     */
    fun cancel() {
        if (!dragging) return
        dragging = false
        recycleTracker()
        if (login != null) login = null else settle(false)
    }

    fun onInterceptTouchEvent(event: MotionEvent): Boolean {
        if (!enabled || settling != null) return false
        detect(event)
        return dragging
    }

    /**
     * [EN] Starts a drag once the finger moved mostly sideways past the touch slop. [CN] 手指主要横向移动并超过 touch slop 时开始拖动。
     */
    private fun detect(event: MotionEvent) {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> { startX = event.x; startY = event.y; dragging = false; login = null; answers.clear(); track(event, reset = true) }
            MotionEvent.ACTION_MOVE -> {
                track(event)
                val dx = event.x - startX
                val dy = event.y - startY
                if (!dragging && abs(dx) > touchSlop && abs(dx) > abs(dy) * 1.5f) {
                    val direction = if (dx < 0) 1 else -1
                    if (!canScroll(container, direction, startX.toInt(), startY.toInt()) && begin(direction)) {
                        dragging = true
                        startX = event.x
                        container.parent?.requestDisallowInterceptTouchEvent(true)
                    }
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> recycleTracker()
        }
    }

    fun onTouchEvent(event: MotionEvent): Boolean {
        if (!enabled || settling != null) return false
        if (!dragging) {
            // [EN] No page view took the touch: keep the stream (as ViewPager does) and watch for a drag. [CN] 没有页面视图接收触摸：保留事件流（与 ViewPager 一致）并检测拖动。
            detect(event)
            return event.actionMasked != MotionEvent.ACTION_UP && event.actionMasked != MotionEvent.ACTION_CANCEL
        }
        track(event)
        when (event.actionMasked) {
            MotionEvent.ACTION_MOVE -> update(event.x - startX)
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                val tracker = velocityTracker
                tracker?.computeCurrentVelocity(1000)
                val velocity = if (event.actionMasked == MotionEvent.ACTION_CANCEL) 0f else tracker?.xVelocity ?: 0f
                end(event.x - startX, velocity, lifted = event.actionMasked == MotionEvent.ACTION_UP)
                recycleTracker()
            }
        }
        return true
    }

    private fun track(event: MotionEvent, reset: Boolean = false) {
        if (reset) recycleTracker()
        (velocityTracker ?: VelocityTracker.obtain().also { velocityTracker = it }).addMovement(event)
    }

    private fun recycleTracker() {
        velocityTracker?.recycle()
        velocityTracker = null
    }

    /**
     * [EN] `ViewPager.canScroll`: whether a view under the point can still scroll horizontally in `direction`. [CN] 触点下方的视图是否仍可沿 `direction` 横向滚动。
     */
    private fun canScroll(view: View, direction: Int, x: Int, y: Int): Boolean {
        if (view is ViewGroup) {
            for (index in view.childCount - 1 downTo 0) {
                val child = view.getChildAt(index)
                if (child.visibility != View.VISIBLE) continue
                val childX = x + view.scrollX - child.left
                val childY = y + view.scrollY - child.top
                if (childX >= 0 && childY >= 0 && childX < child.width && childY < child.height && canScroll(child, direction, childX, childY)) return true
            }
        }
        return view !== container && view.canScrollHorizontally(direction)
    }

    /**
     * [EN] Starts dragging in the neighbor on `screenSide` (1 the right one), when a tap would select it. The order is the bar's,
     *      the plus button's page included (docs/Tab-Bar-Scroll.md, P1 to P6), mirrored right to left.
     * [CN] 开始拖入位于 `screenSide`（1 为右侧）的相邻页面（点击可选中时）。顺序为 TabBar 上的顺序，包含 PlusButton 页面
     *      （docs/Tab-Bar-Scroll.md 的 P1 至 P6），从右到左时镜像。
     */
    private fun begin(screenSide: Int): Boolean {
        // [EN] Not under an open card or sheet. It is not closed from here: this is asked at every move. [CN] 卡片或面板打开时不开始。此处不关闭它：每次移动都会询问。
        if (controller.cyl_isOverlayShowing) return false
        val logical = if (controller.tabBar.cyl_isRightToLeftLayout) -screenSide else screenSide
        // [EN] The provider may give a new page on every call: it is asked once. [CN] 提供者可能每次给出新页面：只询问一次。
        val plusPage = lazy { controller.cyl_swipePlusPage() }
        val found = controller.cyl_swipeTarget(logical, answers = answers, plusHasPage = { plusPage.value != null }) ?: return false
        if (found is CYLTabBarController.CYLSwipeTarget.Login) {
            login = found
            side = screenSide
            return true
        }
        val stop = (found as? CYLTabBarController.CYLSwipeTarget.Tab)?.index ?: CYLTabBarScrollLayout.PLUS_STOP
        val page = if (found is CYLTabBarController.CYLSwipeTarget.Tab) found.page.takeIf { it.isAdded || it.isDetached } else plusPage.value
        page ?: return false
        val from = controller.cyl_shownPage()?.view ?: return false
        val existing = page.view
        val added = !page.isAdded && !page.isDetached
        val view = if (existing != null) existing.also { it.visibility = View.VISIBLE } else controller.cyl_showPageForSwipe(page)
        if (view == null) {
            // [EN] A page without a view cannot be swiped in: one added just now leaves again. [CN] 没有视图的页面无法滑入：刚添加的页面随即移除。
            if (added && page.isAdded) controller.cyl_removePageAfterSwipe(page)
            return false
        }
        targetShownByTransaction = existing == null
        targetAddedBySwipe = added && stop == CYLTabBarScrollLayout.PLUS_STOP
        step = logical
        side = screenSide
        target = stop
        targetPage = page
        fromView = from
        targetView = view
        // [EN] Off screen until the first move. [CN] 首次移动前位于屏幕外。
        view.translationX = screenSide * container.width.toFloat()
        return true
    }

    private fun update(rawDx: Float) {
        val width = container.width.toFloat().takeIf { it > 0 } ?: return
        // [EN] Only towards the neighbor. [CN] 只朝相邻页面方向。
        val dx = if (side > 0) rawDx.coerceIn(-width, 0f) else rawDx.coerceIn(0f, width)
        fromView?.translationX = dx
        targetView?.translationX = dx + side * width
        val stop = target ?: return
        controller.tabBar.cyl_blendIndicator(controller.cyl_currentStop, stop, step * abs(dx) / width)
    }

    private fun end(rawDx: Float, velocity: Float, lifted: Boolean) {
        val width = container.width.toFloat()
        val dx = if (side > 0) rawDx.coerceIn(-width, 0f) else rawDx.coerceIn(0f, width)
        val percent = if (width > 0) abs(dx) / width else 0f
        // [EN] A fling towards the neighbor (velocity opposite to its side) or past 40 %. [CN] 朝相邻页面快速滑动（速度方向与其所在侧相反）或超过 40%。
        val finish = percent >= 0.4f || (-velocity * side > minimumFlingVelocity && percent > 0.05f)
        val endDx = if (finish) -side * width else 0f
        dragging = false
        val needsLogin = login
        if (needsLogin != null) {
            login = null
            // [EN] Only a lift asks: a cancelled drag is no swipe. [CN] 只有抬起才请求登录：被取消的拖动不算滑动。
            if (finish && lifted) controller.cyl_loginAfterSwipe(needsLogin.index, needsLogin.page)
            return
        }
        settling = ValueAnimator.ofFloat(dx, endDx).apply {
            duration = (250 * abs(endDx - dx) / width.coerceAtLeast(1f)).toLong().coerceAtLeast(1)
            addUpdateListener { update(it.animatedValue as Float) }
            addListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) = settle(finish)
            })
            start()
        }
    }

    private fun settle(finish: Boolean) {
        settling = null
        fromView?.translationX = 0f
        targetView?.translationX = 0f
        val stop = target
        val page = targetPage
        if (finish && stop != null) {
            if (stop == CYLTabBarScrollLayout.PLUS_STOP) page?.let { controller.cyl_selectPlusPageFromSwipe(it) }
            else controller.cyl_selectIndexFromSwipe(stop)
        } else {
            if (targetAddedBySwipe) page?.let { controller.cyl_removePageAfterSwipe(it) }
            else if (targetShownByTransaction) page?.let { controller.cyl_hidePageAfterSwipe(it) }
            else targetView?.visibility = View.GONE
            controller.tabBar.cyl_updateIndicatorPosition(controller.selectedIndex, 0f)
        }
        fromView = null
        targetView = null
        targetPage = null
        target = null
    }
}
