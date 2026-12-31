package com.cyl.tabbar

import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Looper
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.time.Duration

/**
 * [EN] The color an app sets on the plus button's title label stays. [CN] App 在 PlusButton 标题标签上设置的颜色得以保留。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [23, 34])
class CYLPlusButtonTitleColorTest {

    private val context = "CYLPlusButtonTitleColorTest"

    @After
    fun removePlusButton() = CYLPlusButton.removePlusButtonForTabBarContext(context)

    private fun idle() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(500))

    private fun withBar(color: Int?, background: Boolean, block: (CYLTabBarController, CYLPlusButton) -> Unit) = withActivity { activity ->
        CYLPlusButton.registerPlusButton(object : CYLPlusButtonSubclassing {
            override fun plusButton(context: android.content.Context) = CYLPlusButton(context).apply {
                if (background) this.background = ColorDrawable(Color.BLUE)
                setTitle("Menu")
                color?.let { titleLabel.setTextColor(it) }
            }
            override fun plusChildViewController() = CYLTestPage()
            override fun tabBarContext() = this@CYLPlusButtonTitleColorTest.context
        })
        val controller = CYLTabBarController(activity, listOf(CYLTestPage(), CYLTestPage()), attributes("A", "B"),
            CYLEnums.CYLTabBarStyleType.Default, context)
        activity.setContentView(controller.view)
        idle()
        block(controller, controller.tabBar.plusButton!!)
    }

    private fun select(controller: CYLTabBarController, plus: CYLPlusButton) {
        plus.plusChildViewControllerButtonClicked()
        idle()
        assertEquals(true, controller.tabBar.plusButtonActive)
    }

    private fun leave(controller: CYLTabBarController) {
        controller.selectedIndex = 1
        idle()
    }

    @Test
    fun theAppsColorStaysWhileNotSelectedAndOnABackgroundWhileSelected() = withBar(Color.WHITE, background = true) { controller, plus ->
        assertEquals(Color.WHITE, plus.titleLabel.currentTextColor)
        select(controller, plus)
        assertEquals(Color.WHITE, plus.titleLabel.currentTextColor)
        leave(controller)
        assertEquals(Color.WHITE, plus.titleLabel.currentTextColor)
        // [EN] A color set later counts too. [CN] 之后设置的颜色同样生效。
        plus.titleLabel.setTextColor(Color.RED)
        controller.tabBar.refreshSelection()
        assertEquals(Color.RED, plus.titleLabel.currentTextColor)
    }

    @Test
    fun withoutABackgroundItComesBackAfterTheSelection() = withBar(Color.WHITE, background = false) { controller, plus ->
        select(controller, plus)
        leave(controller)
        assertEquals(Color.WHITE, plus.titleLabel.currentTextColor)
    }

    @Test
    fun withoutAColorOfTheAppTheTintsApplyAsBefore() = withBar(null, background = false) { controller, plus ->
        val resting = plus.titleLabel.currentTextColor
        assertEquals(controller.tabBar.unselectedTintColor, resting)
        select(controller, plus)
        leave(controller)
        assertEquals(resting, plus.titleLabel.currentTextColor)
    }
}
