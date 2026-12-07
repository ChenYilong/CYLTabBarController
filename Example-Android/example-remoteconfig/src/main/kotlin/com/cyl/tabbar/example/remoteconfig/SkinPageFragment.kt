package com.cyl.tabbar.example.remoteconfig

import android.graphics.Typeface
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.appcompat.widget.SwitchCompat
import androidx.fragment.app.Fragment

/**
 * [EN] The page of every tab of the skin demo. Its upper half is the APP: the skin on screen and its version, the result line, the three ways a
 *      remote skin reaches it (see `MainActivity`). Its lower half is the FAKE CONSOLE, the stand-in for the Firebase console: what is chosen
 *      there is only PUBLISHED to the fake server (the picker of the iOS example, but it no longer changes the app); the app changes when it
 *      fetches. Colors follow the skin on screen: they are set again on every change of the skin.
 * [CN] 皮肤演示中每个 Tab 的页面。上半部分是 APP：屏幕上的皮肤及其版本、结果行、远程皮肤到达 App 的三种方式（见 `MainActivity`）。下半部分是 fake 控制台，
 *      即 Firebase 控制台的替身：在那里的选择只是「发布」到 fake 服务器（相当于 iOS 示例的选择器，但不再直接改变 App）；App 在拉取后才会变化。
 *      颜色跟随屏幕上的皮肤：皮肤每次变化都会重新设置。
 */
class SkinPageFragment : Fragment() {
    private var listener: (() -> Unit)? = null

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View {
        val context = requireContext()
        val activity = requireActivity() as MainActivity
        val density = resources.displayMetrics.density
        fun dp(value: Int) = (value * density).toInt()
        val texts = mutableListOf<TextView>()
        fun text(size: Float, bold: Boolean = false) = TextView(context).apply {
            textSize = size
            if (bold) setTypeface(typeface, Typeface.BOLD)
            texts += this
        }
        fun button(label: String, action: () -> Unit) = Button(context).apply {
            text = label
            isAllCaps = false
            setOnClickListener { action() }
        }
        val title = text(26f, bold = true)
        val status = text(12f)
        val block = View(context)
        val gap = text(12f)
        val realtime = SwitchCompat(context).apply {
            text = "Real-time updates (the server tells the app)"
            isChecked = SkinStore(context).realtime
            setOnCheckedChangeListener { _, checked -> SkinStore(context).realtime = checked }
            texts += this
        }
        val offline = SwitchCompat(context).apply {
            text = "Server offline"
            isChecked = FakeRemoteConfigBackend.isOffline(context)
            setOnCheckedChangeListener { _, checked -> FakeRemoteConfigBackend.setOffline(context, checked); activity.listeners.toList().forEach { it() } }
            texts += this
        }
        val follows = SwitchCompat(context).apply {
            text = "Publish with \"follow system dark mode\""
            texts += this
        }
        val layout = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(56), dp(20), dp(24))
            addView(title)
            addView(status, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(6) })
            addView(block, LinearLayout.LayoutParams(-1, dp(40)).apply { topMargin = dp(10); bottomMargin = dp(10) })
            addView(button("Fetch & apply now") { activity.fetch(MainActivity.Mode.LIVE) })
            addView(button("Fetch, apply at next launch") { activity.fetch(MainActivity.Mode.PENDING) })
            addView(button("Reset to the app's own look") { activity.reset() })
            addView(realtime)
            addView(text(17f, bold = true).apply { text = "Fake console (the server)" }, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(20) })
            addView(gap, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(4) })
            addView(offline)
            addView(follows)
            addView(text(13f).apply { text = "Publish a skin (the app only changes when it fetches):" }, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(8) })
            for (name in Skins.consoleSkins) {
                addView(button("Publish: $name") {
                    FakeRemoteConfigBackend.publish(context, name, follows.isChecked)
                    activity.listeners.toList().forEach { it() }
                })
            }
        }
        val root = ScrollView(context).apply { addView(layout) }
        val refresh = {
            val colors = activity.pageColors()
            root.setBackgroundColor(colors.background)
            texts.forEach { it.setTextColor(colors.text) }
            block.setBackgroundColor(colors.accent)
            title.text = "${arguments?.getString("tab").orEmpty().replaceFirstChar { it.uppercase() }} · skin ${activity.skin}"
            status.text = activity.statusLine
            gap.text = activity.serverLine()
            offline.isChecked = FakeRemoteConfigBackend.isOffline(context)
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
