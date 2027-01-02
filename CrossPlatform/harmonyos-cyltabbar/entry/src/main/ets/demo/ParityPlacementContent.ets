import { CYLAnimatedItemView, CYLAnimatedItemAccessoryPlacement, CYLAnimatedItemAlignment, CYLAnimatedItemAnimationContext,
  CYLAnimatedItemAxis, CYLAnimatedItemController, CYLAnimatedItemEngines, CYLAnimatedItemStyle } from 'cyl-animated-item';

/**
 * [EN] A solid #1565c0 square (a 4 x 4 PNG), so that whatever lies under it cannot show through. Not a `$r`: under `aa test` the page's `$r('app.…')`
 *      is looked up in the resources of the app, not of the test module, whose ids differ, so such a picture is not drawn there.
 * [CN] 纯色 #1565c0 方块（4 x 4 的 PNG），其下的内容无法透出。不使用 `$r`：在 `aa test` 下，页面的 `$r('app.…')` 在应用而非测试模块的资源中查找，
 *      两者的 id 不同，因此那样的图片在那里不会绘制。
 */
const CYL_SOLID_SQUARE: string =
  'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAEElEQVR42mMQTT0ARwzEcQDz0xOhxo4tNwAAAABJRU5ErkJggg==';

/**
 * [EN] Items for the accessory placement cases of `ParityBatch3.test`, shown at the end of the batch 3 page: `part` 'place' (an inline
 *      accessory on both axes, an icon alone in a Stack, a long title, a title of several lines, a button that adds an accessory),
 *      'corner' (a TopTrailing accessory) or 'titlebadge' (titles without an icon, with a badge under or without a solid accessory, two countdown buttons like that with buttons that start them and toggle their badges, and a vertical title under the default accessory). The items take only an `itemId`, so the test reads the layout rectangle of the item itself.
 *      Titles and labels are machine-readable English. Ran in `ohosTest` on `7dab8bf71`.
 * [CN] `ParityBatch3.test` 附件位置用例使用的条目，显示在批次 3 页面末尾：`part` 为 'place'（两个轴向上的行内附件、Stack 中的单独图标、长标题、
 *      多行标题、添加附件的按钮）、'corner'（TopTrailing 附件）或 'titlebadge'（没有图标、带角标的标题，有或没有纯色附件；两个同样的倒计时按钮，带启动倒计时和开关角标的按钮；一个默认附件下的竖排标题）。条目只设置 `itemId`，使测试读到条目本身的布局矩形。标题与标签是可由机器解析的英文。
 *      已随 `7dab8bf71` 的 `ohosTest` 运行。
 */
@Component
export struct ParityPlacementContent {
  @Prop part: string = 'place';
  @State private withAccessory: boolean = false;
  @State private atCorner: boolean = false;
  @State private appears: number = 0;
  @State private accessoryTaps: number = 0;
  @State private itemTaps: number = 0;
  @State private startedCountdowns: number = 0;
  @State private countdownBadge: string | undefined = '7';
  private solidCountdown: CYLAnimatedItemController = new CYLAnimatedItemController();
  private twinCountdown: CYLAnimatedItemController = new CYLAnimatedItemController();

  aboutToAppear(): void {
    CYLAnimatedItemEngines.register('Lottie');
  }

  /** [EN] A marker animation that counts how often it is built. [CN] 记录构建次数的标记动画。 */
  @Builder
  marker(context: CYLAnimatedItemAnimationContext) {
    Column()
      .width(context.size)
      .height(context.size)
      .onAppear(() => {
        this.appears++;
      })
  }

  @Builder
  counters() {
    Row({ space: 16 }) {
      Text(`accessory ${this.accessoryTaps}, item ${this.itemTaps}`).fontSize(13).fontColor($r('app.color.cyl_label')).id('cyl-pp-taps')
      Text(`built ${this.appears}`).fontSize(13).fontColor($r('app.color.cyl_label')).id('cyl-pp-appears')
    }
  }

