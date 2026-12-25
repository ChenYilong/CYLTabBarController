/**
 * [EN] A page behavior for CYLTabBarControllerSwipeToSwitchTab: add it to a tab page and bind its handlers on the
 *      page's root view (bindtouchstart="cylOnSwipeStart" bindtouchend="cylOnSwipeEnd"); a horizontal swipe of more
 *      than 60 px calls the custom tab bar's cyl_swipe(step): 1 when the finger moved left, -1 when it moved right. The
 *      custom tab bar forwards it to cyl-tab-bar's cylSelectAdjacent() (1 = the next tab), which does nothing when the key is off; on a
 *      right-to-left page it passes -step, because the bar is mirrored (a custom tab bar
 *      does not take the page's direction, so the app sets it on the bar).
 * [CN] 用于 CYLTabBarControllerSwipeToSwitchTab 的页面 behavior：加到 Tab 页面上，并在页面根视图上绑定处理函数
 *      （bindtouchstart="cylOnSwipeStart" bindtouchend="cylOnSwipeEnd"）；超过 60 px 的水平滑动会调用自定义 TabBar 的
 *      cyl_swipe(step)：手指向左为 1，向右为 -1。自定义 TabBar 把它转给 cyl-tab-bar 的 cylSelectAdjacent()（1 为下一个 Tab），
 *      该键关闭时不做任何事；从右到左的页面上 TabBar 是镜像的，因此应传入 -step（自定义 TabBar 不继承页面的方向，须由 App 在 TabBar 上设置）。
 */
const CYL_SWIPE_DISTANCE = 60

module.exports = Behavior({
  methods: {
    cylOnSwipeStart(event) {
      const touch = event.touches?.[0]
      this.cylSwipeStart = touch ? {x: touch.clientX, y: touch.clientY} : null
    },
    cylOnSwipeEnd(event) {
      const start = this.cylSwipeStart
      const touch = event.changedTouches?.[0]
      this.cylSwipeStart = null
      if (!start || !touch) {
        return
      }
      const dx = touch.clientX - start.x
      const dy = touch.clientY - start.y
      if (Math.abs(dx) < CYL_SWIPE_DISTANCE || Math.abs(dx) < Math.abs(dy) * 2) {
        return
      }
      const tabBar = typeof this.getTabBar === 'function' ? this.getTabBar() : null
      if (tabBar && typeof tabBar.cyl_swipe === 'function') {
        tabBar.cyl_swipe(dx < 0 ? 1 : -1)
      }
    },
  },
})
