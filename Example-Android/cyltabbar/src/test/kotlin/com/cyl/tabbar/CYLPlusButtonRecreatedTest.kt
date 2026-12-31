package com.cyl.tabbar

import android.os.Bundle
import android.os.Looper
import androidx.fragment.app.FragmentActivity
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.time.Duration

/**
 * [EN] A plus button registered once per process: a recreated activity gets a new one. [CN] 每个进程只注册一次的 PlusButton：重建的 Activity 得到新按钮。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLPlusButtonRecreatedTest {

    object Provider : CYLPlusButtonSubclassing {
        override fun plusButton(context: android.content.Context) = CYLPlusButton(context).apply { setTitle("Add") }
        override fun tabBarContext() = "CYLPlusButtonRecreatedTest"
    }

    class Host : FragmentActivity() {
        lateinit var controller: CYLTabBarController

        override fun onCreate(savedInstanceState: Bundle?) {
            super.onCreate(savedInstanceState)
            controller = CYLTabBarController(this, listOf(CYLTestPage(), CYLTestPage()), attributes("A", "B"),
                CYLEnums.CYLTabBarStyleType.Default, Provider.tabBarContext())
            setContentView(controller.view)
        }
    }

    @After
    fun removePlusButton() = CYLPlusButton.removePlusButtonForTabBarContext(Provider.tabBarContext())

    private fun idle() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(500))

    // [EN] A button no bar holds, made with the activity, goes with it too. [CN] 用该 Activity 创建、没有 TabBar 持有的按钮同样随它释放。
    @Test
    fun aButtonNoBarHoldsGoesWithItsActivity() {
        val host = Robolectric.buildActivity(Host::class.java).setup().visible()
        idle()
        CYLPlusButton.registerPlusButton(object : CYLPlusButtonSubclassing {
            override fun plusButton(context: android.content.Context) = CYLPlusButton(context)
            override fun tabBarContext() = "CYLPlusButtonRecreatedTest-unheld"
        })
        try {
            assertNull(CYLPlusButton.plusButtonForTabBarContext("CYLPlusButtonRecreatedTest-unheld")?.parent)
            val button = CYLPlusButton.plusButtonForTabBarContext("CYLPlusButtonRecreatedTest-unheld", host.get())!!
            assertNull(button.parent)
            host.pause().stop().destroy()
            assertNull(CYLPlusButton.plusButtonForTabBarContext("CYLPlusButtonRecreatedTest-unheld"))
        } finally {
            CYLPlusButton.removePlusButtonForTabBarContext("CYLPlusButtonRecreatedTest-unheld")
        }
    }

    // [EN] Registering again after an activity is gone, its controller not collected yet, makes no button with it.
    // [CN] Activity 销毁后（其控制器尚未回收）再次注册，不会用它创建按钮。
    @Test
    fun registeringAfterADestroyMakesNoButtonWithTheDeadActivity() {
        CYLPlusButton.registerPlusButton(Provider)
        val host = Robolectric.buildActivity(Host::class.java).setup().visible()
        idle()
        val dead = host.get().controller
        host.pause().stop().destroy()
        CYLPlusButton.registerPlusButton(Provider)
        assertNull(CYLPlusButton.plusButtonForTabBarContext(Provider.tabBarContext()))
        assertNull(CYLTabBarController.cyl_tabBarControllerForContext(dead.context))
    }

    @Test
    fun theButtonAndItsSkinDoNotOutliveTheActivity() {
        CYLPlusButton.registerPlusButton(Provider)
        val host = Robolectric.buildActivity(Host::class.java).setup().visible()
        idle()
        val first = host.get()
        val old = first.controller.tabBar.plusButton!!
        assertSame(first, old.context)
        first.controller.updatePlusButtonWithAttributes(mapOf(CYLConstants.CYLTabBarItemTitle to "Skin"))
        assertEquals("Skin", old.cyl_title)
        host.recreate().visible()
        idle()
        val button = host.get().controller.tabBar.plusButton!!
        assertNotSame(old, button)
        assertSame(host.get(), button.context)
        assertEquals("Add", button.cyl_title)
        host.pause().stop().destroy()
        assertNull("nothing keeps the activity", CYLPlusButton.plusButtonForTabBarContext(Provider.tabBarContext()))
    }
}
