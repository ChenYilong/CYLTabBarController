package com.cyl.tabbar.example.remoteconfig

import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.fragment.app.Fragment
import com.cyl.tabbar.demo.DemoRow
import com.cyl.tabbar.demo.DemoSection
import com.cyl.tabbar.demo.DemoTabBarStyle
import com.cyl.tabbar.demo.DemoTagList

/**
 * [EN] The page of every tab of the skin demo, built the way every example of this repository builds a list (docs/instructions/examples.md): a
 *      CollectionViewClassifyMenu tag list in its default integration (`DemoTagList`: Liquid Glass tags and Liquid Glass section cards, titled
 *      sections, a More / Less tail control after 3 rows, long press shows the subtitle), over a gradient plate, under the Liquid Glass tab bar.
 *      The plate takes the colors of the skin on screen, so the glass has the skin's colors to bend and blur, and a skin change repaints
 *      everything. Upper part, the APP: the skin on screen with its version, the result line, and the "Client" section (the three ways a remote
 *      skin reaches the app, see `MainActivity`). Lower part, the FAKE CONSOLE, the stand-in for the Firebase console: its switches and the
 *      skin tags only PUBLISH to the fake server (the iOS example's picker, which no longer changes the app); the app changes when it fetches.
 * [CN] 皮肤演示中每个 Tab 的页面，按本仓库所有示例构建列表的方式（docs/instructions/examples.md）：默认集成的 CollectionViewClassifyMenu TagList
 *      （`DemoTagList`：液态玻璃 Tag 与液态玻璃分组卡片、带标题的分组、超过 3 行后的 More / Less 尾部控件、长按显示副标题），位于渐变背板之上、液态玻璃 TabBar 之下。
 *      背板取用屏幕上皮肤的颜色，使玻璃有该皮肤的颜色可折射、可模糊，换肤会重绘一切。上半部分是 APP：屏幕上的皮肤及其版本、结果行，以及“Client”分组
 *      （远程皮肤到达 App 的三种方式，见 `MainActivity`）。下半部分是 FAKE 控制台，即 Firebase 控制台的替身：它的开关与皮肤 Tag 只是向 fake 服务器「发布」
 *      （相当于 iOS 示例的选择器，但不再直接改变 App）；App 在拉取后才会变化。
 */
