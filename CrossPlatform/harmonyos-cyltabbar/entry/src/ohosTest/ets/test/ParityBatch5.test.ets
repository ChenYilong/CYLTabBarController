import { describe, it, expect } from '@ohos/hypium';
import { Driver } from '@kit.TestKit';
import { CYLAnimatedItemPlayback, CYLAnimatedItemPlaybackDriver, CYLAnimatedItemPlayer, CYLAnimatedItemSource } from 'cyl-animated-item';
import { cylClick, cylContinueScreen, cylExpect, cylFind, cylOpenScreen, cylReadMoved, cylText, cylWaitText } from './ParityTestSupport';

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
function cylOnceImageOpacity(itemId: string = 'cyl-p5-once'): number {
  const uiContext = AppStorage.get<UIContext>('cylTestUIContext')!;
  const tree = JSON.parse(uiContext.getFilteredInspectorTree(['id', 'opacity'])) as Object;
  const icon = cylP5Find(tree, `${itemId}-icon`);
  console.info(`[ParityBatch5] once icon subtree: ${icon === undefined ? 'not found' : JSON.stringify(icon).substring(0, 1500)}`);
  cylExpect(`the component tree has the icon group ${itemId}-icon`, icon !== undefined, 'not found');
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
  try {
    const before = Number(await cylText(driver, 'cyl-p5-once-ends'));
    await cylClick(driver, 'cyl-p5-once-restart');
    const after = await cylReadMoved(driver, 'cyl-p5-once-ends', before, 3000);
    cylExpect('the play-once pass ended: onAnimationEnd ran once more', after === before + 1, `ends ${before} -> ${after}`);
    await driver.delayMs(300);
    const still = cylOnceImageOpacity();
    console.info(`[ParityBatch5] play-once item after the end: onAnimationEnd calls ${before} -> ${after}, still image opacity ${still}`);
    cylExpect('before the call: the still image is shown after the end', still >= 0.99, `still image opacity ${still}`);
  } catch (error) {
    console.error(`[ParityBatch5] cylRestartOnceUntilEnded threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] `driver.delayMs` with the error the compiler asks to handle. [CN] 按编译器要求处理错误的 `driver.delayMs`。 */
async function cylP5Delay(driver: Driver, ms: number): Promise<void> {
  try {
    await driver.delayMs(ms);
  } catch (error) {
    console.error(`[ParityBatch5] delayMs(${ms}) failed: ${JSON.stringify(error)}`);
    throw error as Error;
  }
}

/** [EN] Shows a new probe of `kind` and waits for its item. [CN] 显示 `kind` 的新探测条目并等待它出现。 */
async function cylShowProbe(kind: string): Promise<Driver> {
  // [EN] Keeps the page while the button of this kind is on screen. [CN] 该类型的按钮在屏幕上时沿用当前页面。
  const driver = await cylOpenScreen('testability/pages/ParityBatch5', `cyl-p5-show-${kind}`);
  await cylClick(driver, `cyl-p5-show-${kind}`);
  await cylP5Delay(driver, 2000);
  return driver;
}

/** [EN] The labels of a probe 800 ms after a press of `part`. [CN] 点击 `part` 800 ms 后探测条目的标签。 */
async function cylPressProbe(driver: Driver, kind: string, part: string): Promise<[number, string]> {
  await cylClick(driver, `cyl-p5-${kind}-${part}`);
  await cylP5Delay(driver, 800);
  const progress = await cylProgress(driver, `cyl-p5-${kind}-progress`);
  const playing = await cylText(driver, `cyl-p5-${kind}-playing`);
  console.info(`[ParityBatch5] ${kind} after ${part}: progress ${progress}, playing ${playing}`);
  return [progress, playing];
}

/** [EN] Expects the probe to stand still at `progress`. [CN] 预期探测条目停在 `progress` 不动。 */
function cylExpectHeld(what: string, read: [number, string], progress: number): void {
  cylExpect(`${what}: stopped on ${progress}`, Math.abs(read[0] - progress) <= 0.05 && read[1] === 'false',
    `progress ${read[0]}, playing ${read[1]}`);
}

/** [EN] Restart plays and moves, Last frame shows 1, Stop rests on `resting`. [CN] 重播后播放且进度变化，最后一帧显示 1，停止后停在 `resting`。 */
async function cylLastFrameThenStop(driver: Driver, kind: string, resting: number): Promise<void> {
  await cylClick(driver, `cyl-p5-${kind}-restart`);
  await cylP5Delay(driver, 500);
  const playing = await cylText(driver, `cyl-p5-${kind}-playing`);
  cylExpect(`${kind}: playing after restartAnimation()`, playing === 'true', `playing ${playing}`);
  const first = await cylProgress(driver, `cyl-p5-${kind}-progress`);
  const moved = await cylReadMoved(driver, `cyl-p5-${kind}-progress`, first, 1500);
  cylExpect(`${kind}: the progress moves`, Number.isFinite(moved) && moved !== first, `progress ${first} -> ${moved}`);
  cylExpectHeld(`${kind}: last frame`, await cylPressProbe(driver, kind, 'last'), 1);
  cylExpectHeld(`${kind}: stop`, await cylPressProbe(driver, kind, 'stop'), resting);
}

/** [EN] The play-once probe `kind` ends on its still image; `part` then shows the animation again. [CN] 只播放一次的探测条目 `kind` 结束在静态图片上；随后 `part` 重新显示动画。 */
async function cylShownAgain(kind: string, part: string): Promise<Driver> {
  const driver = await cylShowProbe(kind);
  await cylClick(driver, `cyl-p5-${kind}-restart`);
  if (kind === 'own') {
    // [EN] A read right after the tap can come before the next frame (on a Windows emulator 12 to 19 ms after the finger lifted), so it is repeated
    //      for up to 500 ms, well inside the 2500 ms pass. [CN] 点击后立即读取可能早于下一帧（在 Windows 模拟器上距抬起手指 12 到 19 毫秒），因此最多重复读取
    //      500 毫秒，远短于 2500 毫秒的一遍播放。
    const tapped = Date.now();
    let running = cylOnceImageOpacity('cyl-p5-own');
    let reads = 1;
    while (running > 0.01 && Date.now() - tapped < 500) {
      await cylP5Delay(driver, 50);
      running = cylOnceImageOpacity('cyl-p5-own');
      reads++;
    }
    cylExpect('own: the still image is hidden while the pass runs', running <= 0.01, `opacity ${running} after ${reads} reads in ${Date.now() - tapped} ms`);
  }
  await cylP5Delay(driver, kind === 'own' ? 3500 : 3000);
  const still = cylOnceImageOpacity(`cyl-p5-${kind}`);
  cylExpect(`${kind}: the still image is shown after the end`, still >= 0.99, `opacity ${still}`);
  await cylClick(driver, `cyl-p5-${kind}-${part}`);
  await cylP5Delay(driver, 500);
  const after = cylOnceImageOpacity(`cyl-p5-${kind}`);
  cylExpect(`${kind}: ${part} shows the animation again`, after <= 0.01, `opacity ${after}`);
  return driver;
}

/** [EN] How many `cyl.animation.didStop` posts one press of the probe's Stop button adds. [CN] 点击一次探测条目的 Stop 按钮增加的 `cyl.animation.didStop` 次数。 */
async function cylStopPosts(driver: Driver, kind: string): Promise<number> {
  const before = Number(await cylText(driver, 'cyl-p5-didstop'));
  await cylPressProbe(driver, kind, 'stop');
  return Number(await cylText(driver, 'cyl-p5-didstop')) - before;
}

/** [EN] A player that records where it was stopped. [CN] 记录停住位置的播放器。 */
class CYLP5Recorder extends CYLAnimatedItemPlayer {
  stops: number[] = [];

  stopAtProgress(progress: number): void {
    this.stops.push(progress);
  }
}

/**
 * [EN] `CYLAnimatedItemController.stopAnimation()`, `showAnimationLastFrame()` and `restartAnimation()`. The page,
 *      the fixture page `testability/pages/ParityBatch5` of the ohosTest module (it shows the entry app's demo content in the test ability's window), shows the progress and the playing flag of the engine players of two selected, looping
 *      Lottie items: one with `animationRestingProgress` 0.5 (`cyl-p5-*`) and one without (`cyl-p5-plain-*`, resting 0); this suite presses the
 *      buttons with the UI driver and reads them. A third item plays once and shows its still image when the pass ends (`cyl-p5-once-*`): two cases let it end, call `showAnimationLastFrame()` or `stopAnimation()` and read from the component tree of the test window (`getFilteredInspectorTree`) whether its still image is drawn (opacity 1) or hidden (opacity 0). Tolerance 0.05 of progress (Lottie rounds to whole frames).
 *      The cases added on 2026-12-24 use probe items that the page shows one at a time (`cyl-p5-show-<kind>`), a new item on every show.
 *      A case opens the page when its probe label is not on screen (`cyl-p5-progress`; for a probe item its button `cyl-p5-show-<kind>`) and otherwise keeps the open page; the cases may run in any order, except the two pairs named here: every case starts by putting the item it
 *      checks into the state it needs with a button of its own, and none depends on the state a previous case left. The two pairs are a setup case (`a new play-once probe is shown for the looping case`, `a new probe is shown for the last-frame flag case`) and the case right after it (`didStop follows looping turned on after an ended pass`, `didStop follows the last-frame flag turned on while playing`), which continues on the probe the setup case left on screen without showing it again; each pair runs back to back in file order. The continuing case opens with `cylContinueScreen`, which never loads the page again and fails at once when the probe is not on screen, so it cannot run without its setup case.
 * [CN] `CYLAnimatedItemController.stopAnimation()`、`showAnimationLastFrame()` 与 `restartAnimation()`。该页，即
 *      ohosTest 模块的夹具页面 `testability/pages/ParityBatch5`（在测试 ability 的窗口中显示 entry 应用的演示内容），显示两个选中、循环播放的 Lottie 条目的引擎播放器进度与播放标志：一个 `animationRestingProgress` 为 0.5（`cyl-p5-*`），
 *      一个没有（`cyl-p5-plain-*`，静止进度 0）；本套件用 UI 驱动点击按钮并读取。第三个条目只播放一次，结束时显示静态图片（`cyl-p5-once-*`）：两个用例让它播放结束，调用 `showAnimationLastFrame()` 或 `stopAnimation()`，并从测试窗口的组件树（`getFilteredInspectorTree`）读取其静态图片是被绘制（不透明度 1）还是被隐藏（不透明度 0）。进度容差 0.05（Lottie 取整到帧）。
 *      2026-12-24 新增的用例使用页面一次只显示一个的探测条目（`cyl-p5-show-<kind>`），每次显示都是新条目。
 *      用例在其探测标签（`cyl-p5-progress`；探测条目为其按钮 `cyl-p5-show-<kind>`）不在屏幕上时打开该页面，否则沿用已打开的页面；用例可任意顺序运行，但下面两对除外：每个用例先用自己的按钮把所检查的条目放入所需状态，不依赖上一个用例留下的状态。两对分别是一个准备用例（`a new play-once probe is shown for the looping case`、`a new probe is shown for the last-frame flag case`）与紧随其后的用例（`didStop follows looping turned on after an ended pass`、`didStop follows the last-frame flag turned on while playing`）：后者沿用准备用例留在屏幕上的探测条目，不再重新显示；每对按文件顺序紧邻运行。续接的用例以 `cylContinueScreen` 开始：它从不重新加载页面，探测条目不在屏幕上时立即失败，因此没有准备用例就无法运行。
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

    // [EN] The cases from here on were added on 2026-12-24 and passed in `ohosTest` on `7dab8bf71`. [CN] 以下用例于 2026-12-24 添加，已随 `7dab8bf71` 的 `ohosTest` 运行。
    it('stopAnimation() posts didStop once while playing and not again', 0, async (done: Function) => {
      const driver = await cylShowProbe('post');
      await cylClick(driver, 'cyl-p5-post-restart');
      await cylP5Delay(driver, 500);
      const before = Number(await cylText(driver, 'cyl-p5-didstop'));
      await cylPressProbe(driver, 'post', 'stop');
      const once = Number(await cylText(driver, 'cyl-p5-didstop'));
      await cylPressProbe(driver, 'post', 'stop');
      const again = Number(await cylText(driver, 'cyl-p5-didstop'));
      cylExpect('one didStop for the first stop, none for the second', once === before + 1 && again === once, `${before}, ${once}, ${again}`);
      await cylPressProbe(driver, 'post', 'restart');
      await cylPressProbe(driver, 'post', 'last');
      const last = Number(await cylText(driver, 'cyl-p5-didstop'));
      cylExpect('none for restart and last frame', last === again, `${again}, ${last}`);
      done();
    });

    // [EN] Setup for the case after it: shows a new play-once looping probe, which that case continues. [CN] 其后用例的准备：显示一个新的只播放一次的循环探测条目，该用例继续使用它。
    it('a new play-once probe is shown for the looping case', 0, async (done: Function) => {
      // [EN] Shows the probe and brings its label on screen. It does not wait 2000 ms as `cylShowProbe` does: that wait runs in the case after it. [CN] 显示探测条目并把其标签移到屏幕上。它不像 `cylShowProbe` 那样等待 2000 毫秒：该等待在其后的用例中进行。
      const driver = await cylOpenScreen('testability/pages/ParityBatch5', 'cyl-p5-show-loop');
      await cylClick(driver, 'cyl-p5-show-loop');
      await cylP5Delay(driver, 500);
      const label = await cylFind(driver, 'cyl-p5-loop-progress');
      cylExpect('the loop probe appears and its label is on screen', label !== undefined, 'cyl-p5-loop-progress not found');
      done();
    });

    it('didStop follows looping turned on after an ended pass', 0, async (done: Function) => {
      // [EN] Continues the probe the setup case showed. cylContinueScreen checks its label, which the setup case has just brought on screen, and fails at once if it is not; the 2000 ms wait that followed the show now runs here. [CN] 继续准备用例显示的探测条目。cylContinueScreen 检查其标签（准备用例刚把它移到屏幕上）；不在屏幕上则立即失败；显示之后的 2000 毫秒等待现在在这里进行。
      // [EN] Looping turned on after a pass ended plays again, so Stop posts once. [CN] 一遍播放结束后开启循环会再次播放，因此 Stop 发出一次。
      const driver = await cylContinueScreen('cyl-p5-loop-progress');
      await cylP5Delay(driver, 2000);
      const ended = await cylWaitText(driver, 'cyl-p5-loop-playing', 'false', 2000);
      cylExpect('the play-once pass ended first', ended === 'false', `playing ${ended}`);
      const loop = await cylPressProbe(driver, 'loop', 'loop');
      cylExpect('loops on after the end: playing', loop[1] === 'true', `playing ${loop[1]}`);
      const looped = await cylStopPosts(driver, 'loop');
      cylExpect('one didStop for a pass started by looping', looped === 1, `${looped}`);
      done();
    });

    // [EN] Setup for the case after it: shows a new probe, which that case continues. [CN] 其后用例的准备：显示一个新探测条目，该用例继续使用它。
    it('a new probe is shown for the last-frame flag case', 0, async (done: Function) => {
      const driver = await cylShowProbe('post');
      const progress = await cylProgress(driver, 'cyl-p5-post-progress');
      cylExpect('the post probe is on screen with a progress', Number.isFinite(progress), `progress ${progress}`);
      done();
    });

    it('didStop follows the last-frame flag turned on while playing', 0, async (done: Function) => {
      // [EN] Continues the probe the setup case showed. cylContinueScreen checks its label, which the setup case has just read and so is on screen, and fails at once if it is not. [CN] 继续准备用例显示的探测条目。cylContinueScreen 检查其标签（准备用例刚读过它，因此它在屏幕上）；不在屏幕上则立即失败。
      // [EN] The last-frame flag turned on while playing ends the pass. [CN] 播放中开启最后一帧标志会结束这一遍。
      const driver = await cylContinueScreen('cyl-p5-post-progress');
      await cylPressProbe(driver, 'post', 'restart');
      const rested = await cylPressProbe(driver, 'post', 'flag');
      cylExpect('flag on while playing: not playing', rested[1] === 'false', `playing ${rested[1]}`);
      const none = await cylStopPosts(driver, 'post');
      cylExpect('no didStop after the flag ended the pass', none === 0, `${none}`);
      done();
    });

    it('didStop follows the last-frame flag turned off', 0, async (done: Function) => {
      // [EN] The flag turned off plays again. [CN] 关闭该标志会再次播放。
      const driver = await cylShowProbe('flag');
      const off = await cylPressProbe(driver, 'flag', 'flag');
      cylExpect('flag off: playing', off[1] === 'true', `playing ${off[1]}`);
      const replayed = await cylStopPosts(driver, 'flag');
      cylExpect('one didStop for a pass started by turning the flag off', replayed === 1, `${replayed}`);
      done();
    });

    it('a stop kept until the item appears stops it and posts no didStop', 0, async (done: Function) => {
      // [EN] A stop asked before a selected item appears: nothing has played. `none` first removes the probe on screen, which posts too.
      //      The second show only clicks, so both counts are read on one page.
      // [CN] 在选中条目出现之前请求的停住：尚未播放过任何内容。先用 `none` 移除屏幕上的探测条目，移除本身也会发出通知。
      //      第二次显示只点击按钮，因此两次计数在同一页面上读取。
      const driver = await cylShowProbe('none');
      const quiet = Number(await cylText(driver, 'cyl-p5-didstop'));
      await cylClick(driver, 'cyl-p5-show-beforestop');
      await cylP5Delay(driver, 2000);
      cylExpectHeld('stop asked before the item', [await cylProgress(driver, 'cyl-p5-beforestop-progress'),
        await cylText(driver, 'cyl-p5-beforestop-playing')], 0);
      const appeared = Number(await cylText(driver, 'cyl-p5-didstop'));
      cylExpect('no didStop for a stop kept until the item appears', appeared === quiet, `${quiet}, ${appeared}`);
      done();
    });

    it('stopAnimation() stops a host-driven player on its first frame', 0, async (done: Function) => {
      const driver = await cylShowProbe('host');
      cylExpectHeld('host: stop, although the resting progress is 0.5', await cylPressProbe(driver, 'host', 'stop'), 0);
      done();
    });

    it('showAnimationLastFrame() shows a host-driven player\'s last frame', 0, async (done: Function) => {
      const driver = await cylShowProbe('host');
      cylExpectHeld('host: last frame', await cylPressProbe(driver, 'host', 'last'), 1);
      done();
    });

    it('stopAtProgress(1) and stopAtProgress(0) on the handed-out player show the last and the first frame', 0, async (done: Function) => {
      const driver = await cylShowProbe('host');
      cylExpectHeld('player: last', await cylPressProbe(driver, 'host', 'player-last'), 1);
      cylExpectHeld('player: stop', await cylPressProbe(driver, 'host', 'player-stop'), 0);
      done();
    });

    it('stopAnimation() before the file is ready still stops the item', 0, async (done: Function) => {
      const driver = await cylShowProbe('earlystop');
      cylExpectHeld('stop from onAppear', [await cylProgress(driver, 'cyl-p5-earlystop-progress'),
        await cylText(driver, 'cyl-p5-earlystop-playing')], 0.5);
      done();
    });

    it('showAnimationLastFrame() before the file is ready still shows the last frame', 0, async (done: Function) => {
      const driver = await cylShowProbe('earlylast');
      cylExpectHeld('last frame from onAppear', [await cylProgress(driver, 'cyl-p5-earlylast-progress'),
        await cylText(driver, 'cyl-p5-earlylast-playing')], 1);
      done();
    });

    it('showAnimationLastFrame() on a controller before its item is on screen is kept for that item', 0, async (done: Function) => {
      const driver = await cylShowProbe('before');
      cylExpectHeld('asked before the item', [await cylProgress(driver, 'cyl-p5-before-progress'),
        await cylText(driver, 'cyl-p5-before-playing')], 1);
      done();
    });

    it('a stopped item stays stopped when looping is turned on', 0, async (done: Function) => {
      const driver = await cylShowProbe('loop');
      await cylPressProbe(driver, 'loop', 'stop');
      const read = await cylPressProbe(driver, 'loop', 'loop');
      cylExpect('still stopped with loops on', read[1] === 'false', `playing ${read[1]}`);
      done();
    });

    it('stopAnimation() shows a host-driven play-once animation again after it ended', 0, async (done: Function) => {
      const driver = await cylShownAgain('hostonce', 'stop');
      cylExpectHeld('hostonce', [await cylProgress(driver, 'cyl-p5-hostonce-progress'),
        await cylText(driver, 'cyl-p5-hostonce-playing')], 0);
      done();
    });

    it('showAnimationLastFrame() shows a host-driven play-once animation again after it ended', 0, async (done: Function) => {
      const driver = await cylShownAgain('hostonce', 'last');
      cylExpectHeld('hostonce', [await cylProgress(driver, 'cyl-p5-hostonce-progress'),
        await cylText(driver, 'cyl-p5-hostonce-playing')], 1);
      done();
    });

    it('stopAnimation() shows an own builder\'s animation again after it ended', 0, async (done: Function) => {
      await cylShownAgain('own', 'stop');
      done();
    });

    it('showAnimationLastFrame() shows an own builder\'s animation again after it ended', 0, async (done: Function) => {
      await cylShownAgain('own', 'last');
      done();
    });

    it('a GIF item shows its last frame and stops on 0', 0, async (done: Function) => {
      const driver = await cylShowProbe('gif');
      await cylLastFrameThenStop(driver, 'gif', 0);
      done();
    });

    it('a SVGA item shows its last frame and stops on its resting progress 0.5', 0, async (done: Function) => {
      const driver = await cylShowProbe('svga');
      await cylLastFrameThenStop(driver, 'svga', 0.5);
      done();
    });

    it('an own builder is held at the resting progress by Stop and at 1 by Last frame', 0, async (done: Function) => {
      const driver = await cylShowProbe('own');
      await cylClick(driver, 'cyl-p5-own-stop');
      const stopped = await cylWaitText(driver, 'cyl-p5-own-hold', '0.50', 2000);
      cylExpect('stopAnimation() reaches the builder with the resting progress', stopped === '0.50', `held ${stopped}`);
      await cylClick(driver, 'cyl-p5-own-last');
      const last = await cylWaitText(driver, 'cyl-p5-own-hold', '1.00', 2000);
      cylExpect('showAnimationLastFrame() reaches the builder with 1', last === '1.00', `held ${last}`);
      done();
    });

    it('control: an unselected item follows a new resting progress, as before 2026-12-24', 0, async (done: Function) => {
      const driver = await cylShowProbe('rest');
      cylExpectHeld('unselected', [await cylProgress(driver, 'cyl-p5-rest-progress'), await cylText(driver, 'cyl-p5-rest-playing')], 0.5);
      cylExpectHeld('unselected, new resting progress', await cylPressProbe(driver, 'rest', 'rest'), 0.8);
      done();
    });

    it('a stopped item follows a new resting progress', 0, async (done: Function) => {
      const driver = await cylShowProbe('moved');
      cylExpectHeld('stopped', await cylPressProbe(driver, 'moved', 'stop'), 0.5);
      cylExpectHeld('stopped, new resting progress', await cylPressProbe(driver, 'moved', 'rest'), 0.2);
      done();
    });

    // [EN] Added on 2026-12-27, compiled, not run on an emulator yet. [CN] 2026-12-27 添加，已编译，尚未在模拟器上运行。
    // [EN] A new resting progress waits while the item plays. Fails when it stops the pass at once (playing false) or is forgotten (the later Stop
    //      then shows the old 0.5, not 0.2).
    // [CN] 播放期间新的静止进度只等待生效。立即停住这一遍（不再播放）或被遗忘（之后的 Stop 显示旧值 0.5 而不是 0.2）时失败。
    it('a selected playing item plays on after a new resting progress and stops on it later', 0, async (done: Function) => {
      const driver = await cylShowProbe('moved');
      await cylPressProbe(driver, 'moved', 'restart');
      const read = await cylPressProbe(driver, 'moved', 'rest');
      cylExpect('plays on', read[1] === 'true', `playing ${read[1]}`);
      const later = await cylReadMoved(driver, 'cyl-p5-moved-progress', read[0], 1500);
      cylExpect('the progress still moves', Number.isFinite(later) && later !== read[0], `progress ${read[0]} -> ${later}`);
      cylExpectHeld('stop uses the new resting progress', await cylPressProbe(driver, 'moved', 'stop'), 0.2);
      done();
    });

    // [EN] The same for an unselected item that plays after a restart: an implementation that moves every unselected item to the new value fails.
    // [CN] 重播后正在播放的未选中条目同理：把所有未选中条目都移到新值的实现会失败。
    it('an unselected item playing after a restart plays on after a new resting progress', 0, async (done: Function) => {
      const driver = await cylShowProbe('rest');
      const restarted = await cylPressProbe(driver, 'rest', 'restart');
      cylExpect('playing after restartAnimation()', restarted[1] === 'true', `playing ${restarted[1]}`);
      const read = await cylPressProbe(driver, 'rest', 'rest');
      cylExpect('plays on', read[1] === 'true', `playing ${read[1]}`);
      cylExpectHeld('stop uses the new resting progress', await cylPressProbe(driver, 'rest', 'stop'), 0.8);
      done();
    });

    // [EN] The exception: with `showsLastFrameWhenSelected` the built-in engine stops that item on the new value. Fails when it plays on.
    // [CN] 例外：设置了 `showsLastFrameWhenSelected` 时，内置引擎让该条目停在新值上。继续播放时失败。
    it('with the last-frame flag a new resting progress stops an unselected playing item', 0, async (done: Function) => {
      const driver = await cylShowProbe('rest');
      await cylPressProbe(driver, 'rest', 'flag');
      const restarted = await cylPressProbe(driver, 'rest', 'restart');
      cylExpect('playing after restartAnimation()', restarted[1] === 'true', `playing ${restarted[1]}`);
      cylExpectHeld('stopped on the new resting progress', await cylPressProbe(driver, 'rest', 'rest'), 0.8);
      done();
    });

    it('an item that takes over its player rests it without playing', 0, async (done: Function) => {
      const driver = await cylShowProbe('adopt');
      cylExpectHeld('host stops its player', await cylPressProbe(driver, 'adopt', 'player-stop'), 0);
      cylExpectHeld('the item drives it', await cylPressProbe(driver, 'adopt', 'drive'), 0.5);
      done();
    });

    it('the controller of one stack item holds only that item', 0, async (done: Function) => {
      const driver = await cylShowProbe('stack');
      // [EN] Both items are at rest, so both handlers got the resting progress 0 at registration. [CN] 两个条目都静止，注册时两个处理器都收到静止进度 0。
      await cylClick(driver, 'cyl-p5-stack-last');
      const last = await cylWaitText(driver, 'cyl-p5-stack-first', '1.00', 2000);
      const other = await cylText(driver, 'cyl-p5-stack-second');
      cylExpect('only the first item shows its last frame', last === '1.00' && other === '0.00', `first ${last}, second ${other}`);
      await cylClick(driver, 'cyl-p5-stack-stop');
      const stopped = await cylWaitText(driver, 'cyl-p5-stack-first', '0.00', 2000);
      cylExpect('the first item is stopped', stopped === '0.00', `first ${stopped}`);
      done();
    });

    it('a change of the stack reaches the screen and keeps the other item views, as iOS', 0, async (done: Function) => {
      const driver = await cylShowProbe('stack');
      const shows = (text: string): boolean => AppStorage.get<UIContext>('cylTestUIContext')!.getFilteredInspectorTree(['content']).includes(text);
      await cylClick(driver, 'cyl-p5-stack-last');
      const last = await cylWaitText(driver, 'cyl-p5-stack-first', '1.00', 2000);
      cylExpect('the first item shows its last frame', last === '1.00', `first ${last}`);
      await cylClick(driver, 'cyl-p5-stack-change');
      await driver.delayMs(500);
      cylExpect('the new title and the added item are on screen', shows('renamed-item') && shows('added-item'), 'not found');
      // [EN] A view built again would register and rest on 0. [CN] 重新创建的视图会重新注册并静止在 0。
      const kept = await cylText(driver, 'cyl-p5-stack-first');
      cylExpect('the first item kept its view', kept === '1.00', `first ${kept}`);
      await cylClick(driver, 'cyl-p5-stack-remove');
      await driver.delayMs(500);
      const after = await cylText(driver, 'cyl-p5-stack-first');
      cylExpect('the second item is gone, the first is kept', !shows('renamed-item') && shows('added-item') && after === '1.00', `first ${after}`);
      done();
    });

    it('a play-once Lottie restarted twice in onAnimationEnd ends three times after three full passes', 0, async (done: Function) => {
      const driver = await cylShowProbe('thrice');
      // [EN] A pass lasts 1/3 s (30 frames at 30 fps, speed 3), and the 2 s wait of `cylShowProbe` has passed. At this speed one late 60 Hz frame makes lottie post a second end; only a run with such a frame checks that this end does not stop the restarted pass (the Node test of `cylLottieOneEndPerPass` always does). [CN] 一遍播放 1/3 秒（30 fps 的 30 帧，速度 3），且 `cylShowProbe` 的 2 秒等待已过去。在此速度下，一个迟到的 60 Hz 帧就会使 lottie 发出第二次结束；只有出现这种帧的运行才会检查该结束不会停住重播的一遍（`cylLottieOneEndPerPass` 的 Node 测试始终检查）。
      let read = await cylText(driver, 'cyl-p5-thrice-ends');
      for (let waited = 0; !read.startsWith('3 ') && waited < 3000; waited += 200) {
        await cylP5Delay(driver, 200);
        read = await cylText(driver, 'cyl-p5-thrice-ends');
      }
      // [EN] Longer than a pass: a fourth end would show. [CN] 长于一遍播放：若有第四次结束会显现。
      await cylP5Delay(driver, 1500);
      read = await cylText(driver, 'cyl-p5-thrice-ends');
      const parts: string[] = read.split(' ');
      cylExpect('three ends', parts.length === 3 && parts[0] === '3', `ends and gaps: ${read}`);
      // [EN] A pass stopped at its start would end within a few ms. [CN] 在开头就被停住的一遍会在几毫秒内结束。
      cylExpect('both restarted passes ran in full', Number(parts[1]) >= 200 && Number(parts[2]) >= 200, `ends and gaps: ${read}`);
      done();
    });

    it('a stack item without an own builder plays through the built-in engine, and its controller stops it', 0, async (done: Function) => {
      const driver = await cylShowProbe('engine');
      // [EN] The file loads after the item appears, so this waits for the drawing. [CN] 文件在条目出现之后才加载，因此这里等待绘制。
      let still = cylOnceImageOpacity('cyl-p5-engine');
      for (let waited = 0; still > 0.01 && waited < 2000; waited += 200) {
        await cylP5Delay(driver, 200);
        still = cylOnceImageOpacity('cyl-p5-engine');
      }
      cylExpect('the animation is drawn in place of the still image', still <= 0.01, `still image opacity ${still}`);
      const before = Number(await cylText(driver, 'cyl-p5-didstop'));
      await cylClick(driver, 'cyl-p5-engine-halt');
      await cylP5Delay(driver, 800);
      const halted = Number(await cylText(driver, 'cyl-p5-didstop')) - before;
      cylExpect('Stop ended a running pass', halted === 1, `${halted} didStop posts`);
      // [EN] Only the engine reports the end of a pass; after it, Stop has nothing to stop. [CN] 只有引擎会上报一遍播放结束；结束后停住没有可停的内容。
      await cylClick(driver, 'cyl-p5-engine-restart');
      await cylP5Delay(driver, 2000);
      await cylClick(driver, 'cyl-p5-engine-stop');
      await cylP5Delay(driver, 500);
      const late = Number(await cylText(driver, 'cyl-p5-didstop')) - before - halted;
      cylExpect('the engine played the pass to its end', late === 0, `${late} didStop posts after the end`);
      done();
    });

    it('a resting progress outside 0...1 is limited', 0, () => {
      const player = new CYLP5Recorder('Lottie', CYLAnimatedItemSource.parse('a.json'));
      for (const resting of [7, -2, NaN, Infinity]) {
        const playback: CYLAnimatedItemPlayback = { selected: false, speed: 1, loops: false, restartToken: 0, restingProgress: resting };
        new CYLAnimatedItemPlaybackDriver().attach(player, playback);
      }
      expect(JSON.stringify(player.stops)).assertEqual('[1,0,0,1]');
    });
  });
}
