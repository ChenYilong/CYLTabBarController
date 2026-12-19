import { expect } from '@ohos/hypium';
import { Component, Driver, ON, Rect } from '@kit.TestKit';

/**
 * [EN] The helpers the `ParityBatchN.test` suites share (one copy, so a fix such as the 2000 ms delay is made once). A component that is not on
 *      screen FAILS the test: `cylText` never answers `''` (`Number('')` is 0, so a numeric read could pass without the page), `cylClick` and
 *      `cylBounds` fail too.
 * [CN] `ParityBatchN.test` 各套件共用的辅助函数（只有一份，修改如 2000 ms 延时时只需改一处）。不在屏幕上的组件会使测试失败：`cylText` 从不返回 `''`
 *      （`Number('')` 为 0，数值读取可能在没有页面时通过），`cylClick` 与 `cylBounds` 同样会失败。
 */

// [EN] Speed (px/s) of the swipes of the scroll search: a search swipe covers half the display height at that speed. The time budget in `cylFind` ends a search that takes too long.
// [CN] 滚动查找中滑动的速度（px/s）：查找滑动以该速度滑过半个屏幕高度。`cylFind` 中的时间预算会结束耗时过长的查找。
const CYL_SCROLL_SEARCH_SPEED: number = 1800;

// [EN] The time (ms) after the case started (`cylOpenScreen` records the start) after which `cylFind` starts no further swipe; a case may run 15 s. [CN] 用例开始（由 `cylOpenScreen` 记录）后超过多少毫秒，`cylFind` 就不开始新的滑动；一个用例最长运行 15 秒。
const CYL_CASE_BUDGET_MS: number = 12000;

// [EN] When the current case started, in ms (`Date.now()`), set by `cylOpenScreen`. [CN] 当前用例开始的时间（毫秒，`Date.now()`），由 `cylOpenScreen` 设置。
let cylCaseStart: number = Date.now();

/**
 * [EN] The component `id`, or undefined. The driver only sees what is on screen, so when it is not found the page is scrolled down (up to 8
 *      swipes at the right edge, away from the controls), then back up (up to 16), until it is. The page keeps the scroll position it ends on.
 *      The search stops and returns undefined once more than 12 s have passed after the case started (`cylOpenScreen`), so `cylText` fails with its
 *      "<id> missing" message, and `cylClick` and `cylBounds` fail on their check that the component exists, instead of the case hitting the 15 s limit with a swipe still running (a running driver call makes every later case fail with "uitest-api dose not allow calling concurrently").
 * [CN] 组件 `id`，找不到时为 undefined。驱动只能看到屏幕上的内容，所以找不到时先向下滚动页面（在右边缘最多滑动 8 次，避开控件），再向上滚动（最多 16 次），直到找到。页面停在最后的滚动位置。
 *      用例开始（`cylOpenScreen`）后超过 12 秒时，查找停止并返回 undefined，于是 `cylText` 以其“<id> missing”信息失败，`cylClick` 与 `cylBounds` 在其“组件存在”的检查上失败，而不是用例在滑动仍在进行时撞上 15 秒限制（仍在运行的驱动调用会使之后的每个用例都以 “uitest-api dose not allow calling concurrently” 失败）。
 */
export async function cylFind(driver: Driver, id: string): Promise<Component | undefined> {
  let component = await driver.findComponent(ON.id(id));
  if (component !== null && component !== undefined) {
    return component;
  }
  const size = await driver.getDisplaySize();
  const x = Math.round(size.x * 0.97);
  const low = Math.round(size.y * 0.75);
  const high = Math.round(size.y * 0.25);
  for (let i = 0; i < 24; i++) {
    if (Date.now() - cylCaseStart > CYL_CASE_BUDGET_MS) {
      return undefined;
    }
    if (i < 8) {
      await driver.swipe(x, low, x, high, CYL_SCROLL_SEARCH_SPEED);
    } else {
      await driver.swipe(x, high, x, low, CYL_SCROLL_SEARCH_SPEED);
    }
    component = await driver.findComponent(ON.id(id));
    if (component !== null && component !== undefined) {
      return component;
    }
  }
  return undefined;
}

/** [EN] Fails with the numbers when `actual` is not within `tolerance` of `expected`. [CN] `actual` 与 `expected` 相差超过 `tolerance` 时失败，并给出数值。 */
export function cylExpectNear(what: string, actual: number, expected: number, tolerance: number): void {
  expect(Math.abs(actual - expected) <= tolerance ? 'ok' : `${what}: ${actual} is not ${expected} +- ${tolerance}`).assertEqual('ok');
}

/** [EN] Fails with `what` and `detail` when `condition` is false. [CN] `condition` 为 false 时失败，并给出 `what` 与 `detail`。 */
export function cylExpect(what: string, condition: boolean, detail: string): void {
  expect(condition ? 'ok' : `${what}: ${detail}`).assertEqual('ok');
}

/**
 * [EN] Shows the fixture page `url` (a page of the ohosTest module that wraps the demo content of the entry module, registered in test_pages.json) in the test ability's window through its router,
 *      unless the page's `probeId` label is already on screen, and returns the UI driver. The demo is not started as a second ability: launching the entry
 *      ability from inside the test run blocks the shared process (THREAD_BLOCK_6S, "App died").
 * [CN] 通过路由在测试 Ability 的窗口中显示夹具页面 `url`（ohosTest 模块中包装 entry 模块演示内容的页面，已在 test_pages.json 注册），除非该页的 `probeId` 标签已在屏幕上；返回 UI 驱动。
 *      不把演示作为第二个 Ability 启动：在测试运行中启动 entry Ability 会使共用的进程卡死（THREAD_BLOCK_6S，“App died”）。
 */
