import { describe, it, expect } from '@ohos/hypium';
import { Driver } from '@kit.TestKit';
import { cylClick, cylExpect, cylOpenScreen, cylReadMoved, cylText } from './ParityTestSupport';

/** [EN] Opens the page of this suite (or keeps it when it is on screen). [CN] 打开本套件的页面（已在屏幕上则沿用）。 */
async function cylOpenBatch5(): Promise<Driver> {
  return await cylOpenScreen('testability/pages/ParityBatch5', 'cyl-p5-progress');
}

/** [EN] The progress label `id` as a number; a missing label fails the test through `cylText`. [CN] 把进度标签 `id` 读成数字；标签缺失时 `cylText` 使测试失败。 */
async function cylProgress(driver: Driver, id: string): Promise<number> {
  return Number(await cylText(driver, id));
}

/** [EN] The attribute `name` of a node of the component tree (`$attrs`, or the node itself), or undefined. [CN] 组件树节点的属性 `name`（在 `$attrs` 中，或在节点本身上），没有则为 undefined。 */
function cylP5Attr(node: Object, name: string): Object | undefined {
  const record = node as Record<string, Object>;
  const attrs = (record['$attrs'] ?? record) as Record<string, Object>;
  return attrs[name];
}

/** [EN] The first node of the tree below `node` (itself included) whose `id` is `id`, or undefined. [CN] `node` 之下（含自身）第一个 `id` 为 `id` 的节点，没有则为 undefined。 */
function cylP5Find(node: Object, id: string): Object | undefined {
  if (String(cylP5Attr(node, 'id')) === id) {
    return node;
  }
  for (const child of ((node as Record<string, Object>)['$children'] ?? []) as Object[]) {
    const found = cylP5Find(child, id);
    if (found !== undefined) {
      return found;
    }
  }
  return undefined;
}

/** [EN] Adds to `found` the opacity of every Image in the subtree of `node` (`node` included), multiplied by the opacities of its ancestors from `node` on (`inherited` is the product above `node`; an `opacity` attribute that is missing or not a finite number counts as 1). [CN] 把 `node` 的子树（含 `node`）中每个 Image 的不透明度（乘以从 `node` 起其各级祖先的不透明度；`inherited` 为 `node` 之上的乘积；缺少 `opacity` 属性或其值不是有限数时按 1 计）加入 `found`。 */
function cylP5ImageOpacities(node: Object, inherited: number, found: number[]): void {
  const raw = cylP5Attr(node, 'opacity');
  const own = raw === undefined ? 1 : Number(raw);
  const opacity = inherited * (Number.isFinite(own) ? own : 1);
  if ((node as Record<string, Object>)['$type'] === 'Image') {
    found.push(opacity);
  }
  for (const child of ((node as Record<string, Object>)['$children'] ?? []) as Object[]) {
    cylP5ImageOpacities(child, opacity, found);
  }
}

/**
 * [EN] The opacity the still image of the play-once item (`itemId` `cyl-p5-once`) is drawn with, read from the component tree of the test window (the icon group `cyl-p5-once-icon`): 1 while the still image is shown, 0 while the animation is shown instead.
 *      A tree without that icon group, or without an Image in it, fails the test. The first 1500 characters of the icon group's subtree are printed to the log.
 * [CN] 只播放一次的条目（`itemId` 为 `cyl-p5-once`）的静态图片的绘制不透明度，从测试窗口的组件树（图标组 `cyl-p5-once-icon`）读取：显示静态图片时为 1，改为显示动画时为 0。
 *      树中没有该图标组或其中没有 Image 会使测试失败。图标组子树的前 1500 个字符会打印到日志。
 */
function cylOnceImageOpacity(): number {
  const uiContext = AppStorage.get<UIContext>('cylTestUIContext')!;
  const tree = JSON.parse(uiContext.getFilteredInspectorTree(['id', 'opacity'])) as Object;
  const icon = cylP5Find(tree, 'cyl-p5-once-icon');
  console.info(`[ParityBatch5] once icon subtree: ${icon === undefined ? 'not found' : JSON.stringify(icon).substring(0, 1500)}`);
  cylExpect('the component tree has the icon group cyl-p5-once-icon', icon !== undefined, 'not found');
  const found: number[] = [];
  cylP5ImageOpacities(icon!, 1, found);
  cylExpect('the icon group holds an Image', found.length > 0, 'no Image in the subtree');
  let largest = 0;
  for (const opacity of found) {
    largest = Math.max(largest, opacity);
  }
  return largest;
}

