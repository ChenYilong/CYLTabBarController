/**
 * [EN] cyl-glass-lens: the Liquid Glass lens behind a selected item, one component for every place that shows it:
 *      cyl-tab-bar-item (a selected tab, CYLTabBarItemStyle liquidGlass) and cyl-tab-bar (the selected plus button with
 *      CYLPlusButtonShowsSelection on Liquid Glass), so both have the same center, size, insets, color, rim and spring.
 *      It fills the positioned parent (the slot) 4 px from its top and bottom, like the iOS lens. Decoration only:
 *      hidden from accessibility.
 * [CN] cyl-glass-lens：选中项后面的液态玻璃透镜，所有显示它的地方共用这一个组件：cyl-tab-bar-item（选中的 Tab，
 *      CYLTabBarItemStyle liquidGlass）与 cyl-tab-bar（液态玻璃下开启 CYLPlusButtonShowsSelection 时选中的 PlusButton），
 *      因此两者的中心、尺寸、间距、颜色、亮边与弹入动画一致。它占满有定位的父视图（该位置），距上下各 4 px，与 iOS
 *      透镜一致。仅为装饰：对无障碍隐藏。
 */
Component({
  properties: {
    /** [EN] Dark appearance (the bar's skin). [CN] 深色外观（TabBar 的皮肤）。 */
    isDark: { type: Boolean, value: false },
    /**
     * [EN] CYLGlassLensStyle (cyl-tab-bar/cyl_tab_bar_item_style.js): "regular" (default) or "skeuomorphic".
     * [CN] CYLGlassLensStyle（cyl-tab-bar/cyl_tab_bar_item_style.js）："regular"（默认）或 "skeuomorphic"。
     */
    lensStyle: { type: String, value: 'regular' },
    /**
     * [EN] Whether the lens springs in when it is created (default true, as a lens used alone). cyl-tab-bar sets it only for a tap
     *      on the same bar instance: a bar shown by a page switch, a followed or a route-synced selection draws the lens at
     *      once, in its final state, so no frame shows it growing from nothing next to the previous page's finished lens.
     * [CN] 透镜创建时是否弹入（默认 true，单独使用时）。cyl-tab-bar 只在同一个 TabBar 实例上的点击时开启：页面切换后显示的
     *      TabBar、被跟随或由路由同步的选中项会立即以最终状态绘制透镜，不会出现从无到有生长、而上一页的透镜已完整显示的帧。
     */
    animated: { type: Boolean, value: true },
    /**
     * [EN] The px offset the lens starts from, the previous tab's left minus its own (cyl-tab-bar sets it for a tap to a
     *      neighbour; 0 = no travel). The lens travels to its place in 0.77 s for a neighbour, longer for further tabs (cyl-glass-lens/index.wxss).
     * [CN] 透镜开始移动的 px 偏移：上一个 Tab 的左边缘减去自己的（cyl-tab-bar 在点击相邻 Tab 时设置；0 = 不移动）。
     *      透镜在 0.77 s 内移到自己的位置（cyl-glass-lens/index.wxss）。
     */
    travelX: { type: Number, value: 0 },
    /** [EN] The duration of the travel, ms (0 = the default 770 ms of a neighbour). [CN] 移动的时长，毫秒（0 = 相邻 Tab 的默认 770 ms）。 */
    travelMs: { type: Number, value: 0 },
  },
});
