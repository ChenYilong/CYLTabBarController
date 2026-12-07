package com.cyl.tabbar.example.remoteconfig

import android.graphics.Typeface
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import androidx.fragment.app.Fragment
import com.cyl.tabbar.cyl_themeValue

/**
 * [EN] The page of every tab of the skin demo. Its background, texts and the colored block follow the skin through `cyl_themeValue`
 *      ("background:pageBackground", "textColor:pageText", "background:accent"), so a skin change repaints the whole screen, not only the
 *      tab bar. The three buttons are the three ways a remote skin reaches the app (see `MainActivity`).
 * [CN] 皮肤演示中每个 Tab 的页面。背景、文字与色块通过 `cyl_themeValue` 跟随皮肤（"background:pageBackground"、"textColor:pageText"、
 *      "background:accent"），因此换肤会重绘整个屏幕，而不只是 TabBar。三个按钮是远程皮肤到达 App 的三种方式（见 `MainActivity`）。
 */
class SkinPageFragment : Fragment() {
    private var listener: (() -> Unit)? = null

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View {
        val context = requireContext()
        val activity = requireActivity() as MainActivity
        val density = resources.displayMetrics.density
        fun dp(value: Int) = (value * density).toInt()
        fun text(size: Float, bold: Boolean = false) = TextView(context).apply {
            textSize = size
            if (bold) setTypeface(typeface, Typeface.BOLD)
            cyl_themeValue = "textColor:pageText"
        }
        val title = text(26f, bold = true)
        val status = text(13f)
        val block = View(context).apply { cyl_themeValue = "background:accent" }
        fun button(label: String, action: () -> Unit) = Button(context).apply {
            text = label
            isAllCaps = false
            setOnClickListener { action() }
        }
        val layout = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(24), dp(72), dp(24), dp(24))
            cyl_themeValue = "background:pageBackground"
            addView(title)
            addView(status, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(8); bottomMargin = dp(16) })
            addView(block, LinearLayout.LayoutParams(-1, dp(56)).apply { bottomMargin = dp(16) })
            addView(button("Fetch & apply now") { activity.fetch(MainActivity.Mode.LIVE) })
            addView(button("Fetch, apply at next launch") { activity.fetch(MainActivity.Mode.PENDING) })
            addView(button("Reset to the bundled skins") { activity.reset() })
        }
        val refresh = {
            title.text = "${arguments?.getString("tab").orEmpty().replaceFirstChar { it.uppercase() }} · skin ${activity.skin}"
            status.text = activity.statusLine
        }
        refresh()
        listener = refresh
        activity.listeners += refresh
        return layout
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