  @Builder
  place() {
    Row({ space: 12 }) {
      Button('Add').fontSize(12).accessibilityText('placement: add an accessory').id('cyl-pp-add')
        .onClick(() => {
          this.withAccessory = !this.withAccessory;
        })
      Button('Corner').fontSize(12).accessibilityText('placement: move the accessory to the corner').id('cyl-pp-move')
        .onClick(() => {
          this.atCorner = !this.atCorner;
        })
      this.counters()
    }
    CYLAnimatedItemView({
      itemId: 'cyl-pp-toggle', itemTitle: 'Toggle', animationUrl: 'lottie/green_lottie_tab_home.json',
      accessoryImage: this.withAccessory ? $r('app.media.home_highlight') : '',
      accessoryPlacement: this.atCorner ? CYLAnimatedItemAccessoryPlacement.TopTrailing : CYLAnimatedItemAccessoryPlacement.Trailing,
      animationBuilder: (context: CYLAnimatedItemAnimationContext) => {
        this.marker(context)
      },
    })
    Column() {
      CYLAnimatedItemView({
        itemId: 'cyl-pp-h-center', itemTitle: 'Title', image: $r('app.media.home_highlight'), accessoryImage: $r('app.media.home_highlight'),
      })
      CYLAnimatedItemView({
        itemId: 'cyl-pp-h-leading', itemTitle: 'Title', image: $r('app.media.home_highlight'), accessoryImage: $r('app.media.home_highlight'),
        alignment: CYLAnimatedItemAlignment.Leading,
      })
      CYLAnimatedItemView({
        itemId: 'cyl-pp-h-start', itemTitle: 'Title', image: $r('app.media.home_highlight'), accessoryImage: $r('app.media.home_highlight'),
        alignment: CYLAnimatedItemAlignment.Leading, accessoryPlacement: CYLAnimatedItemAccessoryPlacement.Leading,
      })
      CYLAnimatedItemView({ itemId: 'cyl-pp-h-plain', itemTitle: 'Title', image: $r('app.media.home_highlight') })
    }
    .width(260)
    Column() {
      CYLAnimatedItemView({
        itemId: 'cyl-pp-v-center', itemTitle: 'Title', image: $r('app.media.home_highlight'), accessoryImage: $r('app.media.home_highlight'),
        axis: CYLAnimatedItemAxis.Vertical,
      })
      CYLAnimatedItemView({
        itemId: 'cyl-pp-v-leading', itemTitle: 'Title', image: $r('app.media.home_highlight'), accessoryImage: $r('app.media.home_highlight'),
        axis: CYLAnimatedItemAxis.Vertical, alignment: CYLAnimatedItemAlignment.Leading,
      })
      CYLAnimatedItemView({ itemId: 'cyl-pp-v-plain', itemTitle: 'Title', image: $r('app.media.home_highlight'), axis: CYLAnimatedItemAxis.Vertical })
    }
    .width(260)
    // [EN] A `sizesToContent` item in a row with a height. [CN] 有高度的行中的 `sizesToContent` 条目。
    Row() {
      CYLAnimatedItemView({ itemId: 'cyl-pp-v-hug', itemTitle: 'Title', image: $r('app.media.home_highlight'), axis: CYLAnimatedItemAxis.Vertical, sizesToContent: true })
    }
    .width(260)
    .height(120)
    // [EN] As the tag list: not bare, no title, in a Stack of the icon plus 8 by 44. [CN] 与标签列表相同：非 `isBare`、无标题，位于图标 + 8 × 44 的 Stack 中。
    Stack() {
      CYLAnimatedItemView({ itemId: 'cyl-pp-tag', image: $r('app.media.home_highlight'), spacing: 0 })
    }
    .width(32)
    .height(44)
    Column() {
      CYLAnimatedItemView({
        itemId: 'cyl-pp-long', itemTitle: 'A title much too long for this item', image: $r('app.media.home_highlight'), iconSize: 32,
        accessoryImage: $r('app.media.home_highlight'),
      })
      CYLAnimatedItemView({
        itemId: 'cyl-pp-lines', itemTitle: 'A title of several lines beside the icon, centred as on iOS', image: $r('app.media.home_highlight'),
        titleLines: 0,
      })
    }
    .width(160)
  }

