/**
 * [EN] cyl-tab-bar-item: an animated icon and a title, the mini program counterpart of the iOS CYLFlatDesignTabBarItem
 *      (CYLTabBarController/CYLFlatDesignTabBar). Its properties and methods keep the iOS names (the comparison table
 *      is in docs/WeChat-Mini-Program.md). The icon is an image, or an animation picked by file type: Lottie (.json)
 *      through cyl-animated-item-lottie-miniprogram, PAG (.pag) and Rive (.riv) through their components. cyl-tab-bar renders one
 *      per tab; it also works alone. Events: `itemtap`, `change` (CYLFlatDesignTabBarItemDidChange).
 * [CN] cyl-tab-bar-item：动画图标与标题，对应 iOS 的 CYLFlatDesignTabBarItem（CYLTabBarController/CYLFlatDesignTabBar）。
 *      属性与方法沿用 iOS 的名称（对比表见 docs/WeChat-Mini-Program.md）。图标为图片，或按文件类型选择的动画：Lottie（.json）
 *      通过 cyl-animated-item-lottie-miniprogram，PAG（.pag）与 Rive（.riv）通过各自的组件。cyl-tab-bar 为每个 Tab 渲染一个；
 *      它也可以单独使用。事件：`itemtap`、`change`（CYLFlatDesignTabBarItemDidChange）。
 */
const { cylItemModel, cylStateKey } = require('./cyl_tab_bar_item_model');
const { CYLTabBarItemStyle, cylTabBarItemStyle } = require('../cyl-tab-bar/cyl_tab_bar_item_style');

const CYL_PROPERTIES = ['title', 'image', 'selectedImage', 'index', 'titlePositionAdjustment', 'imagePositionAdjustment',
  'imageInsets', 'lottieFilePath', 'lottieURL', 'lottieSizeValue', 'enabled', 'selected', 'badgeValue', 'badgeColor',
  'badgeSize', 'badgeContentInset', 'badgePositionAdjustment', 'badgeAnimation', 'badgeBoxStyle', 'layoutCentered', 'backgroundColor',
  'selectedBackgroundColor', 'titleTextAttributes', 'badgeTextAttributes', 'standardAppearance', 'animationPath',
  'animationSize', 'imageSize', 'iconTint', 'selectedIconTint', 'animationTint', 'animationDarkTint', 'animationRenderingMode', 'label', 'animationColors', 'loopsWhenUnselected',
  'animationClass', 'animationDuration', 'itemStyle', 'glassLensStyle', 'isDark', 'animationSpeed', 'animationLoop'];

