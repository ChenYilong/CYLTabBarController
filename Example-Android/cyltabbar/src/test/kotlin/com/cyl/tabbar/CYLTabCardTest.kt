package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.os.SystemClock
import android.provider.Settings
import android.view.MotionEvent
import android.view.View
import androidx.core.view.ViewCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.GraphicsMode
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.time.Duration

/**
 * [EN] The tab card on the real bar (docs/Tab-Card.md): a long press on a tab opens it (callbacks first, then the items; no items, no card),
 *      "More" opens none (a tap is the library's page, a long press fires the callbacks only), the rows' geometry, the veil, the closes, the
 *      motion and the accessibility.
 * [CN] 真实 TabBar 上的 Tab 卡片（docs/Tab-Card.md）：长按 Tab 打开它（先回调，再 items；没有 items 就没有卡片），「更多」不打开卡片
 *      （点击是库自带的页面，长按只触发回调），各行的几何、蒙层、各种关闭方式、动画与无障碍。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabCardTest {
    private val support = CYLPlusSymmetrySupport

    private fun open(activity: FragmentActivity, n: Int = 5, symmetric: Boolean? = null) = support.build(activity, n, plusPage = false, unlimited = false, symmetric = symmetric)

    private fun layoutDecor(activity: FragmentActivity, width: Int = 320, height: Int = 470) {
        val decor = activity.window.decorView
        decor.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY))
        decor.layout(0, 0, width, height)
    }

    /**
     * [EN] The process-wide animator scale the library reads through `ValueAnimator.areAnimatorsEnabled()` (hidden API, so by reflection).
     * [CN] 库通过 `ValueAnimator.areAnimatorsEnabled()` 读取的进程级动画缩放（隐藏 API，所以用反射）。
     */
    private fun setAnimatorScale(scale: Float) {
        android.animation.ValueAnimator::class.java.getMethod("setDurationScale", Float::class.javaPrimitiveType).invoke(null, scale)
    }

    private fun image() = android.graphics.drawable.ColorDrawable(Color.GRAY)

    private fun threeItems(onAction: (String) -> Unit = {}) = listOf(
        CYLTabCardItem("first", "First item", image(), showsUnreadDot = true, action = { onAction("first") }),
        CYLTabCardItem("second", "Second item", image(), action = { onAction("second") }),
        CYLTabCardItem("new", "New item", kind = CYLEnums.CYLTabCardItemKind.Create, action = { onAction("new") }),
    )

    private fun touch(view: View, action: Int, x: Float = 5f, y: Float = 5f, time: Long = SystemClock.uptimeMillis()) =
        MotionEvent.obtain(time, time, action, x, y, 0).also { view.dispatchTouchEvent(it); it.recycle() }

    /**
     * [EN] Opens the card of a long press on tab `tab` with `items` (the app's rows), as the app does.
     * [CN] 长按第 `tab` 个 Tab，以 `items`（App 提供的各行）打开卡片，与 App 的做法相同。
     */
    private fun openCard(controller: CYLTabBarController, tab: Int = 1, items: List<CYLTabCardItem> = threeItems()) {
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> items }
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[tab])
    }

    // MARK: - More 更多

    /**
     * [EN] A tap on "More" opens no card, however the bar is built: on a symmetric bar with a plus button it is the sheet, which selects
     *      nothing; otherwise the library's page, as before. A card opens only from a long press.
     * [CN] 点击「更多」不会打开卡片，无论 TabBar 如何构成：带 PlusButton 的对称栏上是面板，不选中任何项；否则是库自带的页面，与之前相同。卡片只由长按打开。
     */
    @Test
    fun aTapOnMoreOpensNoCardWhateverTheBar() = withActivity { activity ->
        for (symmetric in listOf(false, true)) {
            val built = support.build(activity, 7, plusPage = false, unlimited = false, symmetric = symmetric)
            try {
                val controller = built.controller
                assertNotNull(controller.tabBar.cyl_moreButton)
                controller.tabBar.cyl_moreButton!!.performClick()
                idle()
                assertFalse("no card, symmetric=$symmetric", controller.cyl_isTabCardShowing)
                assertEquals("the sheet on the symmetric bar, symmetric=$symmetric", symmetric, controller.cyl_moreSheet.isShowing)
                assertEquals("the library's page on the other, symmetric=$symmetric", !symmetric, controller.cyl_isMoreSelected)
                controller.cyl_moreSheet.dismiss()
            } finally {
                built.close()
            }
        }
        val titles = Array(7) { "Tab$it" }
        val plain = CYLTabBarController(activity, titles.map { CYLPlusSymmetrySupport.Page() }, attributes(*titles), CYLEnums.CYLTabBarStyleType.Default, null)
        activity.setContentView(plain.view)
        idle()
        plain.tabBar.cyl_moreButton!!.performClick()
        idle()
        assertFalse("no plus button, no card", plain.cyl_isTabCardShowing)
        assertTrue(plain.cyl_isMoreSelected)
    }

    @Test
    fun theCallbacksFireFirstThenTheItemsAreAsked() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            val order = ArrayList<String>()
            controller.cyl_didLongPressControlBlock = { _, _ -> order += "block" }
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { order += "delegate" }
                override fun tabBarController_itemsForLongPressControl(tabBarController: CYLTabBarController, control: View): List<CYLTabCardItem>? { order += "items"; return threeItems() }
            }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            assertEquals(listOf("block", "delegate", "items"), order)
            assertTrue(controller.cyl_isTabCardShowing)
            assertEquals(listOf("First item", "Second item", "New item"), cardTitles(controller))
            assertSame(controller.tabBar.tabBarButtonArray[1], controller.cyl_card.anchorView)
        } finally {
            built.close()
        }
    }

    @Test
    fun theBlockSuppliesTheItemsToo() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> threeItems() }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
            settle()
            assertTrue(controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    @Test
    fun nothingOrAnEmptyListMeansNoCardAndTheCallbacksStillFire() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            var fired = 0
            controller.cyl_didLongPressControlBlock = { _, _ -> fired++ }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
            settle()
            assertEquals(1, fired)
            assertFalse(controller.cyl_isTabCardShowing)
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> emptyList() }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
            settle()
            assertEquals(2, fired)
            assertFalse(controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    @Test
    fun aSecondLongPressATapOnATabAndTheBackKeyCloseTheCard() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            var asked = 0
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> asked++; threeItems() }
            val button = controller.tabBar.tabBarButtonArray[1]
            controller.cyl_tabButtonLongPressed(button)
            settle()
            assertTrue(controller.cyl_isTabCardShowing)
            controller.cyl_tabButtonLongPressed(button)
            settle()
            assertFalse("a second long press closes it", controller.cyl_isTabCardShowing)
            assertEquals("and does not ask again", 1, asked)

            controller.cyl_tabButtonLongPressed(button)
            settle()
            controller.cyl_tabButtonTapped(controller.tabBar.tabBarButtonArray[2])
            settle()
            assertFalse("a tap on a tab closes it", controller.cyl_isTabCardShowing)
            assertEquals("and goes no further: the tab is not selected", 0, controller.selectedIndex)

            controller.cyl_tabButtonLongPressed(button)
            settle()
            activity.onBackPressedDispatcher.onBackPressed()
            settle()
            assertFalse("Back closes it", controller.cyl_isTabCardShowing)
            assertFalse("and is consumed", activity.isFinishing)
        } finally {
            built.close()
        }
    }

    @Test
    fun aRowsActionRunsAfterTheCardIsGoneAndADisabledRowDoesNothing() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            val ran = ArrayList<Pair<String, Boolean>>()
            controller.cyl_itemsForLongPressControlBlock = { _, _ ->
                listOf(
                    CYLTabCardItem("off", "Off", isEnabled = false, action = { ran += "off" to controller.cyl_isTabCardShowing }),
                    CYLTabCardItem("on", "On", action = { ran += "on" to controller.cyl_isTabCardShowing }),
                )
            }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
            settle()
            val rows = cardRows(controller)
            assertEquals("a disabled row is dimmed", 0.4f, rows[0].alpha, 0.001f)
            rows[0].performClick()
            settle()
            assertTrue("and inert", controller.cyl_isTabCardShowing && ran.isEmpty())
            rows[1].performClick()
            assertTrue("the action waits for the fade", ran.isEmpty())
            settle()
            assertEquals(listOf("on" to false), ran)
        } finally {
            built.close()
        }
    }

    @Test
    fun aLongPressDoesNotSelectTheTabOnLift() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            val heard = ArrayList<String>()
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_didSelectViewController(tabBarController: CYLTabBarController, viewController: Fragment) { heard += "select" }
            }
            for (withItems in listOf(true, false)) {
                controller.cyl_itemsForLongPressControlBlock = if (withItems) ({ _, _ -> threeItems() }) else null
                val button = controller.tabBar.tabBarButtonArray[1]
                touch(button, MotionEvent.ACTION_DOWN)
                shadowOf(android.os.Looper.getMainLooper()).idleFor(Duration.ofMillis(700))
                assertEquals("the card follows the long press only with items", withItems, controller.cyl_isTabCardShowing)
                touch(button, MotionEvent.ACTION_UP)
                settle()
                assertEquals("not selected on lift (with items: $withItems)", 0, controller.selectedIndex)
                assertTrue(heard.isEmpty())
                controller.cyl_dismissTabCard(animated = false)
            }
        } finally {
            built.close()
        }
    }

    /**
     * [EN] A long press on More asks for no rows: it opens the card of the folded tabs.
     * [CN] 长按「更多」不询问各行：打开折叠 Tab 的卡片。
     */
    @Test
    fun aLongPressOnMoreAsksForNoRowsAndOpensTheCardOfTheFoldedTabs() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            var asked = 0
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> asked++; threeItems() }
            val more = controller.tabBar.cyl_moreButton!!
            touch(more, MotionEvent.ACTION_DOWN)
            shadowOf(android.os.Looper.getMainLooper()).idleFor(Duration.ofMillis(700))
            touch(more, MotionEvent.ACTION_UP)
            settle()
            assertEquals(0, asked)
            assertTrue(controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    @Test
    fun theAppGoingToTheBackgroundClosesTheCard() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            openCard(controller)
            settle()
            assertTrue(controller.cyl_isTabCardShowing)
            (activity.lifecycle as androidx.lifecycle.LifecycleRegistry).handleLifecycleEvent(androidx.lifecycle.Lifecycle.Event.ON_STOP)
            settle()
            assertFalse(controller.cyl_isTabCardShowing)
            assertFalse("a close without a choice leaves the looks as before", controller.tabBar.cyl_moreButton!!.isSelected)
            assertTrue(controller.tabBar.tabBarButtonArray[0].isSelected)
        } finally {
            built.close()
        }
    }

    // MARK: - Rows and geometry 行与几何

    @Test
    fun theRowsAreAsTheDocumentSays() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> threeItems() }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            layoutDecor(activity)
            val card = controller.cyl_card.cardView!!
            assertEquals("width = min(300, window - 40)", 280f, card.width.toFloat(), 1f)
            assertEquals("17 + 63.3 x 3", 206.9f, card.height.toFloat(), 1f)
            val rows = cardRows(controller).map { it as CYLTabCardRowView }
            for (row in rows) assertEquals("a row is 63.3 high", 63.3f, row.height.toFloat(), 1f)
            val first = rows[0]
            assertEquals("icon box 24", 24f, first.iconView!!.width.toFloat(), 1f)
            assertEquals("the icon box is 23 from the leading border", 23f, first.iconView!!.left.toFloat(), 1f)
            assertEquals("the title starts 61.5 from the leading border", 61.5f, first.titleView.left.toFloat(), 1f)
            val dot = first.markerView!!
            assertEquals("the dot is 9.6 across", 9.6f, dot.width.toFloat(), 1f)
            assertEquals("centered 32.3 from the trailing border", 32.3f, (first.width - (dot.left + dot.width / 2f)), 1f)
            assertEquals("a row with a dot: the title ends 58 before the trailing border", 58f, (first.width - first.titleView.right).toFloat(), 1f)
            assertEquals("a plain row: 24.5 before it", 24.5f, (rows[1].width - rows[1].titleView.right).toFloat(), 1f)
            assertNull("no dot on a row without a badge", rows[1].markerView)
            assertTrue("a create row has the library's icon", rows[2].iconView!!.drawable is CYLTabCardCreateIcon)
            assertNull("and no dot", rows[2].markerView)
            val content = (card as android.view.ViewGroup).getChildAt(0).let { (it as android.widget.ScrollView).getChildAt(0) as android.widget.LinearLayout }
            assertEquals("no separators", 0, content.showDividers)
            val scroll = (card as android.view.ViewGroup).getChildAt(0) as android.widget.ScrollView
            assertFalse(scroll.isVerticalScrollBarEnabled)
            assertEquals(View.OVER_SCROLL_NEVER, scroll.overScrollMode)
        } finally {
            built.close()
        }
    }

    @Test
    fun aRowWithoutAnImageHasNoIconColumn() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> listOf(CYLTabCardItem("a", "Plain")) }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            layoutDecor(activity)
            val row = cardRows(controller)[0] as CYLTabCardRowView
            assertNull(row.iconView)
            assertEquals("the title starts at the leading padding", 23.6f, row.titleView.left.toFloat(), 1f)
        } finally {
            built.close()
        }
    }

    @Test
    fun theCardHangsTenDpAboveTheControlAndStaysInsideTheMargins() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            val last = controller.tabBar.tabBarButtonArray[3]
            openCard(controller, tab = 3)
            settle()
            layoutDecor(activity)
            val card = controller.cyl_card.cardView!!
            val at = IntArray(2)
            val on = IntArray(2)
            card.getLocationInWindow(at)
            last.getLocationInWindow(on)
            assertEquals("the bottom edge is 10 dp above the control's top", (on[1] - 10).toFloat(), (at[1] + card.height).toFloat(), 1f)
            assertEquals("280 on a 320 dp window", 280f, card.width.toFloat(), 1f)
            assertTrue("20 dp from the left", at[0] >= 19)
            assertTrue("and from the right", at[0] + card.width <= 320 - 19)
            assertEquals("the last tab is the right-most: the card is on the right margin", 300f, (at[0] + card.width).toFloat(), 1f)
        } finally {
            built.close()
        }
    }

    @Test
    fun rightToLeftPutsTheIconAndTheDotOnTheOtherSide() = withActivity { activity ->
        CYLLocalization.language = "ar"
        val built = open(activity)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> threeItems() }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
            settle()
            layoutDecor(activity)
            val row = cardRows(controller)[0] as CYLTabCardRowView
            assertEquals("the icon is at the right", 23f, (row.width - row.iconView!!.right).toFloat(), 1f)
            assertEquals("the dot is at the left", 32.3f, row.markerView!!.let { it.left + it.width / 2f }, 1f)
        } finally {
            CYLLocalization.language = null
            built.close()
        }
    }

    @Test
    fun aRowGrowsWithTheSystemFontScale() {
        fun rowHeight(scale: Float): Int {
            org.robolectric.RuntimeEnvironment.setFontScale(scale)
            return withActivity { activity ->
                val built = open(activity, n = 4)
                try {
                    val controller = built.controller
                    controller.cyl_itemsForLongPressControlBlock = { _, _ -> threeItems() }
                    controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
                    settle()
                    layoutDecor(activity)
                    cardRows(controller)[0].height
                } finally {
                    built.close()
                }
            }
        }
        try {
            val normal = rowHeight(1f)
            val large = rowHeight(3f)
            assertTrue("a font scale of 3 makes the row taller ($normal -> $large)", large > normal)
        } finally {
            org.robolectric.RuntimeEnvironment.setFontScale(1f)
        }
    }

    @Test
    fun aControlAtTheTopOfTheWindowHasNoRoomAndOpensNoCard() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            val top = View(activity)
            (activity.window.decorView as android.view.ViewGroup).addView(top, android.widget.FrameLayout.LayoutParams(100, 56))
            layoutDecor(activity)
            val rows = listOf(CYLTabCardRow(CYLTabCardItem("only", "Only item")))
            assertFalse("no room above the control: no card", controller.cyl_card.show(rows, top, emptyList(), controller.tabBar.cyl_cardColors(), false, {}, {}))
            assertFalse(controller.cyl_card.isShowing)
        } finally {
            built.close()
        }
    }

    // MARK: - Veil 蒙层

    @Test
    fun theVeilIs76PercentOfTheBackgroundCutOutAroundTheBarAndTapsCloseTheCard() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> threeItems() }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            layoutDecor(activity)
            val veil = controller.cyl_card.veilView as CYLTabCard.Veil
            val holes = veil.holeRects()
            assertTrue("the bar is a hole", holes.isNotEmpty())
            val bitmap = Bitmap.createBitmap(veil.width, veil.height, Bitmap.Config.ARGB_8888)
            veil.draw(Canvas(bitmap))
            assertEquals("76 % over the page", 0.76f * 255f, Color.alpha(bitmap.getPixel(2, 2)).toFloat(), 1.5f)
            assertEquals("the page's background color", Color.WHITE, bitmap.getPixel(2, 2) or 0xFF000000.toInt())
            assertEquals("the bar and the plus button are the holes", 2, holes.size)
            val plusHole = holes[1]
            assertEquals("the plus button stays crisp above it too", 0, Color.alpha(bitmap.getPixel(plusHole.centerX(), plusHole.centerY())))
            val bar = holes.first()
            assertEquals("the bar stays crisp above it", 0, Color.alpha(bitmap.getPixel(bar.centerX(), bar.centerY())))
            assertTrue("the veil catches a touch in the bar too", veil.onTouchEvent(MotionEvent.obtain(0, 0, MotionEvent.ACTION_DOWN, bar.centerX().toFloat(), bar.centerY().toFloat(), 0)))
            assertTrue(controller.cyl_isTabCardShowing)
            touch(veil, MotionEvent.ACTION_DOWN, bar.centerX().toFloat(), bar.centerY().toFloat())
            touch(veil, MotionEvent.ACTION_UP, bar.centerX().toFloat(), bar.centerY().toFloat())
            settle()
            assertFalse("a tap on the bar's part of the veil closes the card", controller.cyl_isTabCardShowing)
            assertEquals("and goes no further: nothing is selected", 0, controller.selectedIndex)
        } finally {
            built.close()
        }
    }

    @Test
    fun aResizeAndTheAccessibilityEscapeCloseTheCard() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> threeItems() }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            layoutDecor(activity)
            layoutDecor(activity, 470, 320)
            settle()
            assertFalse("a rotation closes it", controller.cyl_isTabCardShowing)
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            val card = controller.cyl_card.cardView!!
            assertTrue(card.performAccessibilityAction(AccessibilityNodeInfoCompat.ACTION_DISMISS, null))
            settle()
            assertFalse("the escape action closes it", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    // MARK: - Motion and accessibility 动画与无障碍

    @Test
    fun theCardScalesInFromTheCornerNearestTheControlUnlessAnimationsAreOff() {
        for (off in listOf(false, true)) withActivity { activity ->
            Settings.Global.putFloat(activity.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, if (off) 0f else 1f)
            setAnimatorScale(if (off) 0f else 1f)
            val built = open(activity, n = 4)
            try {
                val controller = built.controller
                openCard(controller, tab = 3)
                // [EN] The pivot comes from the layout of the layer: lay the window out first, then read it. The opening step has not run, so the card is still in its closed look. [CN] 支点来自覆盖层的布局：先布局窗口再读取。打开步骤尚未执行，卡片仍是关闭时的外观。
                layoutDecor(activity)
                val card = controller.cyl_card.cardView!!
                assertTrue("the card has its size", card.width > 0 && card.height > 0)
                assertEquals("still closed", 0f, card.alpha, 0.001f)
                if (off) assertEquals("animations off: fade only", 1f, card.scaleX, 0.001f) else assertEquals("0.96 at the start", 0.96f, card.scaleX, 0.001f)
                assertEquals("the pivot is the bottom edge, the side of the control", card.height.toFloat(), card.pivotY, 1f)
                assertEquals("the control is at the right: the right corner", card.width.toFloat(), card.pivotX, 1f)
                settle()
                assertEquals(1f, card.scaleX, 0.001f)
                assertEquals(1f, card.alpha, 0.001f)
            } finally {
                setAnimatorScale(1f)
                built.close()
            }
        }
    }

    @Test
    fun theCardIsAMenuItsRowsAreButtonsAndThePageBehindIsHidden() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> threeItems() }
            fun pageHidden(): Int {
                var view: View = controller.view
                while (view.parent is View && view.parent !== activity.window.decorView) view = view.parent as View
                return view.importantForAccessibility
            }
            val before = pageHidden()
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            val menu = accessibilityInfo(controller.cyl_card.cardView!!)
            assertEquals("Menu", menu.roleDescription)
            val item = accessibilityInfo(cardRows(controller)[0])
            assertNull("a row has no role text of its own: it is a button", item.roleDescription)
            assertEquals("android.widget.Button", item.className)
            assertEquals("the unread dot is announced as a badge is", "First item, New content", cardRows(controller)[0].contentDescription.toString())
            assertEquals("Second item", cardRows(controller)[1].contentDescription.toString())
            assertEquals("the page and the bar are hidden", View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS, pageHidden())
            controller.cyl_dismissTabCard()
            settle()
            assertEquals("the page is back for the screen reader", before, pageHidden())
        } finally {
            built.close()
        }
    }

    // MARK: - Colors 颜色

    @Test
    fun theColorsComeFromTheStyleAndTheModeNotFromConstantsInTheCard() {
        withActivity { activity ->
            val built = open(activity)
            try {
                val colors = built.bar.cyl_cardColors()
                assertEquals(Color.WHITE, colors.surface)
                assertEquals(Color.BLACK, colors.text)
                assertEquals(Color.WHITE, colors.page)
                built.bar.selectedTintColor = 0xFF123456.toInt()
                assertEquals("the dot follows the app's tint", 0xFF123456.toInt(), built.bar.cyl_cardColors().accent)
                built.controller.cyl_tabBarBackgroundColor = 0xFF123456.toInt()
                assertEquals("a skin or the bar's own color does not change the card", Color.WHITE, built.bar.cyl_cardColors().surface)
            } finally {
                built.close()
            }
        }
        withActivity("night") { activity ->
            val built = open(activity)
            try {
                val colors = built.bar.cyl_cardColors()
                assertEquals(0xFF1C1C1E.toInt(), colors.surface)
                assertEquals(Color.BLACK, colors.page)
                assertEquals(Color.WHITE, colors.text)
            } finally {
                built.close()
            }
        }
    }
}
