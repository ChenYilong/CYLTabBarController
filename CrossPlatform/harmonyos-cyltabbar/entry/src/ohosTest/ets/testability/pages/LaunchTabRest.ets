import { CYLTabBarController, CYLTabBarItemAttributes } from 'cyl-tab-bar-controller';

/** [EN] Two Lottie tabs of the same file, whose first and last frames differ (the outline, then the filled icon). [CN] 两个使用同一文件的 Lottie Tab，其首帧与末帧不同（先描边，后实心图标）。 */
const CYL_LAUNCH_TABS: CYLTabBarItemAttributes[] = [
  { title: 'Home', lottieFilePath: 'lottie/green_lottie_tab_home.json', lottieSize: 40, identifier: 'cylLaunchHome' },
  { title: 'Other', lottieFilePath: 'lottie/green_lottie_tab_home.json', lottieSize: 40, identifier: 'cylLaunchOther' },
];

/**
 * [EN] The page `LaunchTabRest.test` opens: a classic tab bar with the first tab selected at launch and looping animations, and a button that turns
 *      looping off.
 * [CN] `LaunchTabRest.test` 打开的页面：经典 TabBar，启动时选中第一个 Tab，动画循环播放；以及一个关闭循环的按钮。
 */
@Entry
@Component
struct LaunchTabRestFixture {
  @State selectedIndex: number = 0;
  @State private loops: boolean = true;

  build() {
    Column({ space: 8 }) {
      Button('loops off').id('cyl-lt-loops-off').onClick(() => {
        this.loops = false;
      })
      Column() {
        CYLTabBarController({
          tabBarItemsAttributes: CYL_LAUNCH_TABS,
          tabBarItemAnimationLoops: this.loops,
          selectedIndex: $selectedIndex,
        })
      }
      .width('100%')
      .height(160)
    }
    .width('100%')
    .height('100%')
    .padding({ top: 48 })
  }
}
