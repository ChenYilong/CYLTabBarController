import { describe, it, expect, afterAll, beforeAll } from '@ohos/hypium';
import { abilityDelegatorRegistry, Component, Driver, ON } from '@kit.TestKit';
import { FrameNode, KeyboardAvoidMode, window } from '@kit.ArkUI';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';

function cylWait(ms: number): Promise<void> {
  return new Promise<void>((resolve: () => void) => setTimeout(resolve, ms));
}

/** [EN] One reading of the layout, in px of the window. [CN] 一次布局读数，单位为窗口像素。 */
class CYLKeyboardRead {
  time: number = 0;
  /** [EN] Whether the bar, its row and the node around the row are visible (`Visibility.Visible`). [CN] TabBar、其 Row 以及 Row 外层节点是否均可见（`Visibility.Visible`）。 */
  barDrawn: boolean = false;
  barTop: number = 0;
  barBottom: number = 0;
  fieldBottom: number = 0;
  /** [EN] The top of the keyboard from the window's avoid area, 0 while it is down. [CN] 取自窗口避让区域的键盘顶部；键盘收起时为 0。 */
  keyboardTop: number = 0;

  text(): string {
    return `layout: bar ${this.barDrawn ? 'visible' : 'not visible'} ${this.barTop}-${this.barBottom}, field bottom ${this.fieldBottom}, keyboard top ${this.keyboardTop}`;
  }
}

/** [EN] What is painted in the middle of the window: the rows of the bar and of the field, -1 where they are not. [CN] 窗口中部绘制的内容：TabBar 与搜索框所在的行；未绘制时为 -1。 */
class CYLPaintedRows {
  time: number = 0;
  barTop: number = -1;
  barBottom: number = -1;
  fieldTop: number = -1;
  fieldBottom: number = -1;
  /** [EN] The rows read that are fully transparent: the snapshot holds nothing there. [CN] 读取到的全透明行数：截图在这些行没有内容。 */
  empty: number = 0;

  text(): string {
    return `painted: bar ${this.barTop}-${this.barBottom}, field ${this.fieldTop}-${this.fieldBottom}`;
  }

  /** [EN] Within 2 px: every second row is read. [CN] 误差 2 px 以内：每隔一行读取。 */
  sameAs(other: CYLPaintedRows): boolean {
    return Math.abs(this.barTop - other.barTop) <= 2 && Math.abs(this.barBottom - other.barBottom) <= 2 &&
      Math.abs(this.fieldTop - other.fieldTop) <= 2 && Math.abs(this.fieldBottom - other.fieldBottom) <= 2;
  }
}

/**
 * [EN] Watches the page while the keyboard moves. The layout (`getPositionToWindowWithTransform`, `getMeasuredSize`) is read every 16 ms, but it gives the end
 *      of an animation, not what is on the screen meanwhile: that comes from the pixels of the window (`window.snapshot()`, without the keyboard's own window).
 *      The test runs on the UI thread of the page: pictures without a pause, or a slow reading of them, hold the page up, and then a picture still shows it
 *      as it was before the keyboard moved it. `longestGap` tells how long the thread was held up.
 * [CN] 在键盘移动期间观察页面。每 16 ms 读取一次布局（`getPositionToWindowWithTransform`、`getMeasuredSize`），但布局给出的是动画的终点，而不是期间屏幕上的内容：
 *      后者取自窗口像素（`window.snapshot()`，不含键盘自身的窗口）。测试运行在页面的 UI 线程上：不间断截图或读取过慢都会阻塞页面，截图中就仍是键盘移动页面之前的样子。
 *      `longestGap` 记录线程被阻塞的最长时间。
 */
class CYLKeyboardTrace {
  changes: CYLKeyboardRead[] = [];
  pictures: CYLPaintedRows[] = [];
  private events: string[] = [];
  private began: number = 0;
  private noted: number = 0;
  private longestGap: number = 0;
  /** [EN] When `keyboardHeightChange` came in this phase, 0 before it. [CN] 本阶段中 `keyboardHeightChange` 到来的时间；到来之前为 0。 */
  private moved: number = 0;
  /** [EN] One deadline for the case, before hypium's 15 s: hypium does not stop a case that is late, it would run on into the next one. [CN] 整个用例共用一个截止时间，早于 hypium 的 15 秒：hypium 不会停止超时的用例，它会继续运行到下一个用例中。 */
  private deadline: number = Date.now() + 13500;
  private ui: UIContext;
  private appWindow: window.Window;
  /** [EN] False for Liquid Glass: its bar paints no fill, so its rows in a picture come from the layout. [CN] 液态玻璃的 TabBar 不绘制填充，因此截图中其行取自布局。 */
  private readsBar: boolean;
  private timer: number = -1;
  private sampling: Promise<void> = Promise.resolve();
  private onHeight: (height: number) => void = (height: number) => {
    this.moved = this.moved === 0 ? Date.now() : this.moved;
    this.noteEvent(`keyboardHeightChange ${height}`);
  };
  private onArea: (options: window.AvoidAreaOptions) => void = (options: window.AvoidAreaOptions) => {
    if (options.type === window.AvoidAreaType.TYPE_KEYBOARD) {
      this.noteEvent(`avoidAreaChange ${options.area.bottomRect.height}`);
    }
  };
  private onWindow: (event: window.WindowEventType) => void = (event: window.WindowEventType) => {
    this.events.push(`+${Date.now() - this.began} ms windowEvent ${event}`);
  };

  constructor(ui: UIContext, appWindow: window.Window, readsBar: boolean = true) {
    this.ui = ui;
    this.appWindow = appWindow;
    this.readsBar = readsBar;
    appWindow.on('keyboardHeightChange', this.onHeight);
    appWindow.on('avoidAreaChange', this.onArea);
    appWindow.on('windowEvent', this.onWindow);
  }

  /** [EN] Starts a new phase: forgets the readings and reads the layout and the pixels. [CN] 开始新阶段：清空读数，读取布局与像素。 */
  async start(): Promise<void> {
    await this.stop();
    this.began = Date.now();
    this.noted = this.began;
    this.longestGap = 0;
    this.moved = 0;
    this.events = [];
    this.pictures = [];
    this.changes = [this.read()];
    this.timer = setInterval(() => this.note(), 16);
    this.sampling = this.sample();
  }

  /** [EN] Ends the phase, with the last picture read. [CN] 结束本阶段，并读完最后一张截图。 */
  async stop(): Promise<void> {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    await this.sampling;
  }

  async close(): Promise<void> {
    await this.stop();
    this.appWindow.off('keyboardHeightChange', this.onHeight);
    this.appWindow.off('avoidAreaChange', this.onArea);
    this.appWindow.off('windowEvent', this.onWindow);
  }

  /** [EN] The longest time of this phase without a picture, from its start. [CN] 本阶段从开始起最长的无截图间隔。 */
  widestGap(): number {
    let last = this.began;
    let widest = this.pictures.length === 0 ? 60000 : 0;
    for (const read of this.pictures) {
      widest = Math.max(widest, read.time - last);
      last = read.time;
    }
    return widest;
  }

  last(): CYLKeyboardRead {
    return this.changes[this.changes.length - 1];
  }

  private late(start: number, limit: number): boolean {
    return Date.now() - start >= limit || Date.now() >= this.deadline;
  }