class SkinPageFragment : Fragment() {
    private var listener: (() -> Unit)? = null

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View {
        val context = requireContext()
        val activity = requireActivity() as MainActivity
        val density = resources.displayMetrics.density
        fun dp(value: Int) = (value * density).toInt()
        val store = SkinStore(context)
        val actions = HashMap<DemoRow, () -> Unit>()
        val subtitles = HashMap<DemoRow, String>()
        fun row(title: String, subtitle: String, action: () -> Unit) = DemoRow(title) { }.also { actions[it] = action; subtitles[it] = subtitle }
        fun republish(skin: String) {
            FakeRemoteConfigBackend.publish(context, skin, store.publishFollows)
            activity.listeners.toList().forEach { it() }
        }
        // [EN] This demo's bar is glass unless FlatDesign is chosen (`MainActivity`), and so are the tags. [CN] 本演示除扁平样式外 TabBar 均为液态玻璃（`MainActivity`），Tag 也一样。
        val holder = DemoTagList.Holder(context, isGlass = { !DemoTabBarStyle.isFlatDesign(context) }) { tapped -> actions[tapped]?.invoke() }
        val title = TextView(context).apply { textSize = 26f; setTypeface(typeface, Typeface.BOLD) }
        val status = TextView(context).apply { textSize = 12f }
        val gap = TextView(context).apply { textSize = 12f }
        val plate = View(context)
        holder.view.backdropSource = plate
        val column = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(24), dp(20), dp(96))
            addView(title)
            addView(status, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(6) })
            addView(gap, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(4); bottomMargin = dp(8) })
            addView(holder.view, LinearLayout.LayoutParams(-1, -2))
        }
        val root = FrameLayout(context).apply {
            addView(plate, FrameLayout.LayoutParams(-1, -1))
            addView(ScrollView(context).apply { addView(column) }, FrameLayout.LayoutParams(-1, -1))
        }
        val refresh = {
            val theme = activity.currentTheme()
            val colors = Skins.plateColors(theme)
            plate.background = GradientDrawable(GradientDrawable.Orientation.TL_BR, colors)
            val text = Skins.textOn(colors)
            listOf(title, status, gap).forEach { it.setTextColor(text) }
            title.text = "${arguments?.getString("tab").orEmpty().replaceFirstChar { it.uppercase() }} · skin ${activity.skin}"
            status.text = "${activity.statusLine}\n${activity.badgesLine()}"
            gap.text = "${activity.serverLine()} | server badge message=${FakeRemoteConfigBackend.badge(context, "message").orEmpty().ifEmpty { "none" }}"
            holder.update(listOf(
                DemoSection("Client (the app)", listOf(
                    row("Fetch & apply now", "Live: the values are activated at once, no restart, no new tab bar.") { activity.fetch(MainActivity.Mode.LIVE) },
                    row("Fetch, apply at next launch", "Pending: stored now, activated at the next cold start; this screen does not change.") { activity.fetch(MainActivity.Mode.PENDING) },
                    row("Reset", "Forget everything fetched and go back to the app's own look. The server keeps what it published.") { activity.reset() },
                    row("Real-time: ${if (store.realtime) "on" else "off"}", "On: the server tells the app after a publish, which fetches and activates at once (Firebase real-time Remote Config).") {
                        store.realtime = !store.realtime
                        activity.listeners.toList().forEach { it() }
                    },
                )),
                DemoSection("Fake console (the server)", listOf(
                    row("Server offline: ${if (FakeRemoteConfigBackend.isOffline(context)) "on" else "off"}", "On: every fetch fails and the app keeps its last skin.") {
                        FakeRemoteConfigBackend.setOffline(context, !FakeRemoteConfigBackend.isOffline(context))
                        activity.listeners.toList().forEach { it() }
                    },
                    row("Follow system: ${if (store.publishFollows) "on" else "off"}", "On: a publish also carries CYLDemoThemeFollowsSystem, so dark mode picks Dark.") {
                        store.publishFollows = !store.publishFollows
                        activity.listeners.toList().forEach { it() }
                    },
                )),
                DemoSection("Publish a skin (the app changes only when it fetches)", Skins.consoleSkins.map { name ->
                    row(name, "Publishes $name to the fake server as a new template version.") { republish(name) }
                }),
                // [EN] A fixed badge, the kind Remote Config suits (not a live count): CYLTabBarItemBadgeValue of the Message tab. [CN] 适合 Remote Config 的固定角标（不是实时计数）：Message Tab 的 CYLTabBarItemBadgeValue。
                DemoSection("Publish a badge on Message (CYLTabBarItemBadgeValue)", listOf("NEW", "dot", "12", "none").map { value ->
                    row("Badge: $value", "Publishes CYLTabBarItemBadgeValue = ${if (value == "none") "\"\"" else "\"$value\""} for the Message tab; the app shows it after a fetch.") {
                        FakeRemoteConfigBackend.publishBadge(context, "message", if (value == "none") "" else value)
                        activity.listeners.toList().forEach { it() }
                    }
                }),
            )) { tapped -> subtitles[tapped] }
        }
        refresh()
        listener = refresh
        activity.listeners += refresh
        return root
    }

    override fun onDestroyView() {
        listener?.let { (activity as? MainActivity)?.listeners?.remove(it) }
        listener = null
        super.onDestroyView()
    }

    companion object {
        fun newInstance(tab: String) = SkinPageFragment().apply { arguments = Bundle().apply { putString("tab", tab) } }
    }
}
