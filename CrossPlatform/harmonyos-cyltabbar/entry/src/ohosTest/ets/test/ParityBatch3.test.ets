import { display } from '@kit.ArkUI';
import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON, Rect } from '@kit.TestKit';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { CYLSetLocalizationLanguage } from 'cyl-tab-bar-controller';
import { cylBounds, cylSettledBounds, cylClick, cylExpect, cylExpectNear, cylOpenScreen, cylText, cylRestoreLanguage,
  cylWaitText } from './ParityTestSupport';

/** [EN] A size as a box at the origin (px). [CN] 以原点为起点的尺寸方框（px）。 */
interface CYLBox {
  left: number;
  top: number;
  right: number;
  bottom: number;
}

/** [EN] The numbers of a label whose parts are separated by "/" (for example "w / h", "l / r" or "l / r / t / b"). [CN] 标签中以 “/” 分隔的各部分的数值（例如 “w / h”、“l / r” 或 “l / r / t / b”）。 */
function cylNumbers(text: string): number[] {
  return text.split('/').map((part: string) => Number(part.trim()));
}

/**
 * [EN] The values the page gave its items (vp), read from its `cyl-p3-props` label: item width, insets top / bottom / left / right, accessory width / height / small side,
 *      one-sided inset top / left. The expectations take these numbers from the page; the constants asserted are the default accessory side, 18 vp (the documented default of
 *      `accessoryWidth` / `accessoryHeight` in `CYLAnimatedItemView.ets`), the fixed padding of 4 vp and the minimum item height, 44 vp.
 * [CN] 页面传给各条目的值（vp），从其 `cyl-p3-props` 标签读取：条目宽度、四个内边距 top / bottom / left / right、附件宽 / 高 / 小边长、
 *      单边内边距 top / left。期望值从页面取这些数字；断言的常量是默认附件边长 18 vp（`CYLAnimatedItemView.ets` 中 `accessoryWidth` / `accessoryHeight` 的文档化默认值）、4 vp 的固定内边距与最小条目高度 44 vp。
 */
interface CYLP3Props {
  itemWidth: number;
  top: number;
  bottom: number;
  left: number;
  right: number;
  accessoryWidth: number;
  accessoryHeight: number;
  accessorySmall: number;
  sideTop: number;
  sideLeft: number;
}

/**
 * [EN] The content height (vp) of a title one line high, measured on the page's 'Edges' item: its height minus its top and bottom insets
 *      (an item with content insets has no fixed padding and no minimum height).
 * [CN] 一行标题的内容高度（vp），取自页面的 “Edges” 条目：其高度减去上、下内边距（设置了内容内边距的条目没有固定内边距，也没有最小高度）。
 */
async function cylContentHeight(driver: Driver, props: CYLP3Props, density: number): Promise<number> {
  // [EN] The height comes from the page's layout rectangle (`cyl-p3-edges-size`): the UI driver only finds components that are on screen, so the item itself need not be. [CN] 高度取自页面的布局矩形（`cyl-p3-edges-size`）：UI 驱动只能找到屏幕上的组件，而条目本身不必在屏幕上。
  const edges = cylNumbers(await cylText(driver, 'cyl-p3-edges-size'));
  expect(edges.length === 2 && edges.every((px: number) => Number.isFinite(px))).assertTrue();
  const value = edges[1] / density - (props.top + props.bottom);
  console.info(`[ParityBatch3] content height from the Edges item: ${value} vp`);
  cylExpect('the content of one title line is between 10 and 36 vp', value > 10 && value < 36, `${value} vp`);
  return value;
}

/** [EN] The layout rectangle (px, in the window) of the component `id`, also when the UI driver does not see it. [CN] 组件 `id` 的布局矩形（px，窗口内），UI 驱动看不到时同样可用。 */
function cylRect(id: string): CYLBox {
  const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
  expect(uiContext !== undefined).assertTrue();
  const rect: CYLBox = { left: 0, top: 0, right: 0, bottom: 0 };
  try {
    const info = uiContext!.getComponentUtils().getRectangleById(id);
    rect.left = info.windowOffset.x;
    rect.top = info.windowOffset.y;
    rect.right = info.windowOffset.x + info.size.width;
    rect.bottom = info.windowOffset.y + info.size.height;
  } catch (error) {
    console.error(`[ParityBatch3] no rectangle for ${id}: ${error}`);
  }
  console.info(`[ParityBatch3] ${id}: ${rect.left},${rect.top} - ${rect.right},${rect.bottom} px`);
  expect(rect.right > rect.left && rect.bottom > rect.top).assertTrue();
  return rect;
}

/** [EN] The badge as the screen shows it in the box: its red pixels, the blue pixels of the solid accessory, its centre in the window (px), and the centre from the item's trailing and bottom edges (vp). [CN] 屏幕上容器内的角标：红色像素数、纯色附件的蓝色像素数、中心的窗口坐标（px），以及中心到条目尾部边与底边的距离（vp）。 */
interface CYLP3Badge {
  red: number;
  blue: number;
  x: number;
  y: number;
  side: number;
  bottom: number;
}