  /**
   * [EN] The reading once the keyboard is up and the bar not visible (or the keyboard down and the bar visible; `drawn` for another state of the bar), the
   *      page is laid out and nothing has changed for 400 ms; after `limit` ms, or at the deadline of the case, the last reading.
   * [CN] 键盘已弹出且 TabBar 不可见（或键盘已收起且 TabBar 可见；`drawn` 用于 TabBar 的其他状态）、页面已布局且 400 ms 内没有变化时的读数；超过 `limit` 毫秒或到达用例截止时间时，
   *      则为最后一次读数。
   */
  async settled(up: boolean, limit: number, drawn: boolean = !up): Promise<CYLKeyboardRead> {
    const start = Date.now();
    while (!this.late(start, limit)) {
      await cylWait(50);
      this.note();
      const last = this.last();
      if ((last.keyboardTop > 0) === up && last.barDrawn === drawn && last.barBottom > 0 && Date.now() - last.time >= 400) {
        break;
      }
    }
    return this.last();
  }

  /**
   * [EN] What is painted once two pictures in a row are the same and agree with the layout: a slow device draws a frame in parts
   *      (rows first, then the field, then the bar), so it is read again for at most 2 s (3 s for the first picture), never after
   *      the deadline of the case. A picture with the bar above its place is returned at once, so it fails the case. After that
   *      time the last picture, which is kept as PNG (none by then: all rows -1).
   * [CN] 连续两张截图相同且与布局一致时的绘制内容：慢设备分几步绘制一帧（先是列表行，然后搜索框，最后 TabBar），因此最多重读 2 秒
   *      （第一张最多 3 秒），且不超过用例截止时间。TabBar 高于其位置的截图立即返回，使用例失败。超时后返回最后一张并保存为 PNG
   *      （仍没有时所有行为 -1）。
   */
  async painted(): Promise<CYLPaintedRows> {
    const start = Date.now();
    let last: CYLPaintedRows | undefined = undefined;
    let agreed = false;
    while (!this.late(start, last === undefined ? 3000 : 2000)) {
      const next: CYLPaintedRows | undefined = await this.picture();
      if (next !== undefined) {
        const layout = this.read();
        const top: number = layout.barDrawn ? layout.barTop : layout.keyboardTop + 30;
        if ((layout.barDrawn || layout.keyboardTop > 0) && next.barTop >= 0 && next.barTop < top - 30) {
          console.info(`[CYLKeyboardTabBar] at rest +${Date.now() - start} ms: a bar above its place: ${next.text()}; ${layout.text()}`);
          return next;
        }
        const same: boolean = last !== undefined && (next.fieldTop >= 0 || layout.fieldBottom <= 0) && next.sameAs(last);
        last = next;
        agreed = this.agrees(layout, next);
        if (same && agreed) {
          break;
        }
        if (!agreed) {
          console.info(`[CYLKeyboardTabBar] at rest +${Date.now() - start} ms: not yet as the layout: ${next.text()}; ${layout.text()}`);
        }
      }
      await cylWait(60);
    }
    const result: CYLPaintedRows = last ?? new CYLPaintedRows();
    console.info(`[CYLKeyboardTabBar] at rest: ${agreed ? 'as' : 'NOT as'} the layout after ${Date.now() - start} ms`);
    if (!agreed) {
      await this.keep(this.read(), result);
    }
    return result;
  }

  private agrees(layout: CYLKeyboardRead, seen: CYLPaintedRows): boolean {
    const bar: boolean = layout.barDrawn ? seen.barTop >= 0 && Math.abs(seen.barTop - layout.barTop) <= 30 : seen.barTop < 0;
    // [EN] With the keyboard up the page is moved: only that the field is painted. [CN] 键盘弹出时页面已移动：只要求绘制了搜索框。
    const field: boolean = layout.fieldBottom <= 0 || (layout.keyboardTop > 0 ? seen.fieldTop >= 0
      : Math.abs(seen.fieldBottom - layout.fieldBottom) <= 30);
    return bar && field;
  }

  /**
   * [EN] `settled` with the keyboard down, for a reading a check compares: read again, at most 30 times, while the field has no place.
   * [CN] 键盘收起时的 `settled`，用于会被检查比较的读数：缺少搜索框位置时最多重读 30 次。
   */
  async compared(limit: number): Promise<CYLKeyboardRead> {
    await this.settled(false, limit);
    for (let i = 0; i < 30 && this.last().fieldBottom <= 0; i++) {
      await cylWait(100);
      this.note();
    }
    return this.last();
  }

  /** [EN] Whether there is time to repeat a movement. [CN] 是否还有时间重复一次移动。 */
  room(): boolean {
    return Date.now() < this.deadline - 4500;
  }

