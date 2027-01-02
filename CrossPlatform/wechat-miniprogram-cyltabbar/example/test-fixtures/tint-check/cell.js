/**
 * [EN] One cell of the tint check pages: the fixture's attributes go through cylReadConfiguration, so the tint decision is the one the tab bar
 *      makes, with a fixed environment (no app version, theme or strings). Not a page.
 * [CN] 着色检查页的一个图标框：测试图的属性经 cylReadConfiguration 处理，因此着色决定与 TabBar 相同；环境固定（无应用版本、主题与字符串）。本文件不是页面。
 */
const { cylReadConfiguration } = require('cyl-tab-bar-controller-miniprogram/cyl-tab-bar/cyl_configuration');

// [EN] The template tint, the same blue the expected values are computed with. [CN] 模板着色，与期望值计算所用的蓝色相同。
const TINT = '#0000FF';
const ENVIRONMENT = { systemTheme: 'light', appVersion: '', strings: {}, symbolsByTheme: {}, imageBasePath: '', animationBasePath: '', themeIdentifier: '' };

/** [EN] `layout`: the image folder, the box size, the column lefts and the rows. [CN] `layout`：图片目录、图标框尺寸、列左边距与行位置。 */
function cellFor(fixture, mode, row, layout) {
  const attributes = {
    CYLTabBarItemIdentifier: `${fixture}-${mode}`,
    CYLTabBarItemTitle: '',
    CYLTabBarItemImage: `${layout.images}/${fixture}.png`,
    CYLTabBarItemIconRenderingMode: mode,
    CYLTabBarItemIconColor: TINT,
    CYLTabBarItemImageURLSize: `{${layout.iconSize}, ${layout.iconSize}}`,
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
    left: layout.columnLeft[mode],
    top: layout.rowTop + row * layout.rowStep,
  };
}

module.exports = { cellFor };
