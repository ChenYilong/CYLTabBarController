import { promptAction } from '@kit.ArkUI';
import {
  CYLLocalizedString, cyl_localizationKey, CYLTabBarController, CYLTabBarItemAttributes, CYLPlusButton, CYLBadge, CYLBadgeAnimationType,
  CYLTabBarStyleType, CYLTabButtonTapAnimationType, CYLEdgeInsets, CYLFlatDesignUnselectedColor, CYLLiquidGlassUnselectedColor
} from 'cyl-tab-bar-controller';
import { DEMO_GALLERY, DemoGalleryScene } from '../demo/DemoGalleryScenes';

/**
 * [EN] Item 49: one gallery scene, built from its DemoGalleryScene data with the public CYLTabBarController API.
 * [CN] 第 49 项：一个场景，用公开的 CYLTabBarController API 按其数据构建。
 */
interface GalleryParams {
  id: string;
}

// [EN] Each title goes through cyl_localizationKey so that scripts/harmonyos-l10n.py collects it; the key is the English title.
// [CN] 每个标题都经过 cyl_localizationKey，脚本 scripts/harmonyos-l10n.py 由此收集它；key 就是英文标题。
const TITLES: string[] = [cyl_localizationKey('Home'), cyl_localizationKey('Video'), cyl_localizationKey('Photo'), cyl_localizationKey('Message'),
  cyl_localizationKey('Me'), cyl_localizationKey('Favor'), cyl_localizationKey('Shop'), cyl_localizationKey('Reading')];
// [EN] One distinct icon per title (home, video, photo, message, me, favor, shop, reading). The iOS gallery also has eight distinct SF Symbols, six of which show the same things (house, camera, heart, person, message, cart); Video and Reading take the places of the iOS tabs Find and Cardboard. A bar shows the first N entries, N being the tab count of its scene (3, 4, 5 or 8).
// [CN] 每个标题一个不同的图标（首页、视频、照片、消息、我的、收藏、商店、阅读）。iOS 画廊同样有八个不同的 SF Symbol，其中六个表示相同的事物（房子、相机、爱心、人像、消息、购物车）；视频与阅读取代了 iOS 的 Find 与 Cardboard 两个 Tab。Tab 栏取前 N 项，N 为其场景的 Tab 数（3、4、5 或 8）。
const ICONS: Resource[] = [$r('app.media.home_normal'), $r('app.media.video_normal'), $r('app.media.camera_normal'),
  $r('app.media.message_normal'), $r('app.media.account_normal'), $r('app.media.heart_normal'),
  $r('app.media.cart_normal'), $r('app.media.book_normal')];
const SELECTED: Resource[] = [$r('app.media.home_highlight'), $r('app.media.video_highlight'), $r('app.media.camera_highlight'),
  $r('app.media.message_highlight'), $r('app.media.account_highlight'), $r('app.media.heart_highlight'),
  $r('app.media.cart_highlight'), $r('app.media.book_highlight')];
const LOTTIE: string[] = ['lottie/green_lottie_tab_home.json', 'lottie/green_lottie_tab_discover.json',
  'lottie/green_lottie_tab_news.json', 'lottie/green_lottie_tab_mine.json'];

function cylFindScene(id: string): DemoGalleryScene | undefined {
  for (const section of DEMO_GALLERY) {
    const found = section.scenes.find((scene: DemoGalleryScene) => scene.id === id);
    if (found !== undefined) {
      return found;
    }
  }
  return undefined;
}

@Entry
@Component
struct GalleryScene {
  @State scene: DemoGalleryScene = DEMO_GALLERY[0].scenes[1];
  @State selectedIndex: number = 0;
  @State tabs: CYLTabBarItemAttributes[] = [];
  @State tapAnimation: CYLTabButtonTapAnimationType = CYLTabButtonTapAnimationType.None;
  @State label: string = '';
  private badges: CYLBadge[] = [];
  private suggestTimer: number = -1;
  private plus?: CYLPlusButton;

