import { describe, it } from '@ohos/hypium';
import { Driver, Rect } from '@kit.TestKit';
import { cylCapture, CYLP3Screen } from './ParityBatch3.test';
import { cylBounds, cylClick, cylExpect, cylOpenScreen } from './ParityTestSupport';

/** [EN] A probe id no component has, so `cylOpenScreen` loads the page anew: the launch rule holds only until the first selection change. [CN] 没有组件使用的探测 id，使 `cylOpenScreen` 重新加载页面：启动规则只保持到第一次切换选中。 */
const CYL_LT_FRESH: string = 'cyl-lt-fresh';

/** [EN] The pixels of `box` whose red, green or blue differ by more than 16 between `a` and `b`. [CN] `box` 内红、绿或蓝在 `a` 与 `b` 之间相差超过 16 的像素数。 */
function cylChanged(a: CYLP3Screen, b: CYLP3Screen, box: Rect): number {
  let count = 0;
  for (let y = box.top; y < box.bottom; y++) {
    for (let x = box.left; x < box.right; x++) {
      const at = (y * a.width + x) * 4;
      if (Math.abs(a.bytes[at] - b.bytes[at]) > 16 || Math.abs(a.bytes[at + 1] - b.bytes[at + 1]) > 16 ||
        Math.abs(a.bytes[at + 2] - b.bytes[at + 2]) > 16) {
        count++;
      }
    }
  }
  return count;
}

/** [EN] The pixels of `box` that differ from its top left pixel: 0 for a box with nothing drawn in it. [CN] `box` 内与左上角像素不同的像素数：框内什么都没绘制时为 0。 */
function cylDrawn(screen: CYLP3Screen, box: Rect): number {
  const corner = (box.top * screen.width + box.left) * 4;
  let count = 0;
  for (let y = box.top; y < box.bottom; y++) {
    for (let x = box.left; x < box.right; x++) {
      const at = (y * screen.width + x) * 4;
      if (Math.abs(screen.bytes[at] - screen.bytes[corner]) > 16 || Math.abs(screen.bytes[at + 1] - screen.bytes[corner + 1]) > 16 ||
        Math.abs(screen.bytes[at + 2] - screen.bytes[corner + 2]) > 16) {
        count++;
      }
    }
  }
  return count;
}

/** [EN] The largest change of `box` in up to `reads` further captures, stopping at the first change over 20 pixels. [CN] 之后至多 `reads` 次截图中 `box` 的最大变化量，超过 20 个像素即停止。 */
async function cylMoves(driver: Driver, box: Rect, first: CYLP3Screen, reads: number): Promise<number> {
  try {
    let most = 0;
    for (let i = 0; i < reads && most <= 20; i++) {
      await driver.delayMs(170);
      most = Math.max(most, cylChanged(first, await cylCapture(driver), box));
    }
    return most;
  } catch (error) {
    console.error(`[LaunchTabRest] cylMoves threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] `showsLastFrameWhenSelected` of the tab selected at launch (iOS #389), read from pictures of the screen on `testability/pages/LaunchTabRest`.
 *      Added on 2026-12-27; compiled, not run on an emulator yet.
 * [CN] 启动时选中的 Tab 的 `showsLastFrameWhenSelected`（iOS #389），在 `testability/pages/LaunchTabRest` 上从屏幕截图读取。
 *      2026-12-27 添加；已编译，尚未在模拟器上运行。
 */
export default function launchTabRestTest() {
  describe('LaunchTabRest', () => {
    // [EN] Fails when the launch tab plays (looping is on, so its pixels change). The second tab, selected by a tap, is the control: it must
    //      change, or these pictures could not show a playing icon at all.
    // [CN] 启动 Tab 在播放时失败（循环已开启，像素会变化）。点击选中的第二个 Tab 是对照：它必须变化，否则这些截图根本无法显示正在播放的图标。
    it('the tab selected at launch does not play, a tab selected later does', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/LaunchTabRest', CYL_LT_FRESH);
      const home = await cylBounds(driver, 'cyl-tab-cylLaunchHome');
      const rest = await cylCapture(driver);
      cylExpect('the launch tab is drawn', cylDrawn(rest, home) > 100, `${cylDrawn(rest, home)} pixels`);
      const still = await cylMoves(driver, home, rest, 2);
      cylExpect('the launch tab rests', still <= 4, `${still} pixels changed`);
      await cylClick(driver, 'cyl-tab-cylLaunchOther');
      const other = await cylBounds(driver, 'cyl-tab-cylLaunchOther');
      const moved = await cylMoves(driver, other, await cylCapture(driver), 3);
      cylExpect('control: the tab selected by a tap plays', moved > 20, `${moved} pixels changed`);
      done();
    });

    // [EN] With looping off a tapped tab plays once and ends on its last frame. Fails when the launch tab showed any other frame, the first one
    //      (the outline) included.
    // [CN] 关闭循环后，点击的 Tab 播放一次并停在最后一帧。启动 Tab 显示的是其他任何一帧（包括首帧的描边图标）时失败。
    it('the tab selected at launch shows the last frame of its animation', 0, async (done: Function) => {
      const driver = await cylOpenScreen('testability/pages/LaunchTabRest', CYL_LT_FRESH);
      const home = await cylBounds(driver, 'cyl-tab-cylLaunchHome');
      const launch = await cylCapture(driver);
      cylExpect('the launch tab is drawn', cylDrawn(launch, home) > 100, `${cylDrawn(launch, home)} pixels`);
      await cylClick(driver, 'cyl-tab-cylLaunchOther');
      await cylClick(driver, 'cyl-lt-loops-off');
      await cylClick(driver, 'cyl-tab-cylLaunchHome');
      // [EN] The tap must start a pass: during it the tab differs from the launch picture. Without this, a tap that replays nothing would pass below.
      // [CN] 点击必须开始一遍播放：播放期间该 Tab 与启动画面不同。缺少此检查时，没有重播任何内容的点击也会通过下面的断言。
      const played = await cylMoves(driver, home, launch, 3);
      cylExpect('the tap on the launch tab starts a pass', played > 20, `${played} pixels changed`);
      // [EN] The pass of the file takes 1 s. [CN] 该文件一遍播放为 1 秒。
      await driver.delayMs(2000);
      const changed = cylChanged(launch, await cylCapture(driver), home);
      cylExpect('the launch picture equals the end of a pass', changed <= 4, `${changed} pixels changed`);
      done();
    });
  });
}
