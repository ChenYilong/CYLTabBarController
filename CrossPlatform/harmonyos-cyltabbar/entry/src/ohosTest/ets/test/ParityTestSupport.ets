import { expect } from '@ohos/hypium';
import { Component, Driver, ON, Rect } from '@kit.TestKit';
import { CYLSetLocalizationLanguage } from 'cyl-tab-bar-controller';

/**
 * [EN] Puts the app language back after a case that set Arabic. '' follows the system only from the next cold start (`@ohos.i18n`),
 *      so for '' the rest of this run gets a left-to-right language first.
 * [CN] 在设置过阿拉伯语的用例之后恢复应用语言。'' 要到下次冷启动才跟随系统（`@ohos.i18n`），所以恢复 '' 时先为本次运行的其余部分设置从左到右的语言。
 */
export function cylRestoreLanguage(language: string): void {
  if (language.length === 0) {
    CYLSetLocalizationLanguage('en-Latn-US');
  }
  CYLSetLocalizationLanguage(language);
}

/**
 * [EN] The helpers the `ParityBatchN.test` suites share (one copy, so a fix such as the 2000 ms delay is made once). A component that `cylFind` does not find
 *      FAILS the test: `cylText` never answers `''` for it (`Number('')` is 0, so a numeric read could pass without the page), and `cylClick` and
 *      `cylBounds` fail on it too.
 * [CN] `ParityBatchN.test` 各套件共用的辅助函数（只有一份，修改如 2000 ms 延时时只需改一处）。`cylFind` 找不到的组件会使测试失败：对它 `cylText` 不会返回 `''`
 *      （`Number('')` 为 0，数值读取可能在没有页面时通过），`cylClick` 与 `cylBounds` 对它同样会失败。
 */

// [EN] Speed (px/s) of the swipes of the scroll search: a search swipe covers half the display height at that speed. The time budget in `cylFind` ends a search that takes too long.
// [CN] 滚动查找中滑动的速度（px/s）：查找滑动以该速度滑过半个屏幕高度。`cylFind` 中的时间预算会结束耗时过长的查找。
const CYL_SCROLL_SEARCH_SPEED: number = 1800;

// [EN] The time (ms) after the case started (`cylOpenScreen` records the start) after which `cylFind` starts no further swipe; a case may run 15 s. [CN] 用例开始（由 `cylOpenScreen` 记录）后超过多少毫秒，`cylFind` 就不开始新的滑动；一个用例最长运行 15 秒。
const CYL_CASE_BUDGET_MS: number = 12000;

// [EN] The time (ms) after the case started after which the helpers make no further driver call for it: they throw, so the case ends before the 15 s
//      limit, with no driver call left running into the next case. [CN] 用例开始后超过多少毫秒，辅助函数不再为它发起驱动调用而是抛出异常，使用例在 15 秒
//      限制之前结束，不会有驱动调用延续到下一个用例。
const CYL_CASE_LIMIT_MS: number = 13000;

// [EN] The time each driver `cylOpenScreen` handed out must stop at. Kept per driver, because a case that hypium has already given up keeps its own driver,
//      while the next case sets a new start time. [CN] `cylOpenScreen` 交出的每个驱动必须停止的时间。按驱动保存，因为已被 hypium 放弃的用例仍持有自己的驱动，而下一个用例会设置新的开始时间。
const cylDeadlines: Map<Driver, number> = new Map<Driver, number>();

/** [EN] Throws when the case of `driver` has run out of time. [CN] `driver` 的用例超时后抛出异常。 */
function cylCheckCaseTime(driver: Driver): void {
  const deadline = cylDeadlines.get(driver);
  if (deadline !== undefined && Date.now() > deadline) {
    throw new Error(`case budget exceeded: more than ${CYL_CASE_LIMIT_MS} ms after the case started, no further driver call`);
  }
}

// [EN] When the current case started, in ms (`Date.now()`), set by `cylOpenScreen`. [CN] 当前用例开始的时间（毫秒，`Date.now()`），由 `cylOpenScreen` 设置。
let cylCaseStart: number = Date.now();

/**
 * [EN] The component `id`, or undefined. The driver only sees what is on screen, so when it is not found the page is scrolled down (up to 8
 *      swipes at the right edge, away from the controls), then back up (up to 16), until it is. The page keeps the scroll position it ends on.
 *      The search starts no further swipe once more than 12 s have passed after the case started (`cylOpenScreen`) and returns undefined when the component has not been found by then, so `cylText` fails with its
 *      "<id> missing" message, and `cylClick` and `cylBounds` fail on their check that the component exists, instead of the case hitting the 15 s limit with a swipe still running (a running driver call makes every later case fail with "uitest-api dose not allow calling concurrently").
 * [CN] 组件 `id`，找不到时为 undefined。驱动只能看到屏幕上的内容，所以找不到时先向下滚动页面（在右边缘最多滑动 8 次，避开控件），再向上滚动（最多 16 次），直到找到。页面停在最后的滚动位置。
 *      用例开始（`cylOpenScreen`）后超过 12 秒时，查找不会开始新的滑动，此时仍未找到组件则返回 undefined，于是 `cylText` 以其“<id> missing”信息失败，`cylClick` 与 `cylBounds` 在其“组件存在”的检查上失败，而不是用例在滑动仍在进行时撞上 15 秒限制（仍在运行的驱动调用会使之后的每个用例都以 “uitest-api dose not allow calling concurrently” 失败）。
 */
