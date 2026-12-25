package com.cyl.tabbar

import android.content.Context
import android.content.pm.ApplicationInfo
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.fragment.app.Fragment
import androidx.fragment.app.FragmentActivity
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ActivityController
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * [EN] The sheet of the library "More" and its long-press card (docs/More-Sheet.md).
 * [CN] 库的「更多」面板及其长按卡片（docs/More-Sheet.md）。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLMoreSheetTest {

    private val hosts = ArrayList<ActivityController<out FragmentActivity>>()

    @After
    fun destroyActivities() {
        hosts.forEach { it.pause().stop().destroy() }
        hosts.clear()
    }

    class Page : Fragment()

    private val context = "more-sheet"
    private val names = listOf("Tab A", "Tab B", "Tab C", "Tab D", "Tab E", "Tab F")
    private lateinit var activity: FragmentActivity
    private val calls = mutableListOf<String>()

    @Before
    fun setUp() {
        activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().also { hosts += it }.get()
        activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE).edit().clear().commit()
        CYLPlusButton.registerPlusButton(CYLPlusSymmetrySupport.GridProvider(context, CYLPlusButton.INDEX_NOT_SET, null, true))
    }

    @After
    fun tearDown() = CYLPlusButton.removePlusButtonForTabBarContext(context)

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    private fun build(identifiers: Boolean = true): CYLTabBarController {
        val attributes = names.map { name ->
            mutableMapOf<String, Any?>(CYLConstants.CYLTabBarItemTitle to name).apply { if (identifiers) put(CYLConstants.CYLTabBarItemIdentifier, name) }
        }
        val controller = CYLTabBarController(activity, names.map { Page() }, attributes, CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        idle()
        controller.delegate = object : CYLTabBarControllerDelegate {
            override fun tabBarController_shouldSelectViewController(tabBarController: CYLTabBarController, viewController: CYLViewController): Boolean {
                calls.add("should")
                return true
            }
            override fun tabBarController_didSelectViewController(tabBarController: CYLTabBarController, viewController: CYLViewController) { calls.add("did") }
            override fun tabBarController_didSelectControl(tabBarController: CYLTabBarController, control: View) { calls.add("control") }
        }
        return controller
    }

    private fun CYLTabBarController.tapMore() {
        cyl_moreButtonTapped(tabBar.cyl_moreButton!!)
        idle()
    }

    private fun find(view: View, description: String): View? =
        if (view.contentDescription?.toString() == description) view
        else (view as? ViewGroup)?.let { group -> (0 until group.childCount).firstNotNullOfOrNull { find(group.getChildAt(it), description) } }

    private fun textViews(view: View): List<TextView> =
        if (view is TextView) listOf(view) else (view as? ViewGroup)?.let { group -> (0 until group.childCount).flatMap { textViews(group.getChildAt(it)) } }.orEmpty()

    /** [EN] A Latin title, the explainer and the "Not in the bar" line of an open sheet, laid out. [CN] 已打开面板中的拉丁文标题、说明与「不在栏中」一行，已布局。 */
    private fun sheetTexts(rightToLeft: Boolean): List<TextView> {
        val controller = build()
        activity.applicationInfo.flags = activity.applicationInfo.flags or ApplicationInfo.FLAG_SUPPORTS_RTL
        if (rightToLeft) controller.tabBar.layoutDirection = View.LAYOUT_DIRECTION_RTL
        controller.tapMore()
        val decor = activity.window.decorView
        decor.measure(View.MeasureSpec.makeMeasureSpec(360, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(800, View.MeasureSpec.EXACTLY))
        decor.layout(0, 0, 360, 800)
        idle()
        val all = textViews(controller.cyl_moreSheet.layerView!!)
        return listOf("Tab E", CYLLocalization.string(activity, R.string.cyl_more_sheet_explainer),
            CYLLocalization.string(activity, R.string.cyl_more_sheet_not_in_bar)).map { wanted -> all.first { it.text.toString() == wanted } }
    }

    @Test
    @GraphicsMode(GraphicsMode.Mode.NATIVE)
    fun inARightToLeftSheetLatinTextsStartAtTheRight() {
        for (view in sheetTexts(rightToLeft = true)) {
            assertEquals(View.LAYOUT_DIRECTION_RTL, view.layoutDirection)
            val line = requireNotNull(view.layout)
            assertEquals("${view.text} ends at the right edge", line.width.toFloat(), line.getLineRight(0), 1f)
        }
    }

    @Test
    @GraphicsMode(GraphicsMode.Mode.NATIVE)
    fun inALeftToRightSheetTextsStartAtTheLeft() {
        for (view in sheetTexts(rightToLeft = false)) {
            assertEquals("${view.text} starts at the left edge", 0f, requireNotNull(view.layout).getLineLeft(0), 1f)
        }
    }

    @Test
    fun aTapOnMoreOpensOneSheetAndSelectsAndReportsNothing() {
        val controller = build()
        controller.tapMore()
        val layer = controller.cyl_moreSheet.layerView!!
        controller.tapMore()
        assertTrue("the same sheet", layer === controller.cyl_moreSheet.layerView)
        controller.cyl_moreSheet.dismiss()
        assertFalse(controller.cyl_moreSheet.isShowing)
        assertEquals(0, controller.selectedIndex)
        assertEquals(emptyList<String>(), calls)
    }

    @Test
    fun aChosenRowClosesAndSelectsWithoutDidSelectControl() {
        val controller = build()
        controller.tapMore()
        find(controller.cyl_moreSheet.layerView!!, "Tab E")!!.performClick()
        idle()
        assertFalse(controller.cyl_moreSheet.isShowing)
        assertEquals(4, controller.selectedIndex)
        assertEquals(listOf("should", "did"), calls)
    }

    @Test
    fun aRefusedLoginAsksAndSelectsNothing() {
        val controller = build()
        controller.cyl_loginRequiredTabBarItemIdentifiers = listOf("Tab E")
        var asked = 0
        controller.cyl_presentLoginBlock = { _, _, finish -> asked++; finish(false) }
        controller.tapMore()
        find(controller.cyl_moreSheet.layerView!!, "Tab E")!!.performClick()
        idle()
        assertEquals(1, asked)
        assertFalse(controller.cyl_moreSheet.isShowing)
        assertEquals(0, controller.selectedIndex)
        assertEquals(emptyList<String>(), calls)
    }

    @Test
    fun withoutIdentifiersTheSheetListsTheFoldedTabsOnly() {
        val controller = build(identifiers = false)
        controller.tapMore()
        val layer = controller.cyl_moreSheet.layerView!!
        assertEquals(null, find(layer, "Tab A"))
        assertTrue(find(layer, "Tab D") != null)
    }

    @Test
    fun tabsSetAgainCloseTheSheet() {
        val controller = build()
        controller.tapMore()
        controller.updateTabBarItemAtIndex(0, mapOf(CYLConstants.CYLTabBarItemTitle to "Home"))
        assertFalse(controller.cyl_moreSheet.isShowing)
    }

    private val preferences get() = activity.getSharedPreferences("cyl_tab_order", Context.MODE_PRIVATE)
    private val key = "cyl.tabOrder.CYLTabBarController"

    private fun all(view: View): List<View> = listOf(view) + ((view as? ViewGroup)?.let { group -> (0 until group.childCount).flatMap { all(group.getChildAt(it)) } }.orEmpty())

    /** [EN] The open sheet laid out, and the middle of each grip in it, top to bottom. [CN] 布局后的面板，以及自上而下各拖动手柄的中心。 */
    private fun grips(controller: CYLTabBarController): Pair<View, List<Pair<Float, Float>>> {
        val layer = controller.cyl_moreSheet.layerView!!
        layer.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(1920, View.MeasureSpec.EXACTLY))
        layer.layout(0, 0, 1080, 1920)
        val origin = IntArray(2).also { layer.getLocationInWindow(it) }
        return layer to all(layer).filter { it is android.widget.TextView && it.text.toString() == "\u2261" }.map { grip ->
            val place = IntArray(2).also { grip.getLocationInWindow(it) }
            (place[0] - origin[0] + grip.width / 2f) to (place[1] - origin[1] + grip.height / 2f)
        }
    }

    private fun touch(layer: View, action: Int, vararg fingers: Triple<Int, Float, Float>) {
        val properties = fingers.map { finger -> android.view.MotionEvent.PointerProperties().apply { id = finger.first; toolType = android.view.MotionEvent.TOOL_TYPE_FINGER } }.toTypedArray()
        val coordinates = fingers.map { finger -> android.view.MotionEvent.PointerCoords().apply { x = finger.second; y = finger.third; pressure = 1f; size = 1f } }.toTypedArray()
        val event = android.view.MotionEvent.obtain(0L, 10L, action, fingers.size, properties, coordinates, 0, 0, 1f, 1f, 0, 0, android.view.InputDevice.SOURCE_TOUCHSCREEN, 0)
        layer.dispatchTouchEvent(event)
        event.recycle()
    }

    @Test
    fun oneFingerDragsARowAndASecondFingerMovesNothing() {
        val controller = build()
        controller.tapMore()
        var (layer, places) = grips(controller)
        val (x, y) = places[3]
        touch(layer, android.view.MotionEvent.ACTION_DOWN, Triple(0, x, y))
        touch(layer, android.view.MotionEvent.ACTION_MOVE, Triple(0, x, y - 120f))
        touch(layer, android.view.MotionEvent.ACTION_UP, Triple(0, x, y - 120f))
        assertTrue("the drag itself saves", preferences.getString(key, null) != null)
        controller.cyl_moreSheet.discard()
        preferences.edit().clear().commit()
        controller.tapMore()
        grips(controller).let { layer = it.first; places = it.second }
        val first = Triple(0, places[0].first, places[0].second)
        val (x2, y2) = places[4]
        val second = 1 shl android.view.MotionEvent.ACTION_POINTER_INDEX_SHIFT
        touch(layer, android.view.MotionEvent.ACTION_DOWN, first)
        touch(layer, android.view.MotionEvent.ACTION_POINTER_DOWN or second, first, Triple(1, x2, y2))
        touch(layer, android.view.MotionEvent.ACTION_MOVE, first, Triple(1, x2, y2 - 120f))
        touch(layer, android.view.MotionEvent.ACTION_POINTER_UP or second, first, Triple(1, x2, y2 - 120f))
        touch(layer, android.view.MotionEvent.ACTION_UP, first)
        assertEquals(null, preferences.getString(key, null))
    }

    @Test
    fun aCancelledDragSavesNothingAndLeavesTheListWhole() {
        val controller = build()
        controller.tapMore()
        val (layer, places) = grips(controller)
        val (x, y) = places[3]
        touch(layer, android.view.MotionEvent.ACTION_DOWN, Triple(0, x, y))
        touch(layer, android.view.MotionEvent.ACTION_MOVE, Triple(0, x, y - 120f))
        touch(layer, android.view.MotionEvent.ACTION_CANCEL, Triple(0, x, y - 120f))
        idle()
        assertEquals(null, preferences.getString(key, null))
        assertEquals(places.size, grips(controller).second.size)
    }

    @Test
    fun aResetAskedWithTheSheetOpenClosesItAndRunsAtOnce() {
        preferences.edit().putString(key, """["Tab A","Tab C","Tab B","Tab D","Tab E","Tab F"]""").commit()
        val controller = build()
        val reports = mutableListOf<List<String>>()
        controller.cyl_didReorderTabsBlock = { _, order -> reports.add(order) }
        controller.tapMore()
        controller.cyl_resetTabOrder()
        assertFalse(controller.cyl_moreSheet.isShowing)
        assertEquals(null, preferences.getString(key, null))
        assertEquals(listOf(names), reports)
        assertEquals(names, controller.tabBarItems.map { it.title })
    }

    @Test
    fun theSheetShowsAnOrderAnotherBarSavedInTheMeantime() {
        val controller = build()
        preferences.edit().putString(key, """["Tab A","Tab C","Tab B","Tab D","Tab E","Tab F"]""").commit()
        controller.tapMore()
        assertEquals(listOf("Tab A", "Tab C", "Tab B"), controller.tabBarItems.map { it.title }.take(3))
    }

    @Test
    fun aRowIsAButtonAndTheCurrentTabsRowIsSelected() {
        val controller = build()
        controller.selectedIndex = 4
        controller.tapMore()
        val layer = controller.cyl_moreSheet.layerView!!
        val current = find(layer, "Tab E")!!
        assertTrue(current.isSelected)
        assertFalse(find(layer, "Tab B")!!.isSelected)
        assertEquals(android.widget.Button::class.java.name, current.createAccessibilityNodeInfo().className)
    }

    private fun actions(controller: CYLTabBarController, row: String): List<String> =
        find(controller.cyl_moreSheet.layerView!!, row)!!.createAccessibilityNodeInfo().actionList.mapNotNull { it.label?.toString() }

    @Test
    fun aRowOffersOnlyTheStepsThatMoveIt() {
        val controller = build()
        controller.tapMore()
        assertEquals("pinned", emptyList<String>(), actions(controller, "Tab A, Pinned"))
        assertEquals("the first movable place", listOf("Move down"), actions(controller, "Tab B"))
        assertEquals(listOf("Move up", "Move down"), actions(controller, "Tab C"))
        assertEquals("the last place", listOf("Move up"), actions(controller, "Tab F"))
    }

    @Test
    fun aStepMovesTheTabSavesAndKeepsTheFocusOnIt() {
        shadowOf(activity.getSystemService(android.view.accessibility.AccessibilityManager::class.java)).apply {
            setEnabled(true)
            setTouchExplorationEnabled(true)
        }
        val controller = build()
        controller.tapMore()
        grips(controller)
        assertTrue(find(controller.cyl_moreSheet.layerView!!, "Tab C")!!.performAccessibilityAction(R.id.cyl_more_sheet_move_down, null))
        idle()
        assertEquals("""["Tab A","Tab B","Tab D","Tab C","Tab E","Tab F"]""", preferences.getString(key, null))
        assertTrue(find(controller.cyl_moreSheet.layerView!!, "Tab C")!!.isAccessibilityFocused)
    }

    @Test
    fun aLibraryLanguageChangeClosesTheSheet() {
        val controller = build()
        try {
            controller.tapMore()
            CYLLocalization.language = "fr"
            idle()
            assertFalse(controller.cyl_moreSheet.isShowing)
        } finally {
            CYLLocalization.language = null
        }
    }

    @Test
    fun theSheetIsGivenTheWindowInsets() {
        val controller = build()
        controller.tapMore()
        assertTrue(controller.cyl_moreSheet.hasInsets)
        val layer = controller.cyl_moreSheet.layerView as ViewGroup
        val panel = layer.getChildAt(1) as ViewGroup
        val bars = androidx.core.view.WindowInsetsCompat.Builder()
            .setInsets(androidx.core.view.WindowInsetsCompat.Type.statusBars(), androidx.core.graphics.Insets.of(0, 24, 0, 0))
            .setInsets(androidx.core.view.WindowInsetsCompat.Type.navigationBars(), androidx.core.graphics.Insets.of(0, 0, 0, 48))
            .build()
        androidx.core.view.ViewCompat.dispatchApplyWindowInsets(layer, bars)
        fun lay() {
            layer.measure(View.MeasureSpec.makeMeasureSpec(400, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(800, View.MeasureSpec.EXACTLY))
            layer.layout(0, 0, 400, 800)
        }
        lay()
        assertEquals("the rows end above the navigation bar", 48, panel.paddingBottom)
        // [EN] A drag of the header up: the large height, which ends below the status bar. [CN] 向上拖动标题栏：大高度，止于状态栏之下。
        val header = panel.getChildAt(0)
        fun drag(action: Int, y: Float) = android.view.MotionEvent.obtain(0, 0, action, 10f, y, 0).also { header.dispatchTouchEvent(it); it.recycle() }
        drag(android.view.MotionEvent.ACTION_DOWN, 700f)
        drag(android.view.MotionEvent.ACTION_UP, 100f)
        lay()
        val density = activity.resources.displayMetrics.density
        assertEquals(24 + (8 * density).toInt(), panel.top)
    }

    @Test
    fun moreLooksSelectedWhileItsCardIsOpen() {
        val controller = build()
        val more = controller.tabBar.cyl_moreButton!!
        controller.cyl_moreButtonLongPressed(more)
        idle()
        assertTrue(more.isSelected)
        assertTrue("and the current tab too", controller.tabBar.tabBarButtonArray[0].isSelected)
        controller.cyl_dismissTabCard(animated = false)
        settle()
        assertFalse(more.isSelected)
    }

    @Test
    fun aLongPressOnMoreOpensTheCardAndSelectsNothing() {
        val controller = build()
        controller.cyl_moreButtonLongPressed(controller.tabBar.cyl_moreButton!!)
        idle()
        assertTrue(controller.cyl_isTabCardShowing)
        assertFalse(controller.cyl_moreSheet.isShowing)
        assertEquals(0, controller.selectedIndex)
        controller.tapMore()
        assertFalse("the tap with the card up opens no sheet", controller.cyl_moreSheet.isShowing)
        settle()
        assertFalse("and closes the card", controller.cyl_isTabCardShowing)
    }
}
