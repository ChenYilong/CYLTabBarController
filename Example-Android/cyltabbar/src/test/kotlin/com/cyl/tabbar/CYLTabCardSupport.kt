package com.cyl.tabbar

import android.os.Looper
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import org.json.JSONObject
import android.view.View
import android.view.ViewGroup
import android.widget.ScrollView
import org.robolectric.Shadows.shadowOf
import java.time.Duration

/**
 * [EN] Helpers of the tab card tests (docs/Tab-Card.md).
 * [CN] Tab 卡片测试（docs/Tab-Card.md）共用的辅助方法。
 */

/**
 * [EN] Lets the main looper run for 500 ms: the card's fade (200 ms open, 150 ms close) and what waits for it end.
 * [CN] 让主线程 Looper 运行 500 毫秒：卡片的淡入淡出（打开 200 毫秒、关闭 150 毫秒）以及等待它的操作都会结束。
 */
internal fun settle() {
    shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(500))
}

/**
 * [EN] The rows of the open card of `controller`, from the first to the last.
 * [CN] `controller` 当前打开的卡片的各行，从第一行到最后一行。
 */
internal fun cardRows(controller: CYLTabBarController): List<View> {
    val card = requireNotNull(controller.cyl_card.cardView) { "no card is open" } as ViewGroup
    val content = (card.getChildAt(0) as ScrollView).getChildAt(0) as ViewGroup
    return (0 until content.childCount).map { content.getChildAt(it) }
}

/**
 * [EN] Opens the card through the component's own entry with `rows` above `anchor`: the rows a long press never builds (the current row with
 *      its check mark, a row with a spoken label) are tested through it. Returns whether the card shows.
 * [CN] 通过组件自己的入口以 `rows` 在 `anchor` 之上打开卡片：长按不会生成的行（带对勾的当前行、带朗读标签的行）通过它测试。返回卡片是否显示。
 */
internal fun showRows(controller: CYLTabBarController, rows: List<CYLTabCardRow>, anchor: View, onChoose: (Int) -> Unit = {}): Boolean {
    val bar = controller.tabBar
    return controller.cyl_card.show(rows, anchor, listOfNotNull(bar, bar.plusButton), bar.cyl_cardColors(), bar.cyl_isRightToLeftLayout, onChoose, {})
}

/**
 * [EN] The titles of the rows of the open card.
 * [CN] 当前打开的卡片各行的标题。
 */
internal fun cardTitles(controller: CYLTabBarController): List<String> = cardRows(controller).map { (it as CYLTabCardRowView).titleView.text.toString() }

/**
 * [EN] The accessibility node of `view` as a screen reader gets it, delegate included (no deprecated `ViewCompat` call).
 * [CN] 读屏得到的 `view` 的无障碍节点，包含其 delegate（不使用已弃用的 `ViewCompat` 方法）。
 */
internal fun accessibilityInfo(view: View): AccessibilityNodeInfoCompat {
    val info = AccessibilityNodeInfoCompat.obtain()
    view.onInitializeAccessibilityNodeInfo(info.unwrap())
    return info
}

/**
 * [EN] The `card` table of docs/PlusButton-Symmetry-Cases.json (its `constants`, `row` and `cases`).
 * [CN] docs/PlusButton-Symmetry-Cases.json 的 `card` 表（其 `constants`、`row` 与 `cases`）。
 */
internal fun cardTable(): JSONObject {
    val path = requireNotNull(System.getProperty("cyl.symmetryCases")) { "cyl.symmetryCases is set by cyltabbar/build.gradle.kts" }
    return JSONObject(java.io.File(path).readText()).getJSONObject("card")
}

/**
 * [EN] Sends one touch event to `view` (a press, a move or a lift) at (`x`, `y`).
 * [CN] 向 `view` 发送一个触摸事件（按下、移动或抬起），位置为（`x`，`y`）。
 */
internal fun touch(view: View, action: Int, x: Float = 5f, y: Float = 5f) {
    val time = android.os.SystemClock.uptimeMillis()
    val event = android.view.MotionEvent.obtain(time, time, action, x, y, 0)
    view.dispatchTouchEvent(event)
    event.recycle()
}

/**
 * [EN] Lets the main looper run for `millis` (a long press waits for its duration).
 * [CN] 让主线程 Looper 运行 `millis` 毫秒（长按要等待其时长）。
 */
internal fun idleFor(millis: Long) {
    shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(millis))
}
