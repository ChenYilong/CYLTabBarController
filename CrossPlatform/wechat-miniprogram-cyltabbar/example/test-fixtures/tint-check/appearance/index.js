/**
 * [EN] The appearance check page: a plain name, a URL, a template and a "system:" icon, each unselected and selected, drawn by
 *      cyl-tab-bar-item under a standardAppearance with an icon color (normal #0000FF, selected #FF00FF) and an item icon color
 *      #FF8800. Every icon is F6 (left half #FF0000, right half #00FF00): at 30 % of the icon box width and 50 % of its height an
 *      original icon reads #FF0000. Expected: the plain name and the URL read #FF0000; the template and "system:" icons read the
 *      appearance color of their state. Without a query the page shows the four style types as rows of 60 pt boxes (48 px in a
 *      312 px wide screenshot of a 390 pt screen); `large=1&style=default|system|flatDesign|liquidGlass` shows one style in 180 pt
 *      boxes (144 px). Liquid Glass is item-style "liquidGlass"; the other three styles are item-style "flat".
 *      To run it, as with the other pages here: copy this folder's parent to miniprogram/pages/tint-check/, add the page to app.json
 *      for the run only (never in the shipped app.json), and serve the image folders for the URL icon, from
 *      miniprogram/pages/tint-check/: `python3 -m http.server 8123` (DevTools "do not verify domain names" on); `port` in the query
 *      changes the port.
 * [CN] 外观检查页：名称、URL、模板与 "system:" 图标各分未选中与选中两种状态，由 cyl-tab-bar-item 在带图标颜色的
 *      standardAppearance（常态 #0000FF，选中 #FF00FF）与条目图标颜色 #FF8800 下绘制。每个图标均为 F6（左半 #FF0000，右半
 *      #00FF00）：在图标框宽 30%、高 50% 处，原图读作 #FF0000。期望：名称与 URL 读作 #FF0000；模板与 "system:" 图标读作所在状态的
 *      appearance 颜色。不带参数时页面按行显示四种样式，图标框 60 pt（390 pt 屏幕的 312 px 宽截图中为 48 px）；
 *      `large=1&style=default|system|flatDesign|liquidGlass` 以 180 pt 图标框（144 px）显示一种样式。液态玻璃为 item-style
 *      "liquidGlass"，其余三种样式为 item-style "flat"。
 *      运行方法与本目录其他页面相同：把本目录的上一级复制到 miniprogram/pages/tint-check/，仅在本次运行中把页面加入 app.json
 *      （绝不加入发布的 app.json），并为 URL 图标在 miniprogram/pages/tint-check/ 下启动图片服务：`python3 -m http.server 8123`
 *      （开发者工具勾选「不校验合法域名」）；查询参数 `port` 可改端口。
 */
const { cylReadConfiguration } = require('cyl-tab-bar-controller-miniprogram/cyl-tab-bar/cyl_configuration');

const APPEARANCE = { stackedLayoutAppearance: { normal: { iconColor: '#0000FF' }, selected: { iconColor: '#FF00FF' } } };
const STYLES = ['default', 'system', 'flatDesign', 'liquidGlass'];
const CONTROLS = ['plain', 'url', 'template', 'system'];
// [EN] The same folders as the other tint check pages. [CN] 与其他着色检查页相同的图片目录。
const SMALL = 'images/F6.png';
const LARGE = 'large/images/F6.png';

/** [EN] One cell; the tint decision is cylReadConfiguration's, the one the tab bar makes. [CN] 一个图标框；着色决定来自 cylReadConfiguration，与 TabBar 相同。 */
function cellFor(style, control, selected, large, port) {
  const file = `/pages/tint-check/${large ? LARGE : SMALL}`;
  const url = `http://127.0.0.1:${port}/${large ? LARGE : SMALL}`;
  const attributes = {
    CYLTabBarItemIdentifier: control,
    CYLTabBarItemImage: { plain: file, url, template: file, system: 'system:house' }[control],
    CYLTabBarItemIconColor: '#FF8800',
    CYLTabBarItemSelectedIconColor: '#FF8800',
  };
  if (control === 'template') attributes.CYLTabBarItemIconRenderingMode = 'template';
  const environment = { systemTheme: 'light', appVersion: '', strings: {}, symbols: { house: file } };
  const item = cylReadConfiguration({ CYLTabBarControllerTabBarItemsAttributes: [attributes] }, environment).items[0];
  return {
    id: `${style}-${control}-${selected ? 'selected' : 'normal'}`,
    image: item.image,
    selectedImage: item.selectedImage,
    iconTint: item.iconTint,
    selectedIconTint: item.selectedIconTint,
    selected,
    itemStyle: style === 'liquidGlass' ? 'liquidGlass' : 'flat',
    size: large ? '{180, 180}' : '{60, 60}',
  };
}

Page({
  data: {
    cells: [],
    appearance: APPEARANCE,
  },

  onLoad(options) {
    const large = options.large === '1';
    const styles = large ? [STYLES.includes(options.style) ? options.style : STYLES[0]] : STYLES;
    const port = Number(options.port) || 8123;
    const cells = [];
    styles.forEach((style, styleRow) => CONTROLS.forEach((control, column) => [false, true].forEach((selected, state) => {
      // [EN] Every position is a multiple of 5 pt, so box edges fall on screenshot pixels. [CN] 所有位置均为 5 pt 的倍数，图标框边缘落在截图像素边界上。
      const position = large
        ? `left: ${10 + state * 190}px; top: ${50 + column * 195}px; width: 180px; height: 180px;`
        : `left: ${20 + column * 90}px; top: ${60 + (styleRow * 2 + state) * 75}px; width: 60px; height: 60px;`;
      cells.push({ ...cellFor(style, control, selected, large, port), position });
    })));
    this.setData({ cells });
  },
});
