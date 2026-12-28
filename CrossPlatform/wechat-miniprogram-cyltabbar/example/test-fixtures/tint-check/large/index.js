/**
 * [EN] The 3x check: F4 to F6 in original and template modes, each box 180 pt, which the 390 x 844 pt screenshot (312 px wide, 0.8 px per pt)
 *      shows as exactly 144 px. Origins are 10 and 200 pt (8 and 160 px) and rows start at 120 pt, 200 pt apart (96, 256, 416 px), all
 *      multiples of 5 pt, so every box edge falls on a screenshot pixel boundary. The first row starts below the status bar.
 *      Every attribute set goes through cylReadConfiguration, as the tint-check page does.
 * [CN] 3 倍检查：F4 至 F6 的原图与模板，每个图标框为 180 pt，在 390 x 844 pt 的截图（宽 312 px，0.8 px/pt）中恰为 144 px。原点为 10 与
 *      200 pt（8 与 160 px），行从 120 pt 开始，每行相距 200 pt（96、256、416 px），均为 5 pt 的倍数，因此每个图标框的边都落在截图像素边界上。第一行位于状态栏之下。
 *      每组属性都经 cylReadConfiguration 处理，与着色检查页相同。
 */
const { cylReadConfiguration } = require('cyl-tab-bar-controller-miniprogram/cyl-tab-bar/cyl_configuration');

const FIXTURES = ['F4', 'F5', 'F6'];
const MODES = ['original', 'template'];
const TINT = '#0000FF';
const ICON_SIZE = 180;
const COLUMN_LEFT = { original: 10, template: 200 };
const ROW_TOP = 120;
const ROW_STEP = 200;
const ENVIRONMENT = { systemTheme: 'light', appVersion: '', strings: {}, symbolsByTheme: {}, imageBasePath: '', animationBasePath: '', themeIdentifier: '' };

function cellFor(fixture, mode, row) {
  const attributes = {
    CYLTabBarItemIdentifier: `${fixture}-${mode}`,
    CYLTabBarItemTitle: '',
    CYLTabBarItemImage: `/pages/tint-check/large/images/${fixture}.png`,
    CYLTabBarItemIconRenderingMode: mode,
    CYLTabBarItemIconColor: TINT,
    CYLTabBarItemImageURLSize: `{${ICON_SIZE}, ${ICON_SIZE}}`,
  };
  const item = cylReadConfiguration({ CYLTabBarControllerTabBarItemsAttributes: [attributes] }, ENVIRONMENT).items[0];
  return {
    id: `${fixture}-${mode}`,
    image: item.image,
    selectedImage: item.selectedImage,
    iconTint: item.iconTint,
    size: `{${item.imageSize.width}, ${item.imageSize.height}}`,
    left: COLUMN_LEFT[mode],
    top: ROW_TOP + row * ROW_STEP,
  };
}

Page({
  data: {
    cells: [],
  },

  onLoad() {
    const cells = [];
    FIXTURES.forEach((fixture, row) => MODES.forEach((mode) => cells.push(cellFor(fixture, mode, row))));
    this.setData({ cells });
  },
});
