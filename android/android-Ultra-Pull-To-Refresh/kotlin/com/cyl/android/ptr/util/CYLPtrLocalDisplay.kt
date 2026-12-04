// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.util.PtrLocalDisplay; the static fields stay public static (@JvmField / @JvmStatic).
// [CN] 译自 PtrLocalDisplay；静态字段与方法保持公开静态。
package com.cyl.android.ptr.util

import android.content.Context
import android.util.DisplayMetrics
import android.view.View
import android.view.WindowManager

/** Original: PtrLocalDisplay. */
object CYLPtrLocalDisplay {
    @JvmField var SCREEN_WIDTH_PIXELS = 0
    @JvmField var SCREEN_HEIGHT_PIXELS = 0
    @JvmField var SCREEN_DENSITY = 0f
    @JvmField var SCREEN_WIDTH_DP = 0
    @JvmField var SCREEN_HEIGHT_DP = 0

    @JvmStatic
    fun init(context: Context?) {
        if (context == null) return
        val dm = DisplayMetrics()
        val wm = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        @Suppress("DEPRECATION")
        wm.defaultDisplay.getMetrics(dm)
        SCREEN_WIDTH_PIXELS = dm.widthPixels
        SCREEN_HEIGHT_PIXELS = dm.heightPixels
        SCREEN_DENSITY = dm.density
        SCREEN_WIDTH_DP = (SCREEN_WIDTH_PIXELS / dm.density).toInt()
        SCREEN_HEIGHT_DP = (SCREEN_HEIGHT_PIXELS / dm.density).toInt()
    }

    @JvmStatic
    fun dp2px(dp: Float): Int = (dp * SCREEN_DENSITY + 0.5f).toInt()

    @JvmStatic
    fun designedDP2px(designedDp: Float): Int {
        var dp = designedDp
        if (SCREEN_WIDTH_DP != 320) dp = dp * SCREEN_WIDTH_DP / 320f
        return dp2px(dp)
    }

    @JvmStatic
    fun setPadding(view: View, left: Float, top: Float, right: Float, bottom: Float) {
        view.setPadding(designedDP2px(left), dp2px(top), designedDP2px(right), dp2px(bottom))
    }
}
