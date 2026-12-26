# harmonyos-cyltabbar

| 中文 | English |
|:---|:---|
| 鸿蒙版 CYLTabBarController（ArkTS / ArkUI）：`cyltabbar` 库（HAR）与示例 `entry`（HAP，复刻 Objective-C Example）。进度与打分见 [docs/HarmonyOS-Parity.md](../../docs/HarmonyOS-Parity.md)。 | CYLTabBarController for HarmonyOS (ArkTS / ArkUI): the `cyltabbar` library (HAR) and the example `entry` (HAP, a replica of the Objective-C Example). Progress and score: [docs/HarmonyOS-Parity.md](../../docs/HarmonyOS-Parity.md). |
| 系统版本：HarmonyOS 6.0.1（API 21），DevEco Studio 6.0。 | Version: HarmonyOS 6.0.1 (API 21), DevEco Studio 6.0. |
| 构建：用 DevEco Studio 打开本目录。hvigor 不接受含空格或非 ASCII 字符的路径，因此请把项目复制到 `C:\cyl-hm` 之类的路径后再运行 `hvigorw assembleHap`。 | Build: open this folder in DevEco Studio. hvigor refuses paths with spaces or non-ASCII characters, so copy the project to a path such as `C:\cyl-hm` before running `hvigorw assembleHap`. |
| 运行：DevEco Studio → Device Manager 安装 HarmonyOS 6.0.1 手机模拟器（需华为账号登录），或连接真机，并在 File → Project Structure → Signing Configs 中自动签名。 | Run: install a HarmonyOS 6.0.1 phone emulator in DevEco Studio → Device Manager (a Huawei account sign-in is needed) or connect a phone, then use automatic signing in File → Project Structure → Signing Configs. |

```ts
import { CYLTabBarController, CYLTabBarItemAttributes, CYLPlusButton } from 'cyl-tab-bar-controller';

CYLTabBarController({
  tabBarItemsAttributes: tabs,          // CYLTabBarControllerTabBarItemsAttributes
  plusButton: plus,                     // CYLTabBarControllerPlusButton
  selectedIndex: $selectedIndex,
  plusButtonAction: () => {},           // CYLTabBarControllerPlusButtonAction
  pageBuilder: (index: number, identifier: string) => { this.page(index, identifier) },
})
```

## 页面与 TabBar / Pages and the tab bar

| 中文 | English |
|:---|:---|
| 默认情况下，每个页面在所有样式中都止于 TabBar 的上边缘，长页面的最后一行不会被遮住，App 无需设置内边距。凸起的加号按钮盖在内容之上。 | By default every page ends at the top edge of the bar, in every style, so the last row of a long page is never covered and the app needs no padding. A raised plus button rises over the content. |
| `drawsPagesUnderTabBar: true` 使扁平样式与液态玻璃样式的页面延伸到 TabBar 下方，直到屏幕底部，内容在玻璃后面滚动。此时 App 必须设置内容末尾的内边距，否则最后一行会留在 TabBar 下面。无论取何值，TabBar 都接收其上的触摸：点击胶囊、缩小成的球或加号按钮的凸起部分，不会同时点到其下的行。默认与系统样式的页面始终止于 TabBar 之上。 | `drawsPagesUnderTabBar: true` lets the pages of the FlatDesign and Liquid Glass styles run under the bar, down to the bottom of the screen, so the content scrolls behind the glass. The app must then pad the end of its content, or the last row stays under the bar. With either value the bar takes the touches on it: a tap on the capsule, on the ball it shrinks to or on the raised part of the plus button does not also reach the row under it. The pages of the Default and System styles always end above the bar. |
| 遮住的高度（vp）由回调 `onBottomOverlayInsetChange` 给出，也保存在 AppStorage 键 `CYLBottomOverlayInsetStorageKey` 中；页面止于 TabBar 之上、TabBar 隐藏，或弹出的键盘不使页面上移（RESIZE、RESIZE_WITH_CARET、NONE）时为 0。有多个 TabBar 控制器时，请使用各自控制器的回调。 | The covered height (vp) comes from the callback `onBottomOverlayInsetChange` and is also in the AppStorage key `CYLBottomOverlayInsetStorageKey`; it is 0 while the pages end above the bar, while the bar is hidden and while a keyboard is up that does not move the page (RESIZE, RESIZE_WITH_CARET, NONE). With several tab bar controllers, use the callback of each controller. |
| `hidesTabBarOnScroll` 或 `tabBarMinimizeBehavior` 使 TabBar 在滚动时隐藏（液态玻璃：缩小成球）。页面用 `cyl_reportScroll` 报告滚动；页面滚动的距离超过 TabBar 高度（液态玻璃：胶囊与球的高度差）加 16 vp 之后，TabBar 才隐藏或缩小（`OnScrollUp` 时按向上滚动的距离计算），因此只比可见部分略长的页面不会失去 TabBar。往回滚动，或手指在页面上往回移动超过 24 vp（即使页面没有滚动），都会使它恢复；以横向为主的滑动不会。`cyl_reportScroll` 的可选第二个参数 `isPastEdge` 为 `true` 时，表示该移动位于页面起始或末尾之外（回弹）：它既不隐藏也不恢复 TabBar，也不计入距离；函数的注释给出了写法。 | `hidesTabBarOnScroll` or `tabBarMinimizeBehavior` hides the bar while a page scrolls (Liquid Glass: shrinks it to a ball). The page reports its scrolling with `cyl_reportScroll`; the bar hides or shrinks only after the page has scrolled farther than the bar is high (Liquid Glass: than the capsule is higher than the ball) plus 16 vp, with `OnScrollUp` upwards, so a page that is only a little longer than its visible part does not lose the bar. Scrolling back shows it again, and so does a finger that moves back over the page by more than 24 vp, even when the page does not scroll; a mostly horizontal swipe does not. The optional second argument of `cyl_reportScroll`, `isPastEdge`, says with `true` that the movement lies beyond the start or the end of the page (the bounce): it neither hides nor shows the bar and is not part of the distance; the comment of the function shows how a page knows it. |
| 演示：「液态玻璃长页面」（City Tab，或启动参数 `cylScreen liquid-glass-long-page`，可加 `cylUnder true`、`cylFlat true`、`cylBarTint #17203ACC`）。 | Demo: "Liquid Glass long page" (City tab, or the launch parameter `cylScreen liquid-glass-long-page`, optionally with `cylUnder true`, `cylFlat true`, `cylBarTint #17203ACC`). |

```ts
@State inset: number = 0;

CYLTabBarController({
  tabBarItemsAttributes: tabs,
  tabBarStyleType: CYLTabBarStyleType.LiquidGlass,
  drawsPagesUnderTabBar: true,
  onBottomOverlayInsetChange: (inset: number) => { this.inset = inset; },
  selectedIndex: $selectedIndex,
  pageBuilder: (index: number, identifier: string) => { this.page(index, identifier) },
})

// In the page: List() { … }.contentEndOffset(16 + this.inset)
```
