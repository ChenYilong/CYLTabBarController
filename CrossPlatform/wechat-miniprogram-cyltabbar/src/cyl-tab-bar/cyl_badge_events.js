/**
 * [EN] The badge moment names, owned by cyl-tab-bar. CYLDeallocBlockExecutor 1.4.0 no longer defines them (its commit 5ae99f8 keeps
 *      component event names out of the library; the strings did not change), so they live here, the same strings as on iOS, Android
 *      and HarmonyOS. Naming rule for a new name: `<owner>.<moment>`.
 * [CN] 角标时机的事件名，归 cyl-tab-bar 所有。CYLDeallocBlockExecutor 1.4.0 不再定义它们（其提交 5ae99f8 把组件事件名移出库，
 *      字符串未变），因此放在这里，字符串与 iOS、Android、鸿蒙相同。新事件名的命名规则：`<owner>.<moment>`。
 */
const BadgeEvents = {
  didShow: 'cyl.badge.didShow',
  didClear: 'cyl.badge.didClear',
  didBecomeReady: 'cyl.badge.didBecomeReady',
  animationDidStart: 'cyl.badge.animationDidStart',
  animationDidStop: 'cyl.badge.animationDidStop',
}

module.exports = { BadgeEvents }