async function cylBadgePlace(driver: Driver, id: string, rightToLeft: boolean, channel: number = -1, minBlue: number = 0): Promise<CYLP3Badge> {
  try {
    let shot = await cylBoxShot(driver, `${id}-box`, channel);
    // [EN] The square's picture may not be decoded yet: wait up to 2 s for it. [CN] 方块图片可能尚未解码：最多等待 2 秒。
    const until = Date.now() + 2000;
    while (shot.blue < minBlue && Date.now() < until) {
      await driver.delayMs(300);
      shot = await cylBoxShot(driver, `${id}-box`, channel);
    }
    cylExpect(`${id}: the badge is drawn`, shot.red > 0, shot.log);
    const box = cylRect(`${id}-box`);
    const item = cylRect(id);
    const density = display.getDefaultDisplaySync().densityPixels;
    const x = box.left + (shot.left + shot.right + 1) / 2;
    const y = box.top + (shot.top + shot.bottom + 1) / 2;
    const place: CYLP3Badge = { red: shot.red, blue: shot.blue, x: x, y: y, side: (rightToLeft ? item.left - x : x - item.right) / density, bottom: (y - item.bottom) / density };
    console.info(`[ParityBatch3] ${id}: badge ${place.red} red pixels, ${place.side} vp past the trailing edge, ${place.bottom} vp from the bottom`);
    return place;
  } catch (error) {
    console.error(`[ParityBatch3] cylBadgePlace ${id} threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] The least blue pixels that show the solid square is drawn: those of `vp` x `vp`, 10 for a 40 x 40 square. [CN] 表明纯色方块已绘制的最少蓝色像素数：`vp` x `vp` 的像素，40 x 40 的方块取 10。 */
function cylSquareMin(vp: number = 10): number {
  let side = 0;
  try {
    side = vp * display.getDefaultDisplaySync().densityPixels;
  } catch (error) {
    console.error(`[ParityBatch3] cylSquareMin threw: ${error}`);
  }
  expect(side > 0).assertTrue();
  return side * side;
}

/** [EN] All of the badge is drawn, where the twin without an accessory has it; the twin may count a few blended pixels as blue. The place is taken from the bottom edge: the title ends there on both axes. [CN] 角标完整绘制，位置与没有附件的对照条目相同；对照条目可能把少量混色像素计为蓝色。以底边为基准：两个轴向上标题都在底边结束。 */
function cylExpectSamePlace(id: string, shown: CYLP3Badge, twin: CYLP3Badge): void {
  cylExpect(`${id}: the solid accessory is drawn`, shown.blue >= cylSquareMin() && twin.blue < cylSquareMin() / 10, `${shown.blue} blue pixels, ${twin.blue} in the twin`);
  cylExpect(`${id}: the accessory does not cover the badge`, shown.red >= twin.red * 0.9, `${shown.red} red pixels, ${twin.red} without the accessory`);
  cylExpectNear(`${id}: the badge from the trailing edge`, shown.side, twin.side, 0.8);
  cylExpectNear(`${id}: the badge from the bottom edge`, shown.bottom, twin.bottom, 0.8);
}

/** [EN] The count in `cyl-pp-taps`: [accessory taps, item taps]. [CN] `cyl-pp-taps` 中的计数：[附件点击，条目点击]。 */
async function cylTapCounts(driver: Driver): Promise<number[]> {
  return (await cylText(driver, 'cyl-pp-taps')).split(',').map((part: string) => Number(part.trim().split(' ')[1]));
}

/**
 * [EN] The accessory's place on a long title: without an icon its centre is where the icon would be, at the title's leading edge (horizontal) or over the
 *      title's middle (vertical), not at the trailing end. As iOS, measured there on 26 December 2026: 90 pt wide, inset 4, a 40 pt accessory is centred
 *      at x 4 (86 right to left) and 45. Here the corner is 1 vp wide, so 4.5.
 * [CN] 附件在长标题上的位置：没有图标时，其中心位于图标本应所在之处，即标题的前缘（横排）或标题中部之上（竖排），而不是尾端。与 iOS 一致（2026-12-26 实测：
 *      宽 90 pt、内边距 4、40 pt 附件的中心在 x 4（从右到左为 86）与 45）。此处角点宽 1 vp，因此为 4.5。
 */
function cylExpectLongPlace(id: string, vertical: boolean, rightToLeft: boolean): void {
  const item = cylRect(id);
  const accessory = cylRect(`${id}-accessory`);
  const centre = (accessory.left + accessory.right) / 2;
  let density = 0;
  try {
    density = display.getDefaultDisplaySync().densityPixels;
  } catch (error) {
    console.error(`[ParityBatch3] cylExpectLongPlace threw: ${error}`);
  }
  expect(density > 0).assertTrue();
  if (vertical) {
    cylExpectNear(`${id}: the accessory is centred on the title`, (centre - (item.left + item.right) / 2) / density, 0, 1);
  } else {
    cylExpectNear(`${id}: the accessory is centred on the title's leading edge`, (rightToLeft ? item.right - centre : centre - item.left) / density, 4.5, 1);
  }
}

async function cylTitleBadge(id: string): Promise<void> {
  try {
    const driver = await cylOpenPart('titlebadge');
    let over: CYLP3Badge | undefined = undefined;
    for (const name of [id, `${id}-res`]) {
      const shown = await cylBadgePlace(driver, name, false, -1, cylSquareMin());
      cylExpectSamePlace(name, shown, await cylBadgePlace(driver, `${name}-twin`, false));
      const accessory = cylRect(`${name}-accessory`);
      cylExpect(`${name}: the accessory lies under the badge's centre`,
        shown.x > accessory.left && shown.x < accessory.right && shown.y > accessory.top && shown.y < accessory.bottom,
        `${shown.x},${shown.y} px in ${accessory.left},${accessory.top} - ${accessory.right},${accessory.bottom} px`);
      over = over ?? shown;
    }
    const off = await cylBoxShot(driver, `${id}-off-box`);
    expect(off.red).assertEqual(0);
    cylExpect(`${id}-off: the solid accessory is drawn`, off.blue >= cylSquareMin(), off.log);
    cylRect(`${id}-off-accessory`);
    // [EN] A long title gives way: it wraps, and its badge stays in the item. [CN] 长标题让出空间：换行，角标仍在条目内。
    const long = await cylBadgePlace(driver, `${id}-long`, false, -1, cylSquareMin());
    cylExpect(`${id}-long: the solid accessory is drawn`, long.blue >= cylSquareMin(), `${long.blue} blue pixels`);
    cylExpectLongPlace(`${id}-long`, id === 'cyl-pp-tb-v', false);
    const item = cylRect(`${id}-long`);
    const short = cylRect(id);
    cylExpect(`${id}-long: the badge is not past the item`, long.side <= 1, `${long.side} vp past the trailing edge`);
    cylExpect(`${id}-long: the title wraps`, item.bottom - item.top > (short.bottom - short.top) * 1.4,
      `${item.bottom - item.top} px, one line ${short.bottom - short.top} px`);
    // [EN] A tap on the badge lands on the accessory under it; one beside the accessory on the item. [CN] 点角标落在其下的附件上；点附件旁边落在条目上。
    const before = await cylTapCounts(driver);
    await driver.click(Math.round(over!.x), Math.round(over!.y));
    const onBadge = `accessory ${before[0] + 1}, item ${before[1]}`;
    expect(await cylWaitText(driver, 'cyl-pp-taps', onBadge, 2000)).assertEqual(onBadge);
    const density = display.getDefaultDisplaySync().densityPixels;
    await driver.click(Math.round(item.right - 6 * density), Math.round(item.bottom - 6 * density));
    const beside = `accessory ${before[0] + 1}, item ${before[1] + 1}`;
    expect(await cylWaitText(driver, 'cyl-pp-taps', beside, 2000)).assertEqual(beside);
  } catch (error) {
    console.error(`[ParityBatch3] cylTitleBadge ${id} threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] The countdown button against its twin without an accessory, as `cylTitleBadge`; returns its badge. [CN] 倒计时按钮与没有附件的对照条目比较（同 `cylTitleBadge`）；返回其角标。 */
async function cylCountdownBadge(driver: Driver, channel: number): Promise<CYLP3Badge> {
  try {
    const shown = await cylBadgePlace(driver, 'cyl-pp-tb-cd', false, channel, cylSquareMin());
    cylExpectSamePlace('cyl-pp-tb-cd', shown, await cylBadgePlace(driver, 'cyl-pp-tb-cd-twin', false, channel));
    const accessory = cylRect('cyl-pp-tb-cd-accessory');
    cylExpect('cyl-pp-tb-cd: the accessory lies under the badge\'s centre',
      shown.x > accessory.left && shown.x < accessory.right && shown.y > accessory.top && shown.y < accessory.bottom,
      `${shown.x},${shown.y} px in ${accessory.left},${accessory.top} - ${accessory.right},${accessory.bottom} px`);
    return shown;
  } catch (error) {
    console.error(`[ParityBatch3] cylCountdownBadge threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] Waits up to 3 s until the label `id` is on screen, or is gone. [CN] 最多等待 3 秒，直到标签 `id` 出现在屏幕上或消失。 */
async function cylWaitShown(driver: Driver, id: string, shown: boolean): Promise<void> {
  try {
    const until = Date.now() + 3000;
    let found = await driver.findComponent(ON.id(id));
    while ((found !== null && found !== undefined) !== shown && Date.now() < until) {
      await driver.delayMs(200);
      found = await driver.findComponent(ON.id(id));
    }
    cylExpect(`${id} ${shown ? 'is' : 'is not'} on screen`, (found !== null && found !== undefined) === shown, 'after 3000 ms');
  } catch (error) {
    console.error(`[ParityBatch3] cylWaitShown ${id} threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] Opens `titlebadge` anew, so that no countdown runs. A new page shows before the old one is gone, and both have the same probe,
 *      so another part is opened first and the old probe waited out.
 * [CN] 重新打开 `titlebadge`，使倒计时均未开始。新页面在旧页面消失之前就已显示，且两者探测标签相同，因此先打开另一分区并等旧标签消失。
 */
async function cylFreshTitleBadge(): Promise<Driver> {
  try {
    const router = AppStorage.get<UIContext>('cylTestUIContext')!.getRouter();
    const driver = Driver.create();
    await router.replaceUrl({ url: 'testability/pages/ParityBatch3', params: { 'part': 'align' } });
    await cylWaitShown(driver, 'cyl-p3-part-titlebadge', false);
    await router.replaceUrl({ url: 'testability/pages/ParityBatch3', params: { 'part': 'titlebadge' } });
    await cylWaitShown(driver, 'cyl-p3-part-align', false);
    await cylWaitShown(driver, 'cyl-p3-part-titlebadge', true);
    await driver.delayMs(500);
    return await cylOpenPart('titlebadge');
  } catch (error) {
    console.error(`[ParityBatch3] cylFreshTitleBadge threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] The unique id of the node `id`: a node that is built again has another one. [CN] 节点 `id` 的唯一标识：重新构建的节点标识不同。 */
function cylNodeId(id: string): number {
  let unique = -1;
  try {
    const node = AppStorage.get<UIContext>('cylTestUIContext')!.getFrameNodeById(id);
    unique = node === null ? -1 : node.getUniqueId();
  } catch (error) {
    console.error(`[ParityBatch3] cylNodeId ${id} threw: ${error}`);
  }
  console.info(`[ParityBatch3] ${id}: node ${unique}`);
  expect(unique > 0).assertTrue();
  return unique;
}

/** [EN] Waits up to 2 s until the countdown button's badge is drawn, or is gone. [CN] 最多等待 2 秒，直到倒计时按钮的角标绘制出来或消失。 */
async function cylWaitCountdownBadge(driver: Driver, drawn: boolean): Promise<void> {
  try {
    const until = Date.now() + 2000;
    let shot = await cylBoxShot(driver, 'cyl-pp-tb-cd-box');
    while ((shot.red > 0) !== drawn && Date.now() < until) {
      await driver.delayMs(300);
      shot = await cylBoxShot(driver, 'cyl-pp-tb-cd-box');
    }
    cylExpect(`the countdown badge ${drawn ? 'is' : 'is not'} drawn`, (shot.red > 0) === drawn, shot.log);
  } catch (error) {
    console.error(`[ParityBatch3] cylWaitCountdownBadge threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] Opens the fixture page with the sections of `part` (or keeps it when it is on screen). [CN] 打开只含 `part` 分区的夹具页面（已在屏幕上则沿用）。 */
async function cylOpenPart(part: string): Promise<Driver> {
  return await cylOpenScreen('testability/pages/ParityBatch3', `cyl-p3-part-${part}`, { 'part': part });
}

async function cylMeasured(part: string): Promise<Driver> {
  try {
    const driver = await cylOpenPart(part);
    await cylClick(driver, 'cyl-p3-measure');
    await driver.delayMs(500);
    return driver;
  } catch (error) {
    console.error(`[ParityBatch3] cylMeasured threw: ${error}`);
    throw error as Error;
  }
}

async function cylProps(driver: Driver): Promise<CYLP3Props> {
  const n = cylNumbers(await cylText(driver, 'cyl-p3-props'));
  expect(n.length === 10 && n.every((value: number) => Number.isFinite(value))).assertTrue();
  return {
    itemWidth: n[0], top: n[1], bottom: n[2], left: n[3], right: n[4],
    accessoryWidth: n[5], accessoryHeight: n[6], accessorySmall: n[7], sideTop: n[8], sideLeft: n[9]
  };
}

/** [EN] One picture of a component on the screen: its size (px), the number of badge-red pixels and a line for the log. [CN] 组件在屏幕上的一次截图：尺寸（px）、角标红色像素数和一行日志文字。 */
interface CYLP3Shot {
  width: number;
  height: number;
  red: number;
  /** [EN] The pixels of the solid accessory's blue (#1565c0), at half opacity with a `channel`. [CN] 纯色附件蓝色（#1565c0）的像素数；给出 `channel` 时按半透明计。 */
  blue: number;
  /** [EN] The box of the red pixels (px in the picture), -1 without one. [CN] 红色像素的外框（图内 px），没有时为 -1。 */
  left: number;
  top: number;
  right: number;
  bottom: number;
  /** [EN] The byte that holds red (0 or 2), from the first matched pixel; -1 without one. [CN] 红色所在的字节（0 或 2），取自首个匹配像素；没有时为 -1。 */
  redChannel: number;
  log: string;
}

/** [EN] A picture of the whole screen, four bytes (RGBA) a pixel. [CN] 整个屏幕的截图，每像素四字节（RGBA）。 */
export interface CYLP3Screen {
  width: number;
  height: number;
  bytes: Uint8Array;
}

/**
 * [EN] Captures the whole screen. The old file goes first: a capture writes over it without cutting it, and one that wrote nothing would show the old picture.
 * [CN] 截取整个屏幕。先删除旧文件：截图会直接覆盖写入而不截断，若什么都没写入，则会读到旧画面。
 */
export async function cylCapture(driver: Driver): Promise<CYLP3Screen> {
  try {
    const path = `${AppStorage.get<UIContext>('cylTestUIContext')!.getHostContext()!.cacheDir}/cyl-p3-screen.png`;
    if (fileIo.accessSync(path)) {
      fileIo.unlinkSync(path);
    }
    cylExpect('the screen is captured', await driver.screenCapture(path), path);
    const source = image.createImageSource(path);
    const picture = await source.createPixelMap({ desiredPixelFormat: image.PixelMapFormat.RGBA_8888 });
    const size = (await picture.getImageInfo()).size;
    const buffer = new ArrayBuffer(picture.getPixelBytesNumber());
    await picture.readPixelsToBuffer(buffer);
    await picture.release();
    await source.release();
    return { width: size.width, height: size.height, bytes: new Uint8Array(buffer) };
  } catch (error) {
    console.error(`[ParityBatch3] cylCapture threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] Whether the middle 80 % of the screen's height, without the status bar, is one single colour: no part of the page is in the picture. [CN] 屏幕高度中间 80%（不含状态栏）是否为单一颜色：画面中没有页面的任何部分。 */
function cylIsBlank(screen: CYLP3Screen): boolean {
  const start = Math.floor(screen.height * 0.1) * screen.width * 4;
  const end = Math.floor(screen.height * 0.9) * screen.width * 4;
  for (let at = start; at < end; at++) {
    if (screen.bytes[at] !== screen.bytes[start + (at - start) % 4]) {
      return false;
    }
  }
  return true;
}

/** [EN] The box of the red pixels, in screen px; `right` is -1 when there is none. [CN] 红色像素的包围框（屏幕 px）；没有时 `right` 为 -1。 */
export interface CYLRedBox {
  left: number;
  top: number;
  right: number;
  bottom: number;
}

/**
 * [EN] The badge's red inside `box`, read from a picture of the whole screen (not `getComponentSnapshot()`, which can be blank while the screen is right);
 *      a picture without any part of the page is taken again, at most twice.
 * [CN] `box` 内的角标红色，从整个屏幕的截图读取（不用 `getComponentSnapshot()`，它可能是空白而屏幕正确）；没有页面任何部分的画面最多重拍两次。
 */
export async function cylRedOnScreen(driver: Driver, box: Rect): Promise<CYLRedBox> {
  let screen = await cylCapture(driver);
  for (let again = 0; again < 2 && cylIsBlank(screen); again++) {
    console.warn('[ParityBatch3] no part of the page is in the picture: taking it again');
    await driver.delayMs(200);
    screen = await cylCapture(driver);
  }
  const red: CYLRedBox = { left: screen.width, top: screen.height, right: -1, bottom: -1 };
  for (let y = Math.max(0, box.top); y < Math.min(screen.height, box.bottom); y++) {
    for (let x = Math.max(0, box.left); x < Math.min(screen.width, box.right); x++) {
      const at = (y * screen.width + x) * 4;
      const bytes = screen.bytes;
      // [EN] Either byte order (RGBA or BGRA). [CN] 两种字节顺序均可。
      if (bytes[at + 1] < 40 && Math.max(bytes[at], bytes[at + 2]) > 230 && Math.min(bytes[at], bytes[at + 2]) < 40) {
        red.left = Math.min(red.left, x);
        red.right = Math.max(red.right, x);
        red.top = Math.min(red.top, y);
        red.bottom = Math.max(red.bottom, y);
      }
    }
  }
  return red;
}

/**
 * [EN] Reads the box of the component `id` from a picture of the whole screen; the log line has the first red pixel and a hash of the pixels, so two
 *      pictures can be told apart. The screen, not `getComponentSnapshot()`: on the Mate 70 Pro emulator (API 21) that one was blank in 22 of 40
 *      pictures while the screen showed the badge and the accessory in all of them (26 December 2026). About one capture in 1,250 had nothing in the box;
 *      only a picture without any part of the page is taken again, at most twice. A page that is drawn without its badge fails.
 *      A running countdown is drawn at half opacity, so its badge is not the badge's red: with `channel`, the byte that holds red, a pixel
 *      counts when red is more than 40 over green and over blue (grey text, the border, the fill and a blue accessory over the badge do not).
 * [CN] 从整个屏幕的截图中读取组件 `id` 的区域；日志包含第一个红色像素的位置和像素的哈希，便于区分两张画面。使用屏幕而非 `getComponentSnapshot()`：在
 *      Mate 70 Pro 模拟器（API 21）上，后者 40 张中有 22 张是空白，而屏幕上每次都显示角标与附件（2026-12-26）。约 1,250 次截图中有一次该区域内没有任何内容；
 *      只有画面中没有页面的任何部分时才重拍，最多两次。页面已绘制而缺少角标时失败。
 *      运行中的倒计时以半透明绘制，角标不再是原来的红色：给出红色所在字节
 *      `channel` 时，红色比绿色和蓝色都高出 40 以上的像素才计数（灰色文字、边框、填充以及压在角标上的蓝色附件都不计）。
 */
async function cylShot(driver: Driver, id: string, box: Rect, channel: number = -1): Promise<CYLP3Shot> {
  try {
    let screen = await cylCapture(driver);
    for (let again = 0; again < 2 && cylIsBlank(screen); again++) {
      console.warn(`[ParityBatch3] no part of the page is in the picture for ${id}: taking it again`);
      await driver.delayMs(200);
      screen = await cylCapture(driver);
    }
    cylExpect(`${id} is on the screen`, box.left >= 0 && box.top >= 0 && box.right <= screen.width && box.bottom <= screen.height,
      `${box.left},${box.top} - ${box.right},${box.bottom} of ${screen.width} x ${screen.height} px`);
    const size: image.Size = { width: box.right - box.left, height: box.bottom - box.top };
    const bytes = new Uint8Array(size.width * size.height * 4);
    for (let y = 0; y < size.height; y++) {
      const from = ((box.top + y) * screen.width + box.left) * 4;
      bytes.set(screen.bytes.subarray(from, from + size.width * 4), y * size.width * 4);
    }
    let red = 0;
    let blue = 0;
    let first = -1;
    let left = -1;
    let top = -1;
    let right = -1;
    let bottom = -1;
    let hash = 0x811c9dc5;
    for (let at = 0; at + 3 < bytes.length; at += 4) {
      hash = Math.imul(hash ^ (bytes[at] | (bytes[at + 1] << 8) | (bytes[at + 2] << 16) | (bytes[at + 3] << 24)), 0x01000193) >>> 0;
      // [EN] The badge's red, in either byte order (RGBA or BGRA), as CYLAnimatedItemBadgeAnchor.test. [CN] 角标红色，两种字节顺序均可，同 CYLAnimatedItemBadgeAnchor.test。
      const matched = channel < 0 ? bytes[at + 1] < 40 && Math.max(bytes[at], bytes[at + 2]) > 230 && Math.min(bytes[at], bytes[at + 2]) < 40 :
        bytes[at + channel] - bytes[at + 1] > 40 && bytes[at + channel] - bytes[at + 2 - channel] > 40;
      // [EN] Dimmed, the blue byte is the one that does not hold red. [CN] 半透明时，蓝色字节是不存红色的那个。
      const square = channel < 0 ? bytes[at + 1] > 60 && bytes[at + 1] < 140 && Math.max(bytes[at], bytes[at + 2]) > 160 && Math.min(bytes[at], bytes[at + 2]) < 60 :
        bytes[at + 2 - channel] - bytes[at + channel] > 50 && bytes[at + 2 - channel] - bytes[at + 1] > 25;
      if (square) {
        blue++;
      }
      if (matched) {
        red++;
        first = first < 0 ? at / 4 : first;
        const x = (at / 4) % size.width;
        const y = Math.floor(at / 4 / size.width);
        left = left < 0 ? x : Math.min(left, x);
        top = top < 0 ? y : Math.min(top, y);
        right = Math.max(right, x);
        bottom = Math.max(bottom, y);
      }
    }
    const where = first < 0 ? 'none' : `x ${first % size.width} y ${Math.floor(first / size.width)}`;
    return {
      width: size.width, height: size.height, red: red, blue: blue, left: left, top: top, right: right, bottom: bottom,
      redChannel: first < 0 ? -1 : (bytes[first * 4] > bytes[first * 4 + 2] ? 0 : 2),
      log: `${id}: ${size.width} x ${size.height} px, ${red} red and ${blue} blue pixels, first at ${where}, hash ${hash.toString(16)}, channel ${channel}`
    };
  } catch (error) {
    console.error(`[ParityBatch3] cylShot ${id} threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] A picture of the whole box `id`: a box partly off the screen fails here.
 * [CN] 整个容器 `id` 的截图：部分在屏幕外的容器在此失败。
 */
async function cylBoxShot(driver: Driver, id: string, channel: number = -1): Promise<CYLP3Shot> {
  try {
    const shot = await cylShot(driver, id, await cylBounds(driver, id), channel);
    const box = cylRect(id);
    console.info(`[ParityBatch3] ${shot.log}`);
    cylExpect(`the picture of ${id} has the size of the box`,
      Math.abs(shot.width - (box.right - box.left)) <= 2 && Math.abs(shot.height - (box.bottom - box.top)) <= 2,
      `${shot.width} x ${shot.height} px for a box of ${box.right - box.left} x ${box.bottom - box.top} px`);
    return shot;
  } catch (error) {
    console.error(`[ParityBatch3] cylBoxShot ${id} threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] The layout props of `CYLAnimatedItemView` (`alignment`, `contentInset…`, `accessoryWidth` / `accessoryHeight`, `iconHidden`,
 *      `dragMovesView`). The page, the fixture page `testability/pages/ParityBatch3` of the ohosTest module (it shows the entry app's demo content in the test ability's window), measures its items and writes values into labels;
 *      this suite opens it, presses Measure, reads the labels and the components' bounds and compares them in vp (px / display density). Tolerance 2 vp unless a check says otherwise; some checks compare px.
 *      The page shows one part of the content at a time (`cylOpenPart`), short enough to need no scroll, so no case searches a long page.
 *      A case opens the page when its part is not on screen, otherwise it keeps the open page.
 *      The countdown cases open their part anew; two of them start two countdowns there, and one takes their badges away and back.
 *      Apart from the two drag cases, which drag an item and change the drag labels, and the taps the accessory cases count, the cases change only what Measure writes (the labels and the rect of the host view) and the scroll position of the page; they may run in any order, except that the two right-to-left cases stay last.
 *      The cases assume a left-to-right layout, so a swapped left / right shows as a wrong sign in the case whose title begins 'the four insets together'. The last two cases
 *      set the app language to Arabic, one on `testability/pages/ParityBatch3Rtl`, one on the `titlebadge` part, and open part `align` again; the rest of the run is in English, and the app follows the system language again from its next start.
 *      The constants of the item that are asserted: the default accessory side (18 vp), the fixed padding (4 vp) and a minimum item height of 44 vp (both only while no content inset is set); the other numbers are read from the page. The box of a picture accessory is the picture (`constraintSize` in `cylAccessory`), as on iOS.
 * [CN] `CYLAnimatedItemView` 的布局属性（`alignment`、`contentInset…`、`accessoryWidth` / `accessoryHeight`、`iconHidden`、`dragMovesView`）。该页，即 ohosTest 模块的夹具页面 `testability/pages/ParityBatch3`（在测试 ability 的窗口中显示 entry 应用的演示内容），测量各条目并把值写入标签；
 *      本套件打开该页，点 Measure，读取标签与组件边界，并以 vp（px / 屏幕密度）比较。容差 2 vp，除非某项检查另有说明；有些检查比较 px。页面一次只显示内容的一个分区（`cylOpenPart`），短到无需滚动，所以没有用例要查找长页面。用例在其分区不在屏幕上时打开页面，否则沿用已打开的页面。
 *      倒计时用例重新打开其分区；其中两个在该处启动两个倒计时，一个去掉再恢复它们的角标。
 *      除两个拖动用例（它们拖动条目并改变拖动标签）和附件用例计数的点击外，用例只改变 Measure 写入的内容（标签与宿主视图的矩形）与页面的滚动位置；可任意顺序运行，但两个从右到左的用例须留在最后。用例假定从左到右的布局，所以左 / 右互换会在标题以 'the four insets together' 开头的用例中表现为符号错误；最后两个用例把应用语言设为阿拉伯语，一个打开 `testability/pages/ParityBatch3Rtl`，一个打开 `titlebadge` 分区，结束后重新打开 `align` 分区；本次运行的其余部分为英语，应用从下次启动起重新跟随系统语言。
 *      断言的条目常量：默认附件边长（18 vp）、固定内边距（4 vp）与 44 vp 的最小条目高度（后两者仅在未设置内容内边距时）；其他数字从页面读取。图片附件的框就是图片（`cylAccessory` 中的 `constraintSize`），与 iOS 一致。
 */
export default function parityBatch3Test() {
  describe('ParityBatch3', () => {
    it('alignment Leading puts the title against the leading edge, Center does not', 0, async (done: Function) => {
      const driver = await cylMeasured('align');
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      const centered = Number(await cylText(driver, 'cyl-p3-center-left')) / density;
      const leading = Number(await cylText(driver, 'cyl-p3-leading-left')) / density;
      const centerGaps = cylNumbers(await cylText(driver, 'cyl-p3-center-gaps')).map((px: number) => px / density);
      console.info(`[ParityBatch3] title left: Center ${centered} vp, Leading ${leading} vp (density ${density}, item ${props.itemWidth} vp)`);
      expect(Number.isFinite(centered) && Number.isFinite(leading)).assertTrue();
      // [EN] Centered, the title is about half the free width away from the edge; against the leading edge it is far closer. [CN] 居中时标题离边缘约一半空闲宽度；靠前缘时近得多。
      expect(leading < props.itemWidth * 0.1).assertTrue();
      expect(centered - leading > props.itemWidth * 0.2).assertTrue();
      // [EN] Center means centered: the gap to the left edge equals the gap to the right edge. [CN] 居中即左右间距相等。
      expect(centerGaps.length === 2 && centerGaps.every((gap: number) => Number.isFinite(gap))).assertTrue();
      cylExpectNear('Center: the left gap equals the right gap', centerGaps[0], centerGaps[1], 2);
      done();
    });

    it('contentInset replaces the fixed padding: the width differs from the plain item by left + right - 8, and the height is content + top + bottom', 0, async (done: Function) => {
      const driver = await cylMeasured('inset');
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      const content = await cylContentHeight(driver, props, density);
      const inset = cylNumbers(await cylText(driver, 'cyl-p3-inset-size'));
      const plain = cylNumbers(await cylText(driver, 'cyl-p3-plain-size'));
      console.info(`[ParityBatch3] inset ${inset} px, plain ${plain} px`);
      cylExpectNear('the width difference', (inset[0] - plain[0]) / density, props.left + props.right - 8, 2);
      cylExpectNear('an item without insets keeps the minimum height of 44 vp', plain[1] / density, 44, 1);
      // [EN] The 'Edges' item has the same four insets and a title of the same height, so both are content + top + bottom high. [CN] “Edges” 条目的内边距与标题高度相同，两者高度都是内容 + top + bottom。
      cylExpectNear('the inset item height', inset[1] / density, content + props.top + props.bottom, 2);
      done();
    });

    it('the four insets together: the gaps to the left and right, top and bottom differ by the inset difference', 0, async (done: Function) => {
      const driver = await cylMeasured('inset');
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The title's gaps to the item's left, right, top and bottom edges; the fixed padding is equal on both sides of an axis, so the
      //      difference of the two gaps is the difference of the two insets (left - right, top - bottom), whatever the fixed padding is.
      // [CN] 标题到条目左、右、上、下边缘的间距；同一轴上两侧的固定内边距相等，所以两侧间距之差等于两个内边距之差（left - right、top - bottom），与固定内边距无关。
      const gaps = cylNumbers(await cylText(driver, 'cyl-p3-edges-gaps')).map((px: number) => px / density);
      console.info(`[ParityBatch3] edge gaps l/r/t/b ${gaps} vp for insets left ${props.left}, right ${props.right}, top ${props.top}, bottom ${props.bottom}`);
      expect(gaps.length === 4 && gaps.every((gap: number) => Number.isFinite(gap))).assertTrue();
      cylExpectNear('left - right gap', gaps[0] - gaps[1], props.left - props.right, 2);
      cylExpectNear('top - bottom gap', gaps[2] - gaps[3], props.top - props.bottom, 2);
      // [EN] The insets are the whole margin, as iOS. [CN] 内边距即全部边距，与 iOS 一致。
      cylExpectNear('left gap = left inset', gaps[0], props.left, 1);
      cylExpectNear('right gap = right inset', gaps[1], props.right, 1);
      cylExpectNear('top gap = top inset', gaps[2], props.top, 1);
      cylExpectNear('bottom gap = bottom inset', gaps[3], props.bottom, 1);
      done();
    });

    it('vertical axis: Center keeps the group centered, Leading moves its left edge (the icon group) to the leading edge', 0, async (done: Function) => {
      const driver = await cylMeasured('align');
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The icon group (id `<itemId>-icon`) gives the gaps to the item's left and right edges; the title's box comes from the page (`cyl-p3-v*-title`: left in the item / width / item width, px).
      // [CN] 图标组（id `<itemId>-icon`）给出到条目左、右边缘的间距；标题框来自页面（`cyl-p3-v*-title`：在条目内的左位置 / 宽度 / 条目宽度，px）。
      const gapsOf = async (name: string): Promise<number[]> => {
        const item = await cylSettledBounds(driver, `cyl-p3-${name}`);
        const icon = await cylBounds(driver, `cyl-p3-${name}-icon`);
        console.info(`[ParityBatch3] ${name}: item ${(item.right - item.left) / density} vp wide, icon group at ${(icon.left - item.left) / density} vp, ${(icon.right - icon.left) / density} vp wide`);
        return [(icon.left - item.left) / density, (item.right - icon.right) / density];
      };
      const titleOf = async (name: string): Promise<number[]> => {
        const box = cylNumbers(await cylText(driver, `cyl-p3-${name}-title`)).map((px: number) => px / density);
        expect(box.length === 3 && box.every((value: number) => Number.isFinite(value))).assertTrue();
        console.info(`[ParityBatch3] ${name} title: left ${box[0]} vp, ${box[1]} vp wide, in an item ${box[2]} vp wide`);
        return box;
      };
      const centered = await gapsOf('vcenter');
      const leading = await gapsOf('vleading');
      const centeredTitle = await titleOf('vcenter');
      const leadingTitle = await titleOf('vleading');
      console.info(`[ParityBatch3] vertical axis group gaps l/r: Center ${centered} vp, Leading ${leading} vp (item ${props.itemWidth} vp)`);
      cylExpect('vertical Leading: the group is at the leading edge', leading[0] >= 0 && leading[0] < props.itemWidth * 0.1, `${leading[0]} vp`);
      cylExpect('vertical Center: the group is away from the leading edge', centered[0] - leading[0] > props.itemWidth * 0.2, `${centered[0]} vs ${leading[0]} vp`);
      cylExpectNear('vertical Center: the group is centered (left gap = right gap)', centered[0], centered[1], 2);
      // [EN] The title follows the icon group: at the leading edge for Leading (its box is under 60% of the item width, so the text is not just centered in a full-width box), centered for Center.
      // [CN] 标题跟随图标组：Leading 时靠前缘（标题框的宽度不到条目宽度的 60%，因此不是在全宽框内居中），Center 时居中。
      cylExpect('vertical Leading: the title is at the leading edge', leadingTitle[0] >= 0 && leadingTitle[0] < leadingTitle[2] * 0.1, `${leadingTitle[0]} vp of ${leadingTitle[2]} vp`);
      cylExpectNear('vertical Leading: the title left equals the icon group left', leadingTitle[0], leading[0], 2);
      cylExpect('vertical Leading: the title box is under 60% of the item width', leadingTitle[1] < leadingTitle[2] * 0.6, `${leadingTitle[1]} vp of ${leadingTitle[2]} vp`);
      cylExpectNear('vertical Center: the title is centered (left gap = right gap)', centeredTitle[0], centeredTitle[2] - centeredTitle[0] - centeredTitle[1], 2);
      // [EN] For Center the title and the icon group have different widths, so their centres are compared: the title centre equals the icon group centre (both in the item's coordinates, vp).
      // [CN] Center 时标题与图标组的宽度不同，所以比较它们的中心：标题中心等于图标组中心（均为条目坐标，vp）。
      cylExpectNear('vertical Center: the title centre equals the icon group centre', centeredTitle[0] + centeredTitle[1] / 2, (centered[0] + centeredTitle[2] - centered[1]) / 2, 2);
      done();
    });

    it('an inset on one side only: the other sides are 0, so the item is the content plus that inset', 0, async (done: Function) => {
      const driver = await cylMeasured('inset');
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      const content = await cylContentHeight(driver, props, density);
      // [EN] The page measures the four one-sided items and the same items without insets (`cyl-p3-side-ref-*`, title + 4 vp each side). [CN] 页面测量四个单边内边距条目，以及无内边距的同样条目（`cyl-p3-side-ref-*`，标题每侧加 4 vp）。
      const sizes = (await cylText(driver, 'cyl-p3-side-sizes')).split(';').map((pair: string) => pair.trim().split(' ').map((px: string) => Number(px) / density));
      console.info(`[ParityBatch3] side items w h (vp): ${JSON.stringify(sizes)}`);
      expect(sizes.length === 8 && sizes.every((pair: number[]) => pair.length === 2 && pair.every((value: number) => Number.isFinite(value)))).assertTrue();
      const grow = (index: number): number[] => [sizes[index][0] - sizes[index + 4][0], sizes[index][1] - sizes[index + 4][1]];
      const top: number[] = grow(0);
      const bottom: number[] = grow(1);
      const left: number[] = grow(2);
      const right: number[] = grow(3);
      cylExpectNear('top inset: the item height', sizes[0][1], content + props.sideTop, 2);
      cylExpectNear('top and bottom items are equally high', sizes[0][1], sizes[1][1], 2);
      cylExpectNear('top inset: the width loses the two 4 vp', top[0], -8, 2);
      cylExpectNear('bottom inset: the item height', sizes[1][1], content + props.sideTop, 2);
      cylExpectNear('bottom inset: the width loses the two 4 vp', bottom[0], -8, 2);
      cylExpectNear('left inset: the width difference', left[0], props.sideLeft - 8, 2);
      cylExpectNear('left inset: the height is the content', sizes[2][1], content, 2);
      cylExpectNear('right inset: the width difference', right[0], props.sideLeft - 8, 2);
      cylExpectNear('right inset: the height is the content', sizes[3][1], content, 2);
      done();
    });

    it('accessoryWidth and accessoryHeight resize the accessory picture, its box and the item', 0, async (done: Function) => {
      const driver = await cylMeasured('accessory');
      const props = await cylProps(driver);
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The sizes come from the page's layout rectangles: the UI driver only finds components that are on screen, so the images need not be. [CN] 尺寸取自页面的布局矩形：UI 驱动只能找到屏幕上的组件，而图片不必在屏幕上。
      const images = (await cylText(driver, 'cyl-p3-accessory-images')).split(';').map((pair: string) => pair.trim().split(' ').map((px: string) => Number(px)));
      expect(images.length === 4 && images.every((pair: number[]) => pair.length === 2 && pair.every((value: number) => Number.isFinite(value)))).assertTrue();
      const sizeOf = (index: number): CYLBox => ({ left: 0, top: 0, right: images[index][0], bottom: images[index][1] });
      const big = sizeOf(0);
      const small = sizeOf(1);
      const normal = sizeOf(2);
      const box = sizeOf(3);
      const bigItem = cylNumbers(await cylText(driver, 'cyl-p3-accessory-size'));
      const smallItem = cylNumbers(await cylText(driver, 'cyl-p3-accessory-small-size'));
      const normalItem = cylNumbers(await cylText(driver, 'cyl-p3-accessory-default-size'));
      const boxWidth = (box.right - box.left) / density;
      const boxHeight = (box.bottom - box.top) / density;
      console.info(`[ParityBatch3] accessory image ${props.accessoryWidth} x ${props.accessoryHeight}: ${big.right - big.left} x ${big.bottom - big.top} px, ` +
        `${props.accessorySmall} x ${props.accessorySmall}: ${small.right - small.left} x ${small.bottom - small.top} px, default: ` +
        `${normal.right - normal.left} x ${normal.bottom - normal.top} px, default box ${boxWidth} x ${boxHeight} vp`);
      // [EN] The image's own size follows the props (the default is the 18 vp of iOS). [CN] 图片自身大小随 prop 变化（默认为 iOS 的 18 vp）。
      cylExpectNear('the big image is accessoryWidth wide', (big.right - big.left) / density, props.accessoryWidth, 1);
      cylExpectNear('the big image is accessoryHeight high', (big.bottom - big.top) / density, props.accessoryHeight, 1);
      cylExpectNear('small image wide', (small.right - small.left) / density, props.accessorySmall, 1);
      cylExpectNear('small image high', (small.bottom - small.top) / density, props.accessorySmall, 1);
      cylExpectNear('default image wide', (normal.right - normal.left) / density, 18, 1);
      cylExpectNear('default image high', (normal.bottom - normal.top) / density, 18, 1);
      // [EN] The box is the picture, as on iOS: every item is wider by what its picture is wider than the default one, and as high as the picture plus 4 vp above and below, at least 44. [CN] 框即图片，与 iOS 一致：条目比默认条目宽出的量就是图片宽出的量，高度为图片加上下各 4 vp，至少 44。
      cylExpectNear('the default box is the picture, wide', boxWidth, 18, 1);
      cylExpectNear('the default box is the picture, high', boxHeight, 18, 1);
      cylExpectNear('item width growth', (bigItem[0] - normalItem[0]) / density, props.accessoryWidth - 18, 2);
      cylExpectNear('big item height', bigItem[1] / density, Math.max(44, props.accessoryHeight + 8), 2);
      cylExpectNear('default item height', normalItem[1] / density, 44, 1);
      cylExpectNear('small item width', (smallItem[0] - normalItem[0]) / density, props.accessorySmall - 18, 2);
      cylExpectNear('small item height', smallItem[1] / density, 44, 1);
      done();
    });

    it('iconHidden keeps the size of the item and hides the icon', 0, async (done: Function) => {
      const driver = await cylMeasured('touch');
      const hidden = cylNumbers(await cylText(driver, 'cyl-p3-icon-hidden-size'));
      const shown = cylNumbers(await cylText(driver, 'cyl-p3-icon-shown-size'));
      console.info(`[ParityBatch3] icon hidden ${hidden} px, shown ${shown} px`);
      cylExpectNear('iconHidden: the item width', hidden[0], shown[0], 1);
      cylExpectNear('iconHidden: the item height', hidden[1], shown[1], 1);
      // [EN] The icon group has the id `<itemId>-icon`; the UI driver does not report the icon group of an item with `iconHidden` (and does report the shown one). The sizes above come from labels at the top of the page, and the two items are in one row below them; `cylSettledBounds` reads the bounds twice, at least 700 ms apart. The icon lookups only see what is on screen. [CN] 图标组的 id 为 `<itemId>-icon`；UI 驱动不会报告 `iconHidden` 条目的图标组（而会报告显示的那个）。上面的尺寸来自页面顶部的标签；两个条目在它们下方的同一行；`cylSettledBounds` 两次读取边界，间隔至少 700 ms。图标查找只能看到屏幕上的内容。
      const settled = await cylSettledBounds(driver, 'cyl-p3-icon-hidden');
      const shownIcon = await driver.findComponent(ON.id('cyl-p3-icon-shown-icon'));
      const hiddenIcon = await driver.findComponent(ON.id('cyl-p3-icon-hidden-icon'));
      cylExpect('the icon of the shown item is found by its id', shownIcon !== null && shownIcon !== undefined, 'not found');
      // [EN] The hidden item's bounds lie inside the display (px). [CN] 隐藏条目的边界位于屏幕之内（px）。
      const screen = display.getDefaultDisplaySync();
      cylExpect('the hidden item lies inside the display', settled.left >= 0 && settled.top >= 0 && settled.right > settled.left && settled.bottom > settled.top && settled.right <= screen.width && settled.bottom <= screen.height,
        `bounds ${settled.left}, ${settled.top}, ${settled.right}, ${settled.bottom} in a display of ${screen.width} x ${screen.height} px`);
      cylExpect('the icon of iconHidden is not visible', hiddenIcon === null || hiddenIcon === undefined, 'the driver still finds the icon group');
      done();
    });

    it('iconHidden: a host view stacked at the hidden icon\'s rect lies in its item where the shown twin\'s icon group lies in its item (within 2 vp) and is readable', 0, async (done: Function) => {
      const driver = await cylMeasured('touch');
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The host `Text` (`cyl-p3-icon-host`, "H" and its click count) is placed by the page at the rect of the hidden item's icon group. Its bounds relative to the hidden item must equal the bounds of the shown twin's icon group relative to the shown item (the hidden item and its shown twin have the same width and height within 1 px; the case whose title begins 'iconHidden keeps the size of the item' asserts it), within 2 vp. [CN] 宿主 `Text`（`cyl-p3-icon-host`，文字为 “H” 加点击次数）由页面放在隐藏条目的图标组矩形处。它相对隐藏条目的边界必须等于显示的孪生条目的图标组相对显示条目的边界（隐藏条目与其显示的孪生条目的宽和高相差在 1 px 以内；标题以 'iconHidden keeps the size of the item' 开头的用例断言了这一点），误差 2 vp 以内。
      const hiddenItem = await cylSettledBounds(driver, 'cyl-p3-icon-hidden');
      const host = await cylBounds(driver, 'cyl-p3-icon-host');
      const shownItem = await cylBounds(driver, 'cyl-p3-icon-shown');
      const shownIcon = await cylBounds(driver, 'cyl-p3-icon-shown-icon');
      cylExpectNear('host left in the item', (host.left - hiddenItem.left) / density, (shownIcon.left - shownItem.left) / density, 2);
      cylExpectNear('host top in the item', (host.top - hiddenItem.top) / density, (shownIcon.top - shownItem.top) / density, 2);
      cylExpectNear('host right in the item', (host.right - hiddenItem.left) / density, (shownIcon.right - shownItem.left) / density, 2);
      cylExpectNear('host bottom in the item', (host.bottom - hiddenItem.top) / density, (shownIcon.bottom - shownItem.top) / density, 2);
      const hostText = await cylText(driver, 'cyl-p3-icon-host');
      cylExpect('the host text is readable: "H" and a number', /^H[0-9]+$/.test(hostText), `"${hostText}"`);
      // [EN] A click on the host view reaches it, not the item under it. [CN] 点击宿主视图由它接收，而不是其下的条目。
      const taps = await cylText(driver, 'cyl-p3-icon-hidden-taps');
      await cylClick(driver, 'cyl-p3-icon-host');
      await driver.delayMs(500);
      cylExpect('the host view was clicked once more', await cylText(driver, 'cyl-p3-icon-host') === `H${Number(hostText.substring(1)) + 1}`, await cylText(driver, 'cyl-p3-icon-host'));
      cylExpect('the item reports no tap', await cylText(driver, 'cyl-p3-icon-hidden-taps') === taps, await cylText(driver, 'cyl-p3-icon-hidden-taps'));
      done();
    });

    it('dragMovesView: in each of two swipes the title follows the finger (dx in vp, shift in px) and is back at 0 after the end', 0, async (done: Function) => {
      const driver = await cylOpenPart('touch');
      const density = display.getDefaultDisplaySync().densityPixels;
      for (const round of ['first', 'second']) {
        // [EN] In the first round the read is repeated after 700 ms. [CN] 第一轮中的读取在 700 ms 后重复一次。
        const bounds = round === 'first' ? await cylSettledBounds(driver, 'cyl-p3-drag') : await cylBounds(driver, 'cyl-p3-drag');
        const y = Math.round((bounds.top + bounds.bottom) / 2);
        // [EN] The labels keep what the previous round wrote, so the count of ended drags must go up by one: a swipe that never reached the item does not raise the count. [CN] 标签保留上一轮写入的内容，所以已结束拖动的计数必须加一：没有到达条目的滑动不会使该计数增加。
        const countBefore = Number(await cylText(driver, 'cyl-p3-drag-count'));
        expect(Number.isFinite(countBefore)).assertTrue();
        await driver.swipe(Math.round(bounds.left + 10), y, Math.round(bounds.left + 410), y, 800);
        await driver.delayMs(1200);
        cylExpectNear(`${round} drag: one more drag ended`, Number(await cylText(driver, 'cyl-p3-drag-count')), countBefore + 1, 0);
        const dx = Number(await cylText(driver, 'cyl-p3-drag-dx'));
        const shift = Number(await cylText(driver, 'cyl-p3-drag-shift'));
        const after = Number(await cylText(driver, 'cyl-p3-drag-after'));
        console.info(`[ParityBatch3] ${round} drag: reported dx ${dx} vp (${dx * density} px), largest title shift ${shift} px, title shift after the end ${after} px`);
        cylExpect(`${round} drag: dx`, dx > 20, `${dx} vp`);
        // [EN] The title moves about as far as the finger (the tolerance is 25% of the finger distance + 10 px, too far or too short). [CN] 标题移动的距离与手指大致相同（容差为手指移动距离的 25% + 10 px，过远或过近都算）。
        cylExpect(`${round} drag: the title shift follows dx * density`, Math.abs(shift - dx * density) <= dx * density * 0.25 + 10, `shift ${shift} px vs dx ${dx} vp * ${density}`);
        cylExpectNear(`${round} drag: the shift after the end`, after / density, 0, 2);
      }
      done();
    });

    it('dragMovesView false (control): the drag is reported but the title does not move', 0, async (done: Function) => {
      const driver = await cylOpenPart('touch');
      const density = display.getDefaultDisplaySync().densityPixels;
      // [EN] The first read is repeated after 700 ms. [CN] 第一次读取在 700 ms 后重复一次。
      const bounds = await cylSettledBounds(driver, 'cyl-p3-still');
      const y = Math.round((bounds.top + bounds.bottom) / 2);
      await driver.swipe(Math.round(bounds.left + 10), y, Math.round(bounds.left + 410), y, 800);
      await driver.delayMs(800);
      const dx = Number(await cylText(driver, 'cyl-p3-still-dx'));
      const shift = Number(await cylText(driver, 'cyl-p3-still-shift'));
      const base = Number(await cylText(driver, 'cyl-p3-still-base'));
      console.info(`[ParityBatch3] control drag: reported dx ${dx} vp, title left at the start ${base} px, largest title shift ${shift} px`);
      cylExpect('the control drag is reported', dx > 20, `${dx} vp`);
      // [EN] A title that is not found reads NaN (never 0), and a NaN shift fails "does not move"; this check reports a failed lookup at the start by its own message. [CN] 未找到的标题读作 NaN（而不是 0），而 NaN 的位移会使“不移动”检查失败；本检查用它自己的信息报告开始时的查找失败。
      cylExpect('the control title was found at the start of the drag', Number.isFinite(base) && base > 0, `${base} px`);
      cylExpect('the control title does not move', Number.isFinite(shift) && shift <= density * 2, `${shift} px`);
      done();
    });

    it('vertical axis, an icon wider than the title: Leading lines up their left edges, Center their centres', 0, async (done: Function) => {
      const driver = await cylMeasured('misc');
      const density = display.getDefaultDisplaySync().densityPixels;
      for (const name of ['wleading', 'wcenter']) {
        const title = cylNumbers(await cylText(driver, `cyl-p3-${name}-title`)).map((px: number) => px / density);
        expect(title.length === 3 && title.every((value: number) => Number.isFinite(value))).assertTrue();
        const item = await cylSettledBounds(driver, `cyl-p3-${name}`);
        const icon = await cylBounds(driver, `cyl-p3-${name}-icon`);
        const iconLeft = (icon.left - item.left) / density;
        const iconWidth = (icon.right - icon.left) / density;
        cylExpect(`${name}: the icon is wider than the title`, iconWidth > title[1], `${iconWidth} vs ${title[1]} vp`);
        if (name === 'wleading') {
          cylExpectNear('Leading: the icon left equals the title left', iconLeft, title[0], 2);
        } else {
          cylExpectNear('Center: the icon centre equals the title centre', iconLeft + iconWidth / 2, title[0] + title[1] / 2, 2);
        }
      }
      done();
    });

    it('an accessory of 0 x 0 draws no picture and no spacing', 0, async (done: Function) => {
      const driver = await cylMeasured('accessory');
      const density = display.getDefaultDisplaySync().densityPixels;
      const normal = cylNumbers(await cylText(driver, 'cyl-p3-accessory-default-size')).map((px: number) => px / density);
      const none = cylNumbers(await cylText(driver, 'cyl-p3-accessory-none-size')).map((px: number) => px / density);
      expect(none.length === 3 && none.every((value: number) => Number.isFinite(value))).assertTrue();
      cylExpectNear('the picture is 0 wide', none[0], 0, 1);
      cylExpectNear('the picture is 0 high', none[1], 0, 1);
      cylExpectNear('the item is the picture (18 vp) and the spacing (4 vp) narrower than with the default accessory', normal[0] - none[2], 22, 1);
      done();
    });

    it('content insets of 2 and of 0 are the whole margin, with no minimum height', 0, async (done: Function) => {
      const driver = await cylMeasured('accessory');
      const density = display.getDefaultDisplaySync().densityPixels;
      const two = cylNumbers(await cylText(driver, 'cyl-p3-inset-two-gaps')).map((px: number) => px / density);
      const zero = cylNumbers(await cylText(driver, 'cyl-p3-inset-zero-gaps')).map((px: number) => px / density);
      const height = Number(await cylText(driver, 'cyl-p3-inset-two-height')) / density;
      expect(two.length === 4 && zero.length === 4).assertTrue();
      two.forEach((gap: number) => cylExpectNear('insets 2: each gap', gap, 2, 1));
      zero.forEach((gap: number) => cylExpectNear('insets 0: each gap', gap, 0, 1));
      cylExpect('insets 2: the item is lower than 44 vp', height < 44, `${height} vp`);
      done();
    });

    it('the content insets replace the countdown button\'s 8 / 12 margin', 0, async (done: Function) => {
      const driver = await cylMeasured('misc');
      const density = display.getDefaultDisplaySync().densityPixels;
      const widths = cylNumbers(await cylText(driver, 'cyl-p3-count-widths')).map((px: number) => px / density);
      expect(widths.length === 2 && widths.every((value: number) => Number.isFinite(value))).assertTrue();
      cylExpectNear('12 + 12 replaced by 3 + 3', widths[0] - widths[1], 18, 2);
      done();
    });

    it('the content insets add to a bare icon\'s size', 0, async (done: Function) => {
      const driver = await cylMeasured('misc');
      const density = display.getDefaultDisplaySync().densityPixels;
      const sizes = cylNumbers(await cylText(driver, 'cyl-p3-bare-inset-sizes')).map((px: number) => px / density);
      expect(sizes.length === 3 && sizes.every((value: number) => Number.isFinite(value))).assertTrue();
      cylExpectNear('item width', sizes[0], 48, 1);
      cylExpectNear('item height', sizes[1], 48, 1);
      cylExpectNear('icon width', sizes[2], 32, 1);
      done();
    });

    it('iconHidden also hides the badge on a title without an icon', 0, async (done: Function) => {
      const driver = await cylMeasured('rows');
      // [EN] Lets the badge's appearance finish. [CN] 等角标出现动画结束。
      await driver.delayMs(1000);
      const hidden = await cylBoxShot(driver, 'cyl-p3-badge-hidden-box');
      const shown = await cylBoxShot(driver, 'cyl-p3-badge-shown-box');
      cylExpect('the badge is drawn without iconHidden', shown.red > 0, shown.log);
      cylExpect('no badge with iconHidden', hidden.red === 0, `${hidden.log}; ${shown.log}`);
      done();
    });

    it('vertical items in a row: weights share it, sizesToContent hugs, without a size the first takes it all', 0, async (done: Function) => {
      const driver = await cylMeasured('rows');
      const density = display.getDefaultDisplaySync().densityPixels;
      const vp = async (id: string): Promise<number[]> => cylNumbers(await cylText(driver, id)).map((px: number) => px / density);
      cylExpectNear('the first unsized item', (await vp('cyl-p3-row-plain'))[0], 300, 1);
      const weighted = await vp('cyl-p3-row-weight');
      expect(weighted.length === 3).assertTrue();
      weighted.forEach((width: number) => cylExpectNear('a weighted item', width, 100, 1));
      const hug = await vp('cyl-p3-row-hug');
      expect(hug.length === 6 && hug.every((value: number) => Number.isFinite(value))).assertTrue();
      for (let index = 0; index < 3; index++) {
        cylExpectNear(`sizesToContent item ${index + 1}: the wider of icon (28) and title, plus 4 vp each side`, hug[index], Math.max(28, hug[index + 3]) + 8, 2);
      }
      cylExpectNear('a bare item with a title', (await vp('cyl-p3-row-bare-width'))[0], 300, 1);
      done();
    });

    it('an inline accessory sits at the item edge on both axes and does not move with alignment', 0, async (done: Function) => {
      await cylOpenPart('place');
      const d = display.getDefaultDisplaySync().densityPixels;
      for (const id of ['cyl-pp-h-center', 'cyl-pp-h-leading', 'cyl-pp-v-center', 'cyl-pp-v-leading']) {
        const item = cylRect(id);
        const accessory = cylRect(`${id}-accessory`);
        cylExpectNear(`${id}: the accessory is the padding from the right edge`, (item.right - accessory.right) / d, 4, 1);
        cylExpectNear(`${id}: the accessory is centred on the item`, (accessory.top + accessory.bottom - item.top - item.bottom) / 2 / d, 0, 1);
      }
      // [EN] The icon from the item's left edge, and the icon's centre from the item's centre (vp). [CN] 图标到条目左缘的距离，以及图标中心到条目中心的距离（vp）。
      const left = (id: string): number => (cylRect(`${id}-icon`).left - cylRect(id).left) / d;
      const centre = (id: string): number => (cylRect(`${id}-icon`).left + cylRect(`${id}-icon`).right - cylRect(id).left - cylRect(id).right) / 2 / d;
      cylExpectNear('horizontal Leading: the icon starts at the padding', left('cyl-pp-h-leading'), 4, 1);
      cylExpectNear('horizontal Center: the group is centred in the room the accessory leaves', left('cyl-pp-h-center') - left('cyl-pp-h-plain'), -11, 1);
      cylExpectNear('a Leading accessory is at the left edge', (cylRect('cyl-pp-h-start-accessory').left - cylRect('cyl-pp-h-start').left) / d, 4, 1);
      cylExpectNear('the icon follows a Leading accessory', left('cyl-pp-h-start'), 26, 1);
      cylExpectNear('vertical without an accessory: the icon is centred', centre('cyl-pp-v-plain'), 0, 1);
      cylExpectNear('vertical Center: the icon is centred in the room the accessory leaves', centre('cyl-pp-v-center'), -11, 1);
      cylExpectNear('vertical Leading: the icon starts at the padding', left('cyl-pp-v-leading'), 4, 1);
      const free = cylRect('cyl-pp-v-center');
      const freeHeight = (free.bottom - free.top) / d;
      cylExpect('a vertical item without a height on a page that scrolls is as high as its content', 80 > freeHeight,
        `${freeHeight} vp`);
      const plain = cylRect('cyl-pp-v-plain');
      const plainHeight = (plain.bottom - plain.top) / d;
      cylExpect('a vertical item without an accessory on a page that scrolls is as high as its content', 80 > plainHeight, `${plainHeight} vp`);
      const hug = cylRect('cyl-pp-v-hug');
      const hugHeight = (hug.bottom - hug.top) / d;
      cylExpect('a vertical sizesToContent item in a row 120 high is as high as its content', 80 > hugHeight, `${hugHeight} vp`);
      done();
    });

    it('an icon alone stays centred in a Stack, and a long title does not squeeze the icon or the accessory', 0, async (done: Function) => {
      await cylOpenPart('place');
      const d = display.getDefaultDisplaySync().densityPixels;
      const tag = cylRect('cyl-pp-tag');
      const tagIcon = cylRect('cyl-pp-tag-icon');
      cylExpectNear('the tag item is 32 vp wide', (tag.right - tag.left) / d, 32, 1);
      cylExpectNear('its icon is centred across', (tagIcon.left + tagIcon.right - tag.left - tag.right) / 2 / d, 0, 1);
      cylExpectNear('its icon is centred down', (tagIcon.top + tagIcon.bottom - tag.top - tag.bottom) / 2 / d, 0, 1);
      cylExpectNear('its icon keeps its width', (tagIcon.right - tagIcon.left) / d, 24, 1);
      const long = cylRect('cyl-pp-long');
      const icon = cylRect('cyl-pp-long-icon');
      const accessory = cylRect('cyl-pp-long-accessory');
      cylExpectNear('the long item is 160 vp wide', (long.right - long.left) / d, 160, 1);
      cylExpectNear('the icon beside a long title is 32 vp wide', (icon.right - icon.left) / d, 32, 1);
      cylExpectNear('the accessory beside a long title is 18 vp wide', (accessory.right - accessory.left) / d, 18, 1);
      cylExpect('both are inside the item', icon.left >= long.left && accessory.right <= long.right,
        `icon ${icon.left}, accessory ${accessory.right}, item ${long.left}-${long.right} px`);
      done();
    });

    it('adding an accessory at run time does not build the animation again', 0, async (done: Function) => {
      const driver = await cylOpenPart('place');
      expect(await cylWaitText(driver, 'cyl-pp-appears', 'built 1', 2000)).assertEqual('built 1');
      await cylClick(driver, 'cyl-pp-add');
      await driver.delayMs(500);
      cylRect('cyl-pp-toggle-accessory');
      expect(await cylText(driver, 'cyl-pp-appears')).assertEqual('built 1');
      // [EN] To the corner and back: the icon is not built again. [CN] 移到角上再移回：图标不会重建。
      await cylClick(driver, 'cyl-pp-move');
      await driver.delayMs(500);
      expect(await cylText(driver, 'cyl-pp-appears')).assertEqual('built 1');
      await cylClick(driver, 'cyl-pp-move');
      await cylClick(driver, 'cyl-pp-add');
      done();
    });

    it('a TopTrailing accessory is centred on the icon corner and adds no size, as iOS', 0, async (done: Function) => {
      await cylOpenPart('corner');
      const d = display.getDefaultDisplaySync().densityPixels;
      const size = (id: string): number[] => [(cylRect(id).right - cylRect(id).left) / d, (cylRect(id).bottom - cylRect(id).top) / d];
      const none = size('cyl-pp-c-none');
      for (const id of ['cyl-pp-c-top', 'cyl-pp-c-hidden', 'cyl-pp-c-text', 'cyl-pp-c-badge-wide', 'cyl-pp-c-badge', 'cyl-pp-c-badge-off']) {
        cylExpectNear(`${id}: as wide as the plain icon`, size(id)[0], none[0], 1);
        cylExpectNear(`${id}: as high as the plain icon`, size(id)[1], none[1], 1);
      }
      // [EN] iOS: on the icon's top trailing corner, its top not above the item's. [CN] iOS：位于图标尾部上角，顶部不高于条目顶部。
      for (const id of ['cyl-pp-c-top', 'cyl-pp-c-tall', 'cyl-pp-c-text', 'cyl-pp-c-bare-big']) {
        const item = cylRect(id);
        const icon = cylRect(`${id}-icon`);
        const accessory = cylRect(`${id}-accessory`);
        const half = (accessory.bottom - accessory.top) / 2;
        cylExpectNear(`${id}: centred on the icon's right edge`, (accessory.left + accessory.right) / 2 / d, icon.right / d, 2);
        cylExpectNear(`${id}: centred on the icon's top edge, or just inside the item`, (accessory.top + half) / d, Math.max(icon.top, item.top + half) / d, 2);
        cylExpect(`${id}: not above the item`, accessory.top >= item.top - 1, `${accessory.top} px above ${item.top} px`);
      }
      // [EN] Without an icon it is on the start of the title. [CN] 没有图标时位于标题起始处。
      const titled = cylRect('cyl-pp-c-title');
      const onTitle = cylRect('cyl-pp-c-title-accessory');
      cylExpectNear('title only: centred on the start of the title', ((onTitle.left + onTitle.right) / 2 - titled.left) / d, 4.5, 2);
      cylExpectNear('title only: centred on the title height', (onTitle.top + onTitle.bottom - titled.top - titled.bottom) / 2 / d, 0, 2);
      cylExpectNear('bare: as wide as its icon', size('cyl-pp-c-bare')[0], 32, 1);
      cylExpectNear('bare: as high as its icon', size('cyl-pp-c-bare')[1], 32, 1);
      done();
    });

    it('a TopTrailing accessory takes taps, lies under the badge and stays when the icon is hidden', 0, async (done: Function) => {
      const driver = await cylOpenPart('corner');
      // [EN] The count after each tap, so that a failure names the tap. [CN] 每次点击后检查计数，使失败能指出是哪次点击。
      await cylClick(driver, 'cyl-pp-c-hidden-accessory');
      expect(await cylWaitText(driver, 'cyl-pp-taps', 'accessory 1, item 0', 2000)).assertEqual('accessory 1, item 0');
      await cylClick(driver, 'cyl-pp-c-title-accessory');
      expect(await cylWaitText(driver, 'cyl-pp-taps', 'accessory 2, item 0', 2000)).assertEqual('accessory 2, item 0');
      // [EN] The quarter of the accessory that lies over the icon. [CN] 附件压在图标上的那四分之一。
      const box = await cylBounds(driver, 'cyl-pp-c-badge-accessory');
      await driver.click(Math.round(box.left + (box.right - box.left) / 4), Math.round(box.bottom - (box.bottom - box.top) / 4));
      expect(await cylWaitText(driver, 'cyl-pp-taps', 'accessory 3, item 0', 2000)).assertEqual('accessory 3, item 0');
      // [EN] The part of the accessory that lies over a title with a badge. [CN] 附件压在带角标标题上的部分。
      const over = await cylBounds(driver, 'cyl-pp-c-title-badge-accessory');
      await driver.click(Math.round(over.right - (over.right - over.left) / 4), Math.round((over.top + over.bottom) / 2));
      expect(await cylWaitText(driver, 'cyl-pp-taps', 'accessory 4, item 0', 2000)).assertEqual('accessory 4, item 0');
      const shown = await cylBoxShot(driver, 'cyl-pp-c-badge-box');
      const hidden = await cylBoxShot(driver, 'cyl-pp-c-badge-off-box');
      const alone = await cylBoxShot(driver, 'cyl-pp-c-badge-only-box');
      // [EN] The badge leaves about 40 vp² of the 18 x 18 accessory free. [CN] 角标使 18 x 18 的附件约有 40 vp² 露出。
      cylExpect('the solid accessory is drawn', shown.blue >= cylSquareMin(5) && alone.blue < cylSquareMin(5) / 10,
        `${shown.blue} blue pixels, ${alone.blue} without the accessory`);
      cylExpect('the accessory does not cover the badge', alone.red > 0 && shown.red >= alone.red * 0.9,
        `${shown.red} red pixels, ${alone.red} without the accessory`);
      expect(hidden.red).assertEqual(0);
      done();
    });

    it('a title without an icon: the badge lies over the TopTrailing accessory and keeps its place, horizontal, as iOS', 0, async (done: Function) => {
      await cylTitleBadge('cyl-pp-tb-h');
      done();
    });

    it('a title without an icon: the badge lies over the TopTrailing accessory and keeps its place, vertical, as iOS', 0, async (done: Function) => {
      await cylTitleBadge('cyl-pp-tb-v');
      done();
    });

    it('a countdown button without an icon, before the start: the badge lies over the TopTrailing accessory, as iOS', 0, async (done: Function) => {
      try {
        const driver = await cylFreshTitleBadge();
        const over = await cylCountdownBadge(driver, -1);
        const before = await cylTapCounts(driver);
        await driver.click(Math.round(over.x), Math.round(over.y));
        const onBadge = `accessory ${before[0] + 1}, item ${before[1]}`;
        expect(await cylWaitText(driver, 'cyl-pp-taps', onBadge, 2000)).assertEqual(onBadge);
        const density = display.getDefaultDisplaySync().densityPixels;
        const item = cylRect('cyl-pp-tb-cd');
        await driver.click(Math.round(item.right - 6 * density), Math.round((item.top + item.bottom) / 2));
        const beside = `accessory ${before[0] + 1}, item ${before[1] + 1}`;
        expect(await cylWaitText(driver, 'cyl-pp-taps', beside, 2000)).assertEqual(beside);
      } catch (error) {
        console.error(`[ParityBatch3] countdown before the start threw: ${error}`);
        throw error as Error;
      }
      done();
    });

    // [EN] A running countdown takes no item tap, so only the tap on the badge is checked. [CN] 运行中的倒计时不接收条目点击，因此只检查点角标。
    it('a countdown button without an icon, while it runs: the badge lies over the TopTrailing accessory, as iOS', 0, async (done: Function) => {
      try {
        const driver = await cylFreshTitleBadge();
        const idle = await cylBoxShot(driver, 'cyl-pp-tb-cd-box');
        cylExpect('the badge is drawn before the start', idle.redChannel >= 0, idle.log);
        await cylClick(driver, 'cyl-pp-cd-start');
        expect(await cylWaitText(driver, 'cyl-pp-cd-started', 'started 2', 2000)).assertEqual('started 2');
        const over = await cylCountdownBadge(driver, idle.redChannel);
        const before = await cylTapCounts(driver);
        await driver.click(Math.round(over.x), Math.round(over.y));
        const onBadge = `accessory ${before[0] + 1}, item ${before[1]}`;
        expect(await cylWaitText(driver, 'cyl-pp-taps', onBadge, 2000)).assertEqual(onBadge);
      } catch (error) {
        console.error(`[ParityBatch3] countdown while running threw: ${error}`);
        throw error as Error;
      }
      done();
    });

    it('the accessory of a countdown button is the same node after its badge goes and comes back and the countdown starts', 0, async (done: Function) => {
      try {
        const driver = await cylFreshTitleBadge();
        const built = cylNodeId('cyl-pp-tb-cd-accessory');
        // [EN] Another item's accessory has another id, so two nodes are told apart. [CN] 另一条目的附件标识不同，说明能区分两个节点。
        expect(cylNodeId('cyl-pp-tb-h-accessory') !== built).assertTrue();
        const after: number[] = [];
        await cylClick(driver, 'cyl-pp-cd-badge');
        await cylWaitCountdownBadge(driver, false);
        after.push(cylNodeId('cyl-pp-tb-cd-accessory'));
        await cylClick(driver, 'cyl-pp-cd-badge');
        await cylWaitCountdownBadge(driver, true);
        after.push(cylNodeId('cyl-pp-tb-cd-accessory'));
        await cylClick(driver, 'cyl-pp-cd-start');
        expect(await cylWaitText(driver, 'cyl-pp-cd-started', 'started 2', 2000)).assertEqual('started 2');
        await driver.delayMs(1500);
        after.push(cylNodeId('cyl-pp-tb-cd-accessory'));
        expect(after.join()).assertEqual([built, built, built].join());
      } catch (error) {
        console.error(`[ParityBatch3] the accessory's node threw: ${error}`);
        throw error as Error;
      }
      done();
    });

    it('vertical title only: the TopTrailing accessory is centred on the corner above the title', 0, async (done: Function) => {
      try {
        await cylOpenPart('titlebadge');
        const density = display.getDefaultDisplaySync().densityPixels;
        const item = cylRect('cyl-pp-tb-v-place');
        const accessory = cylRect('cyl-pp-tb-v-place-accessory');
        cylExpectNear('across: centred on the item', (accessory.left + accessory.right - item.left - item.right) / 2 / density, 0, 1);
        // [EN] The 1 vp corner starts at `contentInsetTop` 16, so its centre is 16.5; that is over half the 18 vp accessory: `cylAnimatedItemCornerShift` is 0.
        // [CN] 1 vp 角点从 `contentInsetTop` 16 开始，中心为 16.5；大于 18 vp 附件的一半：`cylAnimatedItemCornerShift` 为 0。
        cylExpectNear('down: centred on the corner above the title', ((accessory.top + accessory.bottom) / 2 - item.top) / density, 16.5, 1);
      } catch (error) {
        console.error(`[ParityBatch3] vertical title only threw: ${error}`);
        throw error as Error;
      }
      done();
    });

    // [EN] This case and the next change the app language: keep them last. [CN] 本用例与下一条修改应用语言：放在最后。
    it('right to left: Leading is the right edge on both axes and the content insets stay left and right', 0, async (done: Function) => {
      try {
        CYLSetLocalizationLanguage('ar');
        const driver = await cylOpenScreen('testability/pages/ParityBatch3Rtl', 'cyl-p3-rtl-measure');
        const density = display.getDefaultDisplaySync().densityPixels;
        const first = await cylBounds(driver, 'cyl-p3-rtl-first');
        const second = await cylBounds(driver, 'cyl-p3-rtl-second');
        cylExpect('the layout direction followed the language (the first of a row is on the right)', first.left > second.left, `${first.left} vs ${second.left} px`);
        await cylClick(driver, 'cyl-p3-rtl-measure');
        await driver.delayMs(500);
        const vp = async (id: string): Promise<number[]> => cylNumbers(await cylText(driver, id)).map((px: number) => px / density);
        const lead = await vp('cyl-p3-rtl-lead-gaps');
        const title = await vp('cyl-p3-rtl-down-title-gaps');
        const icon = await vp('cyl-p3-rtl-down-icon-gaps');
        cylExpectNear('horizontal Leading: the title is the right inset from the right edge', lead[1], 8, 1);
        cylExpectNear('vertical Leading: the title is the right inset from the right edge', title[1], 8, 1);
        cylExpectNear('vertical Leading: the icon\'s right edge is the title\'s', icon[1], title[1], 2);
      } catch (error) {
        console.error(`[ParityBatch3] right to left threw: ${error}`);
        throw error as Error;
      } finally {
        cylRestoreLanguage('');
        await AppStorage.get<UIContext>('cylTestUIContext')!.getRouter().replaceUrl({ url: 'testability/pages/ParityBatch3', params: { 'part': 'align' } });
      }
      done();
    });

    it('right to left: the badge keeps its place on a title under a TopTrailing accessory', 0, async (done: Function) => {
      const router = AppStorage.get<UIContext>('cylTestUIContext')!.getRouter();
      try {
        CYLSetLocalizationLanguage('ar');
        const driver = await cylOpenPart('titlebadge');
        for (const id of ['cyl-pp-tb-h', 'cyl-pp-tb-v']) {
          const shown = await cylBadgePlace(driver, id, true, -1, cylSquareMin());
          const twin = await cylBadgePlace(driver, `${id}-twin`, true);
          cylExpectSamePlace(id, shown, twin);
          cylExpect(`${id}: mirrored, the badge is left of the item's middle`,
            shown.x < (cylRect(id).left + cylRect(id).right) / 2, `${shown.x} px`);
          cylExpectLongPlace(`${id}-long`, id === 'cyl-pp-tb-v', true);
        }
      } catch (error) {
        console.error(`[ParityBatch3] right to left on a title threw: ${error}`);
        throw error as Error;
      } finally {
        cylRestoreLanguage('');
        await router.replaceUrl({ url: 'testability/pages/ParityBatch3', params: { 'part': 'align' } });
      }
      done();
    });
  });
}
