package com.cyl.tabbar.flutter_cyltabbar

import android.app.Activity
import android.content.Context
import android.graphics.BitmapFactory
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.util.DisplayMetrics
import android.util.Log
import android.view.View
import androidx.fragment.app.FragmentActivity
import com.cyl.tabbar.CYLEnums
import com.cyl.tabbar.CYLOffset
import com.cyl.tabbar.CYLTabBarHostView
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformView

/**
 * The platform view of `flutter_cyltabbar` on Android: a [CYLTabBarHostView] (a CYLTabBarController made from a
 * configuration, showing only its tab bar) with a method channel. The activity must be a FlutterFragmentActivity.
 */
internal class CYLFlutterTabBarView(
  context: Context,
  activity: Activity?,
  viewId: Int,
  arguments: Map<*, *>,
  private val binding: FlutterPlugin.FlutterPluginBinding,
) : PlatformView, MethodChannel.MethodCallHandler {

  private val hostView = CYLTabBarHostView(context)
  private val channel = MethodChannel(binding.binaryMessenger, "${FlutterCyltabbarPlugin.VIEW_TYPE}/$viewId")

  init {
    if (activity !is FragmentActivity) {
      Log.e("flutter_cyltabbar", "CYLTabBar needs a FragmentActivity: make MainActivity extend FlutterFragmentActivity.")
    }
    channel.setMethodCallHandler(this)
    hostView.activityProvider = { activity as? FragmentActivity }
    // Flutter clips platform views: the widget also holds what rises above the bar. Flutter 会裁剪平台视图：组件高度包含高出 TabBar 的部分。
    hostView.heightIncludesOverflow = true
    hostView.imageResolver = { value -> (value as? String)?.takeIf { it.startsWith(ASSET_PREFIX) }?.let { assetImage(it.removePrefix(ASSET_PREFIX)) } }
    hostView.didSelectTab = { index, identifier -> channel.invokeMethod("onTabSelect", mapOf("index" to index, "identifier" to identifier, "tapNumber" to hostView.tapNumber)) }
    hostView.didTapPlusButton = { channel.invokeMethod("onPlusButtonPress", null) }
    hostView.preferredHeightDidChange = { height -> channel.invokeMethod("onTabBarLayout", height.toDouble()) }
    // [EN] Dart hit-tests the platform view: only these rects take touches. [CN] Dart 对平台视图做命中测试：只有这些矩形接收触摸。
    hostView.touchableRectsDidChange = { rects ->
      channel.invokeMethod("onTouchableRects", rects.map { listOf(it.left.toDouble(), it.top.toDouble(), it.width().toDouble(), it.height().toDouble()) })
    }
    hostView.didLongPressTab = { index, identifier, title ->
      channel.invokeMethod("onTabLongPress", mapOf("index" to index, "identifier" to identifier, "title" to title))
    }
    hostView.didRequestLogin = { index, identifier, title ->
      channel.invokeMethod("onLoginRequest", mapOf("index" to index, "identifier" to identifier, "title" to title))
    }
    hostView.loginStateDidChange = { loggedIn -> channel.invokeMethod("onLoginStateChange", loggedIn) }
    hostView.didApplyManifest = { source -> channel.invokeMethod("onManifestApply", source) }
    hostView.didPostLifecycleEvent = { name, userInfo ->
      android.os.Handler(android.os.Looper.getMainLooper()).post {
        channel.invokeMethod("onLifecycleEvent", mapOf("name" to name, "userInfo" to userInfo))
      }
    }
    hostView.didFailManifest = { message -> channel.invokeMethod("onManifestFail", message) }
    applyLoggedIn(arguments["loggedIn"])
    // [EN] Before the configuration, so it is built once, in this language. [CN] 在配置之前，使 TabBar 以该语言只创建一次。
    hostView.language = (arguments["language"] as? String)?.takeIf { it.isNotEmpty() }
    hostView.tabBarHidden = arguments["tabBarHidden"] == true
    hostView.animationSpeed = (arguments["playbackSpeed"] as? Number)?.toFloat() ?: 0f
    hostView.animationLoops = arguments["playbackLoops"] == true
    hostView.titlePositionAdjustment = titleOffset(arguments["titlePositionAdjustment"])
    hostView.plusButtonBadgeValue = arguments["plusButtonBadgeValue"] as? String
    hostView.badgeAnimationType = badgeAnimation(arguments["badgeAnimation"])
    hostView.answeredTapNumber = (arguments["answeredTapNumber"] as? Number)?.toInt() ?: 0
    hostView.selectedIndex = (arguments["selectedIndex"] as? Number)?.toInt() ?: -1
    hostView.badgeValues = (arguments["badgeValues"] as? List<*>)?.map { it?.toString().orEmpty() } ?: emptyList()
    hostView.badgeAttributes = badgeStyles(arguments["badgeStyles"])
    hostView.plusButtonBadgeAttributes = badgeStyle(arguments["plusButtonBadge"])
    hostView.tabCoverImages = (arguments["tabCoverImages"] as? List<*>).orEmpty()
    hostView.tabCoverDarkImages = (arguments["tabCoverDarkImages"] as? List<*>).orEmpty()
    hostView.setConfigurationJSON(arguments["configuration"] as? String)
    // [EN] The manifest to download, after the configuration: the manifest's keys are under the app's own ones.
    // [CN] 要下载的清单，在配置之后：清单的键位于 App 自己的键之下。
    (arguments["manifestURL"] as? String)?.takeIf { it.isNotEmpty() }?.let { hostView.manifestURL = it }
  }

  override fun getView(): View = hostView

  override fun dispose() {
    channel.setMethodCallHandler(null)
    hostView.configuration = null
  }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    when (call.method) {
      "setConfiguration" -> if (!hostView.setConfigurationJSON(call.arguments as? String)) hostView.configuration = null
      "setSelectedIndex" -> {
        // [EN] An index, or an answer to a tap: the index and the tap's number. [CN] 下标，或对点击的应答：下标与点击编号。
        val answer = call.arguments as? Map<*, *>
        hostView.answeredTapNumber = (answer?.get("answeredTapNumber") as? Number)?.toInt() ?: 0
        hostView.selectedIndex = ((answer?.get("index") ?: call.arguments) as? Number)?.toInt() ?: -1
      }
      "setBadgeValues" -> hostView.badgeValues = (call.arguments as? List<*>)?.map { it?.toString().orEmpty() } ?: emptyList()
      "setPlusButtonBadgeValue" -> hostView.plusButtonBadgeValue = call.arguments as? String
      "setBadgeAnimation" -> hostView.badgeAnimationType = badgeAnimation(call.arguments)
      "setBadgeStyles" -> hostView.badgeAttributes = badgeStyles(call.arguments)
      "setPlusButtonBadge" -> hostView.plusButtonBadgeAttributes = badgeStyle(call.arguments)
      "setTabCoverImages" -> hostView.tabCoverImages = (call.arguments as? List<*>).orEmpty()
      "setTabCoverDarkImages" -> hostView.tabCoverDarkImages = (call.arguments as? List<*>).orEmpty()
      "setLoggedIn" -> applyLoggedIn(call.arguments)
      "setTabBarHidden" -> hostView.tabBarHidden = call.arguments == true
      "setPlaybackSpeed" -> hostView.animationSpeed = (call.arguments as? Number)?.toFloat() ?: 0f
      "setPlaybackLoops" -> hostView.animationLoops = call.arguments == true
      "playAllAnimations" -> hostView.playAllAnimations()
      "setAnimationsPaused" -> hostView.animationsPaused = call.arguments as? Boolean ?: false
      "setTitlePositionAdjustment" -> hostView.titlePositionAdjustment = titleOffset(call.arguments)
      "simulateMemoryWarning" -> return result.success(hostView.simulateMemoryWarning())
      "setLanguage" -> hostView.language = (call.arguments as? String)?.takeIf { it.isNotEmpty() }
      "setManifestURL" -> (call.arguments as? String)?.takeIf { it.isNotEmpty() }?.let { hostView.manifestURL = it }
      else -> return result.notImplemented()
    }
    result.success(null)
  }

  /** A Flutter asset, its best resolution variant first (`2.0x/`, `3.0x/`...). Flutter asset，优先取最合适的分辨率版本。 */
  private fun assetImage(path: String): Drawable? {
    val directory = path.substringBeforeLast('/', "")
    val file = path.substringAfterLast('/')
    val screenScale = hostView.resources.displayMetrics.density
    val variants = listOf(4f, 3f, 2f, 1.5f)
    val scales = variants.filter { it >= screenScale }.sorted() + variants.filter { it < screenScale } + 1f
    for (scale in scales) {
      val variant = if (scale == 1f) path else listOf(directory, "${scale}x", file).filter { it.isNotEmpty() }.joinToString("/")
      val bytes = runCatching {
        hostView.context.assets.open(binding.flutterAssets.getAssetFilePathByName(variant)).use { it.readBytes() }
      }.getOrNull() ?: continue
      val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: continue
      // A `3.0x` image is three pixels per point. `3.0x` 的图片每点三个像素。
      bitmap.density = (DisplayMetrics.DENSITY_DEFAULT * scale).toInt()
      return BitmapDrawable(hostView.resources, bitmap)
    }
    return null
  }

  /** [EN] [horizontal, vertical], or null for the configuration's offset. [CN] [水平, 垂直]；null 时使用配置中的偏移。 */
  private fun titleOffset(value: Any?): CYLOffset? = (value as? List<*>)?.takeIf { it.size >= 2 }?.let { offset ->
    val horizontal = (offset[0] as? Number)?.toFloat() ?: return@let null
    val vertical = (offset[1] as? Number)?.toFloat() ?: return@let null
    CYLOffset(horizontal, vertical)
  }

  /** [EN] A bool sets the app's login state; null leaves it to the state the library cached. [CN] 布尔值设置 App 的登录状态；null 时使用库缓存的状态。 */
  private fun applyLoggedIn(value: Any?) {
    if (value is Boolean) hostView.loggedIn = value else hostView.resetLoggedIn()
  }

  private fun badgeStyle(value: Any?): Map<String, Any?>? =
    (value as? Map<*, *>)?.entries?.associate { (key, entry) -> key.toString() to entry }

  private fun badgeStyles(value: Any?): List<Map<String, Any?>?> = (value as? List<*>)?.map(::badgeStyle).orEmpty()

  private fun badgeAnimation(value: Any?): CYLEnums.CYLBadgeAnimationType =
    CYLEnums.CYLBadgeAnimationType.values().firstOrNull { it.rawValue == (value as? Number)?.toInt() } ?: CYLEnums.CYLBadgeAnimationType.None

  private companion object {
    const val ASSET_PREFIX = "flutter-asset:"
  }
}
