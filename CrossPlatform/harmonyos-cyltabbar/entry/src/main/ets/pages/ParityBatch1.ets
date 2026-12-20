import { CYLLocalizedString } from 'cyl-tab-bar-controller';
import {
  CYLAnimatedItemBackgroundModifier, CYLAnimatedItemBackgroundStyle, CYLAnimatedItemController, CYLAnimatedItemEngines,
  CYLAnimatedItemStackItem, CYLAnimatedItemStackModel, CYLAnimatedItemStackView, CYLAnimatedItemStyle, CYLAnimatedItemView
} from 'cyl-animated-item';

const CYL_PARITY_LOTTIE: string = 'lottie/green_lottie_tab_home.json';

function cylParityStackModel(): CYLAnimatedItemStackModel {
  const model: CYLAnimatedItemStackModel = new CYLAnimatedItemStackModel();
  const titles: string[] = ['A', 'B', 'C'];
  for (let i = 0; i < titles.length; i++) {
    model.append(new CYLAnimatedItemStackItem(titles[i], $r('app.media.fishpond_normal')));
  }
  model.showsDividers = true;
  model.dividerColor = '#FF3B30';
  model.dividerLength = 28;
  model.dividerSpacingBefore = 20;
  return model;
}

/**
 * [EN] HarmonyOS parity batch 1, one page for the members whose API-map rows wait for an emulator check: `animationRestingProgress`,
 *      `showsLastFrameWhenSelected`, `pauseAnimation` / `resumeAnimation`, `startCountdown` (with and without a duration), `resetCountdown`,
 *      `refreshCountdown`, `reservesBadgeSpace`, the two default glass tint alphas and the four stack divider properties. Open it with
 *      `cylScreen parity-batch-1`. Badge value and attributes are on the BadgeTags page.
 * [CN] 鸿蒙对等批次 1：一个页面集中展示 API 对照表中等待模拟器验证的成员：`animationRestingProgress`、`showsLastFrameWhenSelected`、
 *      `pauseAnimation` / `resumeAnimation`、`startCountdown`（带与不带时长）、`resetCountdown`、`refreshCountdown`、`reservesBadgeSpace`、两个默认
 *      玻璃着色透明度与四个堆叠分隔线属性。用 `cylScreen parity-batch-1` 打开。角标的值与属性见 BadgeTags 页面。
 */
@Entry
@Component
struct ParityBatch1 {
  @State pauseState: string = 'running';
  @State refreshes: number = 0;
  private pauseController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private countdownController: CYLAnimatedItemController = new CYLAnimatedItemController();
  private stackModel: CYLAnimatedItemStackModel = cylParityStackModel();

  aboutToAppear(): void {
    CYLAnimatedItemEngines.register('Lottie');
  }

  @Builder
  caption(text: string) {
    Text(text)
      .fontSize(13)
      .fontColor($r('app.color.cyl_inset_caption'))
      .margin({ top: 20, bottom: 8 })
  }

  @Builder
  lottie(id: string, label: string, selected: boolean, resting: number, lastFrame: boolean, speed: number) {
    Column() {
      CYLAnimatedItemView({
        itemTitle: label,
        image: $r('app.media.home_highlight'),
        animationUrl: CYL_PARITY_LOTTIE,
        iconSize: 56,
        isItemSelected: selected,
        animationRestingProgress: resting,
        showsLastFrameWhenSelected: lastFrame,
        animationSpeed: speed,
      })
        .id(id)
    }
    .layoutWeight(1)
    .accessibilityGroup(true)
    .accessibilityText(label)
  }

  @Builder
  badgeCell(id: string, label: string, reserves: boolean) {
    Column() {
      CYLAnimatedItemView({
        itemTitle: label,
        image: $r('app.media.fishpond_normal'),
        iconSize: 36,
        itemBackgroundStyle: CYLAnimatedItemBackgroundStyle.flat,
        itemBackgroundColor: $r('app.color.cyl_inset_flat_item'),
        badgeValue: '3',
        reservesBadgeSpace: reserves,
        sizesToContent: true,
      })
        .id(id)
    }
    .layoutWeight(1)
    .accessibilityGroup(true)
    .accessibilityText(label)
  }