  /**
   * [EN] A picture at rest that does not match the layout: saves two snapshots, 100 ms apart, as PNG in the app's files folder
   *      and logs what each shows.
   * [CN] 静止时的截图与布局不符：在应用的 files 目录中保存间隔 100 ms 的两张截图（PNG），并记录各自的内容。
   */
  private async keep(layout: CYLKeyboardRead, seen: CYLPaintedRows): Promise<void> {
    try {
      const maps: image.PixelMap[] = [await this.appWindow.snapshot()];
      await cylWait(100);
      maps.push(await this.appWindow.snapshot());
      const stamp = Date.now();
      for (let take = 0; take < maps.length; take++) {
        const rows = this.scan(maps[take]);
        const path = `${this.ui.getHostContext()!.filesDir}/snap-${stamp}-${take + 1}.png`;
        const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE);
        const packer = image.createImagePacker();
        await packer.packToFile(maps[take], file.fd, { format: 'image/png', quality: 100 });
        await packer.release();
        fileIo.closeSync(file);
        await maps[take].release();
        console.info(`[CYLKeyboardTabBar] kept ${path}: ${rows.text()}, empty rows ${rows.empty}; read before ${seen.text()}, empty rows ${seen.empty}; ${layout.text()}`);
      }
    } catch (error) {
      console.error(`[CYLKeyboardTabBar] the picture was not kept: ${JSON.stringify(error)}`);
    }
  }

  /** [EN] Whether a `keyboardHeightChange` came in this phase. [CN] 本阶段中是否收到过 `keyboardHeightChange`。 */
  heard(): boolean {
    return this.moved > 0;
  }

  /** [EN] The pictures of the 300 ms after `keyboardHeightChange`, while the page moves. [CN] `keyboardHeightChange` 之后 300 ms 内（页面移动期间）的截图数。 */
  moving(): number {
    return this.pictures.filter((read: CYLPaintedRows) => this.moved > 0 && read.time >= this.moved && read.time <= this.moved + 300).length;
  }

  /** [EN] The highest row of this phase in which the bar was painted, -1 for none. [CN] 本阶段中绘制了 TabBar 的最高一行；没有则为 -1。 */
  highest(): number {
    const tops: number[] = this.pictures.filter((read: CYLPaintedRows) => read.barTop >= 0).map((read: CYLPaintedRows) => read.barTop);
    return tops.length === 0 ? -1 : Math.min(...tops);
  }

  /** [EN] The layout readings of this phase in which the bar is visible above `top`. [CN] 本阶段中 TabBar 可见且高于 `top` 的布局读数。 */
  visibleAbove(top: number): CYLKeyboardRead[] {
    return this.changes.filter((read: CYLKeyboardRead) => read.barDrawn && read.barTop < top);
  }

  /** [EN] The layout readings of this phase in which the bar is not visible. [CN] 本阶段中 TabBar 不可见的布局读数。 */
  withoutBar(): CYLKeyboardRead[] {
    return this.changes.filter((read: CYLKeyboardRead) => !read.barDrawn);
  }

  log(name: string): void {
    this.events.forEach((event: string) => console.info(`[CYLKeyboardTabBar] ${name}: ${event}`));
    this.changes.forEach((read: CYLKeyboardRead) => console.info(`[CYLKeyboardTabBar] ${name}: +${read.time - this.began} ms ${read.text()}`));
    this.pictures.forEach((read: CYLPaintedRows, index: number) => {
      if (index === 0 || !read.sameAs(this.pictures[index - 1])) {
        console.info(`[CYLKeyboardTabBar] ${name}: +${read.time - this.began} ms ${read.text()}`);
      }
    });
    console.info(`[CYLKeyboardTabBar] ${name}: ${this.pictures.length} pictures, highest row of the bar ${this.highest()}, UI thread held up for at most ${this.longestGap} ms`);
  }

  /** [EN] undefined while the window is in the background: there is no picture of it then. [CN] 窗口在后台时没有截图，返回 undefined。 */
  private async picture(): Promise<CYLPaintedRows | undefined> {
    try {
      const map: image.PixelMap = await this.appWindow.snapshot();
      const read = this.scan(map);
      await map.release();
      return this.readsBar ? read : this.layoutBar(read);
    } catch (error) {
      return undefined;
    }
  }

  /**
   * [EN] Liquid Glass paints no fill for its bar, so the picture has no bar to find: its rows are the layout's, and the field is still read from the pixels.
   * [CN] 液态玻璃的 TabBar 不绘制填充，截图中找不到它：其行取自布局，搜索框仍从像素读取。
   */
  private layoutBar(read: CYLPaintedRows): CYLPaintedRows {
    const layout = this.read();
    read.barTop = layout.barDrawn ? layout.barTop : -1;
    read.barBottom = layout.barDrawn ? layout.barBottom : -1;
    return read;
  }

  /** [EN] What the middle columns of a snapshot show. [CN] 截图中间若干列的内容。 */
  private scan(map: image.PixelMap): CYLPaintedRows {
    const read = new CYLPaintedRows();
    read.time = Date.now();
    const width = 60;
    const size = map.getImageInfoSync().size;
    const height = size.height;
    const buffer = new ArrayBuffer(width * height * 4);
    map.readPixelsSync({
      pixels: buffer,
      offset: 0,
      stride: width * 4,
      region: { x: Math.round(size.width / 2) - width / 2, y: 0, size: { width: width, height: height } }
    });
    const pixels = new Uint32Array(buffer);
    for (let y = 0; y < height; y += 2) {
      const end = (y + 1) * width;
      let clear = true;
      for (let at = y * width; at < end; at++) {
        clear = clear && (pixels[at] >>> 24) === 0;
        // [EN] The bar: red and blue high, green low (the glass has a light sheen). The field: red and green high, blue low. [CN] TabBar：红蓝高、绿低（玻璃上有浅色高光）。搜索框：红绿高、蓝低。
        if ((pixels[at] & 0x00C080C0) === 0x00C000C0) {
          read.barTop = read.barTop < 0 ? y : read.barTop;
          read.barBottom = y;
          break;
        }
        if ((pixels[at] & 0x00C0C0C0) === 0x00C0C000) {
          read.fieldTop = read.fieldTop < 0 ? y : read.fieldTop;
          read.fieldBottom = y;
          break;
        }
      }
      read.empty += clear ? 1 : 0;
    }
    return read;
  }

  /** [EN] With the layout at the event: the page may be resized by then, and the next timed reading can be a frame late. [CN] 同时读取事件发生时的布局：此时页面可能已经缩小，而下一次定时读数可能晚一帧。 */
  private noteEvent(event: string): void {
    this.events.push(`+${Date.now() - this.began} ms ${event}`);
    if (this.timer >= 0) {
      this.note();
    }
  }

  private note(): void {
    const read = this.read();
    this.longestGap = Math.max(this.longestGap, read.time - this.noted);
    this.noted = read.time;
    if (read.text() !== this.last().text()) {
      this.changes.push(read);
    }
  }

  private async sample(): Promise<void> {
    while (this.timer >= 0) {
      const next: CYLPaintedRows | undefined = await this.picture();
      if (next !== undefined) {
        this.pictures.push(next);
      }
      await cylWait(60);
    }
  }

  private read(): CYLKeyboardRead {
    const read = new CYLKeyboardRead();
    read.time = Date.now();
    try {
      const keyboard = this.appWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_KEYBOARD).bottomRect;
      read.keyboardTop = keyboard.height > 0 ? keyboard.top : 0;
    } catch (error) {
      // [EN] The window is gone, and the keyboard with it. [CN] 窗口已销毁，键盘也随之消失。
    }
    const bar: FrameNode | null = this.ui.getFrameNodeById('cyl-tab-bar-container');
    const row: FrameNode | null = this.ui.getFrameNodeById('cyl-tab-bar');
    if (bar !== null && row !== null) {
      read.barDrawn = bar.isVisible() && row.isVisible() && (row.getParent()?.isVisible() ?? true);
      read.barTop = this.top(bar);
      read.barBottom = read.barTop + Math.round(bar.getMeasuredSize().height);
    }
    const field: FrameNode | null = this.ui.getFrameNodeById('cyl-test-keyboard-field');
    if (field !== null) {
      read.fieldBottom = this.top(field) + Math.round(field.getMeasuredSize().height);
    }
    return read;
  }

  private top(node: FrameNode): number {
    return Math.round(this.ui.vp2px(node.getPositionToWindowWithTransform().y));
  }
}

/** [EN] The value of `KeyboardAvoidMode.OFFSET_WITH_CARET`: the name is API 14, this module supports 12. [CN] `KeyboardAvoidMode.OFFSET_WITH_CARET` 的值：该名称自 API 14 起提供，而本模块支持 12。 */
const CYL_OFFSET_WITH_CARET: KeyboardAvoidMode = 2;

/** [EN] The higher of two rows, -1 standing for none. [CN] 两行中较高者；-1 表示没有。 */
function cylHigher(a: number, b: number): number {
  return a < 0 ? b : (b < 0 ? a : Math.min(a, b));
}

/** [EN] Collects the checks that fail, each with the values it read, so one message says all of them. [CN] 收集失败的检查及其读数，使一条消息即可说明全部。 */
class CYLKeyboardChecks {
  private failed: string[] = [];

  check(ok: boolean, what: string): void {
    if (!ok) {
      this.failed.push(what);
    }
  }

  /** [EN] A compared reading without the field fails the case, with the reading. [CN] 被比较的读数缺少搜索框时用例失败，并给出读数。 */
  laidOut(...reads: CYLKeyboardRead[]): void {
    reads.forEach((read: CYLKeyboardRead) => this.check(read.fieldBottom > 0, `the field is not laid out at rest: ${read.text()}`));
  }

  text(): string {
    return this.failed.length === 0 ? 'all as expected' : this.failed.join(' | ');
  }
}

class CYLKeyboardCase {
  mode: KeyboardAvoidMode;
  style: string;
  fieldTop: boolean;

  constructor(mode: KeyboardAvoidMode, style: string, fieldTop: boolean) {
    this.mode = mode;
    this.style = style;
    this.fieldTop = fieldTop;
  }

  name(): string {
    const style = this.style === 'glass' ? 'Liquid Glass' : (this.style === 'flat' ? 'FlatDesign' : 'classic');
    const mode = this.mode === CYL_OFFSET_WITH_CARET ? 'OFFSET_WITH_CARET' : (this.mode === KeyboardAvoidMode.OFFSET ? 'OFFSET' : 'RESIZE');
    return `${mode}, ${style} bar${this.fieldTop ? ', field at the top' : ''}`;
  }
}