/**
 * [EN] Restarts the play-once item and waits for its pass to end: `onAnimationEnd` ran once more (the label `cyl-p5-once-ends` grew by 1) and the still image is shown (opacity 1). Fails when it did not end within about 3 s.
 * [CN] 重新开始只播放一次的条目并等待这一遍播放结束：`onAnimationEnd` 又被调用了一次（标签 `cyl-p5-once-ends` 增加 1），且显示静态图片（不透明度为 1）。约 3 秒内没有结束则失败。
 */
async function cylRestartOnceUntilEnded(driver: Driver): Promise<void> {
  const before = Number(await cylText(driver, 'cyl-p5-once-ends'));
  await cylClick(driver, 'cyl-p5-once-restart');
  const after = await cylReadMoved(driver, 'cyl-p5-once-ends', before, 3000);
  cylExpect('the play-once pass ended: onAnimationEnd ran once more', after === before + 1, `ends ${before} -> ${after}`);
  await driver.delayMs(300);
  const still = cylOnceImageOpacity();
  console.info(`[ParityBatch5] play-once item after the end: onAnimationEnd calls ${before} -> ${after}, still image opacity ${still}`);
  cylExpect('before the call: the still image is shown after the end', still >= 0.99, `still image opacity ${still}`);
}

/**
 * [EN] `driver.delayMs(ms)` with its error handled, as the compiler asks: a failed delay is logged and thrown on, so the case still fails.
 * [CN] 按编译器要求处理 `driver.delayMs(ms)` 的错误：延时失败时记录日志并继续抛出，用例仍然失败。
 */
async function cylP5Delay(driver: Driver, ms: number): Promise<void> {
  try {
    await driver.delayMs(ms);
  } catch (error) {
    console.error(`[ParityBatch5] delayMs(${ms}) failed: ${JSON.stringify(error)}`);
    throw error as Error;
  }
}

/**
 * [EN] For the `gif` or `svga` item: waits (up to 4 s of wall time) for its player, presses Restart and requires it to play with a moving progress (a
 *      player without frames does not), then presses Last frame (progress 1, not playing) and Stop (progress 0, not playing). Restart first makes the
 *      steps independent of the state an earlier case left. UNVERIFIED (static, 2026-12-21).
 * [CN] 针对 `gif` 或 `svga` 条目：等待其播放器（实际时间最多 4 秒），点击“重新开始”并要求它正在播放且进度在变化（没有帧的播放器不会），
 *      再点击“最后一帧”（进度 1，不播放）和“停止”（进度 0，不播放）。先重新开始使这些步骤与之前用例留下的状态无关。未验证（静态编写，2026-12-21）。
 */
async function cylLastFrameThenStop(driver: Driver, kind: string): Promise<void> {
  let ready = Number(await cylText(driver, `cyl-p5-${kind}-progress`));
  const deadline = Date.now() + 4000;
  while (!Number.isFinite(ready) && Date.now() < deadline) {
    await cylP5Delay(driver, 200);
    ready = Number(await cylText(driver, `cyl-p5-${kind}-progress`));
  }
  cylExpect(`the ${kind} item has a player with a progress`, Number.isFinite(ready), `progress ${ready}`);
  await cylClick(driver, `cyl-p5-${kind}-restart`);
  // [EN] Longer than the page's 200 ms poll, so the labels are those after the restart. [CN] 长于页面 200 ms 的轮询间隔，使标签为重新开始之后的值。
  await cylP5Delay(driver, 500);
  const playing = await cylText(driver, `cyl-p5-${kind}-playing`);
  cylExpect(`${kind}: playing after restartAnimation()`, playing === 'true', `playing ${playing}`);
  const first = await cylProgress(driver, `cyl-p5-${kind}-progress`);
  const moved = await cylReadMoved(driver, `cyl-p5-${kind}-progress`, first, 1500);
  console.info(`[ParityBatch5] ${kind} after restartAnimation(): progress ${first} -> ${moved}, playing ${playing}`);
  cylExpect(`${kind}: the progress moves`, Number.isFinite(moved) && moved !== first, `progress ${first} -> ${moved}`);
  await cylClick(driver, `cyl-p5-${kind}-last`);
  await cylP5Delay(driver, 800);
  const last = await cylProgress(driver, `cyl-p5-${kind}-progress`);
  const playingLast = await cylText(driver, `cyl-p5-${kind}-playing`);
  console.info(`[ParityBatch5] ${kind} after showAnimationLastFrame(): progress ${last}, playing ${playingLast}`);
  cylExpect(`${kind}: the last frame is shown`, last >= 0.95, `progress ${last}`);
  expect(playingLast).assertEqual('false');
  await cylClick(driver, `cyl-p5-${kind}-stop`);
  await cylP5Delay(driver, 800);
  const stopped = await cylProgress(driver, `cyl-p5-${kind}-progress`);
  const playingStopped = await cylText(driver, `cyl-p5-${kind}-playing`);
  console.info(`[ParityBatch5] ${kind} after stopAnimation(): progress ${stopped}, playing ${playingStopped}`);
  cylExpect(`${kind}: stopped on progress 0`, Math.abs(stopped) <= 0.05, `progress ${stopped}`);
  expect(playingStopped).assertEqual('false');
}

