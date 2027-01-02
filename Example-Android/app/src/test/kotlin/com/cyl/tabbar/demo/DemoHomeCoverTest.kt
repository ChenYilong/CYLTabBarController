package com.cyl.tabbar.demo

import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Looper
import com.cyl.tabbar.CYLTabBarController
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.io.File
import java.time.Duration

/**
 * [EN] The first tab's cover, as the iOS example (docs/instructions/examples.md): it appears 1.5 s after launch, it is back
 *      after the tab buttons are rebuilt (as after a skin), and its images are the iOS example's.
 * [CN] 第一个 Tab 的封面，与 iOS 示例一致（docs/instructions/examples.md）：启动 1.5 秒后出现，Tab 按钮重建（换肤等）后仍在，图片与 iOS 示例相同。
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class DemoHomeCoverTest {

    private fun idle(millis: Long) = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(millis))

    @Test
    fun theCoverAppearsAfterLaunchAndSurvivesRebuiltTabButtons() {
        val activity = Robolectric.buildActivity(MainActivity::class.java).setup().get()
        // [EN] Robolectric lists assets as flat paths, so `DemoAssets` finds no image set here; the images are checked below and on a device.
        // [CN] Robolectric 以扁平路径列出 assets，`DemoAssets` 在此找不到图片集；图片本身由下面的用例与真机检查。
        activity.coverImage = { ColorDrawable(Color.RED) }
        val controller = CYLTabBarController.cyl_activeTabBarController() ?: error("no tab bar controller")
        val first = { controller.tabBar.tabBarButtonArray.first() }
        idle(500)
        assertNull("no cover before 1.5 s", first().cyl_coverView)
        idle(1500)
        assertNotNull("the cover, 1.5 s after launch", first().cyl_coverView)
        val old = first()
        controller.tabBar.cyl_reloadTabButtons()
        idle(2000)
        assertNotSame("the buttons were rebuilt", old, first())
        assertNotNull("the cover after the rebuild", first().cyl_coverView)
    }

    @Test
    fun theCoverIsAddedAgainAfterASkinChange() {
        val activity = Robolectric.buildActivity(MainActivity::class.java).setup().get()
        activity.coverImage = { ColorDrawable(Color.RED) }
        val controller = CYLTabBarController.cyl_activeTabBarController() ?: error("no tab bar controller")
        idle(2000)
        val button = controller.tabBar.tabBarButtonArray.first()
        button.cyl_coverView = null
        DemoTheme.apply("Dark")
        idle(2000)
        assertNotNull("the cover, after the skin", controller.tabBar.tabBarButtonArray.first().cyl_coverView)
        DemoTheme.apply("Default")
    }

    @Test
    fun theCopiedCoverImagesAreTheIOSOnes() {
        for (file in listOf("home_select_cover.imageset/home_select_cover@2x.png", "home_select_cover.imageset/home_select_cover@3x.png",
                            "home_select_cover_dark.imageset/home_select_cover_ios_dark@2x.png", "home_select_cover_dark.imageset/home_select_cover_ios_dark@3x.png")) {
            assertArrayEquals(file, File("../../Example/Images.xcassets/TabBarIcon/$file").readBytes(),
                              File("../demokit/src/main/assets/objc-example/TabBarIcon/$file").readBytes())
        }
    }
}
