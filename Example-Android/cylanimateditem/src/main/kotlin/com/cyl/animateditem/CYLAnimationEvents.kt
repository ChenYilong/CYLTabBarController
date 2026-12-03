package com.cyl.animateditem

/**
 * [EN] The animation moment names, owned by CYLAnimatedItemView (docs/Animated-Item-Badge-CrossPlatform.md, D8): the item posts them
 *      through CYLDeallocBlockExecutor's generic custom-event API. CYLDeallocBlockExecutor 1.4.0 no longer defines these constants
 *      (its commit 5ae99f8 keeps component event names out of the library; the strings did not change), so they live here, with
 *      the same strings as on iOS, HarmonyOS and the Mini Program: an observer registered with an equal string keeps working.
 *      Naming rule for a new name: `<owner>.<moment>`.
 * [CN] 动画时机的事件名，归 CYLAnimatedItemView 所有（docs/Animated-Item-Badge-CrossPlatform.md，D8）：条目通过
 *      CYLDeallocBlockExecutor 的通用自定义事件 API 发出它们。CYLDeallocBlockExecutor 1.4.0 不再定义这些常量（其提交 5ae99f8
 *      把组件事件名移出库，字符串未变），因此放在这里，字符串与 iOS、鸿蒙、小程序相同：用相同字符串注册的观察者继续有效。
 *      新事件名的命名规则：`<owner>.<moment>`。
 */
object AnimationEvents {
    const val didStart = "cyl.animation.didStart"
    const val didPause = "cyl.animation.didPause"
    const val didResume = "cyl.animation.didResume"
    const val didStop = "cyl.animation.didStop"
}
