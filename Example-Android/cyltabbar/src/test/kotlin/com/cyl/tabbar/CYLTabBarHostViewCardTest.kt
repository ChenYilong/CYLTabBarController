package com.cyl.tabbar

import android.graphics.Bitmap
import android.graphics.drawable.BitmapDrawable
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * [EN] The data of the tab card in the host view of React Native and Flutter (docs/Tab-Card.md, "Item model" and the host section): where the
 *      static rows are read from (the attributes the controller built its tabs from), how a flag is read, what a row needs, the plus button's rows,
 *      what a supplier's empty list means, the literal keys, "More" opening no card, and what the card hides.
 * [CN] React Native 与 Flutter 宿主视图中的 Tab 卡片数据（docs/Tab-Card.md，「Item model」与宿主一节）：静态行从何处读取（控制器创建 Tab 所用的属性）、
 *      标志如何读取、一行需要什么、PlusButton 的行、提供者返回空列表的含义、字面量的键、不打开卡片的「更多」，以及卡片隐藏什么。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTabBarHostViewCardTest {
    private fun hostView(activity: FragmentActivity, extra: View? = null): CYLTabBarHostView {
        val root = FrameLayout(activity)
        activity.setContentView(root)
        val host = CYLTabBarHostView(activity)
        root.addView(host, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 300))
        extra?.let { root.addView(it, FrameLayout.LayoutParams(50, 50)) }
        root.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(2000, View.MeasureSpec.EXACTLY))
        root.layout(0, 0, 1080, 2000)
        return host
    }

    private fun waitForController(host: CYLTabBarHostView): CYLTabBarController {
        repeat(150) {
            shadowOf(Looper.getMainLooper()).idle()
            host.tabBarController?.let { return it }
            Thread.sleep(20)
        }
        throw AssertionError("the tab bar controller was not built")
    }

    private fun tab(title: String, vararg more: Pair<String, Any?>): Map<String, Any?> =
        mapOf(CYLConstants.CYLTabBarItemTitle to title, CYLConstants.CYLTabBarItemIdentifier to title.lowercase()) + more

    private fun plus(activity: FragmentActivity, vararg more: Pair<String, Any?>): Map<String, Any?> = mapOf(
        CYLConstants.CYLTabBarItemTitle to "Menu", CYLConstants.CYLTabBarItemIdentifier to "plus",
        CYLConstants.CYLTabBarItemImage to BitmapDrawable(activity.resources, Bitmap.createBitmap(24, 24, Bitmap.Config.ARGB_8888)),
    ) + more

    private fun rows(vararg entries: Map<String, Any?>) = CYLConstants.CYLTabBarItemLongPressItems to entries.toList()

    private fun entry(identifier: String?, title: String?, vararg more: Pair<String, Any?>): Map<String, Any?> =
        listOfNotNull<Pair<String, Any?>>(identifier?.let { "identifier" to it }, title?.let { "title" to it }).toMap() + more

    private fun configuration(tabs: List<Any?>, plus: Map<String, Any?>?) = buildMap<String, Any?> {
        put(CYLConstants.CYLTabBarControllerTabBarItemsAttributes, tabs)
        if (plus != null) put(CYLConstants.CYLTabBarControllerPlusButton, plus)
    }

    /**
     * [EN] The rows are read from the attributes the controller built its tabs from, so a tab the controller dropped (here one for iOS
     *      only) does not shift the data of the tabs after it.
     * [CN] 各行从控制器创建 Tab 所用的属性中读取，因此被控制器丢弃的 Tab（这里是仅限 iOS 的）不会使其后各 Tab 的数据错位。
     */
    @Test
    fun theRowsAreReadFromTheTabsTheControllerBuilt() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = configuration(
            listOf(
                tab("Skipped", "CYLTabBarItemPlatforms" to listOf("ios"), rows(entry("x", "Wrong item"))),
                tab("Message", rows(entry("a", "Message item"))),
                tab("Me"),
            ),
            plus(activity),
        )
        val controller = waitForController(host)
        assertEquals("the skipped tab is not a tab here", listOf("message", "me"), controller.cyl_tabBarItemIdentifiers)
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertEquals(listOf("Message item"), cardTitles(controller))
    }

    /**
     * [EN] A flag takes the library's usual forms: "false" / 0 / "no" disable a row, 1 / "true" give it a dot.
     * [CN] 标志接受库通常的写法："false" / 0 / "no" 使行不可用，1 / "true" 使其带圆点。
     */
    @Test
    fun theFlagsOfARowTakeTheUsualBooleanForms() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = configuration(
            listOf(
                tab(
                    "Home",
                    rows(
                        entry("a", "Dot", "showsUnreadDot" to 1),
                        entry("b", "Off", "enabled" to "false"),
                        entry("c", "Off too", "enabled" to 0),
                        entry("d", "Dot too", "showsUnreadDot" to "true"),
                        entry("e", "Plain"),
                    ),
                ),
                tab("Message"), tab("Me"),
            ),
            plus(activity),
        )
        val controller = waitForController(host)
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        val rows = cardRows(controller).map { it as CYLTabCardRowView }
        assertEquals(listOf(true, false, false, true, false), rows.map { it.markerView != null })
        assertEquals(listOf(1f, 0.4f, 0.4f, 1f, 1f), rows.map { it.alpha })
    }

    /**
     * [EN] `showsUnreadDot`, kind "create" and `enabled` reach the row; an entry without an identifier or without a title
     *      is dropped.
     * [CN] `showsUnreadDot`、kind "create" 与 `enabled` 会到达行；缺少标识或缺少标题的条目被丢弃。
     */
    @Test
    fun theFieldsOfARowReachItAndAnIncompleteEntryIsDropped() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = configuration(
            listOf(
                tab(
                    "Home",
                    rows(
                        entry("a", "First item", "showsUnreadDot" to true),
                        entry("b", "Second item", "enabled" to false),
                        entry("c", "New item", "kind" to "create"),
                        entry(null, "No identifier"),
                        entry("e", null),
                    ),
                ),
                tab("Message"), tab("Me"),
            ),
            plus(activity),
        )
        val controller = waitForController(host)
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertEquals("two entries are dropped", listOf("First item", "Second item", "New item"), cardTitles(controller))
        val rows = cardRows(controller).map { it as CYLTabCardRowView }
        assertNotNull("a dot", rows[0].markerView)
        assertNull("no dot", rows[1].markerView)
        assertEquals("dimmed", 0.4f, rows[1].alpha, 0.001f)
        assertTrue("the library's create icon", rows[2].iconView!!.drawable is CYLTabCardCreateIcon)
    }

    /**
     * [EN] The key is the literal one of the document, `CYLTabBarItemLongPressItems`; a tab entry with any other key (here
     *      `longPressItems`) opens no card.
     * [CN] 键为文档中的字面量 `CYLTabBarItemLongPressItems`；使用其他键（此处为 `longPressItems`）的 Tab 条目不会打开卡片。
     */
    @Test
    fun theKeysAreTheLiteralsOfTheDocument() = withActivity { activity ->
        assertEquals("CYLTabBarItemLongPressItems", CYLConstants.CYLTabBarItemLongPressItems)
        val host = hostView(activity)
        host.configuration = configuration(listOf(tab("Home", "longPressItems" to listOf(entry("a", "Stray"))), tab("Message"), tab("Me")), plus(activity))
        val controller = waitForController(host)
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertFalse("the stray key is ignored", controller.cyl_isTabCardShowing)
    }

    /**
     * [EN] A supplier that returns an empty list means no card and the static rows are not consulted; one that returns null falls
     *      back to them.
     * [CN] 提供者返回空列表表示没有卡片，也不查看静态行；返回 null 则回退到静态行。
     */
    @Test
    fun anEmptyListOfTheSupplierMeansNoCardAndNullMeansTheStaticRows() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = configuration(listOf(tab("Home", rows(entry("a", "Static item"))), tab("Message"), tab("Me")), plus(activity))
        val controller = waitForController(host)
        host.itemsForLongPressTab = { _, _, _ -> emptyList() }
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertFalse("an empty list: no card", controller.cyl_isTabCardShowing)
        host.itemsForLongPressTab = { _, _, _ -> null }
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertEquals("null: the static rows", listOf("Static item"), cardTitles(controller))
    }

    /**
     * [EN] The plus button's static rows (key `CYLTabBarItemLongPressItems` of `CYLTabBarControllerPlusButton`) open on its long press, which
     *      is reported with index -1 and the plus identifier; a row reports `didSelectLongPressItem` with -1, and the supplier gets -1 too.
     * [CN] PlusButton 的静态行（`CYLTabBarControllerPlusButton` 的 `CYLTabBarItemLongPressItems` 键）在长按时打开，长按以下标 -1 与 PlusButton 的标识报告；
     *      选中一行报告 `didSelectLongPressItem`（下标 -1），提供者收到的下标同样是 -1。
     */
    @Test
    fun thePlusButtonHasStaticRowsAndTheHostReportsItsLongPressWithIndexMinusOne() = withActivity { activity ->
        val host = hostView(activity)
        val reported = ArrayList<Triple<Int, String, String>>()
        val chosen = ArrayList<List<Any>>()
        host.didLongPressTab = { index, identifier, title -> reported += Triple(index, identifier, title) }
        host.didSelectLongPressItem = { index, identifier, item, title -> chosen += listOf(index, identifier, item, title) }
        host.configuration = configuration(listOf(tab("Home"), tab("Message"), tab("Me")), plus(activity, rows(entry("p1", "Plus first"), entry("p2", "Plus second"))))
        val controller = waitForController(host)
        val plusButton = controller.tabBar.plusButton!!
        controller.cyl_plusButtonLongPressed(plusButton)
        settle()
        assertEquals(listOf(Triple(-1, "plus", "Menu")), reported)
        assertEquals(listOf("Plus first", "Plus second"), cardTitles(controller))
        cardRows(controller)[1].performClick()
        settle()
        assertEquals(listOf(listOf<Any>(-1, "plus", "p2", "Menu")), chosen)
        val asked = ArrayList<Triple<Int, String, String>>()
        host.itemsForLongPressTab = { index, identifier, title -> asked += Triple(index, identifier, title); listOf(CYLTabCardItem("own", "Own item")) }
        controller.cyl_plusButtonLongPressed(plusButton)
        settle()
        assertEquals(listOf(Triple(-1, "plus", "Menu")), asked)
        assertEquals(listOf("Own item"), cardTitles(controller))
    }

    /**
     * [EN] A tap on the "More" of a host bar without a plus button opens no card: "More" is selected, as in the previous release.
     * [CN] 点击没有 PlusButton 的宿主栏的「更多」不打开卡片：「更多」被选中，与上一个版本相同。
     */
    @Test
    fun moreOpensNoCardInAHostWhateverTheBar() = withActivity { activity ->
        val host = hostView(activity)
        val events = ArrayList<Int>()
        host.didSelectTab = { index, _ -> events += index }
        host.configuration = configuration((0 until 7).map { tab("Tab$it") }, null)
        val controller = waitForController(host)
        val more = controller.tabBar.cyl_moreButton
        assertNotNull("seven tabs without a plus button fold", more)
        more!!.performClick()
        settle()
        assertFalse("no card", controller.cyl_isTabCardShowing)
        assertTrue(events.isEmpty())
        assertTrue(controller.cyl_isMoreSelected)
    }

    /**
     * [EN] A host with no rows for the plus button (no supplier, no static rows) keeps the tap of the plus button: a press longer than the long
     *      press duration, lifted, still reports `didTapPlusButton` once, and no card opens.
     * [CN] 没有 PlusButton 的行（没有提供方法，也没有静态行）的宿主保持 PlusButton 的点击：按住超过长按时长再抬起，仍然报告一次 `didTapPlusButton`，
     *      不打开卡片。
     */
    @Test
    fun aHostWithNoRowsForThePlusButtonStillTapsItAfterALongHold() = withActivity { activity ->
        val host = hostView(activity)
        var taps = 0
        host.didTapPlusButton = { taps++ }
        host.configuration = configuration(listOf(tab("Home"), tab("Message"), tab("Me")), plus(activity))
        val controller = waitForController(host)
        val plusButton = controller.tabBar.plusButton!!
        touch(plusButton, android.view.MotionEvent.ACTION_DOWN)
        idleFor(700)
        touch(plusButton, android.view.MotionEvent.ACTION_UP)
        settle()
        assertFalse("no rows: no card", controller.cyl_isTabCardShowing)
        assertEquals("the lift is the tap of the plus button", 1, taps)
    }

    /**
     * [EN] With static rows for the plus button the same hold opens the card and its lift taps nothing.
     * [CN] PlusButton 有静态行时，同样的按住会打开卡片，其抬起不点击任何东西。
     */
    @Test
    fun aHostWithStaticRowsForThePlusButtonSwallowsTheLift() = withActivity { activity ->
        val host = hostView(activity)
        var taps = 0
        host.didTapPlusButton = { taps++ }
        host.configuration = configuration(listOf(tab("Home"), tab("Message"), tab("Me")), plus(activity, rows(entry("p1", "Plus first"))))
        val controller = waitForController(host)
        val plusButton = controller.tabBar.plusButton!!
        touch(plusButton, android.view.MotionEvent.ACTION_DOWN)
        idleFor(700)
        assertTrue("the static rows open the card", controller.cyl_isTabCardShowing)
        touch(plusButton, android.view.MotionEvent.ACTION_UP)
        settle()
        assertEquals("the lift taps nothing", 0, taps)
    }

    /**
     * [EN] The host sets the controller's rows block only while it can give rows: with no static rows it follows the app's supplier, and the
     *      plus button keeps its tap once the supplier is gone.
     * [CN] 宿主只有在能给出各行时才设置控制器的 rows block：没有静态行时它跟随 App 的提供方法，提供方法取走后 PlusButton 保持点击。
     */
    @Test
    fun theRowsBlockOfTheHostFollowsTheSupplierWhenThereAreNoStaticRows() = withActivity { activity ->
        val host = hostView(activity)
        var taps = 0
        host.didTapPlusButton = { taps++ }
        host.configuration = configuration(listOf(tab("Home"), tab("Message"), tab("Me")), plus(activity))
        val controller = waitForController(host)
        assertNull("no rows to give: no rows block", controller.cyl_itemsForLongPressControlBlock)
        host.itemsForLongPressTab = { _, _, _ -> null }
        assertNotNull("a supplier: the block is set", controller.cyl_itemsForLongPressControlBlock)
        host.itemsForLongPressTab = null
        assertNull("the supplier is gone: so is the block", controller.cyl_itemsForLongPressControlBlock)
        val plusButton = controller.tabBar.plusButton!!
        touch(plusButton, android.view.MotionEvent.ACTION_DOWN)
        idleFor(700)
        touch(plusButton, android.view.MotionEvent.ACTION_UP)
        settle()
        assertEquals("and the plus button taps again", 1, taps)
    }

    /**
     * [EN] The static rows of a routed file stay when the app sets its supplier and takes it away again.
     * [CN] App 设置提供方法后又取走，路由文件中的静态行仍然保留。
     */
    @Test
    fun theStaticRowsOfARoutedFileOutliveTheSupplier() = withActivity { activity ->
        val name = "cyl-rows-" + java.util.UUID.randomUUID() + ".json"
        val file = java.io.File(activity.cacheDir, name)
        file.writeText(
            """{"CYLTabBarControllerTabBarItemsAttributes": [{"CYLTabBarItemIdentifier": "home", "CYLTabBarItemTitle": "Home"},
            {"CYLTabBarItemIdentifier": "message", "CYLTabBarItemTitle": "Message"}, {"CYLTabBarItemIdentifier": "me", "CYLTabBarItemTitle": "Me"}],
            "CYLTabBarControllerPlusButton": {"CYLTabBarItemIdentifier": "plus", "CYLTabBarItemTitle": "Menu",
            "CYLTabBarItemLongPressItems": [{"identifier": "p1", "title": "Plus first"}]}}""",
        )
        val host = hostView(activity)
        host.configuration = mapOf(CYLConstants.CYLTabBarControllerConfigurationRoute to "sandbox:Caches/$name")
        val controller = waitForController(host)
        assertNotNull(controller.cyl_itemsForLongPressControlBlock)
        host.itemsForLongPressTab = { _, _, _ -> null }
        host.itemsForLongPressTab = null
        assertNotNull("the file's rows are still there", controller.cyl_itemsForLongPressControlBlock)
        file.delete()
        Unit
    }

    /**
     * [EN] The host reports the title the plus button shows, translated, not the key in the configuration.
     * [CN] 宿主上报 PlusButton 显示的（已翻译的）标题，而不是配置中的键。
     */
    @Test
    fun theHostReportsTheTranslatedTitleOfThePlusButton() = withActivity("en") { activity ->
        val folder = "cyl-titles-" + java.util.UUID.randomUUID()
        java.io.File(activity.cacheDir, "$folder/en.lproj").apply { mkdirs() }.resolve("Localizable.strings").writeText("\"tab.publish\" = \"Publish\";")
        val host = hostView(activity)
        val titles = ArrayList<String>()
        host.didLongPressTab = { _, _, title -> titles.add(title) }
        host.didSelectLongPressItem = { _, _, _, title -> titles.add(title) }
        host.configuration = configuration(
            listOf(tab("Home"), tab("Message"), tab("Me")),
            plus(activity, CYLConstants.CYLTabBarItemTitle to "tab.publish", rows(entry("p1", "Plus first"))),
        ) + (CYLConstants.CYLTabBarControllerLocalization to mapOf(CYLConstants.CYLTabBarLocalizationPath to "sandbox:Caches/$folder"))
        val controller = waitForController(host)
        val plusButton = controller.tabBar.plusButton!!
        assertEquals("Publish", plusButton.cyl_title)
        touch(plusButton, android.view.MotionEvent.ACTION_DOWN)
        idleFor(700)
        touch(plusButton, android.view.MotionEvent.ACTION_UP)
        settle()
        cardRows(controller)[0].performClick()
        settle()
        assertEquals(listOf("Publish", "Publish"), titles)
        java.io.File(activity.cacheDir, folder).deleteRecursively()
        Unit
    }

    /**
     * [EN] A badge colour the app removed does not come back on the buttons a rebuild makes. [CN] App 移除的角标颜色不会在重建出的按钮上保留。
     */
    @Test
    fun aBadgeColourTheAppRemovedStaysRemovedOnARebuiltButton() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = configuration(listOf(tab("Home"), tab("Message"), tab("Me")), null)
        val controller = waitForController(host)
        settle()
        fun button() = controller.tabBar.tabBarButtonArray[0]
        host.badgeAttributes = listOf(mapOf("value" to "5"))
        settle()
        val own = button().cylBadgeState.backgroundColor
        host.badgeAttributes = listOf(mapOf("value" to "", "color" to "#00AA00"))
        settle()
        val before = button()
        controller.tabBar.cyl_reloadTabButtons()
        settle()
        assertNotSame(before, button())
        host.badgeAttributes = listOf(mapOf("value" to "5"))
        settle()
        assertEquals(own, button().cylBadgeState.backgroundColor)
    }

    /**
     * [EN] A colour set on a tab that shows no badge survives a rebuild of the buttons. [CN] 在没有显示角标的 Tab 上设置的颜色，在重建按钮后保留。
     */
    @Test
    fun aColourSetOnAHiddenBadgeSurvivesARebuild() = withActivity { activity ->
        val host = hostView(activity)
        host.configuration = configuration(listOf(tab("Home"), tab("Message"), tab("Me")), null)
        val controller = waitForController(host)
        settle()
        fun colour(index: Int) = controller.tabBar.tabBarButtonArray[index].cylBadgeState.backgroundColor
        host.badgeAttributes = listOf(null, mapOf("color" to "#00AA00"), null)
        settle()
        assertEquals(0xFF00AA00.toInt(), colour(1))
        controller.tabBar.cyl_reloadTabButtons()
        settle()
        assertEquals("the colour of the hidden badge", 0xFF00AA00.toInt(), colour(1))
    }

    /**
     * [EN] A colour the app removes falls back to the tab's configured colour, then the badge's default, never the skin's, also on a rebuilt button.
     * [CN] App 移除颜色后回到 Tab 的配置颜色，其次是角标默认颜色，从不使用皮肤的颜色，重建的按钮上也一样。
     */
    @Test
    fun aRemovedBadgeColourFallsBackToTheConfigurationThenTheDefault() = withActivity { activity ->
        val host = hostView(activity)
        val configured = CYLConstants.CYLTabBarItemBadgeAttributes to mapOf("color" to "#FF0000")
        host.configuration = configuration(listOf(tab("Home"), tab("Message", configured), tab("Me")), null)
        val controller = waitForController(host)
        settle()
        fun colour(index: Int) = controller.tabBar.tabBarButtonArray[index].cylBadgeState.backgroundColor
        val default = colour(0)
        fun badges(value: String, colour: String?) {
            val style = listOfNotNull("value" to value, colour?.let { "color" to it }).toMap()
            host.badgeAttributes = listOf(style, style)
            settle()
        }
        controller.cyl_applyTabBarTheme(object : CYLTabBarTheme, CYLThemeValueProviding {
            override fun cyl_themeValueForName(name: String, context: android.content.Context): Any? =
                if (name == CYLConstants.CYLTabBarItemBadgeBackgroundColor) "#0000FF" else null
        })
        settle()
        for (rebuild in listOf(false, true)) {
            badges("5", "#00AA00")
            assertEquals(0xFF00AA00.toInt(), colour(0))
            if (rebuild) {
                val before = controller.tabBar.tabBarButtonArray[0]
                controller.tabBar.cyl_reloadTabButtons()
                settle()
                assertNotSame(before, controller.tabBar.tabBarButtonArray[0])
            }
            badges("6", null)
            assertEquals("the default, not the skin's", default, colour(0))
            assertEquals("the tab's own", 0xFFFF0000.toInt(), colour(1))
        }
    }

    /**
     * [EN] The plus button goes back to its own configured colour, never the skin's. [CN] PlusButton 回到自身配置的颜色，从不使用皮肤的颜色。
     */
    @Test
    fun aRemovedPlusButtonBadgeColourFallsBackToItsConfiguration() = withActivity { activity ->
        val host = hostView(activity)
        val configured = CYLConstants.CYLTabBarItemBadgeAttributes to mapOf("color" to "#FF00FF")
        host.configuration = configuration(listOf(tab("Home"), tab("Message")), plus(activity, configured))
        val controller = waitForController(host)
        settle()
        controller.cyl_applyTabBarTheme(object : CYLTabBarTheme, CYLThemeValueProviding {
            override fun cyl_themeValueForName(name: String, context: android.content.Context): Any? =
                if (name == CYLConstants.CYLTabBarItemBadgeBackgroundColor) "#0000FF" else null
        })
        settle()
        fun colour() = controller.tabBar.plusButton!!.cylBadgeState.backgroundColor
        host.plusButtonBadgeAttributes = mapOf("value" to "5", "color" to "#00AA00")
        settle()
        assertEquals(0xFF00AA00.toInt(), colour())
        host.plusButtonBadgeAttributes = mapOf("value" to "6")
        settle()
        assertEquals(0xFFFF00FF.toInt(), colour())
    }

    /**
     * [EN] While the card is open, everything of the window is out of the screen reader's reach, a view beside the host too.
     * [CN] 卡片打开期间，窗口中的一切都不在读屏的范围内，与宿主并列的视图也是。
     */
    @Test
    fun theCardHidesTheViewsBesideTheHostToo() = withActivity { activity ->
        val beside = View(activity)
        val host = hostView(activity, beside)
        host.configuration = configuration(listOf(tab("Home"), tab("Message"), tab("Me")), plus(activity))
        val controller = waitForController(host)
        fun hidden(view: View): Boolean {
            var parent = view.parent
            while (parent is View) {
                if (parent.importantForAccessibility == View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS) return true
                parent = parent.parent
            }
            return false
        }
        assertFalse(hidden(beside))
        host.itemsForLongPressTab = { _, _, _ -> listOf(CYLTabCardItem("first", "First item")) }
        controller.cyl_tabButtonLongPressed(controller.tabBar.tabBarButtonArray[0])
        settle()
        assertTrue(controller.cyl_isTabCardShowing)
        assertTrue("a view beside the host is hidden", hidden(beside))
        assertTrue("and the host", hidden(host))
        controller.cyl_dismissTabCard(animated = false)
        assertFalse("everything is given back", hidden(beside))
    }
}