/**
 * [EN] `CYLAnimatedItemController.stopAnimation()`, `showAnimationLastFrame()` and `restartAnimation()`. The page,
 *      the fixture page `testability/pages/ParityBatch5` of the ohosTest module (it shows the entry app's demo content in the test ability's window), shows the progress and the playing flag of the engine players of two selected, looping
 *      Lottie items: one with `animationRestingProgress` 0.5 (`cyl-p5-*`) and one without (`cyl-p5-plain-*`, resting 0); this suite presses the
 *      buttons with the UI driver and reads them. A third item plays once and shows its still image when the pass ends (`cyl-p5-once-*`): two cases let it end, call `showAnimationLastFrame()` or `stopAnimation()` and read from the component tree of the test window (`getFilteredInspectorTree`) whether its still image is drawn (opacity 1) or hidden (opacity 0). Tolerance 0.05 of progress (Lottie rounds to whole frames).
 *      A case opens the page when its probe label `cyl-p5-progress` is not on screen and otherwise keeps the open page; the cases may run in any order: every case starts by putting the item it
 *      checks into the state it needs with a button of its own, and none depends on the state a previous case left.
 * [CN] `CYLAnimatedItemController.stopAnimation()`、`showAnimationLastFrame()` 与 `restartAnimation()`。该页，即
 *      ohosTest 模块的夹具页面 `testability/pages/ParityBatch5`（在测试 ability 的窗口中显示 entry 应用的演示内容），显示两个选中、循环播放的 Lottie 条目的引擎播放器进度与播放标志：一个 `animationRestingProgress` 为 0.5（`cyl-p5-*`），
 *      一个没有（`cyl-p5-plain-*`，静止进度 0）；本套件用 UI 驱动点击按钮并读取。第三个条目只播放一次，结束时显示静态图片（`cyl-p5-once-*`）：两个用例让它播放结束，调用 `showAnimationLastFrame()` 或 `stopAnimation()`，并从测试窗口的组件树（`getFilteredInspectorTree`）读取其静态图片是被绘制（不透明度 1）还是被隐藏（不透明度 0）。进度容差 0.05（Lottie 取整到帧）。
 *      用例在其探测标签 `cyl-p5-progress` 不在屏幕上时打开该页面，否则沿用已打开的页面；用例可任意顺序运行：每个用例先用自己的按钮把所检查的条目放入所需状态，不依赖上一个用例留下的状态。
 */
