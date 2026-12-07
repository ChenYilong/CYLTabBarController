package com.cyl.tabbar.demo

import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.drawable.GradientDrawable

/**
 * [EN] The gradient page background of the examples, top left to bottom right: light in light mode, dark in dark mode
 *      (docs/instructions/examples.md; the colors of the owner's reference screenshot, 2026-11-30). One place for every page.
 * [CN] 示例的渐变页面背景（左上到右下）：白天模式为浅色，暗黑模式为深色（docs/instructions/examples.md；颜色取自负责人 2026-11-30 的参考截图）。
 *      所有页面共用这一处。
 */
internal fun cylDemoPlate(context: Context): GradientDrawable {
    val dark = (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
    val colors = if (dark) listOf("#00033F", "#002F55", "#005B6B") else listOf("#A6FFE8", "#AFDCD9", "#B8B8C9")
    return GradientDrawable(GradientDrawable.Orientation.TL_BR, colors.map(Color::parseColor).toIntArray())
}