const CYL_KEYBOARD_CASES: CYLKeyboardCase[] = [
  new CYLKeyboardCase(KeyboardAvoidMode.OFFSET, 'classic', false),
  new CYLKeyboardCase(KeyboardAvoidMode.OFFSET, 'glass', false),
  new CYLKeyboardCase(KeyboardAvoidMode.OFFSET, 'flat', false),
  new CYLKeyboardCase(KeyboardAvoidMode.OFFSET, 'classic', true),
  new CYLKeyboardCase(CYL_OFFSET_WITH_CARET, 'classic', false),
  new CYLKeyboardCase(KeyboardAvoidMode.RESIZE, 'classic', false),
  new CYLKeyboardCase(KeyboardAvoidMode.RESIZE, 'glass', false),
  new CYLKeyboardCase(KeyboardAvoidMode.RESIZE, 'flat', false),
];

/** [EN] Shows a new fixture page with the bar of `test`. [CN] 显示新的夹具页面，使用 `test` 指定的 TabBar。 */
async function cylOpenKeyboardPage(ui: UIContext, test: CYLKeyboardCase): Promise<void> {
  ui.setKeyboardAvoidMode(test.mode);
  AppStorage.setOrCreate('cylTestKeyboardStyle', test.style);
  AppStorage.setOrCreate('cylTestKeyboardFieldTop', test.fieldTop);
  AppStorage.setOrCreate('cylTestKeyboardHidden', false);
  AppStorage.setOrCreate('cylTestKeyboardShowsBar', true);
  AppStorage.setOrCreate('cylTestKeyboardShowsField', true);
  try {
    await ui.getRouter().replaceUrl({ url: 'testability/pages/KeyboardTabBarFixture' });
  } catch (error) {
    expect(`the page did not open: ${JSON.stringify(error)}`).assertEqual('');
  }
}

/** [EN] Leaves no keyboard and no avoid mode behind; unlike pressBack, clearFocus cannot leave the page. [CN] 不遗留键盘与避让模式；与 pressBack 不同，clearFocus 不会离开页面。 */
async function cylCloseKeyboardPage(ui: UIContext, trace: CYLKeyboardTrace): Promise<void> {
  await trace.close();
  ui.getFocusController().clearFocus();
  ui.setKeyboardAvoidMode(KeyboardAvoidMode.OFFSET);
}

/** [EN] A window of its own with a search field; with `keyboard`, the keyboard is up for it. [CN] 一个带搜索框的独立窗口；`keyboard` 为 true 时为其弹出键盘。 */
async function cylOpenOtherWindow(driver: Driver, keyboard: boolean): Promise<window.Window | undefined> {
  let other: window.Window | undefined = undefined;
  try {
    const opened: window.Window = await AppStorage.get<window.WindowStage>('cylTestWindowStage')!.createSubWindow('cylTestOtherWindow');
    other = opened;
    // [EN] At the top of the screen, so neither the keyboard nor the bar is under it. [CN] 位于屏幕顶部，因此键盘与 TabBar 都不在其下方。
    await opened.moveWindowTo(0, 200);
    await opened.resize(1200, 860);
    await opened.setUIContent('testability/pages/KeyboardOtherWindowFixture');
    await opened.showWindow();
    let field: Component | null = null;
    for (let waited = 0; waited < 1500 && (field === null || field === undefined); waited += 100) {
      await cylWait(100);
      field = await driver.findComponent(ON.id('cyl-test-other-window-field'));
    }
    if (keyboard) {
      await field?.click();
    }
  } catch (error) {
    // [EN] The case then fails: no keyboard of the other window, or no other window on top. [CN] 此时用例会失败：没有另一个窗口的键盘，或另一个窗口不在最上层。
    console.error(`[CYLKeyboardTabBar] the other window did not open: ${JSON.stringify(error)}`);
  }
  return other;
}

/** [EN] Ends the keyboard of the other window: with its window, or with the focus of its field. [CN] 结束另一个窗口的键盘：随窗口一起，或随其搜索框的焦点一起。 */
async function cylEndOtherKeyboard(other: window.Window | undefined, destroyed: boolean): Promise<void> {
  try {
    if (destroyed) {
      await other?.destroyWindow();
    } else {
      other?.getUIContext().getFocusController().clearFocus();
    }
  } catch (error) {
    // [EN] The window is already gone. [CN] 窗口已销毁。
  }
}

/** [EN] One way in which the keyboard of the other window goes. [CN] 另一个窗口的键盘消失的一种方式。 */
class CYLOtherWindowCase {
  mode: KeyboardAvoidMode;
  destroyed: boolean;

  constructor(mode: KeyboardAvoidMode, destroyed: boolean) {
    this.mode = mode;
    this.destroyed = destroyed;
  }

  name(): string {
    return `${this.mode === KeyboardAvoidMode.OFFSET ? 'OFFSET' : 'RESIZE'}, ${this.destroyed ? 'the window is destroyed' : 'its field loses the focus'}`;
  }
}

const CYL_OTHER_WINDOW_CASES: CYLOtherWindowCase[] = [
  new CYLOtherWindowCase(KeyboardAvoidMode.OFFSET, true),
  new CYLOtherWindowCase(KeyboardAvoidMode.OFFSET, false),
  new CYLOtherWindowCase(KeyboardAvoidMode.RESIZE, true),
  new CYLOtherWindowCase(KeyboardAvoidMode.RESIZE, false),
];

/**
 * [EN] The keyboard must never have the tab bar above it (as iOS, where the bar stays at its place behind the keyboard): a search field that touches the bar,
 *      in the window's avoid modes OFFSET (the default), OFFSET_WITH_CARET and RESIZE. Before, while and after the keyboard, from the layout and from the
 *      pixels: the readings come first and the checks last, so a case that fails still logs all of them, and its message holds the values of every check
 *      that failed.
 * [CN] 键盘上方不得出现 TabBar（与 iOS 相同：TabBar 留在原处，位于键盘之后）：搜索框紧贴 TabBar，窗口避让模式为 OFFSET（默认）、OFFSET_WITH_CARET 与 RESIZE。分别在键盘弹出前、弹出时与收起后，
 *      从布局与像素读取：先读数、后检查，因此失败的用例也会记录全部读数，其消息包含每个失败检查的数值。
 */