Component({
  properties: {
    /** [EN] UITabBarItem / CYLFlatDesignTabBarItem `title`. [CN] 标题。 */
    title: { type: String, value: '' },
    /** [EN] `image`: a path or URL. [CN] 图片：路径或 URL。 */
    image: { type: String, value: '' },
    /** [EN] `selectedImage`. [CN] 选中图片。 */
    selectedImage: { type: String, value: '' },
    /** [EN] `index` in the tab bar. [CN] 在 TabBar 中的序号。 */
    index: { type: Number, value: 0 },
    /** [EN] `titlePositionAdjustment`: "{h, v}", [h, v] or {horizontal, vertical}. [CN] 标题偏移。 */
    titlePositionAdjustment: { type: null, value: null },
    /** [EN] `imagePositionAdjustment`: as above. [CN] 图片偏移。 */
    imagePositionAdjustment: { type: null, value: null },
    /** [EN] `imageInsets`: "{t, l, b, r}", a list or a dictionary. [CN] 图片内边距。 */
    imageInsets: { type: null, value: null },
    /** [EN] `lottieFilePath`: a package path. [CN] Lottie 文件路径（包内路径）。 */
    lottieFilePath: { type: String, value: '' },
    /** [EN] `lottieURL`: a network URL. [CN] Lottie 网络地址。 */
    lottieURL: { type: String, value: '' },
    /** [EN] `lottieSizeValue`: "{w, h}". [CN] Lottie 尺寸。 */
    lottieSizeValue: { type: null, value: null },
    /** [EN] `enabled` (default YES). [CN] 是否可用（默认 YES）。 */
    enabled: { type: Boolean, value: true },
    /** [EN] The selected state (UIControl `selected` of the tab bar button). [CN] 选中状态。 */
    selected: { type: Boolean, value: false },
    /** [EN] `badgeValue`: a text, or "•" for a dot; "" hides it. [CN] 角标文字，"•" 为小红点；"" 隐藏。 */
    badgeValue: { type: String, value: '' },
    /** [EN] `badgeColor`. [CN] 角标颜色。 */
    badgeColor: { type: String, value: '' },
    /** [EN] `badgeSize`: "{w, h}"; zero sizes itself. [CN] 角标尺寸；为 0 时自动计算。 */
    badgeSize: { type: null, value: null },
    /** [EN] `badgeContentInset` (default {1, 6, 1, 6}). [CN] 角标内容内边距（默认 {1, 6, 1, 6}）。 */
    badgeContentInset: { type: null, value: null },
    /** [EN] `badgePositionAdjustment`. [CN] 角标偏移。 */
    badgePositionAdjustment: { type: null, value: null },
    /**
     * [EN] The badge animation, as CYLBadgeAnimationType: "breathe", "scale", "shake", "bounce" (repeating) or
     *      "scaleOnce"; "" none.
     * [CN] 角标动画，对应 CYLBadgeAnimationType："breathe"、"scale"、"shake"、"bounce"（重复）或 "scaleOnce"；"" 为无。
     */
    badgeAnimation: { type: String, value: '' },
    /** [EN] The box of `minimumSize` / `contentInsets` as CSS (cyl-tab-bar sets it); it wins over `badgeContentInset` and `badgeSize`. [CN] `minimumSize` / `contentInsets` 的尺寸 CSS（由 cyl-tab-bar 设置）；优先于 `badgeContentInset` 与 `badgeSize`。 */
    badgeBoxStyle: { type: String, value: '' },
    /** [EN] `layoutCentered`: centers the title without an image, or the image without a title. [CN] 无图片时标题居中，或无标题时图片居中。 */
    layoutCentered: { type: Boolean, value: false },
    /** [EN] `backgroundColor`. [CN] 背景色。 */
    backgroundColor: { type: String, value: '' },
    /** [EN] `selectedBackgroundColor`. [CN] 选中背景色。 */
    selectedBackgroundColor: { type: String, value: '' },
    /** [EN] `setTitleTextAttributes:forState:` as {normal: {…}, selected: {…}}. [CN] 各状态的标题文字属性。 */
    titleTextAttributes: { type: Object, value: null },
    /** [EN] `setBadgeTextAttributes:forState:` as {normal: {…}, selected: {…}}. [CN] 各状态的角标文字属性。 */
    badgeTextAttributes: { type: Object, value: null },
    /** [EN] `standardAppearance` (UITabBarAppearance-like), used while selected. [CN] 选中时使用的外观。 */
    standardAppearance: { type: Object, value: null },
    /** [EN] An animation file of any library (.json, .pag, .riv), like CYLTabBarAnimationFilePath. [CN] 任意动画库的文件。 */
    animationPath: { type: String, value: '' },
    /** [EN] The animation's size, like CYLTabBarAnimationSize. [CN] 动画尺寸。 */
    animationSize: { type: null, value: null },
    /** [EN] The image's size (CYLTabBarItemImageURLSize). [CN] 图片尺寸。 */
    imageSize: { type: null, value: null },
    /** [EN] keypath -> color for the animation (CYLTabBarAnimationColors). [CN] 动画的 keypath -> 颜色。 */
    animationColors: { type: Object, value: null },
    /** [EN] Loops while unselected (CYLTabBarLottieLoopsWhenUnselected). [CN] 未选中时循环播放。 */
    loopsWhenUnselected: { type: Boolean, value: false },
    /** [EN] The icon tint (CYLTabBarItemIconColor), "" for none. [CN] 图标着色。 */
    iconTint: { type: String, value: '' },
    /** [EN] The selected icon tint (CYLTabBarItemSelectedIconColor). [CN] 选中图标着色。 */
    selectedIconTint: { type: String, value: '' },
    /**
     * [EN] The animation's one color (the `tint` option): "title" (this state's title color), a color, or '' for none.
     * [CN] 动画的单一颜色（`tint` 选项）："title"（当前状态的标题颜色）、颜色，或 '' 表示不着色。
     */
    animationTint: { type: String, value: '' },
    /** [EN] The `darkTint` option: the dark color of a fixed `animationTint`. [CN] `darkTint` 选项：固定 `animationTint` 的深色颜色。 */
    animationDarkTint: { type: String, value: '' },
    /** [EN] The `renderingMode` option: '' (unset), 'automatic', 'alwaysTemplate' or 'alwaysOriginal'; applies only without a tint. [CN] `renderingMode` 选项；仅在没有着色时生效。 */
    animationRenderingMode: { type: String, value: '' },
    /** [EN] The accessibility label (default: the title, with the badge). [CN] 无障碍标签（默认：标题与角标）。 */
    label: { type: String, value: '' },
    /** [EN] The tap animation class name (CYLTabBarControllerTabButtonTapAnimation). [CN] 点击动画类名。 */
    animationClass: { type: String, value: '' },
    /** [EN] The tap animation's duration in ms. [CN] 点击动画时长（毫秒）。 */
    animationDuration: { type: Number, value: 400 },
    /**
     * [EN] CYLTabBarItemStyle (cyl-tab-bar/cyl_tab_bar_item_style.js): "flat" (default) or "liquidGlass", the selected
     *      item on a frosted glass lens. cyl-tab-bar sets it for every item.
     * [CN] CYLTabBarItemStyle（cyl-tab-bar/cyl_tab_bar_item_style.js）："flat"（默认）或 "liquidGlass"，选中的 Item 位于
     *      磨砂玻璃透镜上。cyl-tab-bar 为每个 Item 设置。
     */
    itemStyle: { type: String, value: CYLTabBarItemStyle.flat },
    /** [EN] Dark appearance of the glass (cyl-tab-bar passes its skin). [CN] 玻璃的深色外观（cyl-tab-bar 传入其皮肤）。 */
    isDark: { type: Boolean, value: false },
    /** [EN] A card is open over the bar: the pressed look is reset (docs/Tab-Card.md: when the card takes over, the pressed tab's pressed look is reset). [CN] 卡片在 TabBar 之上打开：按压外观被重置（docs/Tab-Card.md：卡片接管时，被按 Tab 的按压外观被重置）。 */
    cardOpen: { type: Boolean, value: false },
    /**
     * [EN] CYLGlassLensStyle of the lens with liquidGlass: "regular" (default) or "skeuomorphic". cyl-tab-bar sets it.
     * [CN] liquidGlass 下透镜的 CYLGlassLensStyle："regular"（默认）或 "skeuomorphic"。cyl-tab-bar 为其设置。
     */
    glassLensStyle: { type: String, value: 'regular' },
    /**
     * [EN] Whether the lens springs in when this item becomes selected (cyl-tab-bar sets it for a tap on its own instance only).
     * [CN] 本 Item 被选中时透镜是否弹入（cyl-tab-bar 只在自己实例上的点击时设置）。
     */
    lensAnimated: { type: Boolean, value: false },
    /**
     * [EN] The px offset the lens travels from (cyl-glass-lens `travelX`); set by the bar for the tab a tap travels to.
     * [CN] 透镜移动的起点 px 偏移（cyl-glass-lens 的 `travelX`）；由 TabBar 为点击移动到的 Tab 设置。
     */
    lensTravelX: { type: Number, value: 0 },
    /** [EN] The duration of that travel, ms (cyl-tab-bar sets it with the offset: longer for further tabs). [CN] 该移动的时长，毫秒（与偏移一同由 TabBar 设置：更远的 Tab 更长）。 */
    lensTravelMs: { type: Number, value: 0 },
    /** [EN] Whether this tab carries the glass lens, set by the bar: the selected tab, or the tab held by a touch (the lens moves to it, and the selected tab loses it). null: the selected state decides. [CN] 此 Tab 是否带有玻璃透镜，由 TabBar 设置：选中的 Tab，或被触摸按住的 Tab（透镜移到它上面，选中的 Tab 失去透镜）。null：由选中状态决定。 */
    lensOn: { type: Boolean, value: null },
    /** [EN] Playback speed of the icon animation, above 0, applied live. [CN] 图标动画的播放速度，大于 0，实时生效。 */
    animationSpeed: { type: Number, value: 1 },
    /** [EN] Repeats the icon animation until turned off, applied live. [CN] 重复播放图标动画直到关闭，实时生效。 */
    animationLoop: { type: Boolean, value: false },
  },

  data: {
    m: {},
    cylItemStyle: CYLTabBarItemStyle.flat,
  },

  observers: {
    [CYL_PROPERTIES.join(', ')]: function () {
      this.cylUpdate();
    },
    itemStyle(value) {
      this.setData({ cylItemStyle: cylTabBarItemStyle(value) });
    },
  },

  lifetimes: {
    attached() {
      this.cylAttributes = { title: {}, badge: {} };
      this.cylUpdate();
    },
  },

  methods: {
    cylUpdate() {
      const properties = { ...this.data };
      ['title', 'badge'].forEach((kind) => {
        const set = this.cylAttributes?.[kind];
        if (set && Object.keys(set).length > 0) {
          properties[`${kind}TextAttributes`] = { ...properties[`${kind}TextAttributes`], ...set };
        }
      });
      const model = cylItemModel(properties);
      model.itemStyle += `animation-duration: ${this.data.animationDuration}ms;`;
      const signature = JSON.stringify(CYL_PROPERTIES.map((key) => this.data[key]));
      this.setData({ m: model });
      if (this.cylSignature !== undefined && this.cylSignature !== signature) {
        // [EN] CYLFlatDesignTabBarItemDidChange. [CN] 对应 CYLFlatDesignTabBarItemDidChange。
        this.triggerEvent('change', { index: this.data.index });
      }
      this.cylSignature = signature;
    },

    cylOnTap() {
      if (this.data.enabled === false) {
        return;
      }
      this.triggerEvent('itemtap', { index: this.data.index });
    },

    /**
     * [EN] `-setTitleTextAttributes:forState:`; state: "normal" / "selected" or UIControlState 0 / 4.
     * [CN] `-setTitleTextAttributes:forState:`；state 为 "normal" / "selected"，或 UIControlState 0 / 4。
     */
    cylSetTitleTextAttributes(attributes, state) {
      this.cylAttributes.title[cylStateKey(state)] = attributes || null;
      this.cylUpdate();
    },

    /** [EN] `-titleTextAttributesForState:`. [CN] 返回指定状态的标题文字属性。 */
    cylTitleTextAttributesForState(state) {
      const key = cylStateKey(state);
      return this.cylAttributes.title[key] || this.data.titleTextAttributes?.[key] || null;
    },

    /** [EN] `-setBadgeTextAttributes:forState:`. [CN] 设置指定状态的角标文字属性。 */
    cylSetBadgeTextAttributes(attributes, state) {
      this.cylAttributes.badge[cylStateKey(state)] = attributes || null;
      this.cylUpdate();
    },

    /** [EN] `-badgeTextAttributesForState:`. [CN] 返回指定状态的角标文字属性。 */
    cylBadgeTextAttributesForState(state) {
      const key = cylStateKey(state);
      return this.cylAttributes.badge[key] || this.data.badgeTextAttributes?.[key] || null;
    },

    /**
     * [EN] `-actualBadgeSuperView`: the node that hosts the badge, as {component, selector}.
     * [CN] `-actualBadgeSuperView`：承载角标的节点，返回 {component, selector}。
     */
    cylActualBadgeSuperView() {
      return { component: this, selector: '.cyl-item-icon-box' };
    },

    /** [EN] `tabBarButton`: this component. [CN] `tabBarButton`：本组件。 */
    cylTabBarButton() {
      return this;
    },

    /** [EN] `cylflatdesign_tabBarController`: the cyl-tab-bar that holds this item, or null. [CN] 所属的 cyl-tab-bar，没有时为 null。 */
    cylTabBarController() {
      // [EN] The component whose template holds this item: cyl-tab-bar, or a page when the item is used alone.
      // [CN] 模板中包含本 Item 的组件：cyl-tab-bar；单独使用时为页面。
      const owner = typeof this.selectOwnerComponent === 'function' ? this.selectOwnerComponent() : null;
      return owner && typeof owner.cylSelectAdjacent === 'function' ? owner : null;
    },

    /**
     * [EN] The icon component (cyl-animated-item), which plays and stops its engine view. [CN] 图标组件（cyl-animated-item），由它播放与停止引擎视图。
     */
    cylAnimationView() {
      return this.selectComponent('#cyl-item-icon');
    },

    /**
     * [EN] Plays the animation from its first frame (a tab that becomes selected), or `offset` seconds in, to continue
     *      a playback another tab bar started.
     * [CN] 从首帧播放动画（Tab 被选中时），或从第 `offset` 秒开始，以继续另一个 TabBar 已开始的播放。
     */
    cylPlayAnimation(offset) {
      const view = this.cylAnimationView();
      if (view && typeof view.cylPlayFromStart === 'function') {
        view.cylPlayFromStart(offset);
      }
    },

    /** [EN] Stops the animation on its resting frame. [CN] 停止动画并显示静止帧。 */
    cylStopAnimation() {
      const view = this.cylAnimationView();
      if (view && typeof view.stopAnimation === 'function') {
        view.stopAnimation();
      } else if (view && typeof view.cylStop === 'function') {
        view.cylStop();
      }
    },
  },
});