  aboutToAppear(): void {
    const params = this.getUIContext().getRouter().getParams() as GalleryParams;
    this.scene = cylFindScene(params?.id ?? '') ?? this.scene;
    const scene = this.scene;
    const count = scene.tabs ?? 4;
    const indexes: number[] = [];
    for (let i = 0; i < count; i++) {
      indexes.push(i);
    }
    this.tabs = indexes.map((i: number) => {
      const item: CYLTabBarItemAttributes = {
        title: CYLLocalizedString(TITLES[i % TITLES.length]), image: ICONS[i % ICONS.length], selectedImage: SELECTED[i % SELECTED.length],
        identifier: TITLES[i % TITLES.length].toLowerCase(),
        selectedTitleColor: scene.colors !== undefined ? scene.colors[i % scene.colors.length] : undefined,
        selectedIconColor: scene.colors !== undefined ? scene.colors[i % scene.colors.length] : undefined,
        backgroundColor: scene.backgrounds ? '#FFF6E0' : undefined,
        selectedBackgroundColor: scene.backgrounds ? '#FFD966' : undefined,
        lottieFilePath: scene.lottie ? LOTTIE[i % LOTTIE.length] + (scene.lottieSuffixes?.[i] ?? '') : undefined,
      };
      if (scene.iconRendering === true) {
        // [EN] #787 as the iOS and Android galleries: Home with its own colors and Video are templates, Photo keeps its colors, Message is automatic.
        // [CN] #787，与 iOS、Android 的场景展示相同：Home 有自己的颜色、Video 为模板，Photo 保持原色，Message 为 automatic。
        const modes: (string | undefined)[] = ['template', 'template', 'original', undefined];
        item.iconRenderingMode = modes[i];
        if (i >= 2) {
          // [EN] The colored art of the highlight images, as the iOS gallery (fishpond_highlight, account_highlight): it keeps its colors in both color modes.
          // [CN] 使用高亮图片的彩色图案，与 iOS 场景展示相同（fishpond_highlight、account_highlight）：两种颜色模式下都保持原色。
          item.image = SELECTED[i % SELECTED.length];
        }
        if (i === 0) {
          item.iconColor = '#8E8E93';
          item.selectedIconColor = '#FF3B30';
        }
      }
      return item;
    });
    this.badges = this.tabs.map(() => new CYLBadge());
    (scene.badges ?? []).forEach((value: string | undefined, i: number) => {
      if (value !== undefined && i < this.badges.length) {
        if (scene.badgeColor !== undefined) {
          this.badges[i].backgroundColor = scene.badgeColor;
        }
        this.badges[i].showBadgeValue(value, scene.tapAnimation === CYLTabButtonTapAnimationType.Bounce ? CYLBadgeAnimationType.Bounce : CYLBadgeAnimationType.None);
      }
    });
    if (scene.plus) {
      this.plus = { image: $r('app.media.post_normal'), selectedImage: $r('app.media.post_highlight'), title: CYLLocalizedString('发布'),
        centerYOffset: -14, imageSize: 52, alignsTitle: true, identifier: 'plus' };
    }
    this.selectedIndex = Math.min(scene.selected ?? 0, count - 1);
    this.tapAnimation = scene.tapAnimation ?? CYLTabButtonTapAnimationType.None;
    this.label = this.tabTitle(this.selectedIndex);
    if (scene.suggest) {
      // [EN] "Suggest a click": the middle tab bounces every 3 s until it is selected. [CN] 中间 Tab 每 3 秒跳动，直到被选中。
      const middle = Math.floor(count / 2);
      this.suggestTimer = setInterval(() => {
        if (this.selectedIndex === middle) {
          clearInterval(this.suggestTimer);
          return;
        }
        this.badges[middle].showBadgeValue('', CYLBadgeAnimationType.ScaleOnce);
      }, 3000);
    }
  }

  aboutToDisappear(): void {
    if (this.suggestTimer >= 0) {
      clearInterval(this.suggestTimer);
    }
  }

  private tabTitle(index: number): string {
    return index < 0 ? CYLLocalizedString('发布') : CYLLocalizedString(TITLES[index % TITLES.length]);
  }

  private dialog(message: string): void {
    this.getUIContext().getPromptAction().showDialog({ message: message, buttons: [{ text: CYLLocalizedString('OK'), color: '#007AFF' }] }).catch(() => {});
  }