export default function cylKeyboardTabBarTest() {
  describe('CYLKeyboardTabBar', () => {
    // [EN] The suites that follow get the test window alone, without a field's focus or an avoid mode. [CN] 之后的用例集只看到测试窗口，没有输入框焦点与避让模式。
    afterAll(async () => {
      try {
        await window.findWindow('cylTestOtherWindow').destroyWindow();
      } catch (error) {
        // [EN] Already gone. [CN] 已销毁。
      }
      const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
      ui.getFocusController().clearFocus();
      ui.setKeyboardAvoidMode(KeyboardAvoidMode.OFFSET);
    });

    // [EN] The first start of the keyboard is slow: one opening that does not count. [CN] 键盘首次启动较慢：先做一次不计入结果的弹出。
    beforeAll(async () => {
      const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
      const driver = Driver.create();
      await cylOpenKeyboardPage(ui, new CYLKeyboardCase(KeyboardAvoidMode.OFFSET, 'classic', false));
      let field: Component | null = null;
      for (let waited = 0; waited < 2000 && (field === null || field === undefined); waited += 100) {
        await cylWait(100);
        field = await driver.findComponent(ON.id('cyl-test-keyboard-field'));
      }
      await field?.click();
      await cylWait(1500);
      ui.getFocusController().clearFocus();
      await cylWait(800);
    });

    CYL_KEYBOARD_CASES.forEach((test: CYLKeyboardCase) => {
      const name = test.name();
      it(`no tab bar above the keyboard, and the bar back at its place: ${name}`, 0, async (done: Function) => {
        const began = Date.now();
        const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
        const appWindow: window.Window = await window.getLastWindow(ui.getHostContext()!);
        const driver = Driver.create();
        const trace = new CYLKeyboardTrace(ui, appWindow, test.style !== 'glass');
        await cylOpenKeyboardPage(ui, test);
        try {
          await trace.start();
          const before = await trace.compared(3000);
          await trace.stop();
          const place = await trace.painted();
          await trace.start();
          await (await driver.findComponent(ON.id('cyl-test-keyboard-field'))).click();
          const up = await trace.settled(true, 2500);
          await trace.stop();
          const shown = await trace.painted();
          let openingTop = trace.highest();
          let openingPictures = trace.moving();
          // [EN] 2 vp: the bar is shown again while the page still has its last px to go. [CN] 2 vp：TabBar 重新显示时，页面还差最后几个像素到位。
          const margin = ui.vp2px(2);
          let openingReads = trace.visibleAbove(before.barTop - margin);
          // [EN] The settled reading of every closing, repeats included: each is compared with `before`. [CN] 每次收起（含重复）的静止读数：逐一与 `before` 比较。
          const closings: CYLKeyboardRead[] = [];
          trace.log(`${name}, opening`);
          // [EN] A slow device gives few pictures of a movement: close and open again, at most four openings in all, and add up.
          //      Every repeat's pictures and layout readings count for the bar above its place too.
          // [CN] 慢设备在一次移动中只能截到很少的图：收起后再弹出（含首次最多四次）并累加；每次重复的截图与布局读数同样参与 TabBar 越位检查。
          for (let again = 0; again < 3 && openingPictures < 2 && up.keyboardTop > 0 && trace.room(); again++) {
            await trace.start();
            await driver.pressBack();
            closings.push(await trace.compared(2500));
            await trace.stop();
            openingTop = cylHigher(openingTop, trace.highest());
            openingReads = openingReads.concat(trace.visibleAbove(before.barTop - margin));
            await trace.start();
            await (await driver.findComponent(ON.id('cyl-test-keyboard-field'))).click();
            await trace.settled(true, 2500);
            await trace.stop();
            openingPictures += trace.moving();
            openingTop = cylHigher(openingTop, trace.highest());
            openingReads = openingReads.concat(trace.visibleAbove(before.barTop - margin));
            console.info(`[CYLKeyboardTabBar] ${name}: opening again, ${openingPictures} pictures so far`);
          }
          const bar: Component | null = await driver.findComponent(ON.id('cyl-tab-bar'));
          const tab: Component | null = await driver.findComponent(ON.id('cyl-tab-cylKeyboardTwo'));
          const inTree = (bar !== null && bar !== undefined) || (tab !== null && tab !== undefined);
          // [EN] Just above the keyboard: the middle tab, if the bar is there. [CN] 紧贴键盘上方：若 TabBar 在此处，则为中间的 Tab。
          if (up.keyboardTop > 0) {
            await driver.click(Math.round(appWindow.getWindowProperties().windowRect.width / 2), up.keyboardTop - 10);
            await cylWait(150);
          }
          const selected = AppStorage.get<number>('cylTestKeyboardSelected') ?? -1;
          await trace.start();
          if (trace.last().keyboardTop > 0) {
            await driver.pressBack();
          }
          let after = await trace.compared(2500);
          closings.push(after);
          await trace.stop();
          let closingTop = trace.highest();
          let closingPictures = trace.moving();
          let closingReads = trace.visibleAbove(before.barTop - margin);
          trace.log(`${name}, closing`);
          for (let again = 0; again < 3 && closingPictures < 2 && up.keyboardTop > 0 && trace.room(); again++) {
            await trace.start();
            await (await driver.findComponent(ON.id('cyl-test-keyboard-field'))).click();
            await trace.settled(true, 2500);
            await trace.stop();
            closingTop = cylHigher(closingTop, trace.highest());
            closingReads = closingReads.concat(trace.visibleAbove(before.barTop - margin));
            await trace.start();
            await driver.pressBack();
            after = await trace.compared(2500);
            closings.push(after);
            await trace.stop();
            closingPictures += trace.moving();
            closingTop = cylHigher(closingTop, trace.highest());
            closingReads = closingReads.concat(trace.visibleAbove(before.barTop - margin));
            console.info(`[CYLKeyboardTabBar] ${name}: closing again, ${closingPictures} pictures so far`);
          }
          const back = await trace.painted();
          // [EN] The bar takes touches again: the last tab. [CN] TabBar 重新接收触摸：最后一个 Tab。
          const last: Component | null = await driver.findComponent(ON.id('cyl-tab-cylKeyboardThree'));
          if (last !== null && last !== undefined) {
            await last.click();
          }
          for (let waited = 0; waited < 1000 && AppStorage.get<number>('cylTestKeyboardSelected') !== 2; waited += 50) {
            await cylWait(50);
          }
          const selectedAfter = AppStorage.get<number>('cylTestKeyboardSelected') ?? -1;
          console.info(`[CYLKeyboardTabBar] ${name}: before: ${before.text()}; ${place.text()}`);
          console.info(`[CYLKeyboardTabBar] ${name}: while: ${up.text()}; ${shown.text()}; in the UI tree ${inTree}; selected after a tap above the keyboard ${selected}`);
          console.info(`[CYLKeyboardTabBar] ${name}: after: ${after.text()}; ${back.text()}`);
          console.info(`[CYLKeyboardTabBar] ${name}: highest row of the bar: at rest ${place.barTop}, opening ${openingTop}, closing ${closingTop}; pictures while the page moved: opening ${openingPictures}, closing ${closingPictures}; layout readings with the bar visible above its place: opening ${openingReads.length}, closing ${closingReads.length}; selected after a tap on the last tab ${selectedAfter}; case ${Date.now() - began} ms`);
          const checks = new CYLKeyboardChecks();
          checks.laidOut(before);
          closings.forEach((closing: CYLKeyboardRead, index: number) => {
            checks.laidOut(closing);
            checks.check(closing.text() === before.text(), `closing ${index + 1} of ${closings.length}: not as before (${before.text()} to ${closing.text()})`);
          });
          // [EN] The page is the case it is meant to be: the field touches the bar, and the keyboard brings it up (a field at the top stays). [CN] 页面确实是要测试的情形：搜索框紧贴 TabBar，并被键盘带到上方（位于顶部的搜索框保持不动）。
          checks.check(before.barDrawn && Math.abs(place.barTop - before.barTop) <= 30, `before: the bar is not painted at its place (${before.text()}; ${place.text()})`);
          checks.check(Math.abs(place.fieldBottom - before.fieldBottom) <= 4, `before: the field is not painted at its place (${before.text()}; ${place.text()})`);
          checks.check(test.fieldTop || Math.abs(before.fieldBottom - before.barTop) <= 2, `before: the field does not touch the bar (${before.text()})`);
          checks.check(up.keyboardTop > 0, `while: no keyboard (${up.text()})`);
          if (test.fieldTop) {
            checks.check(Math.abs(shown.fieldBottom - place.fieldBottom) <= 2, `while: the page moved (${place.text()} to ${shown.text()})`);
          } else {
            // [EN] OFFSET leaves 24 vp under the caret, RESIZE nothing under the field. [CN] OFFSET 在光标下方留出 24 vp，RESIZE 在搜索框下方不留空。
            const height = shown.fieldBottom - shown.fieldTop;
            const under = up.keyboardTop - shown.fieldBottom;
            checks.check(shown.fieldTop >= 0 && Math.abs(height - (place.fieldBottom - place.fieldTop)) <= 4 && under >= 0 && under <= ui.vp2px(24),
              `while: the field is not whole right above the keyboard (${shown.text()}, keyboard top ${up.keyboardTop})`);
          }
          // [EN] The bar. [CN] TabBar。
          checks.check(shown.barTop === -1 || shown.barTop >= up.keyboardTop, `while: ${up.keyboardTop - shown.barTop} px of the bar above the keyboard (${shown.text()}, keyboard top ${up.keyboardTop})`);
          checks.check(!up.barDrawn && shown.barTop === -1, `while: the bar is still drawn (${up.text()}; ${shown.text()})`);
          checks.check(!inTree, 'while: the bar is in the UI tree');
          checks.check(selected === 0, `while: a tap above the keyboard selected tab ${selected}`);
          // [EN] -1, the bar in no picture, says something only if there are pictures. [CN] -1（没有截图包含 TabBar）只有在有截图时才有意义。
          checks.check(openingPictures >= 2, `opening: too few pictures while the page moved (${openingPictures})`);
          checks.check(closingPictures >= 2, `closing: too few pictures while the page moved (${closingPictures})`);
          const highestTop = place.barTop - margin;
          checks.check(openingTop === -1 || openingTop >= highestTop, `opening: the bar was painted at ${openingTop}, above its place ${place.barTop}`);
          checks.check(closingTop === -1 || closingTop >= highestTop, `closing: the bar was painted at ${closingTop}, above its place ${place.barTop}`);
          checks.check(openingReads.length === 0, `opening: the layout had the bar visible above its place ${before.barTop} (${openingReads.map((read: CYLKeyboardRead) => read.text()).join('; ')})`);
          checks.check(closingReads.length === 0, `closing: the layout had the bar visible above its place ${before.barTop} (${closingReads.map((read: CYLKeyboardRead) => read.text()).join('; ')})`);
          checks.check(selectedAfter === 2, `after: a tap on the last tab ${last === null || last === undefined ? '(not in the UI tree) ' : ''}selected tab ${selectedAfter}`);
          checks.check(after.text() === before.text() && back.sameAs(place), `after: not as before (${before.text()}; ${place.text()} to ${after.text()}; ${back.text()})`);
          expect(checks.text()).assertEqual('all as expected');
        } finally {
          await cylCloseKeyboardPage(ui, trace);
        }
        done();
      });
    });

    it('tabBarHidden still slides after the keyboard was up', 0, async (done: Function) => {
      const began = Date.now();
      const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
      const appWindow: window.Window = await window.getLastWindow(ui.getHostContext()!);
      const driver = Driver.create();
      const trace = new CYLKeyboardTrace(ui, appWindow);
      await cylOpenKeyboardPage(ui, new CYLKeyboardCase(KeyboardAvoidMode.RESIZE, 'classic', false));
      try {
        await trace.start();
        await trace.settled(false, 3000);
        await (await driver.findComponent(ON.id('cyl-test-keyboard-field'))).click();
        const up = await trace.settled(true, 2500);
        if (trace.last().keyboardTop > 0) {
          await driver.pressBack();
        }
        await trace.settled(false, 2500);
        await trace.stop();
        const place = await trace.painted();
        let onTheWay = 0;
        let gone = 0;
        // [EN] Again, at most four slides, only while a cycle gave too few pictures to judge: with no gap over 200 ms a 250 ms
        //      slide is in one of them, so a bar that then never shows on its way fails at once.
        // [CN] 仅当某次循环的截图不足以判断时才重复（最多四次）：相邻截图间隔不超过 200 ms 时，250 ms 的滑动必在其中一张里，
        //      此时仍未见途中的 TabBar 则直接失败。
        let judged = false;
        let widest = 0;
        for (let again = 0; again < 4 && !judged && (again === 0 || trace.room()); again++) {
          await trace.start();
          AppStorage.setOrCreate('cylTestKeyboardHidden', true);
          await cylWait(500);
          AppStorage.setOrCreate('cylTestKeyboardHidden', false);
          await cylWait(500);
          await trace.stop();
          // [EN] Painted on its way, lower than its place; a jump has no such picture. [CN] 途中的绘制位置低于原位；若是跳变则没有这样的截图。
          onTheWay += trace.pictures.filter((read: CYLPaintedRows) => read.barTop > place.barTop + 4).length;
          gone += trace.pictures.filter((read: CYLPaintedRows) => read.barTop < 0).length;
          trace.log('tabBarHidden');
          widest = trace.widestGap();
          judged = (gone > 0 && onTheWay > 0) || widest <= 200;
        }
        const back = await trace.painted();
        console.info(`[CYLKeyboardTabBar] tabBarHidden: ${place.text()}; ${onTheWay} pictures on the way, ${gone} without the bar; ${back.text()}; case ${Date.now() - began} ms`);
        const checks = new CYLKeyboardChecks();
        checks.check(up.keyboardTop > 0 && !up.barDrawn, `no keyboard, or the bar is still drawn (${up.text()})`);
        checks.check(place.barTop > 0 && back.sameAs(place), `the bar is not back at its place (${place.text()} to ${back.text()})`);
        checks.check(judged, `too few pictures to judge the slide (widest gap ${widest} ms)`);
        checks.check(gone > 0, `the bar never went away (widest gap ${widest} ms)`);
        checks.check(onTheWay > 0, `no picture with the bar on its way (widest gap ${widest} ms)`);
        expect(checks.text()).assertEqual('all as expected');
      } finally {
        await cylCloseKeyboardPage(ui, trace);
      }
      done();
    });

    // [EN] The app leaves with the keyboard up and comes back without a field, so no keyboard can come back with it. On the Mate 70 Pro emulator (API 21) a
    //      height event 0 comes on the way out; the log says so. The reading at a window event is then not needed, and this case does not prove it.
    // [CN] App 在键盘弹出时离开，返回时没有搜索框，因此键盘不会随之弹出。在 Mate 70 Pro 模拟器（API 21）上，离开时会收到高度为 0 的事件（见日志）；此时不需要窗口事件触发的读取，本用例也不能证明它。
    [KeyboardAvoidMode.OFFSET, KeyboardAvoidMode.RESIZE].forEach((mode: KeyboardAvoidMode) => {
      const name = `background, ${mode === KeyboardAvoidMode.OFFSET ? 'OFFSET' : 'RESIZE'}`;
      it(`the bar is back after the app was in the ${name}, with the keyboard up`, 0, async (done: Function) => {
        const began = Date.now();
        const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
        const appWindow: window.Window = await window.getLastWindow(ui.getHostContext()!);
        const driver = Driver.create();
        const trace = new CYLKeyboardTrace(ui, appWindow);
        await cylOpenKeyboardPage(ui, new CYLKeyboardCase(mode, 'classic', false));
        try {
          await trace.start();
          const before = await trace.compared(3000);
          await trace.stop();
          const place = await trace.painted();
          await (await driver.findComponent(ON.id('cyl-test-keyboard-field'))).click();
          await trace.start();
          const up = await trace.settled(true, 2500);
          await trace.start();
          await driver.pressHome();
          for (let waited = 0; waited < 1500 && trace.last().keyboardTop > 0; waited += 50) {
            await cylWait(50);
          }
          await cylWait(300);
          const heard = trace.heard();
          AppStorage.setOrCreate('cylTestKeyboardShowsField', false);
          await abilityDelegatorRegistry.getAbilityDelegator().startAbility({ bundleName: abilityDelegatorRegistry.getArguments().bundleName, abilityName: 'TestAbility' });
          const returned = await trace.settled(false, 2500);
          AppStorage.setOrCreate('cylTestKeyboardShowsField', true);
          const after = await trace.compared(1500);
          await trace.stop();
          const back = await trace.painted();
          trace.log(name);
          console.info(`[CYLKeyboardTabBar] ${name}: before: ${before.text()}; ${place.text()}`);
          console.info(`[CYLKeyboardTabBar] ${name}: while: ${up.text()}; a height event while away: ${heard}`);
          console.info(`[CYLKeyboardTabBar] ${name}: returned: ${returned.text()}`);
          console.info(`[CYLKeyboardTabBar] ${name}: after: ${after.text()}; ${back.text()}; case ${Date.now() - began} ms`);
          const checks = new CYLKeyboardChecks();
          checks.laidOut(before, after);
          checks.check(before.barDrawn && place.barTop > 0, `before: no bar (${before.text()}; ${place.text()})`);
          checks.check(up.keyboardTop > 0 && !up.barDrawn, `while: no keyboard, or the bar is still drawn (${up.text()})`);
          checks.check(returned.keyboardTop === 0 && returned.barDrawn, `returned: the bar is not back (${returned.text()})`);
          checks.check(after.text() === before.text() && back.sameAs(place), `after: not as before (${before.text()}; ${place.text()} to ${after.text()}; ${back.text()})`);
          expect(checks.text()).assertEqual('all as expected');
        } finally {
          await cylCloseKeyboardPage(ui, trace);
        }
        done();
      });
    });

    // [EN] The window reports the keyboard of any window on the display, but its height event goes only to the window that opened it: a controller that
    //      appears meanwhile hides the bar, and must show it again without that event.
    // [CN] 窗口会报告屏幕上任意窗口的键盘，但高度事件只发给打开它的窗口：期间出现的控制器会隐藏 TabBar，并且必须在没有该事件的情况下重新显示它。
    CYL_OTHER_WINDOW_CASES.forEach((test: CYLOtherWindowCase) => {
      const name = `another window, ${test.name()}`;
      it(`the bar is back after the keyboard of ${name}`, 0, async (done: Function) => {
        const began = Date.now();
        const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
        const appWindow: window.Window = await window.getLastWindow(ui.getHostContext()!);
        const driver = Driver.create();
        const trace = new CYLKeyboardTrace(ui, appWindow);
        let other: window.Window | undefined = undefined;
        await cylOpenKeyboardPage(ui, new CYLKeyboardCase(test.mode, 'classic', false));
        try {
          await trace.start();
          const before = await trace.compared(3000);
          await trace.stop();
          const place = await trace.painted();
          await trace.start();
          other = await cylOpenOtherWindow(driver, true);
          const beside = await trace.settled(true, 2500, true);
          // [EN] In OFFSET a bar is hidden only 400 ms after the event. [CN] 在 OFFSET 下，TabBar 在事件之后 400 ms 才会隐藏。
          await cylWait(600);
          await trace.stop();
          const gone = trace.withoutBar();
          trace.log(`${name}, keyboard up`);
          AppStorage.setOrCreate('cylTestKeyboardShowsBar', false);
          await cylWait(100);
          await trace.start();
          AppStorage.setOrCreate('cylTestKeyboardShowsBar', true);
          const hidden = await trace.settled(true, 2000);
          await trace.start();
          await cylEndOtherKeyboard(other, test.destroyed);
          const after = await trace.compared(2500);
          await trace.stop();
          const back = await trace.painted();
          trace.log(`${name}, keyboard gone`);
          console.info(`[CYLKeyboardTabBar] ${name}: before: ${before.text()}; ${place.text()}`);
          console.info(`[CYLKeyboardTabBar] ${name}: beside its keyboard: ${beside.text()}; a new controller beside it: ${hidden.text()}`);
          console.info(`[CYLKeyboardTabBar] ${name}: after: ${after.text()}; ${back.text()}; case ${Date.now() - began} ms`);
          const checks = new CYLKeyboardChecks();
          checks.laidOut(before, after);
          checks.check(before.barDrawn && place.barTop > 0, `before: no bar (${before.text()}; ${place.text()})`);
          checks.check(beside.keyboardTop > 0, `while: no keyboard of the other window (${beside.text()})`);
          checks.check(beside.barDrawn && gone.length === 0, `while: the bar was hidden for the keyboard of the other window (${gone.map((read: CYLKeyboardRead) => read.text()).join('; ')}; ${beside.text()})`);
          checks.check(hidden.keyboardTop > 0 && !hidden.barDrawn, `while: the new controller did not see the keyboard, so its way back is not tested (${hidden.text()})`);
          checks.check(after.text() === before.text() && back.sameAs(place), `after: not as before (${before.text()}; ${place.text()} to ${after.text()}; ${back.text()})`);
          expect(checks.text()).assertEqual('all as expected');
        } finally {
          await cylEndOtherKeyboard(other, true);
          await cylCloseKeyboardPage(ui, trace);
        }
        done();
      });
    });

    // [EN] The top window of the app is not always the one the tab bar is in: a splash or a login in a sub-window is above the page while the controller
    //      appears, and then closes. The controller must follow the keyboard of its own window from then on.
    // [CN] App 最上层的窗口不一定是 TabBar 所在的窗口：控制器出现时，子窗口中的启动页或登录页可能位于页面上方，随后关闭。此后控制器必须跟踪自己窗口的键盘。
    it('no tab bar above the keyboard after the controller appeared under another window, RESIZE', 0, async (done: Function) => {
      const name = 'appeared under another window';
      const began = Date.now();
      const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
      const appWindow: window.Window = await window.getLastWindow(ui.getHostContext()!);
      const driver = Driver.create();
      const trace = new CYLKeyboardTrace(ui, appWindow);
      let other: window.Window | undefined = undefined;
      await cylOpenKeyboardPage(ui, new CYLKeyboardCase(KeyboardAvoidMode.RESIZE, 'classic', false));
      try {
        await trace.start();
        const before = await trace.compared(3000);
        await trace.stop();
        const place = await trace.painted();
        AppStorage.setOrCreate('cylTestKeyboardShowsBar', false);
        other = await cylOpenOtherWindow(driver, false);
        const top: window.Window = await window.getLastWindow(ui.getHostContext()!);
        const under = other !== undefined && top.getWindowProperties().id === other.getWindowProperties().id && top.getWindowProperties().id !== appWindow.getWindowProperties().id;
        AppStorage.setOrCreate('cylTestKeyboardShowsBar', true);
        await trace.start();
        const appeared = await trace.compared(1500);
        await cylEndOtherKeyboard(other, true);
        await cylWait(200);
        await trace.start();
        await (await driver.findComponent(ON.id('cyl-test-keyboard-field'))).click();
        const up = await trace.settled(true, 2000);
        await trace.stop();
        const shown = await trace.painted();
        const margin = ui.vp2px(2);
        const openingReads = trace.visibleAbove(before.barTop - margin);
        trace.log(`${name}, opening`);
        await trace.start();
        if (trace.last().keyboardTop > 0) {
          await driver.pressBack();
        }
        const after = await trace.compared(2500);
        await trace.stop();
        const back = await trace.painted();
        const closingReads = trace.visibleAbove(before.barTop - margin);
        trace.log(`${name}, closing`);
        console.info(`[CYLKeyboardTabBar] ${name}: before: ${before.text()}; ${place.text()}; the other window on top ${under}; appeared: ${appeared.text()}`);
        console.info(`[CYLKeyboardTabBar] ${name}: while: ${up.text()}; ${shown.text()}`);
        console.info(`[CYLKeyboardTabBar] ${name}: after: ${after.text()}; ${back.text()}; case ${Date.now() - began} ms`);
        const checks = new CYLKeyboardChecks();
        checks.laidOut(before, appeared, after);
        checks.check(before.barDrawn && place.barTop > 0, `before: no bar (${before.text()}; ${place.text()})`);
        checks.check(under, 'before: the other window was not the top one, so this case proves nothing');
        checks.check(appeared.text() === before.text(), `appeared: the bar is not at its place (${before.text()} to ${appeared.text()})`);
        checks.check(up.keyboardTop > 0, `while: no keyboard (${up.text()})`);
        checks.check(!up.barDrawn && shown.barTop === -1, `while: the bar is still drawn (${up.text()}; ${shown.text()})`);
        checks.check(openingReads.length === 0, `opening: the layout had the bar visible above its place ${before.barTop} (${openingReads.map((read: CYLKeyboardRead) => read.text()).join('; ')})`);
        checks.check(closingReads.length === 0, `closing: the layout had the bar visible above its place ${before.barTop} (${closingReads.map((read: CYLKeyboardRead) => read.text()).join('; ')})`);
        checks.check(after.text() === before.text() && back.sameAs(place), `after: not as before (${before.text()}; ${place.text()} to ${after.text()}; ${back.text()})`);
        expect(checks.text()).assertEqual('all as expected');
      } finally {
        await cylEndOtherKeyboard(other, true);
        await cylCloseKeyboardPage(ui, trace);
      }
      done();
    });

    // [EN] A dialog in a sub-window closes with its keyboard up: a window event comes to the page while its window still reports that keyboard, and the bar
    //      of the page must not go away for it.
    // [CN] 子窗口中的对话框在键盘弹出时关闭：页面会在其窗口仍报告该键盘时收到窗口事件，页面的 TabBar 不得因此消失。
    it('the bar stays while another window closes with its keyboard up, RESIZE', 0, async (done: Function) => {
      const name = 'another window closes';
      const began = Date.now();
      const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
      const appWindow: window.Window = await window.getLastWindow(ui.getHostContext()!);
      const driver = Driver.create();
      const trace = new CYLKeyboardTrace(ui, appWindow);
      let other: window.Window | undefined = undefined;
      await cylOpenKeyboardPage(ui, new CYLKeyboardCase(KeyboardAvoidMode.RESIZE, 'classic', false));
      try {
        await trace.start();
        const before = await trace.compared(3000);
        await trace.stop();
        const place = await trace.painted();
        other = await cylOpenOtherWindow(driver, true);
        await trace.start();
        const beside = await trace.settled(true, 2500, true);
        await trace.start();
        await cylEndOtherKeyboard(other, true);
        await cylWait(1200);
        await trace.stop();
        const gone = trace.withoutBar();
        const after = await trace.compared(0);
        const back = await trace.painted();
        trace.log(name);
        console.info(`[CYLKeyboardTabBar] ${name}: before: ${before.text()}; ${place.text()}; beside its keyboard: ${beside.text()}`);
        console.info(`[CYLKeyboardTabBar] ${name}: after: ${after.text()}; ${back.text()}; ${gone.length} readings without the bar; case ${Date.now() - began} ms`);
        const checks = new CYLKeyboardChecks();
        checks.laidOut(before, after);
        checks.check(before.barDrawn && place.barTop > 0, `before: no bar (${before.text()}; ${place.text()})`);
        checks.check(beside.keyboardTop > 0 && beside.barDrawn, `while: no keyboard of the other window, or no bar (${beside.text()})`);
        checks.check(gone.length === 0, `closing: the bar went away (${gone.map((read: CYLKeyboardRead) => read.text()).join('; ')})`);
        checks.check(after.text() === before.text() && back.sameAs(place), `after: not as before (${before.text()}; ${place.text()} to ${after.text()}; ${back.text()})`);
        expect(checks.text()).assertEqual('all as expected');
      } finally {
        await cylEndOtherKeyboard(other, true);
        await cylCloseKeyboardPage(ui, trace);
      }
      done();
    });

    // [EN] The app changes the avoid mode while the controller lives: the bar must keep its place from the first keyboard on. [CN] App 在控制器存续期间更改避让模式：从第一次弹出键盘起，TabBar 就必须保持原位。
    it('no tab bar above the keyboard after the mode changed from RESIZE to OFFSET', 0, async (done: Function) => {
      const name = 'RESIZE to OFFSET';
      const began = Date.now();
      const ui = AppStorage.get<UIContext>('cylTestUIContext')!;
      const appWindow: window.Window = await window.getLastWindow(ui.getHostContext()!);
      const driver = Driver.create();
      const trace = new CYLKeyboardTrace(ui, appWindow);
      await cylOpenKeyboardPage(ui, new CYLKeyboardCase(KeyboardAvoidMode.RESIZE, 'classic', false));
      try {
        await trace.start();
        const before = await trace.compared(3000);
        await trace.stop();
        const place = await trace.painted();
        ui.setKeyboardAvoidMode(KeyboardAvoidMode.OFFSET);
        await trace.start();
        await (await driver.findComponent(ON.id('cyl-test-keyboard-field'))).click();
        const up = await trace.settled(true, 2500);
        await trace.stop();
        const shown = await trace.painted();
        const margin = ui.vp2px(2);
        const openingReads = trace.visibleAbove(before.barTop - margin);
        const openingTop = trace.highest();
        trace.log(`${name}, opening`);
        await trace.start();
        if (trace.last().keyboardTop > 0) {
          await driver.pressBack();
        }
        const after = await trace.compared(2500);
        await trace.stop();
        const back = await trace.painted();
        const closingReads = trace.visibleAbove(before.barTop - margin);
        trace.log(`${name}, closing`);
        console.info(`[CYLKeyboardTabBar] ${name}: before: ${before.text()}; ${place.text()}`);
        console.info(`[CYLKeyboardTabBar] ${name}: while: ${up.text()}; ${shown.text()}; highest row of the bar ${openingTop}; layout readings with the bar visible above its place: opening ${openingReads.length}, closing ${closingReads.length}`);
        console.info(`[CYLKeyboardTabBar] ${name}: after: ${after.text()}; ${back.text()}; case ${Date.now() - began} ms`);
        const checks = new CYLKeyboardChecks();
        checks.laidOut(before, after);
        checks.check(before.barDrawn && place.barTop > 0, `before: no bar (${before.text()}; ${place.text()})`);
        checks.check(up.keyboardTop > 0, `while: no keyboard (${up.text()})`);
        checks.check(up.barTop === before.barTop, `while: the page was resized, not moved, or the bar moved with it (${before.text()} to ${up.text()})`);
        checks.check(!up.barDrawn && shown.barTop === -1, `while: the bar is still drawn (${up.text()}; ${shown.text()})`);
        checks.check(openingTop === -1 || openingTop >= place.barTop - margin, `opening: the bar was painted at ${openingTop}, above its place ${place.barTop}`);
        checks.check(openingReads.length === 0, `opening: the layout had the bar visible above its place ${before.barTop} (${openingReads.map((read: CYLKeyboardRead) => read.text()).join('; ')})`);
        checks.check(closingReads.length === 0, `closing: the layout had the bar visible above its place ${before.barTop} (${closingReads.map((read: CYLKeyboardRead) => read.text()).join('; ')})`);
        checks.check(after.text() === before.text() && back.sameAs(place), `after: not as before (${before.text()}; ${place.text()} to ${after.text()}; ${back.text()})`);
        expect(checks.text()).assertEqual('all as expected');
      } finally {
        await cylCloseKeyboardPage(ui, trace);
      }
      done();
    });
  });
}
