/**
 * [EN] The tint check page: F1 to F6, each as original and as template, drawn by cyl-tab-bar-item on a white page. The box is
 *      60 pt, which the 390 x 844 pt simulator screenshot (312 px wide) shows at 0.8 px per pt: exactly 48 px, the iOS table's 1x size.
 *      The origins are multiples of 5 pt (4 px), so every box edge falls on a screenshot pixel boundary and each image pixel maps to one
 *      screenshot pixel. The page is registered at run time by the untracked runner; it is not in the shipped app.json.
 *      Every attribute set goes through the library's own configuration reader (cylReadConfiguration), so the tint decision
 *      (CYLTabBarItemIconRenderingMode, CYLTabBarItemIconColor) goes through the same function the tab bar calls, with this page's own
 *      environment. The page has no tab bar.
 * [CN] 着色检查页：F1 到 F6，各有原图与模板两种，由 cyl-tab-bar-item 绘制在白色页面上。图标框为 60 pt，在 390 x 844 pt 的模拟器截图（宽 312 px）中
 *      按 0.8 px/pt 显示为恰好 48 px，即 iOS 表 48 px 的 1 倍尺寸。原点为 5 pt（4 px）的倍数，因此每个图标框的边都落在截图像素边界上，每个图片像素对应一个截图像素。
 *      本页由未纳入版本库的运行器在运行时注册；它不在随包发布的 app.json 中。每组属性都经库自身的配置
 *      读取器（cylReadConfiguration）处理，因此着色决定（CYLTabBarItemIconRenderingMode、CYLTabBarItemIconColor）经由 TabBar
 *      所调用的同一函数，环境为本页自己的值。本页没有 TabBar。
 */
const { cylReadConfiguration } = require('cyl-tab-bar-controller-miniprogram/cyl-tab-bar/cyl_configuration');

const FIXTURES = ['F1', 'F2', 'F3', 'F4', 'F5', 'F6'];
const MODES = ['original', 'template'];
// [EN] The template tint, the same blue the expected values are computed with. [CN] 模板着色，与期望值计算所用的蓝色相同。
const TINT = '#0000FF';
// [EN] 0.8 px per pt: 60 pt is 48 px. Origins 100 and 250 pt, and 120 pt + 100 pt per row, are multiples of 5 pt, so 80, 200, 96 + 80 n px: whole screenshot pixels (multiples of 4) and whole device pixels (multiples of 15). [CN] 0.8 px/pt：60 pt 为 48 px。原点 100 与 250 pt，以及 120 pt 加每行 100 pt，均为 5 pt 的倍数，即 80、200、96 + 80n px：为整数截图像素（4 的倍数）与整数设备像素（15 的倍数）。
const ICON_SIZE = 60;
const COLUMN_LEFT = { original: 100, template: 250 };
const ROW_TOP = 120;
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
