import { CYLTabBarController, CYLTabBarItemAttributes } from 'cyl-tab-bar-controller';

/**
 * [EN] Icon tint check (item 99, step 2, item E): six tabs with no titles, each a named fixture (`rawfile/tint-check/F1.png` to `F6.png`,
 *      48 px) in "automatic" with an explicit icon colour (`#0000FF` unselected, `#FF0000` selected; tab 0 starts selected). Under the iOS
 *      rule a named image stays original, so each tab must show the fixture's own colours. With the fix reverted (a6afae358 and 71b2f7a3b)
 *      the tabs are tinted. This page is a test fixture, not part of the shipped app: `prepare-scratch.py` copies it into a scratch copy of
 *      the app and registers the route `tint-check` there at run time. The tab identifiers are `fixture-1` to `fixture-6`; the library reads
 *      a tab's identifier as its accessibility label when the title is empty, so each tab has a label. The page logs each tab's rectangle
 *      to hilog (tag `CYLTintCheck`).
 * [CN] 图标着色检查（第 99 项，步骤 2 的 E）：六个无标题的 Tab，各为一张具名测试图（`rawfile/tint-check/F1.png` 至 `F6.png`，48 px），
 *      为 "automatic" 加显式图标颜色（未选中 `#0000FF`，选中 `#FF0000`；第 0 个 Tab 初始选中）。按 iOS 规则，具名图片保持原图，因此每个 Tab
 *      应显示测试图自身颜色。撤销修复（a6afae358 与 71b2f7a3b）后 Tab 被着色。本页是测试夹具，不属于发布的应用：`prepare-scratch.py`
 *      把它复制到应用的临时副本中，并在运行时在那里注册路由 `tint-check`。Tab 的标识为 `fixture-1` 至 `fixture-6`；标题为空时库把标识
 *      读作无障碍标签，因此每个 Tab 都有标签。页面把每个 Tab 的区域记入 hilog（标签 `CYLTintCheck`）。
 */
const CHECK_IDS: string[] = ['fixture-1', 'fixture-2', 'fixture-3', 'fixture-4', 'fixture-5', 'fixture-6'];

const CHECK_TABS: CYLTabBarItemAttributes[] = [
  { title: '', identifier: 'fixture-1', image: $rawfile('tint-check/F1.png'), selectedImage: $rawfile('tint-check/F1.png'), iconColor: '#0000FF', selectedIconColor: '#FF0000' },
  { title: '', identifier: 'fixture-2', image: $rawfile('tint-check/F2.png'), selectedImage: $rawfile('tint-check/F2.png'), iconColor: '#0000FF', selectedIconColor: '#FF0000' },
  { title: '', identifier: 'fixture-3', image: $rawfile('tint-check/F3.png'), selectedImage: $rawfile('tint-check/F3.png'), iconColor: '#0000FF', selectedIconColor: '#FF0000' },
  { title: '', identifier: 'fixture-4', image: $rawfile('tint-check/F4.png'), selectedImage: $rawfile('tint-check/F4.png'), iconColor: '#0000FF', selectedIconColor: '#FF0000' },
  { title: '', identifier: 'fixture-5', image: $rawfile('tint-check/F5.png'), selectedImage: $rawfile('tint-check/F5.png'), iconColor: '#0000FF', selectedIconColor: '#FF0000' },
  { title: '', identifier: 'fixture-6', image: $rawfile('tint-check/F6.png'), selectedImage: $rawfile('tint-check/F6.png'), iconColor: '#0000FF', selectedIconColor: '#FF0000' },
];

@Entry
@Component
struct TintCheck {
  @State selectedIndex: number = 0;

  aboutToAppear(): void {
    // [EN] After the first layout. [CN] 首次布局之后。
    setTimeout(() => this.logRects(), 2500);
  }

  /** [EN] Logs the pixels per vp and each tab's rectangle. [CN] 记录每 vp 的像素数与各 Tab 的区域。 */
  private logRects(): void {
    const utils = this.getUIContext().getComponentUtils();
    console.info(`CYLTintCheck px_per_vp ${this.getUIContext().vp2px(1)}`);
    CHECK_IDS.forEach((identifier: string) => {
      const info = utils.getRectangleById(`cyl-tab-${identifier}`);
      console.info(`CYLTintCheck rect ${identifier} ${JSON.stringify(info)}`);
    });
  }

  @Builder
  page(identifier: string) {
    Column() {
      Text(identifier)
        .fontSize(16)
        .id(`cyl-tint-page-${identifier}`)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      CYLTabBarController({
        tabBarItemsAttributes: CHECK_TABS,
        selectedIndex: $selectedIndex,
        pageBuilder: (index: number, identifier: string) => {
          this.page(identifier)
        },
      })
    }
    .width('100%')
    .height('100%')
  }
}