export async function cylFind(driver: Driver, id: string): Promise<Component | undefined> {
  try {
    cylCheckCaseTime(driver);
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
  } catch (error) {
    console.error(`[ParityTestSupport] cylFind ${id} threw: ${error}`);
    throw error as Error;
  }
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
 * [EN] `params` are the router parameters of the page. Shows the fixture page `url` (a page of the ohosTest module that wraps the demo content of the entry module, registered in test_pages.json) in the test ability's window through its router (`replaceUrl`: the page takes the place of the page on screen, so the pages of earlier cases do not stay on the router stack),
 *      unless the page's `probeId` label is already on screen, and returns the UI driver. The demo is not started as a second ability: launching the entry
 *      ability from inside the test run blocks the shared process (THREAD_BLOCK_6S, "App died").
 * [CN] `params` 是页面的路由参数。通过路由在测试 Ability 的窗口中显示夹具页面 `url`（ohosTest 模块中包装 entry 模块演示内容的页面，已在 test_pages.json 注册；用 `replaceUrl`：该页取代屏幕上的页面，所以之前用例的页面不会留在路由栈中），除非该页的 `probeId` 标签已在屏幕上；返回 UI 驱动。
 *      不把演示作为第二个 Ability 启动：在测试运行中启动 entry Ability 会使共用的进程卡死（THREAD_BLOCK_6S，“App died”）。
 */
export async function cylOpenScreen(url: string, probeId: string, params?: Record<string, string>): Promise<Driver> {
  try {
    cylCaseStart = Date.now();
    const driver = Driver.create();
    cylDeadlines.set(driver, cylCaseStart + CYL_CASE_LIMIT_MS);
    // [EN] No scrolling here: the probe label is looked up without a scroll search, so a probe that has scrolled off screen counts as not on screen. [CN] 这里不滚动：探测标签不经滚动查找直接查找，所以已滚出屏幕的探测标签视为不在屏幕上。
    const probe = await driver.findComponent(ON.id(probeId));
    if (probe === null || probe === undefined) {
      const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
      expect(uiContext !== undefined).assertTrue();
      // [EN] Logged so the device log shows which case loads the page again, and why. [CN] 记入日志，使设备日志显示哪个用例重新加载了页面，以及原因。
      console.info(`[ParityTestSupport] cylOpenScreen loads ${url} again: probe ${probeId} is not on screen`);
      await uiContext!.getRouter().replaceUrl({ url: url, params: params });
      await driver.delayMs(2000);
    }
    return driver;
  } catch (error) {
    console.error(`[ParityTestSupport] cylOpenScreen ${url} threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] Continues on the page that the case before it left: sets the case start and deadline as `cylOpenScreen` does, then checks that the probe label `probeId` is on screen, without a scroll search and without loading the page. A probe that is not on screen fails the case at once with that reason: a page load would drop the probe item that the case before showed, and a scroll search would use up the case budget.
 * [CN] 在前一个用例留下的页面上继续：与 `cylOpenScreen` 一样设置用例的开始时间与截止时间，然后检查探测标签 `probeId` 在屏幕上，不经滚动查找，也不加载页面。探测标签不在屏幕上时用例立即以该原因失败：加载页面会丢掉前一个用例显示的探测条目，滚动查找则会耗尽用例预算。
 */
export async function cylContinueScreen(probeId: string): Promise<Driver> {
  try {
    cylCaseStart = Date.now();
    const driver = Driver.create();
    cylDeadlines.set(driver, cylCaseStart + CYL_CASE_LIMIT_MS);
    const probe = await driver.findComponent(ON.id(probeId));
    const present = probe !== null && probe !== undefined;
    console.info(`[ParityTestSupport] cylContinueScreen ${probeId}: ${present ? 'on screen' : 'not on screen'} at the case start`);
    cylExpect(`the probe ${probeId} is on screen at the start of this case`, present,
      'not on screen: the page of the case before is gone, and this case does not load it again');
    return driver;
  } catch (error) {
    console.error(`[ParityTestSupport] cylContinueScreen ${probeId} threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] The text of the label `id`. A label that `cylFind` does not find fails the test: a failed `expect` throws in hypium, so the `return` of `<missing id>` after it is never reached and only satisfies the return type.
 * [CN] 标签 `id` 的文字。`cylFind` 找不到的标签会使测试失败：hypium 中失败的 `expect` 会抛出异常，所以其后返回 `<missing id>` 的 `return` 不会被执行，只是满足返回类型。
 */
export async function cylText(driver: Driver, id: string): Promise<string> {
  try {
    const component = await cylFind(driver, id);
    if (component === undefined) {
      console.error(`[ParityTestSupport] the label ${id} is not on screen`);
      expect(`${id} on screen`).assertEqual(`${id} missing`);
      return `<missing ${id}>`;
    }
    return await component.getText();
  } catch (error) {
    console.error(`[ParityTestSupport] cylText ${id} threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] Reads the label `id`, and again after each 200 ms sleep, until it says `expected` or the sleeps add up to `timeoutMs` (rounded up to whole 200 ms; the reads take extra time), and returns the last text (the caller asserts it).
 * [CN] 读取标签 `id`，并在每次 200 ms 等待之后再读一次，直到其文字为 `expected`，或等待累计达到 `timeoutMs`（向上取整为完整的 200 ms；读取另外耗时），返回最后一次的文字（由调用者断言）。
 */
export async function cylWaitText(driver: Driver, id: string, expected: string, timeoutMs: number): Promise<string> {
  try {
    let text = await cylText(driver, id);
    for (let waited = 0; text !== expected && waited < timeoutMs; waited += 200) {
      await driver.delayMs(200);
      text = await cylText(driver, id);
    }
    return text;
  } catch (error) {
    console.error(`[ParityTestSupport] cylWaitText ${id} threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] Reads the numeric label `id` every 150 ms in a loop of about `timeoutMs` (whole 150 ms sleeps, rounded up, so the wall time is longer by the reads) and returns the first finite value that differs from `first`, or the last value read when none does (`first` when no read was made); a non-finite read is not a move.
 *      Reading in a loop catches a moving value more likely than two reads a fixed time apart, which can land on the same phase.
 * [CN] 每 150 ms 读取一次数值标签 `id`，循环约 `timeoutMs`（由完整的 150 ms 等待组成，向上取整，所以实际耗时因读取而更长），返回第一个与 `first` 不同的有限值；没有这样的值时返回最后读到的值（没有读取时为 `first`）；非有限值不算变化。
 *      循环读取比间隔固定时间的两次读取更容易捕捉到变化的值，后者可能落在同一相位。
 */
export async function cylReadMoved(driver: Driver, id: string, first: number, timeoutMs: number): Promise<number> {
  try {
    let value = first;
    for (let waited = 0; waited < timeoutMs; waited += 150) {
      await driver.delayMs(150);
      value = Number(await cylText(driver, id));
      if (Number.isFinite(value) && value !== first) {
        break;
      }
    }
    return value;
  } catch (error) {
    console.error(`[ParityTestSupport] cylReadMoved ${id} threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] Clicks the component `id`; a missing component fails the test. [CN] 点击组件 `id`；组件不存在则测试失败。 */
export async function cylClick(driver: Driver, id: string): Promise<void> {
  try {
    const component = await cylFind(driver, id);
    expect(component !== undefined).assertTrue();
    await component!.click();
  } catch (error) {
    console.error(`[ParityTestSupport] cylClick ${id} threw: ${error}`);
    throw error as Error;
  }
}

/** [EN] The bounds (px) of the component `id`; a missing component fails the test. [CN] 组件 `id` 的边界（px）；组件不存在则测试失败。 */
export async function cylBounds(driver: Driver, id: string): Promise<Rect> {
  try {
    const component = await cylFind(driver, id);
    expect(component !== undefined).assertTrue();
    return await component!.getBounds();
  } catch (error) {
    console.error(`[ParityTestSupport] cylBounds ${id} threw: ${error}`);
    throw error as Error;
  }
}

/**
 * [EN] The number after `name` in a label such as "asked 1, starts 1, ...". A text without the field FAILS the test with a message that names the field and shows the text: the failed `cylExpect` throws in hypium, so the `return Number.NaN` after it is never reached and only satisfies the return type.
 * [CN] 形如 “asked 1, starts 1, ...” 的标签中 `name` 后面的数字。文字中没有该字段会使测试失败，失败信息写出字段名并显示该文字：hypium 中失败的 `cylExpect` 会抛出异常，所以其后的 `return Number.NaN` 不会被执行，只是满足返回类型。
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
  try {
    await cylBounds(driver, id);
    await driver.delayMs(700);
    return await cylBounds(driver, id);
  } catch (error) {
    console.error(`[ParityTestSupport] cylSettledBounds ${id} threw: ${error}`);
    throw error as Error;
  }
}