  build() {
    Scroll() {
      Column() {
        Row() {
          Text('‹ ' + CYLLocalizedString('Back'))
            .fontSize(16)
            .fontColor($r('app.color.cyl_back_link'))
            .id('cyl-back')
            .accessibilityGroup(true)
            .accessibilityText(CYLLocalizedString('Back'))
            .onClick(() => this.getUIContext().getRouter().back())
          Text(CYLLocalizedString('HarmonyOS parity batch 1'))
            .fontSize(17)
            .fontWeight(FontWeight.Medium)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .margin({ right: 52 })
        }
        .height(44)
        .width('100%')
        .padding({ left: 12 })
        .backgroundColor($r('app.color.cyl_bar_background'))

        this.caption('animationRestingProgress 0 / 0.5 / 1 (not selected)')
        Row() {
          this.lottie('cyl-p1-rest-0', '0', false, 0, false, 1)
          this.lottie('cyl-p1-rest-50', '0.5', false, 0.5, false, 1)
          this.lottie('cyl-p1-rest-100', '1', false, 1, false, 1)
        }
        .width('100%')

        this.caption('showsLastFrameWhenSelected off / on (selected, speed 0.1)')
        Row() {
          this.lottie('cyl-p1-last-off', 'off', true, 0, false, 0.1)
          this.lottie('cyl-p1-last-on', 'on', true, 0, true, 0.1)
        }
        .width('100%')

        this.caption('pauseAnimation / resumeAnimation')
        Row({ space: 12 }) {
          CYLAnimatedItemView({
            itemTitle: 'loop',
            image: $r('app.media.home_highlight'),
            animationUrl: CYL_PARITY_LOTTIE,
            iconSize: 56,
            isItemSelected: true,
            animationLoops: true,
            animationSpeed: 0.3,
            controller: this.pauseController,
          })
            .id('cyl-p1-pause-item')
        }
        .width('100%')
        .padding({ left: 16 })
        Row({ space: 12 }) {
          Button('Pause').id('cyl-p1-pause').onClick(() => {
            this.pauseController.pauseAnimation();
            this.pauseState = 'paused';
          })
          Button('Resume').id('cyl-p1-resume').onClick(() => {
            this.pauseController.resumeAnimation();
            this.pauseState = 'running';
          })
          Text(this.pauseState).id('cyl-p1-pause-state')
        }
        .width('100%')
        .padding({ left: 16 })

        this.caption('startCountdown(20) / startCountdown(5) / resetCountdown / refreshCountdown')
        CYLAnimatedItemView({
          itemTitle: '',
          itemStyle: CYLAnimatedItemStyle.Countdown,
          countdownDuration: 20,
          countdownIdleTitle: 'Get code',
          countdownRunningTitleFormat: '%d s left',
          countdownFinishedTitle: 'Resend',
          controller: this.countdownController,
        })
          .id('cyl-p1-countdown')
        Row({ space: 8 }) {
          Button('Start').id('cyl-p1-cd-start').onClick(() => this.countdownController.startCountdown())
          Button('Start 5 s').id('cyl-p1-cd-start5').onClick(() => this.countdownController.startCountdown(5))
          Button('Reset').id('cyl-p1-cd-reset').onClick(() => this.countdownController.resetCountdown())
          Button('Refresh').id('cyl-p1-cd-refresh').onClick(() => {
            this.countdownController.refreshCountdown();
            this.refreshes += 1;
          })
          Text(`${this.refreshes}`).id('cyl-p1-cd-refreshes')
        }
        .margin({ top: 8 })

        this.caption('reservesBadgeSpace false / true (badgeValue 3)')
        Row() {
          this.badgeCell('cyl-p1-badge-off', 'false', false)
          this.badgeCell('cyl-p1-badge-on', 'true', true)
        }
        .width('100%')

        this.caption('defaultGlassTintAlphaLight / Dark')
        Text(`light ${CYLAnimatedItemBackgroundModifier.DEFAULT_GLASS_TINT_ALPHA_LIGHT}, dark ${CYLAnimatedItemBackgroundModifier.DEFAULT_GLASS_TINT_ALPHA_DARK}`)
          .fontSize(15)
          .id('cyl-p1-glass-alpha')

        this.caption('stack: showsDividers, dividerColor red, dividerLength 28, dividerSpacingBefore 20')
        CYLAnimatedItemStackView({ model: this.stackModel })
          .id('cyl-p1-stack')
      }
      .width('100%')
      .padding({ bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.cyl_grouped_background'))
  }
}
