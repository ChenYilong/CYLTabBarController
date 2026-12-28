/**
 * [EN] The real tab bar with the six rows. Each item is the same image in one mode; the template items take the tint #0000FF when
 *      unselected and #FF0000 when selected, so both states can be read. Items are in row order: F4-original, F4-template,
 *      F5-original, F5-template, F6-original, F6-template. The query selected=N (0 to 5) selects item N.
 * [CN] 真实 TabBar 与六行。每项为同一图片的一种模式；模板项未选中时着色 #0000FF，选中时 #FF0000，两种状态都可读。条目顺序为
 *      F4-original、F4-template、F5-original、F5-template、F6-original、F6-template。查询参数 selected=N（0 至 5）选中第 N 项。
 */
const ROWS = [
  { fixture: 'F4', mode: 'original' },
  { fixture: 'F4', mode: 'template' },
  { fixture: 'F5', mode: 'original' },
  { fixture: 'F5', mode: 'template' },
  { fixture: 'F6', mode: 'original' },
  { fixture: 'F6', mode: 'template' },
];

function attributesFor({ fixture, mode }) {
  return {
    CYLTabBarItemIdentifier: `${fixture}-${mode}`,
    CYLTabBarItemTitle: '',
    CYLTabBarItemImage: `/pages/tint-check/images/${fixture}.png`,
    CYLTabBarItemIconRenderingMode: mode,
    CYLTabBarItemIconColor: '#0000FF',
    CYLTabBarItemSelectedIconColor: '#FF0000',
    CYLTabBarItemImageURLSize: '{61.53125, 61.53125}',
  };
}

Page({
  data: {
    configuration: {
      CYLTabBarControllerContext: 'tint-check-bar',
      CYLTabBarControllerUserInterfaceStyle: 'light',
      CYLTabBarControllerThemeIdentifier: 'white',
      CYLTabBarControllerThemes: { white: { CYLTabBarBackgroundColor: '#FFFFFF' } },
      CYLTabBarControllerTabBarItemsAttributes: ROWS.map(attributesFor),
    },
    selectedIndex: 0,
  },

  onLoad(options) {
    const parsed = Number(options && options.selected);
    const selectedIndex = Number.isInteger(parsed) ? Math.min(5, Math.max(0, parsed)) : 0;
    this.setData({ selectedIndex });
  },
});
