package com.cyl.tabbar

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * [EN] The geometry of the tab card as a pure function (docs/Tab-Card.md, "Layout"): every case of the `card` table of
 *      docs/PlusButton-Symmetry-Cases.json within 1 dp, and the cases around it: a narrow window, the left-most tab, "More" at the right
 *      edge, the right-to-left mirror, one row as a capsule, and a room smaller than the card.
 * [CN] 卡片几何的纯函数（docs/Tab-Card.md，「Layout」）：docs/PlusButton-Symmetry-Cases.json 中 `card` 表的每个用例（误差 1 dp 内），
 *      以及周边情形：窄窗口、最左侧的 Tab、位于右边缘的「更多」、从右到左的镜像、单行时为胶囊、空间小于卡片。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTabCardLayoutTest {
    private fun card(): JSONObject = cardTable()

    private fun floats(array: JSONArray) = (0 until array.length()).map { array.getDouble(it).toFloat() }

    private fun frameOf(case: JSONObject, rowHeight: Float = CYLTabCardLayout.ROW_PITCH): CYLTabCardLayout.Frame {
        val window = floats(case.getJSONArray("window"))
        val safe = floats(case.getJSONArray("safe"))
        val anchor = floats(case.getJSONArray("anchor"))
        return CYLTabCardLayout.frame(CYLTabCardLayout.Space(window[0], safe[0], safe[1], safe[2]), CYLTabCardLayout.Anchor(anchor[0], anchor[1], anchor[2]), case.getInt("rows"), rowHeight)
    }

    /**
     * [EN] The constants of the table are the constants of the code. [CN] 表中的常量就是代码中的常量。
     */
    @Test
    fun theConstantsOfTheTableAreTheConstantsOfTheCode() {
        val constants = card().getJSONObject("constants")
        assertEquals(constants.getDouble("maxWidth").toFloat(), CYLTabCardLayout.MAX_WIDTH, 0f)
        assertEquals(constants.getDouble("windowInset").toFloat(), CYLTabCardLayout.WINDOW_INSET, 0f)
        assertEquals(constants.getDouble("sideMargin").toFloat(), CYLTabCardLayout.SIDE_MARGIN, 0f)
        assertEquals(constants.getDouble("gap").toFloat(), CYLTabCardLayout.GAP, 0f)
        assertEquals(constants.getDouble("rowPitch").toFloat(), CYLTabCardLayout.ROW_PITCH, 0f)
        assertEquals(constants.getDouble("padding").toFloat(), CYLTabCardLayout.PADDING, 0f)
        assertEquals(constants.getDouble("maxRadius").toFloat(), CYLTabCardLayout.MAX_RADIUS, 0f)
        assertEquals("the radius of circular corners", constants.getDouble("circularRadius").toFloat(), CYLTabCardLayout.CIRCULAR_MAX_RADIUS, 0f)
        assertEquals(constants.getDouble("topMargin").toFloat(), CYLTabCardLayout.TOP_MARGIN, 0f)
    }

    /**
     * [EN] Every case of the shared table: x, y, width, height and radius within 1 dp. [CN] 共享表的每个用例：x、y、宽、高与圆角都在 1 dp 误差内。
     */
    @Test
    fun everyCaseOfTheSharedTableWithinOneDp() {
        val cases = card().getJSONArray("cases")
        assertTrue("the table has its eighteen cases", cases.length() >= 18)
        for (index in 0 until cases.length()) {
            val case = cases.getJSONObject(index)
            val expected = floats(case.getJSONArray("frame"))
            val frame = frameOf(case)
            val name = case.getString("name")
            assertEquals("$name x", expected[0], frame.x, 1f)
            assertEquals("$name y", expected[1], frame.y, 1f)
            assertEquals("$name width", expected[2], frame.width, 1f)
            assertEquals("$name height", expected[3], frame.height, 1f)
            assertEquals("$name radius", case.getDouble("radius").toFloat(), frame.radius, 1f)
            assertEquals("$name radiusCircular", case.getDouble("radiusCircular").toFloat(), frame.circularRadius, 1f)
            assertEquals("$name opens", case.optBoolean("opens", true), frame.opens)
            assertEquals("$name opens exactly when it has a height", frame.height > 0f, frame.opens)
        }
    }

    /**
     * [EN] A right-to-left layout mirrors the anchor on the screen, and the frame mirrors with it. [CN] 从右到左的布局使锚点在屏幕上镜像，框随之镜像。
     */
    @Test
    fun theMirrorOfTheAnchorGivesTheMirrorOfTheFrame() {
        val cases = card().getJSONArray("cases")
        for (index in 0 until cases.length()) {
            val case = cases.getJSONObject(index)
            val window = floats(case.getJSONArray("window"))
            val safe = floats(case.getJSONArray("safe"))
            val anchor = floats(case.getJSONArray("anchor"))
            val rows = case.getInt("rows")
            val frame = CYLTabCardLayout.frame(CYLTabCardLayout.Space(window[0], safe[0], safe[1], safe[2]), CYLTabCardLayout.Anchor(anchor[0], anchor[1], anchor[2]), rows)
            val mirrored = CYLTabCardLayout.frame(CYLTabCardLayout.Space(window[0], safe[1], safe[0], safe[2]), CYLTabCardLayout.Anchor(window[0] - anchor[0] - anchor[2], anchor[1], anchor[2]), rows)
            assertEquals(case.getString("name"), window[0] - frame.x - frame.width, mirrored.x, 0.01f)
            assertEquals(frame.y, mirrored.y, 0f)
            assertEquals(frame.width, mirrored.width, 0f)
            assertEquals(frame.height, mirrored.height, 0f)
        }
    }

    /**
     * [EN] More at the right edge sits on the right margin; the left-most tab on the left margin. [CN] 位于右边缘的「更多」贴右侧边距；最左侧的 Tab 贴左侧边距。
     */
    @Test
    fun theEdgesGetTheMargins() {
        val right = CYLTabCardLayout.frame(CYLTabCardLayout.Space(390f, 0f, 0f, 47f), CYLTabCardLayout.Anchor(312f, 776f, 78f), 2)
        assertEquals(390f - 20f - right.width, right.x, 0.01f)
        val left = CYLTabCardLayout.frame(CYLTabCardLayout.Space(390f, 0f, 0f, 47f), CYLTabCardLayout.Anchor(0f, 776f, 78f), 2)
        assertEquals(20f, left.x, 0.01f)
    }

    /**
     * [EN] Safe-area insets that are not symmetric: each side keeps its own margin (a notch on one side only).
     * [CN] 不对称的安全区：每一侧保留各自的边距（只有一侧有刘海）。
     */
    @Test
    fun anAsymmetricSafeAreaGivesEachSideItsOwnMargin() {
        val right = CYLTabCardLayout.frame(CYLTabCardLayout.Space(600f, 10f, 60f, 47f), CYLTabCardLayout.Anchor(550f, 776f, 50f), 2)
        assertEquals("the right edge is clamped by its own inset: 600 - 60 - 20 - 300", 220f, right.x, 0.01f)
        val left = CYLTabCardLayout.frame(CYLTabCardLayout.Space(600f, 10f, 60f, 47f), CYLTabCardLayout.Anchor(0f, 776f, 50f), 2)
        assertEquals("the left edge is clamped by its own inset: 10 + 20", 30f, left.x, 0.01f)
        assertEquals("the width follows the whole safe width: min(300, 600 - 70 - 40)", 300f, left.width, 0.01f)
    }

    /**
     * [EN] One row is a capsule: the radius is half the height, as long as that is below 40 dp. [CN] 单行为胶囊：只要不超过 40 dp，圆角为高度的一半。
     */
    @Test
    fun oneRowIsACapsule() {
        val short = CYLTabCardLayout.frame(CYLTabCardLayout.Space(390f, 0f, 0f, 47f), CYLTabCardLayout.Anchor(100f, 776f, 80f), 1, rowHeight = 40f)
        assertEquals(short.height / 2, short.radius, 0.001f)
        val normal = CYLTabCardLayout.frame(CYLTabCardLayout.Space(390f, 0f, 0f, 47f), CYLTabCardLayout.Anchor(100f, 776f, 80f), 1)
        assertEquals("continuous corners stop at 40", 40f, normal.radius, 0.001f)
        assertEquals("circular corners stop at 36", 36f, normal.circularRadius, 0.001f)
        assertEquals("a short row: half the height for both", short.height / 2, short.circularRadius, 0.001f)
        assertTrue("80.3 high", normal.height in 80f..80.6f)
    }

    /**
     * [EN] A room smaller than the card: the card takes the room and its rows scroll; no room at all gives an empty card, never a negative one.
     * [CN] 空间小于卡片：卡片取该空间，各行滚动；完全没有空间时为空卡片，绝不为负。
     */
    @Test
    fun aRoomSmallerThanTheCardScrolls() {
        val tight = CYLTabCardLayout.frame(CYLTabCardLayout.Space(390f, 0f, 0f, 47f), CYLTabCardLayout.Anchor(312f, 120f, 78f), 5)
        assertTrue(tight.scrolls)
        assertEquals("room = bottom edge - safe top - 8", 120f - 10f - 47f - 8f, tight.height, 0.01f)
        assertEquals("it still hangs 10 dp above the control", 110f, tight.y + tight.height, 0.01f)
        val none = CYLTabCardLayout.frame(CYLTabCardLayout.Space(390f, 0f, 0f, 47f), CYLTabCardLayout.Anchor(312f, 20f, 78f), 5)
        assertEquals(0f, none.height, 0f)
        assertTrue(none.scrolls)
        val roomy = CYLTabCardLayout.frame(CYLTabCardLayout.Space(390f, 0f, 0f, 47f), CYLTabCardLayout.Anchor(312f, 776f, 78f), 2)
        assertFalse(roomy.scrolls)
    }

    /**
     * [EN] The width is `min(300, safe width - 40)`: the safe area counts, not only the window. [CN] 宽度为 `min(300, 安全区宽度 - 40)`：计入安全区，而不只是窗口。
     */
    @Test
    fun theSafeWidthSetsTheWidth() {
        val frame = CYLTabCardLayout.frame(CYLTabCardLayout.Space(390f, 47f, 47f, 47f), CYLTabCardLayout.Anchor(163f, 700f, 64f), 2)
        assertEquals(256f, frame.width, 0.01f)
        assertEquals(67f, frame.x, 0.01f)
    }

    /**
     * [EN] A bar at the top of the window leaves no room: the height is 0, and no card opens. [CN] 位于窗口顶部的 TabBar 没有空间：高度为 0，不打开卡片。
     */
    @Test
    fun aBarAtTheTopLeavesNoRoom() {
        val frame = CYLTabCardLayout.frame(CYLTabCardLayout.Space(1024f, 0f, 0f, 24f), CYLTabCardLayout.Anchor(480f, 40f, 64f), 2)
        assertEquals(0f, frame.height, 0f)
        assertEquals(0f, frame.radius, 0f)
    }

    /**
     * [EN] The room is the window's, not the card's: a window narrower than 340 dp makes the card narrower than 300 dp, 20 dp from both edges.
     * [CN] 空间属于窗口而非卡片：窗口窄于 340 dp 时卡片窄于 300 dp，距两侧边缘各 20 dp。
     */
    @Test
    fun aNarrowWindowNarrowsTheCard() {
        val frame = CYLTabCardLayout.frame(CYLTabCardLayout.Space(320f, 0f, 0f, 20f), CYLTabCardLayout.Anchor(0f, 520f, 64f), 2)
        assertEquals(280f, frame.width, 0f)
        assertEquals(20f, frame.x, 0f)
    }

    /**
     * [EN] A window below 40 dp of safe width has no card width at all: the card is 0 wide, sits at the left margin (20 dp inside the safe
     *      area) and the frame is still worked out, with no exception for the empty range of positions.
     * [CN] 安全区宽度不足 40 dp 的窗口没有卡片宽度：卡片宽 0，位于左边距（安全区内 20 dp），仍能算出框，不会因位置范围为空而抛出异常。
     */
    @Test
    fun aWindowBelowFortyDpGivesAnEmptyCardAtTheLeftMargin() {
        val frame = CYLTabCardLayout.frame(CYLTabCardLayout.Space(30f, 5f, 5f, 20f), CYLTabCardLayout.Anchor(0f, 520f, 10f), 2)
        assertEquals(0f, frame.width, 0f)
        assertEquals(25f, frame.x, 0f)
        assertEquals("the card still has its height", true, frame.height > 0f)
    }

    /**
     * [EN] A row grows with the system font: `max(63.3, title line height + 16)`. [CN] 行高随系统字体增大：`max(63.3, 标题行高 + 16)`。
     */
    @Test
    fun aRowGrowsWithTheFont() {
        assertEquals(63.3f, CYLTabCardLayout.rowHeight(20f), 0f)
        assertEquals(63.3f, CYLTabCardLayout.rowHeight(47.3f), 0.001f)
        assertEquals(76f, CYLTabCardLayout.rowHeight(60f), 0f)
        assertEquals("and so does the card", 17f + 3 * 76f, CYLTabCardLayout.frame(CYLTabCardLayout.Space(390f, 0f, 0f, 47f), CYLTabCardLayout.Anchor(100f, 776f, 80f), 3, rowHeight = 76f).height, 0.01f)
    }
}