  @Builder
  corner() {
    this.counters()
    Row({ space: 16 }) {
      CYLAnimatedItemView({ itemId: 'cyl-pp-c-none', image: $r('app.media.home_highlight'), iconSize: 32, sizesToContent: true })
      CYLAnimatedItemView({
        itemId: 'cyl-pp-c-top', image: $r('app.media.home_highlight'), iconSize: 32, sizesToContent: true,
        accessoryImage: $r('app.media.home_highlight'), accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing,
      })
      CYLAnimatedItemView({
        itemId: 'cyl-pp-c-hidden', image: $r('app.media.home_highlight'), iconSize: 32, sizesToContent: true, iconHidden: true,
        accessoryImage: $r('app.media.home_highlight'), accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing,
        accessoryAccessibilityText: 'corner of the hidden icon',
        onAccessoryTap: () => {
          this.accessoryTaps++;
        },
        onItemTap: () => {
          this.itemTaps++;
        },
      })
      CYLAnimatedItemView({
        itemId: 'cyl-pp-c-tall', image: $r('app.media.home_highlight'), iconSize: 40, sizesToContent: true,
        accessoryImage: $r('app.media.home_highlight'), accessoryWidth: 28, accessoryHeight: 28,
        accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing,
      })
      // [EN] A text accessory, larger than the icon. [CN] 比图标大的文字附件。
      CYLAnimatedItemView({
        itemId: 'cyl-pp-c-text', image: $r('app.media.home_highlight'), iconSize: 32, sizesToContent: true,
        accessoryText: 'New', accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing,
      })
    }
    Row({ space: 16 }) {
      CYLAnimatedItemView({
        itemId: 'cyl-pp-c-title', itemTitle: 'Title', sizesToContent: true, accessoryImage: $r('app.media.home_highlight'),
        accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing,
        accessoryAccessibilityText: 'corner of the title',
        onAccessoryTap: () => {
          this.accessoryTaps++;
        },
        onItemTap: () => {
          this.itemTaps++;
        },
      })
      Column() {
        CYLAnimatedItemView({
          itemId: 'cyl-pp-c-badge', image: $r('app.media.home_highlight'), iconSize: 32, sizesToContent: true, badgeValue: '7',
          accessoryImage: CYL_SOLID_SQUARE, accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing,
          accessoryAccessibilityText: 'corner of the badged icon',
          onAccessoryTap: () => {
            this.accessoryTaps++;
          },
          onItemTap: () => {
            this.itemTaps++;
          },
        })
      }
      .padding(16)
      .id('cyl-pp-c-badge-box')
      Column() {
        CYLAnimatedItemView({
          itemId: 'cyl-pp-c-badge-off', image: $r('app.media.home_highlight'), iconSize: 32, sizesToContent: true, badgeValue: '7',
          iconHidden: true, accessoryImage: $r('app.media.home_highlight'), accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing,
        })
      }
      .padding(16)
      .id('cyl-pp-c-badge-off-box')
      CYLAnimatedItemView({
        itemId: 'cyl-pp-c-title-badge', itemTitle: 'Title', sizesToContent: true, badgeValue: '7', accessoryImage: $r('app.media.home_highlight'),
        accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing,
        accessoryAccessibilityText: 'corner of the badged title',
        onAccessoryTap: () => {
          this.accessoryTaps++;
        },
        onItemTap: () => {
          this.itemTaps++;
        },
      })
    }
    // [EN] The same badge without an accessory, to compare the red pixels; another padding than the two boxes above.
    // [CN] 没有附件的同一角标，用于比较红色像素；内边距与上面两个容器不同。
    Column() {
      CYLAnimatedItemView({ itemId: 'cyl-pp-c-badge-only', image: $r('app.media.home_highlight'), iconSize: 32, sizesToContent: true, badgeValue: '7' })
    }
    .padding(18)
    .id('cyl-pp-c-badge-only-box')
    // [EN] A badge wider than its icon. [CN] 比图标宽的角标。
    CYLAnimatedItemView({ itemId: 'cyl-pp-c-badge-wide', image: $r('app.media.home_highlight'), iconSize: 32, sizesToContent: true, badgeValue: 'NEW NEW' })
    // [EN] Bare, a 32 vp icon and a TopTrailing accessory: as large as the icon, in a column 260 wide. [CN] `isBare`、32 vp 图标与 TopTrailing 附件：在 260 宽的列中与图标一样大。
    Column() {
      CYLAnimatedItemView({
        itemId: 'cyl-pp-c-bare', isBare: true, image: $r('app.media.home_highlight'), iconSize: 32,
        accessoryImage: $r('app.media.home_highlight'), accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing,
      })
    }
    .width(260)
    // [EN] Bare, with a picture accessory larger than its icon. [CN] `isBare`，图片附件比图标大。
    Column() {
      CYLAnimatedItemView({
        itemId: 'cyl-pp-c-bare-big', isBare: true, image: $r('app.media.home_highlight'), iconSize: 24,
        accessoryImage: $r('app.media.home_highlight'), accessoryWidth: 40, accessoryHeight: 40,
        accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing,
      })
    }
    .width(260)
  }