  @Builder
  page(index: number, identifier: string) {
    Column() {
      Text(this.label)
        .fontSize(20)
        .id(`cyl-gallery-page-${identifier}`)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      Row() {
        Text('‹ ' + CYLLocalizedString('Back'))
          .fontSize(16)
          .fontColor($r('app.color.cyl_back_link'))
          .id('cyl-back')
          .accessibilityGroup(true)
          .accessibilityText(CYLLocalizedString('Back'))
          .onClick(() => this.getUIContext().getRouter().back())
        Text(this.scene.title)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .maxLines(1)
          .minFontSize(12)
          .maxFontSize(17)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Center)
          .margin({ right: 52 })
      }
      .height(44)
      .width('100%')
      .padding({ left: 12 })
      .backgroundColor($r('app.color.cyl_bar_background'))

      CYLTabBarController({
        tabBarItemsAttributes: this.tabs,
        plusButton: this.plus,
        selectedIndex: $selectedIndex,
        badges: this.badges,
        tabBarStyleType: this.scene.style ?? CYLTabBarStyleType.Default,
        tapAnimationType: this.tapAnimation,
        itemEdgeInsets: { top: 0, left: this.scene.insets ?? 0, bottom: 0, right: this.scene.insets ?? 0 } as CYLEdgeInsets,
        // [EN] The PNG icons are dark ink, so every scene draws them as templates in the tab bar colors (the Home / Video / Photo / Message scene sets its own modes);
        //      the unselected color is the one of the style, as pages/Index. [CN] PNG 图标是深色墨迹，因此每个场景把它们作为模板按 TabBar 颜色绘制（Home / Video / Photo / Message 场景自行设置渲染方式）；
        //      未选中颜色取该样式的颜色，与 pages/Index 相同。
        iconRenderingMode: this.scene.iconRendering === true ? undefined : 'template',
        unselectedColor: this.scene.style === CYLTabBarStyleType.FlatDesign ? CYLFlatDesignUnselectedColor
          : this.scene.style === CYLTabBarStyleType.LiquidGlass ? CYLLiquidGlassUnselectedColor : '#808080',
        tintColor: this.scene.style === CYLTabBarStyleType.LiquidGlass || this.scene.style === CYLTabBarStyleType.FlatDesign ? '#007AFF' : '#FF8000',
        shouldSelect: (index: number, identifier: string): boolean => {
          // [EN] cyl_customActionTabBarItemIdentifiers: this tab opens a dialog, not its page. [CN] 此 Tab 打开弹窗而不是页面。
          if (this.scene.customAction === identifier) {
            this.dialog(this.tabTitle(index));
            return false;
          }
          // [EN] Issue #472: the fifth tab opens a menu of the other pages. [CN] 第五个 Tab 打开其余页面的菜单。
          if (this.scene.more === true && index === 4) {
            const rest = TITLES.slice(4).map((title: string) => {
              const button: promptAction.Button = { text: CYLLocalizedString(title), color: '#007AFF' };
              return button;
            });
            this.getUIContext().getPromptAction().showActionMenu({ title: CYLLocalizedString('More'), buttons: rest as [promptAction.Button, promptAction.Button?, promptAction.Button?, promptAction.Button?, promptAction.Button?, promptAction.Button?] })
              .then((result: promptAction.ActionMenuSuccessResponse) => {
                this.label = CYLLocalizedString(TITLES[4 + result.index]);
                this.selectedIndex = 4;
              }).catch(() => {});
            return false;
          }
          return true;
        },
        didSelect: (index: number) => {
          this.label = this.tabTitle(index);
          if (index >= 0 && this.badges[index] !== undefined && this.badges[index].isShowBadge() && this.scene.style === CYLTabBarStyleType.LiquidGlass) {
            this.badges[index].clearBadge();
          }
        },
        plusButtonAction: () => {
          if (this.scene.plusMenu) {
            this.getUIContext().getPromptAction().showActionMenu({ title: CYLLocalizedString('发布'),
              buttons: [{ text: CYLLocalizedString('拍照'), color: '#007AFF' }, { text: CYLLocalizedString('从相册选择'), color: '#007AFF' }] }).catch(() => {});
          } else {
            this.label = CYLLocalizedString('发布');
          }
        },
        pageBuilder: (index: number, identifier: string) => {
          this.page(index, identifier)
        },
      })
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }
}