export async function cylOpenScreen(url: string, probeId: string): Promise<Driver> {
  cylCaseStart = Date.now();
  const driver = Driver.create();
  // [EN] No scrolling here: the probe label is looked up without a scroll search, so a probe that has scrolled off screen counts as not on screen. [CN] 这里不滚动：探测标签不经滚动查找直接查找，所以已滚出屏幕的探测标签视为不在屏幕上。
  const probe = await driver.findComponent(ON.id(probeId));
  if (probe === null || probe === undefined) {
    const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
    expect(uiContext !== undefined).assertTrue();
    await uiContext!.getRouter().pushUrl({ url: url });
    await driver.delayMs(2000);
  }
  return driver;
}

/**
 * [EN] The text of the label `id`. The label not being on screen fails the test; the value `<missing id>` that is returned after the failing `expect` only satisfies the return type, and the test does not depend on it.
 * [CN] 标签 `id` 的文字。标签不在屏幕上会使测试失败；失败的 `expect` 之后返回的 `<missing id>` 只是满足返回类型，测试不依赖它。
 */
export async function cylText(driver: Driver, id: string): Promise<string> {
  const component = await cylFind(driver, id);
  if (component === undefined) {
    console.error(`[ParityTestSupport] the label ${id} is not on screen`);
    expect(`${id} on screen`).assertEqual(`${id} missing`);
    return `<missing ${id}>`;
  }
  return await component.getText();
}

/**
 * [EN] Reads the label `id` every 200 ms until it says `expected` or `timeoutMs` has passed, and returns the last text (the caller asserts it).
 * [CN] 每 200 ms 读取一次标签 `id`，直到其文字为 `expected` 或超过 `timeoutMs`，返回最后一次的文字（由调用者断言）。
 */
export async function cylWaitText(driver: Driver, id: string, expected: string, timeoutMs: number): Promise<string> {
  let text = await cylText(driver, id);
  for (let waited = 0; text !== expected && waited < timeoutMs; waited += 200) {
    await driver.delayMs(200);
    text = await cylText(driver, id);
  }
  return text;
}

/**
 * [EN] Reads the numeric label `id` every 150 ms in a loop of about `timeoutMs` (whole 150 ms sleeps, rounded up, so the wall time is longer by the reads) and returns the first finite value that differs from `first` (or the last value read when none does; a non-finite read is not a move):
 *      a moving value is read as moving whatever the loop length and the driver's latency are, where two reads a fixed time apart can land on the same phase.
 * [CN] 每 150 ms 读取一次数值标签 `id`，循环约 `timeoutMs`（由完整的 150 ms 等待组成，向上取整，所以实际耗时因读取而更长），返回第一个与 `first` 不同的有限值（都相同时返回最后读到的值；非有限值不算变化）：无论循环长度与驱动延迟如何，变化的值都会被读作变化；而间隔固定时间的两次读取可能落在同一相位。
 */
export async function cylReadMoved(driver: Driver, id: string, first: number, timeoutMs: number): Promise<number> {
  let value = first;
  for (let waited = 0; waited < timeoutMs; waited += 150) {
    await driver.delayMs(150);
    value = Number(await cylText(driver, id));
    if (Number.isFinite(value) && value !== first) {
      break;
    }
  }
  return value;
}

/** [EN] Clicks the button `id`; a missing button fails the test. [CN] 点击按钮 `id`；按钮不存在则测试失败。 */
export async function cylClick(driver: Driver, id: string): Promise<void> {
  const component = await cylFind(driver, id);
  expect(component !== undefined).assertTrue();
  await component!.click();
}

/** [EN] The bounds (px) of the component `id`; a missing component fails the test. [CN] 组件 `id` 的边界（px）；组件不存在则测试失败。 */
export async function cylBounds(driver: Driver, id: string): Promise<Rect> {
  const component = await cylFind(driver, id);
  expect(component !== undefined).assertTrue();
  return await component!.getBounds();
}

/**
 * [EN] The number after `name` in a label such as "asked 1, starts 1, ...". A text without the field FAILS the test with a message that names the field and shows the text; the `Number.NaN` that is returned after the failing `cylExpect`
 *      only satisfies the return type, and the test does not depend on it.
 * [CN] 形如 “asked 1, starts 1, ...” 的标签中 `name` 后面的数字。文字中没有该字段会使测试失败，失败信息写出字段名并显示该文字；失败的 `cylExpect` 之后返回的 `Number.NaN` 只是满足返回类型，测试不依赖它。
 */
export function cylCount(text: string, name: string): number {
  const match = text.match(new RegExp(`${name} (-?[0-9]+)`));
  if (match === null) {
    cylExpect(`the label has the field '${name}'`, false, `no "${name} <number>" in "${text}"`);
    return Number.NaN;
  }
  return Number(match[1]);
}

/**
 * [EN] The bounds (px) of the component `id`: reads the bounds, waits 700 ms and reads them again; returns the second read. [CN] 组件 `id` 的边界（px）：读取边界，等待 700 ms，再读一次；返回第二次读取的结果。
 */
export async function cylSettledBounds(driver: Driver, id: string): Promise<Rect> {
  await cylBounds(driver, id);
  await driver.delayMs(700);
  return await cylBounds(driver, id);
}