  /**
   * [EN] A title without an icon with badge "7", in a padded box for a snapshot. The content insets give the item no minimum height,
   *      so its place is exact. The accessory is a solid square, so that whatever lies under it cannot show through.
   * [CN] 没有图标、角标为 "7" 的标题，放在带内边距的容器中以便截图。设置内容内边距使条目没有最小高度，位置因此是精确的。附件是纯色方块，其下的内容
   *      无法透出。
   */
  @Builder
  titled(id: string, pad: number, axis: CYLAnimatedItemAxis, accessory: boolean, reserve: boolean, hidden: boolean) {
    Column() {
      CYLAnimatedItemView({
        itemId: id, itemTitle: 'A', badgeValue: '7', axis: axis, sizesToContent: true, reservesBadgeSpace: reserve, iconHidden: hidden,
        contentInsetTop: 4, contentInsetBottom: 4, contentInsetLeft: 4, contentInsetRight: 4,
        accessoryImage: accessory ? CYL_SOLID_SQUARE : '', accessoryWidth: 40, accessoryHeight: 40,
        accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing, accessoryAccessibilityText: accessory ? `corner of ${id}` : '',
        onAccessoryTap: () => {
          this.accessoryTaps++;
        },
        onItemTap: () => {
          this.itemTaps++;
        },
      })
    }
    .padding(pad)
    .id(`${id}-box`)
  }

  /** [EN] The same with a title too long for 90 vp. [CN] 同上，标题超出 90 vp。 */
  @Builder
  titledLong(id: string, pad: number, axis: CYLAnimatedItemAxis) {
    Column() {
      Column() {
        CYLAnimatedItemView({
          itemId: id, itemTitle: 'A title much too long', titleLines: 0, badgeValue: '7', axis: axis,
          contentInsetTop: 4, contentInsetBottom: 4, contentInsetLeft: 4, contentInsetRight: 4,
          accessoryImage: CYL_SOLID_SQUARE, accessoryWidth: 40, accessoryHeight: 40,
          accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing, accessoryAccessibilityText: `corner of ${id}`,
          onAccessoryTap: () => {
            this.accessoryTaps++;
          },
          onItemTap: () => {
            this.itemTaps++;
          },
        })
      }
      .width(90)
    }
    .padding(pad)
    .id(`${id}-box`)
  }

  /**
   * [EN] A countdown button without an icon, each of its texts one letter, started through `controller`. The right inset leaves room
   *      for a tap on the item beside the accessory.
   * [CN] 没有图标的倒计时按钮，各状态文字均为一个字母，经 `controller` 开始。右侧内边距为附件旁的条目点击留出位置。
   */
  @Builder
  countdownTitled(id: string, pad: number, accessory: boolean, controller: CYLAnimatedItemController) {
    Column() {
      CYLAnimatedItemView({
        itemId: id, itemStyle: CYLAnimatedItemStyle.Countdown, countdownIdleTitle: 'A', countdownRunningTitleFormat: 'C',
        countdownFinishedTitle: 'B', countdownDuration: 60, controller: controller, badgeValue: this.countdownBadge, sizesToContent: true,
        contentInsetTop: 4, contentInsetBottom: 4, contentInsetLeft: 4, contentInsetRight: 36,
        accessoryImage: accessory ? CYL_SOLID_SQUARE : '', accessoryWidth: 40, accessoryHeight: 40,
        accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing, accessoryAccessibilityText: accessory ? `corner of ${id}` : '',
        onAccessoryTap: () => {
          this.accessoryTaps++;
        },
        onItemTap: () => {
          this.itemTaps++;
        },
        onCountdownStart: () => {
          this.startedCountdowns++;
        },
      })
    }
    .padding(pad)
    .id(`${id}-box`)
  }

