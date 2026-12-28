/**
 * [EN] The tint check page: F1 to F6, each as original and as template, drawn by cyl-tab-bar-item on a white page. The box is
 *      61.53125 pt (61 17/32), which the 402 x 874 pt screenshot shows at 0.78 px per pt: 47.99 px, the iOS table's 1x size of 48 px.
 *      The origins sit on whole device pixels (multiples of 13 screenshot px), so each icon is resampled only at its colour edges.
 *      Every attribute set goes through the library's own configuration reader (cylReadConfiguration), so the tint decision
 *      (CYLTabBarItemIconRenderingMode, CYLTabBarItemIconColor) goes through the same function the tab bar calls, with this page's own
 *      environment. The page has no tab bar.
 * [CN] 着色检查页：F1 到 F6，各有原图与模板两种，由 cyl-tab-bar-item 绘制在白色页面上。图标框为 61.53125 pt（61 17/32），在 402 x 874 pt 的截图中
 *      按 0.78 px/pt 在截图中显示为 47.99 px，即 iOS 表 48 px 的 1 倍尺寸。原点落在整数设备像素上（截图中 13 px 的倍数），因此每个图标只在颜色边缘被重采样。每组属性都经库自身的配置
 *      读取器（cylReadConfiguration）处理，因此着色决定（CYLTabBarItemIconRenderingMode、CYLTabBarItemIconColor）经由 TabBar
 *      所调用的同一函数，环境为本页自己的值。本页没有 TabBar。
 */
const { cylReadConfiguration } = require('cyl-tab-bar-controller-miniprogram/cyl-tab-bar/cyl_configuration');

const FIXTURES = ['F1', 'F2', 'F3', 'F4', 'F5', 'F6'];
const MODES = ['original', 'template'];
// [EN] The template tint, the same blue the expected values are computed with. [CN] 模板着色，与期望值计算所用的蓝色相同。
const TINT = '#0000FF';
// [EN] 0.78 px per pt: 61.53125 pt (61 17/32) is 47.99 px, the largest 1/32 step below 48 px. The origins 116.65625 and 233.3125 pt, and 166.65625 pt + 100 pt per row, are 90.99, 181.98 and 129.99 + 78 n px: whole device pixels, multiples of 13 screenshot px. [CN] 0.78 px/pt：61.53125 pt（61 17/32）为 47.99 px，是低于 48 px 的最大 1/32 步长。原点 116.65625 与 233.3125 pt、以及 166.65625 pt 加每行 100 pt，分别为 90.99、181.98 与 129.99 + 78n px：落在整数设备像素上（截图中 13 px 的倍数）。
const ICON_SIZE = 61.53125;
const COLUMN_LEFT = { original: 116.65625, template: 233.3125 };
const ROW_TOP = 166.65625;
const ROW_STEP = 100;
// [EN] The bar's environment with no app version, theme or strings: enough for the item model. [CN] TabBar 的环境（无应用版本、主题与字符串），足以生成条目模型。
const ENVIRONMENT = { systemTheme: 'light', appVersion: '', strings: {}, symbolsByTheme: {}, imageBasePath: '', animationBasePath: '', themeIdentifier: '' };

function cellFor(fixture, mode, row) {
  const attributes = {
    CYLTabBarItemIdentifier: `${fixture}-${mode}`,
    CYLTabBarItemTitle: '',
    CYLTabBarItemImage: `/pages/tint-check/images/${fixture}.png`,
    CYLTabBarItemIconRenderingMode: mode,
    CYLTabBarItemIconColor: TINT,
    CYLTabBarItemImageURLSize: `{${ICON_SIZE}, ${ICON_SIZE}}`,
  };
  const item = cylReadConfiguration({ CYLTabBarControllerTabBarItemsAttributes: [attributes] }, ENVIRONMENT).items[0];
  return {
    id: `${fixture}-${mode}`,
    mode,
    image: item.image,
    selectedImage: item.selectedImage,
    iconTint: item.iconTint,
    templateIcon: item.templateIcon,
    size: `{${item.imageSize.width}, ${item.imageSize.height}}`,
    left: COLUMN_LEFT[mode],
    top: ROW_TOP + row * ROW_STEP,
  };
}

Page({
  data: {
    rows: [],
  },

  onLoad() {
    const rows = FIXTURES.map((fixture, row) => ({
      fixture,
      top: ROW_TOP + row * ROW_STEP,
      cells: MODES.map((mode) => cellFor(fixture, mode, row)),
    }));
    this.setData({ rows });
  },
});
