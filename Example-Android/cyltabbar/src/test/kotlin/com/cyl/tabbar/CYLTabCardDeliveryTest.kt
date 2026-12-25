package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import androidx.core.view.ViewCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

/**
 * [EN] The delivery and the details of the tab card (docs/Tab-Card.md): a choice is delivered once and
 *      after the card is gone, nothing opens late, the title size, the haptic, a long press on "More" and on the plus button, the motion
 *      numbers, the accessibility of a row, the stacking of the layers, "More" matched by identity, the drawing of
 *      the dot, the check mark and the create icon, the ellipsis, and the listeners that are registered and unregistered together.
 * [CN] Tab 卡片的送达与细节（docs/Tab-Card.md）：选择只送达一次且在卡片消失之后、不会迟开、标题字号、触觉反馈、
 *      长按「更多」与 PlusButton、动画数值、行的无障碍、各层的叠放顺序、按身份匹配「更多」、圆点/对勾/创建图标的绘制、省略号、
 *      一起注册与注销的监听。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabCardDeliveryTest {
    private val support = CYLPlusSymmetrySupport

    /**
     * [EN] Opens the card of a long press on tab `tab` with the rows of [items], without waiting for its fade.
     * [CN] 长按第 `tab` 个 Tab，以 [items] 的各行打开卡片，不等待其淡入。
     */
    private fun pressTab(controller: CYLTabBarController, tab: Int = 1) {
        controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[tab])
    }

    private fun open(activity: FragmentActivity, n: Int = 5) = support.build(activity, n, plusPage = false, unlimited = false, symmetric = null)

    private fun layoutDecor(activity: FragmentActivity, width: Int = 320, height: Int = 470) {
        val decor = activity.window.decorView
        decor.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY))
        decor.layout(0, 0, width, height)
    }

    private fun touch(view: View, action: Int) =
        SystemClock.uptimeMillis().let { time -> MotionEvent.obtain(time, time, action, 5f, 5f, 0).also { view.dispatchTouchEvent(it); it.recycle() } }

    private fun longPress(view: View) {
        touch(view, MotionEvent.ACTION_DOWN)
        shadowOf(android.os.Looper.getMainLooper()).idleFor(Duration.ofMillis(700))
        touch(view, MotionEvent.ACTION_UP)
        settle()
    }

    private fun items(onAction: (String) -> Unit = {}) = listOf(
        CYLTabCardItem("first", "First item", android.graphics.drawable.ColorDrawable(Color.GRAY), showsUnreadDot = true, action = { onAction("first") }),
        CYLTabCardItem("second", "Second item", android.graphics.drawable.ColorDrawable(Color.GRAY), action = { onAction("second") }),
        CYLTabCardItem("new", "New item", kind = CYLEnums.CYLTabCardItemKind.Create, action = { onAction("new") }),
    )

    private fun render(view: View): Bitmap =
        Bitmap.createBitmap(maxOf(view.width, 1), maxOf(view.height, 1), Bitmap.Config.ARGB_8888).also { view.draw(Canvas(it)) }

    // MARK: - 1 Act after the card is gone 卡片消失之后才执行

    /**
     * [EN] Opens a long press card on the real bar, chooses the first row and then lets `interrupt` happen in the middle of the fade; returns
     *      what the actions saw: the title and whether the card's view was already gone from the window when the action ran.
     * [CN] 在真实 TabBar 上打开长按卡片，选择第一行，并在淡出中途执行 `interrupt`；返回各 action 看到的情况：标题，以及 action 运行时卡片的视图是否已离开窗口。
     */
    private fun chooseThenInterrupt(interrupt: (FragmentActivity, CYLTabBarController) -> Unit): List<Pair<String, Boolean>> = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            val ran = ArrayList<Pair<String, Boolean>>()
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items { ran += it to (controller.cyl_card.cardView == null) } }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            layoutDecor(activity)
            cardRows(controller)[0].performClick()
            assertTrue("the action waits for the fade", ran.isEmpty())
            interrupt(activity, controller)
            settle()
            ran
        } finally {
            built.close()
        }
    }

    @Test
    fun aChoiceIsDeliveredOnceAndOnlyWhenTheCardIsGone() {
        assertEquals(listOf("first" to true), chooseThenInterrupt { _, _ -> })
    }

    @Test
    fun aSecondRowTheVeilOrAnotherTapDuringTheFadeAreIgnored() {
        assertEquals("a second row", listOf("first" to true), chooseThenInterrupt { _, controller -> cardRows(controller)[1].performClick() })
        assertEquals("the veil", listOf("first" to true), chooseThenInterrupt { _, controller -> touch(controller.cyl_card.veilView!!, MotionEvent.ACTION_UP) })
        assertEquals("the same row again", listOf("first" to true), chooseThenInterrupt { _, controller -> cardRows(controller)[0].performClick() })
    }

    @Test
    fun aChoiceAlreadyMadeIsStillDeliveredOnceWhenADetachOrAResizeArrivesMidFade() {
        assertEquals("a detach", listOf("first" to true), chooseThenInterrupt { _, controller -> controller.cyl_dismissTabCard(animated = false) })
        assertEquals("a resize", listOf("first" to true), chooseThenInterrupt { activity, _ -> layoutDecor(activity, 470, 320) })
        assertEquals("an animated close", listOf("first" to true), chooseThenInterrupt { _, controller -> controller.cyl_dismissTabCard(animated = true) })
    }

    @Test
    fun aCardClosedWithoutAChoiceDeliversNothing() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            val ran = ArrayList<String>()
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items { ran += it } }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            touch(controller.cyl_card.veilView!!, MotionEvent.ACTION_UP)
            controller.cyl_dismissTabCard(animated = false)
            settle()
            assertTrue(ran.isEmpty())
            assertNull(controller.cyl_card.cardView)
        } finally {
            built.close()
        }
    }

    // MARK: - 2 Nothing opens late 不会迟开

    @Test
    fun nothingOpensLateOnACardThatWasClosedBeforeItsPostedStepRan() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            pressTab(controller)
            val card = controller.cyl_card.cardView!!
            controller.cyl_dismissTabCard(animated = false)
            settle()
            assertEquals("the opening step did not touch the closed card: it keeps the closed look it was made with", 0f, card.alpha, 0.001f)
            assertTrue("and set no opening animation on it", card.animate().duration != 200L)
            assertFalse(card.isAttachedToWindow)
            assertFalse(controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    @Test
    fun aChangeOfTheTabsOrAHiddenBarClosesAnOpenCard() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            fun openCard() {
                controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
                settle()
                assertTrue(controller.cyl_isTabCardShowing)
            }
            openCard()
            controller.updateTabBarItemAtIndex(1, mapOf(CYLConstants.CYLTabBarItemTitle to "Changed"))
            idle()
            assertFalse("the long-pressed tab's item changed", controller.cyl_isTabCardShowing)
            openCard()
            controller.tabBarHidden = true
            assertFalse("the bar is hidden", controller.cyl_isTabCardShowing)
            controller.tabBarHidden = false
            openCard()
            controller.selectedIndex = 2
            assertTrue("a programmatic selection does not close it", controller.cyl_isTabCardShowing)
            controller.cyl_dismissTabCard(animated = false)
            openCard()
            controller.cyl_showsAllTabs = true
            idle()
            assertFalse("the tab set of the bar changed without a reload", controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }

    // MARK: - 3 Title size 标题字号

    @Test
    fun theTitleIsTwentyTwoSpAndKeepsOneLineWithAnEllipsis() = withActivity { activity ->
        val built = open(activity, n = 4)
        try {
            val controller = built.controller
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> listOf(CYLTabCardItem("long", "A very long title that cannot fit in one line of the card, so it ends with an ellipsis")) }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[1])
            settle()
            layoutDecor(activity)
            val title = (cardRows(controller)[0] as CYLTabCardRowView).titleView
            assertEquals("22 sp at the default size", 22f, title.textSize, 0.05f)
            assertEquals(1, title.maxLines)
            assertEquals(android.text.TextUtils.TruncateAt.END, title.ellipsize)
            assertTrue("the title is cut with an ellipsis", title.layout.getEllipsisCount(0) > 0)
        } finally {
            built.close()
        }
    }

    // MARK: - 5 Haptic 触觉反馈

    @Test
    fun theOpeningHapticPlaysOnlyWhenTheAppTurnedItOnAndACardActuallyShows() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            val played = ArrayList<Int>()
            controller.cyl_cardHaptic = { _, type -> played += type }
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            val first = controller.tabBar.tabBarButtonArray[0]
            controller.cyl_tabButtonHapticFeedbackEnabled = false
            controller.cyl_tabButtonLongPressed(first)
            settle()
            assertTrue("the card shows", controller.cyl_isTabCardShowing)
            assertTrue("the app did not turn the library's haptics on", played.isEmpty())
            controller.cyl_dismissTabCard(animated = false)
            controller.cyl_tabButtonHapticFeedbackEnabled = true
            controller.cyl_tabButtonLongPressed(first)
            settle()
            assertEquals("the light style is a key tap, as for the tab taps", listOf(HapticFeedbackConstants.KEYBOARD_TAP), played)
            controller.cyl_dismissTabCard(animated = false)
            controller.cyl_tabButtonLongPressed(first)
            settle()
            assertEquals("a second card: the same type", listOf(HapticFeedbackConstants.KEYBOARD_TAP, HapticFeedbackConstants.KEYBOARD_TAP), played)
            controller.cyl_dismissTabCard(animated = false)
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> emptyList() }
            controller.cyl_tabButtonLongPressed(first)
            assertEquals("an empty list: no card, no haptic", 2, played.size)
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            first.translationY = -2000f
            controller.cyl_tabButtonLongPressed(first)
            assertFalse("no room: no card", controller.cyl_isTabCardShowing)
            assertEquals("and no haptic", 2, played.size)
        } finally {
            built.close()
        }
    }

    // MARK: - 6 Long press on More and on the plus button 长按「更多」与 PlusButton

    /**
     * [EN] A long press on More fires the callbacks with the More control, opens the card of the folded tabs, and its lift does not tap More.
     * [CN] 长按「更多」以「更多」控件触发回调，打开折叠 Tab 的卡片，其抬起不会点击「更多」。
     */
    @Test
    fun aLongPressOnMoreFiresTheCallbacksWithTheMoreControlOpensTheCardAndItsLiftIsNoTap() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            val heard = ArrayList<Any>()
            var asked = 0
            val more = controller.tabBar.cyl_moreButton!!
            controller.cyl_didLongPressControlBlock = { _, control -> heard += control }
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> asked++; items() }
            controller.delegate = object : CYLTabBarControllerDelegate {
                override fun tabBarController_didLongPressControl(tabBarController: CYLTabBarController, control: View) { heard += "delegate" }
            }
            longPress(more)
            assertEquals("the callbacks fire, with the More control", listOf<Any>(more, "delegate"), heard)
            assertEquals("its index is -1", -1, more.index)
            assertEquals("no rows are asked for", 0, asked)
            assertTrue("the card of the folded tabs stays after the lift", controller.cyl_isTabCardShowing)
            assertFalse("and the lift is no tap on More", controller.cyl_moreSheet.isShowing || controller.cyl_isMoreSelected)
            assertEquals(0, controller.selectedIndex)
        } finally {
            built.close()
        }
    }

    @Test
    fun aLongPressOnThePlusButtonFiresTheCallbacksAndOpensTheCardOfItsRows() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            val plus = controller.tabBar.plusButton!!
            val heard = ArrayList<Any>()
            var asked: View? = null
            controller.cyl_didLongPressControlBlock = { _, control -> heard += control }
            controller.cyl_itemsForLongPressControlBlock = { _, control -> asked = control; items() }
            longPress(plus)
            assertEquals("the callbacks fire with the plus button as the control", listOf<Any>(plus), heard)
            assertSame("the rows are asked for the plus button", plus, asked)
            assertTrue("the card is open", controller.cyl_isTabCardShowing)
            assertSame("above the plus button", plus, controller.cyl_card.anchorView)
            assertEquals("the lift selected nothing", 0, controller.selectedIndex)
        } finally {
            built.close()
        }
    }

    // MARK: - 8 Motion numbers 动画数值

    @Test
    fun theDurationsAreTwoHundredToOpenAndOneHundredFiftyToClose() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            pressTab(controller)
            settle()
            val card = controller.cyl_card.cardView!!
            val veil = controller.cyl_card.veilView!!
            assertEquals(200L, card.animate().duration)
            assertEquals(200L, veil.animate().duration)
            controller.cyl_dismissTabCard(animated = true)
            assertEquals(150L, card.animate().duration)
            assertEquals(150L, veil.animate().duration)
            settle()
        } finally {
            built.close()
        }
    }

    // MARK: - 9 Accessibility 无障碍

    @Test
    fun aRowIsAButtonAndTheCurrentRowIsSelectedAndChecked() = withActivity { activity ->
        val built = open(activity, n = 6)
        try {
            val controller = built.controller
            showRows(controller, listOf(CYLTabCardRow(CYLTabCardItem("current", "Current"), checked = true), CYLTabCardRow(CYLTabCardItem("other", "Other"))), controller.tabBar.tabBarButtonArray[1])
            settle()
            val rows = cardRows(controller)
            val other = accessibilityInfo(rows[1])
            val currentInfo = accessibilityInfo(rows[0])
            assertEquals("a button", "android.widget.Button", currentInfo.className)
            assertTrue(currentInfo.isSelected && currentInfo.isChecked && currentInfo.isCheckable)
            assertFalse(other.isSelected || other.isChecked)
        } finally {
            built.close()
        }
    }

    // MARK: - 10 Colors, light and dark 颜色（浅色与深色）

    @Test
    fun theCardColorsOfBothModesAreTheDocumentsRoles() {
        val table = listOf(
            "" to listOf(0xFFFFFFFF.toInt(), 0xFF000000.toInt(), 0xFFC6C6C8.toInt(), 0xFFFFFFFF.toInt(), 0xFF616161.toInt(), 0x33787880),
            "night" to listOf(0xFF1C1C1E.toInt(), 0xFFFFFFFF.toInt(), 0xFF38383A.toInt(), 0xFF000000.toInt(), 0xFFA9A9AA.toInt(), 0x5C787880),
        )
        for ((qualifier, expected) in table) withActivity(qualifier) { activity ->
            val built = open(activity)
            try {
                val colors = built.bar.cyl_cardColors()
                assertEquals("surface, text, border, veil base, row icon and pressed row of '$qualifier'", expected, listOf(colors.surface, colors.text, colors.border, colors.page, colors.icon, colors.pressed))
            } finally {
                built.close()
            }
        }
    }

    // MARK: - 11 Pinned numbers and wiring 固定下来的数值与连接

    @Test
    fun theLayerIsAboveTheBarTheVeilIsUnderTheCardAndTheListenersGoTogether() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            val lifecycle = activity.lifecycle as androidx.lifecycle.LifecycleRegistry
            val observers = lifecycle.observerCount
            assertFalse(activity.onBackPressedDispatcher.hasEnabledCallbacks())
            pressTab(controller)
            settle()
            val layer = controller.cyl_card.veilView!!.parent as ViewGroup
            val decor = activity.window.decorView as ViewGroup
            assertSame("the layer is the last child of the window, above the bar", layer, decor.getChildAt(decor.childCount - 1))
            assertTrue("the veil is under the card", layer.indexOfChild(controller.cyl_card.veilView) < layer.indexOfChild(controller.cyl_card.cardView))
            assertTrue("the lifecycle observers are registered (the card's and the Back callback's)", lifecycle.observerCount > observers)
            assertTrue("and the Back callback", activity.onBackPressedDispatcher.hasEnabledCallbacks())
            controller.cyl_dismissTabCard(animated = false)
            assertEquals("both are removed together", observers, lifecycle.observerCount)
            assertFalse(activity.onBackPressedDispatcher.hasEnabledCallbacks())
            // [EN] Gone at once, and out of the window a moment later. [CN] 立即不可见，稍后移出窗口。
            assertEquals(View.GONE, layer.visibility)
            idle()
            assertFalse(layer.isAttachedToWindow)
        } finally {
            built.close()
        }
    }

    @Test
    fun aTabNamedLikeMoreIsATabAndOnlyTheMoreButtonIsMore() = withActivity { activity ->
        val titles = listOf("Tab0", "More", "Tab2", "Tab3", "Tab4")
        val built = support.build(activity, 5, plusPage = false, unlimited = false, symmetric = null, options = CYLPlusSymmetrySupport.Options(customAttributes = titles.map { mapOf(CYLConstants.CYLTabBarItemTitle to it, CYLConstants.CYLTabBarItemIdentifier to it.lowercase()) }))
        try {
            val controller = built.controller
            controller.tabBar.tabBarButtonArray[1].performClick()
            settle()
            assertEquals("the tab named More is selected like any tab", 1, controller.selectedIndex)
            assertFalse("and opens no card", controller.cyl_isTabCardShowing)
            controller.tabBar.cyl_moreButton!!.performClick()
            idle()
            assertTrue("the More button opens the sheet, and no card", controller.cyl_moreSheet.isShowing && !controller.cyl_isTabCardShowing)
            assertFalse("and selects nothing", controller.cyl_isMoreSelected)
        } finally {
            built.close()
        }
    }

    @Test
    fun theDotTheCheckMarkAndTheCreateIconAreDrawnAsTheDocumentSays() = withActivity { activity ->
        val built = open(activity, n = 6)
        try {
            val controller = built.controller
            val accent = built.bar.cyl_cardColors().accent
            controller.cyl_itemsForLongPressControlBlock = { _, _ -> items() }
            controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
            settle()
            layoutDecor(activity)
            val rows = cardRows(controller).map { it as CYLTabCardRowView }
            val dot = render(rows[0].markerView!!)
            assertEquals("the dot is the accent color at its center", accent, dot.getPixel(dot.width / 2, dot.height / 2))
            assertEquals("and round: the corner is empty", 0, Color.alpha(dot.getPixel(0, 0)))
            val create = Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888)
            CYLTabCardCreateIcon(Color.BLACK, Color.WHITE).apply { setBounds(0, 0, 24, 24) }.draw(Canvas(create))
            assertEquals("a black circle", Color.BLACK, create.getPixel(3, 12))
            assertEquals("with a white plus", Color.WHITE, create.getPixel(12, 12))
            assertEquals("and nothing outside", 0, Color.alpha(create.getPixel(0, 0)))
            controller.cyl_dismissTabCard(animated = false)
            showRows(controller, listOf(CYLTabCardRow(CYLTabCardItem("current", "Current"), checked = true)), controller.tabBar.tabBarButtonArray[1])
            settle()
            layoutDecor(activity)
            val ink = built.bar.cyl_cardColors().text
            val check = render((cardRows(controller)[0] as CYLTabCardRowView).markerView!!)
            val inked = (0 until check.height).flatMap { y -> (0 until check.width).map { x -> check.getPixel(x, y) } }.filter { Color.alpha(it) > 200 }
            assertTrue("the check mark has ink", inked.isNotEmpty())
            fun close(a: Int, b: Int) = kotlin.math.abs(a - b) <= 12
            assertTrue("all of it the text color, not the accent", inked.all { close(Color.red(it), Color.red(ink)) && close(Color.green(it), Color.green(ink)) && close(Color.blue(it), Color.blue(ink)) })
        } finally {
            built.close()
        }
    }

    @Test
    fun aCardWithoutRowsDoesNotOpen() = withActivity { activity ->
        val built = open(activity)
        try {
            val controller = built.controller
            layoutDecor(activity)
            val shown = controller.cyl_card.show(emptyList(), controller.tabBar.tabBarButtonArray[0], emptyList(), controller.tabBar.cyl_cardColors(), false, {}, {})
            assertFalse("no rows, no card", shown)
            assertFalse(controller.cyl_isTabCardShowing)
        } finally {
            built.close()
        }
    }
}