  @Builder
  titleBadge() {
    this.counters()
    Row() {
      this.titled('cyl-pp-tb-h', 16, CYLAnimatedItemAxis.Horizontal, true, false, false)
      this.titled('cyl-pp-tb-h-twin', 17, CYLAnimatedItemAxis.Horizontal, false, false, false)
      this.titled('cyl-pp-tb-h-off', 18, CYLAnimatedItemAxis.Horizontal, true, false, true)
      this.titled('cyl-pp-tb-h-res', 19, CYLAnimatedItemAxis.Horizontal, true, true, false)
      this.titled('cyl-pp-tb-h-res-twin', 20, CYLAnimatedItemAxis.Horizontal, false, true, false)
    }
    Row() {
      this.titled('cyl-pp-tb-v', 21, CYLAnimatedItemAxis.Vertical, true, false, false)
      this.titled('cyl-pp-tb-v-twin', 22, CYLAnimatedItemAxis.Vertical, false, false, false)
      this.titled('cyl-pp-tb-v-off', 23, CYLAnimatedItemAxis.Vertical, true, false, true)
      this.titled('cyl-pp-tb-v-res', 24, CYLAnimatedItemAxis.Vertical, true, true, false)
      this.titled('cyl-pp-tb-v-res-twin', 25, CYLAnimatedItemAxis.Vertical, false, true, false)
    }
    Row({ space: 8 }) {
      this.titledLong('cyl-pp-tb-h-long', 16, CYLAnimatedItemAxis.Horizontal)
      this.titledLong('cyl-pp-tb-v-long', 20, CYLAnimatedItemAxis.Vertical)
    }
    Row({ space: 16 }) {
      Button('Start').fontSize(12).accessibilityText('placement: start the countdowns').id('cyl-pp-cd-start')
        .onClick(() => {
          this.solidCountdown.startCountdown();
          this.twinCountdown.startCountdown();
        })
      Button('Badge').fontSize(12).accessibilityText('placement: toggle the countdown badges').id('cyl-pp-cd-badge')
        .onClick(() => {
          this.countdownBadge = this.countdownBadge === undefined ? '7' : undefined;
        })
      Text(`started ${this.startedCountdowns}`).fontSize(13).fontColor($r('app.color.cyl_label')).id('cyl-pp-cd-started')
      Text(`badge ${this.countdownBadge === undefined ? 'none' : this.countdownBadge}`).fontSize(13).fontColor($r('app.color.cyl_label'))
        .id('cyl-pp-cd-badge-value')
    }
    Row({ space: 8 }) {
      this.countdownTitled('cyl-pp-tb-cd', 14, true, this.solidCountdown)
      this.countdownTitled('cyl-pp-tb-cd-twin', 15, false, this.twinCountdown)
      CYLAnimatedItemView({
        itemId: 'cyl-pp-tb-v-place', itemTitle: 'Title', axis: CYLAnimatedItemAxis.Vertical, sizesToContent: true,
        contentInsetTop: 16, contentInsetBottom: 4, contentInsetLeft: 4, contentInsetRight: 4,
        accessoryImage: $r('app.media.home_highlight'), accessoryPlacement: CYLAnimatedItemAccessoryPlacement.TopTrailing,
      })
    }
  }

  build() {
    Column({ space: 8 }) {
      if (this.part === 'place') {
        this.place()
      } else if (this.part === 'titlebadge') {
        this.titleBadge()
      } else {
        this.corner()
      }
    }
    .padding({ left: 16, top: 8 })
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }
}
