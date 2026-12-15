package cyltabbar.example

import android.os.Bundle
import com.facebook.react.ReactActivity
import com.facebook.react.ReactActivityDelegate
import com.facebook.react.defaults.DefaultReactActivityDelegate

class MainActivity : ReactActivity() {

  override fun onCreate(savedInstanceState: Bundle?) {
    // [EN] The launch theme showed the launch picture. [CN] 启动主题显示启动图。
    setTheme(R.style.AppTheme)
    super.onCreate(savedInstanceState)
  }

  /**
   * Returns the name of the main component registered from JavaScript. This is used to schedule
   * rendering of the component.
   */
  override fun getMainComponentName(): String = MAIN_COMPONENT

  /**
   * Returns the instance of the [ReactActivityDelegate]. We use [DefaultReactActivityDelegate]
   * which allows you to enable New Architecture with a the New Architecture always on
   */
  override fun createReactActivityDelegate(): ReactActivityDelegate =
      object : DefaultReactActivityDelegate(this, mainComponentName) {
        // [EN] `adb shell am start -n cyltabbar.example/.MainActivity --es cylMainComponent CYLRemoteConfigDemo --es cylRemoteConfigMode live`
        //      opens the Remote Config demo instead of the demo list, fetching once at launch (scripts/remote-config-example-check-react-native.sh;
        //      a release APK has its JavaScript inside, no Metro). Only the components index.js registers for this are accepted.
        // [CN] 上面的 adb 命令打开 Remote Config 演示（而不是演示列表），并在启动时拉取一次（scripts/remote-config-example-check-react-native.sh；
        //      release APK 内含 JavaScript，无需 Metro）。只接受 index.js 为此注册的组件。
        override fun getMainComponentName(): String =
            plainActivity.intent?.getStringExtra(EXTRA_MAIN_COMPONENT)?.takeIf { it in LAUNCHABLE_COMPONENTS }
                ?: MAIN_COMPONENT

        override fun getLaunchOptions(): Bundle? =
            plainActivity.intent?.getStringExtra(EXTRA_REMOTE_CONFIG_MODE)?.takeIf { it == "live" }?.let { mode ->
              Bundle().apply { putString("cylRemoteConfigMode", mode) }
            }
      }

  private companion object {
    const val MAIN_COMPONENT = "CyltabbarExample"
    const val EXTRA_MAIN_COMPONENT = "cylMainComponent"
    const val EXTRA_REMOTE_CONFIG_MODE = "cylRemoteConfigMode"
    val LAUNCHABLE_COMPONENTS = setOf("CYLRemoteConfigDemo")
  }
}