export default function parityBatch5Test() {
  describe('ParityBatch5', () => {
    it('both items play and their engine players report a progress between 0 and 1', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      // [EN] Its own starting state: both items restarted by this case, so it does not depend on what another case left (a stopped or held item). [CN] 自己的起始状态：两个条目都由本用例重新开始，不依赖其他用例留下的状态（已停止或停在某一帧的条目）。
      await cylClick(driver, 'cyl-p5-restart');
      await cylClick(driver, 'cyl-p5-plain-restart');
      await driver.delayMs(500);
      const progress = await cylProgress(driver, 'cyl-p5-progress');
      const plain = await cylProgress(driver, 'cyl-p5-plain-progress');
      // [EN] Playing means moving: reading again until the value differs from the first read (for about 2 s) succeeds for both items, whatever the loop length (1 s for the plain item) and the driver's latency. [CN] 播放即在变化：反复读取直到与第一次读取的值不同（约 2 秒），两个条目都应成功，与循环长度（无静止进度的条目为 1 秒）和驱动延迟无关。
      const later = await cylReadMoved(driver, 'cyl-p5-progress', progress, 2000);
      const plainLater = await cylReadMoved(driver, 'cyl-p5-plain-progress', plain, 2000);
      const playing = await cylText(driver, 'cyl-p5-playing');
      const plainPlaying = await cylText(driver, 'cyl-p5-plain-playing');
      console.info(`[ParityBatch5] after both restarts: progress ${progress} / ${plain}, playing ${playing} / ${plainPlaying}`);
      expect(Number.isFinite(progress) && progress >= 0 && progress <= 1).assertTrue();
      expect(Number.isFinite(plain) && plain >= 0 && plain <= 1).assertTrue();
      expect(playing).assertEqual('true');
      expect(plainPlaying).assertEqual('true');
      console.info(`[ParityBatch5] later: progress ${later} / ${plainLater}`);
      expect(Number.isFinite(later) && Number.isFinite(plainLater)).assertTrue();
      expect(later !== progress).assertTrue();
      expect(plainLater !== plain).assertTrue();
      done();
    });

    it('stopAnimation() stops the item on the resting progress 0.5', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      await cylClick(driver, 'cyl-p5-stop');
      await driver.delayMs(800);
      const progress = await cylProgress(driver, 'cyl-p5-progress');
      const playing = await cylText(driver, 'cyl-p5-playing');
      console.info(`[ParityBatch5] after stopAnimation(): progress ${progress}, playing ${playing}`);
      expect(Math.abs(progress - 0.5) <= 0.05).assertTrue();
      expect(playing).assertEqual('false');
      await driver.delayMs(700);
      expect(Math.abs(await cylProgress(driver, 'cyl-p5-progress') - 0.5) <= 0.05).assertTrue();
      done();
    });

    it('stopAnimation() stops an item without a resting progress on 0', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      await cylClick(driver, 'cyl-p5-plain-stop');
      await driver.delayMs(800);
      const progress = await cylProgress(driver, 'cyl-p5-plain-progress');
      const playing = await cylText(driver, 'cyl-p5-plain-playing');
      console.info(`[ParityBatch5] after stopAnimation() with no resting progress: progress ${progress}, playing ${playing}`);
      expect(Math.abs(progress) <= 0.05).assertTrue();
      expect(playing).assertEqual('false');
      await driver.delayMs(700);
      expect(Math.abs(await cylProgress(driver, 'cyl-p5-plain-progress')) <= 0.05).assertTrue();
      done();
    });

    it('showAnimationLastFrame() shows progress 1 without playing', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      await cylClick(driver, 'cyl-p5-last');
      await driver.delayMs(800);
      const progress = await cylProgress(driver, 'cyl-p5-progress');
      const playing = await cylText(driver, 'cyl-p5-playing');
      console.info(`[ParityBatch5] after showAnimationLastFrame(): progress ${progress}, playing ${playing}`);
      expect(progress >= 0.95).assertTrue();
      expect(playing).assertEqual('false');
      done();
    });

    it('restartAnimation() plays again after a hold of its own: the progress moves between two reads', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      // [EN] Its own starting state: the plain item held on its last frame (progress 1, not playing). [CN] 自己的起始状态：无静止进度的条目停在最后一帧（进度 1，不播放）。
      await cylClick(driver, 'cyl-p5-plain-last');
      await driver.delayMs(800);
      expect(await cylText(driver, 'cyl-p5-plain-playing')).assertEqual('false');
      expect(await cylProgress(driver, 'cyl-p5-plain-progress') >= 0.95).assertTrue();
      await cylClick(driver, 'cyl-p5-plain-restart');
      await driver.delayMs(300);
      const first = await cylProgress(driver, 'cyl-p5-plain-progress');
      const second = await cylReadMoved(driver, 'cyl-p5-plain-progress', first, 2000);
      const playing = await cylText(driver, 'cyl-p5-plain-playing');
      console.info(`[ParityBatch5] after restartAnimation(): progress ${first} -> ${second}, playing ${playing}`);
      expect(playing).assertEqual('true');
      // [EN] 300 ms after the restart the item is near the start, not still held on the last frame. [CN] 重新开始 300 ms 后条目靠近起点，而不是仍停在最后一帧。
      expect(first < 0.95).assertTrue();
      expect(Number.isFinite(first) && Number.isFinite(second)).assertTrue();
      expect(first !== second).assertTrue();
      done();
    });

    it('showAnimationLastFrame() after a play-once pass ended on its still image shows the animation again (still image hidden)', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      await cylRestartOnceUntilEnded(driver);
      await cylClick(driver, 'cyl-p5-once-last');
      await driver.delayMs(500);
      const still = cylOnceImageOpacity();
      console.info(`[ParityBatch5] play-once item after showAnimationLastFrame(): still image opacity ${still}`);
      cylExpect('after showAnimationLastFrame(): the animation is shown again, the still image is hidden', still <= 0.01, `still image opacity ${still}`);
      done();
    });

    it('stopAnimation() after a play-once pass ended on its still image shows the animation again (still image hidden)', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      await cylRestartOnceUntilEnded(driver);
      await cylClick(driver, 'cyl-p5-once-stop');
      await driver.delayMs(500);
      const still = cylOnceImageOpacity();
      console.info(`[ParityBatch5] play-once item after stopAnimation(): still image opacity ${still}`);
      cylExpect('after stopAnimation(): the animation is shown again, the still image is hidden', still <= 0.01, `still image opacity ${still}`);
      done();
    });

    it('a GIF item shows its last frame and stops on 0', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      await cylLastFrameThenStop(driver, 'gif');
      done();
    });

    it('a SVGA item shows its last frame and stops on 0', 0, async (done: Function) => {
      const driver = await cylOpenBatch5();
      await cylLastFrameThenStop(driver, 'svga');
      done();
    });
  });
}
