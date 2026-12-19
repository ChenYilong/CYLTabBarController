import { expect } from '@ohos/hypium';
import { Driver, ON, Rect } from '@kit.TestKit';

/**
 * [EN] The helpers the `ParityBatchN.test` suites share (one copy, so a fix such as the 2000 ms delay is made once). A component that is not on
 *      screen FAILS the test: `cylText` never answers `''` (`Number('')` is 0, so a numeric read could pass without the page), `cylClick` and
 *      `cylBounds` fail too.
 * [CN] `ParityBatchN.test` 各套件共用的辅助函数（只有一份，修改如 2000 ms 延时时只需改一处）。不在屏幕上的组件会使测试失败：`cylText` 不再返回 `''`
 *      （`Number('')` 为 0，数值读取可能在没有页面时通过），`cylClick` 与 `cylBounds` 同样会失败。
 */

/**
 * [EN] Shows the fixture page `url` (a page of the demo content, registered in test_pages.json) in the test ability's window through its router,
 *      unless the page's `probeId` label is already on screen, and returns the UI driver. The demo is not started as a second ability: launching the entry
 *      ability from inside the test run froze the shared process (THREAD_BLOCK_6S, "App died", 2026-12-19).
 * [CN] 通过路由在测试 Ability 的窗口中显示回退页面 `url`（演示内容页，已在 test_pages.json 注册），除非该页的 `probeId` 标签已在屏幕上；返回 UI 驱动。
 *      不把演示作为第二个 Ability 启动：在测试运行中启动 entry Ability 曾使共用的进程卡死（THREAD_BLOCK_6S，“App died”，2026-12-19）。
 */
export async function cylOpenScreen(url: string, probeId: string): Promise<Driver> {
  const driver = Driver.create();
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
 * [EN] The text of the label `id`. The label not being on screen fails the test (and the text then is `<missing id>`, which is no number).
 * [CN] 标签 `id` 的文字。标签不在屏幕上会使测试失败（此时文字为 `<missing id>`，不是数字）。
 */
export async function cylText(driver: Driver, id: string): Promise<string> {
  const component = await driver.findComponent(ON.id(id));
  if (component === null || component === undefined) {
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

/** [EN] Clicks the button `id`; a missing button fails the test. [CN] 点击按钮 `id`；按钮不存在则测试失败。 */
export async function cylClick(driver: Driver, id: string): Promise<void> {
  const component = await driver.findComponent(ON.id(id));
  expect(component !== null && component !== undefined).assertTrue();
  await component.click();
}

/** [EN] The bounds (px) of the component `id`; a missing component fails the test. [CN] 组件 `id` 的边界（px）；组件不存在则测试失败。 */
export async function cylBounds(driver: Driver, id: string): Promise<Rect> {
  const component = await driver.findComponent(ON.id(id));
  expect(component !== null && component !== undefined).assertTrue();
  return await component.getBounds();
}

/** [EN] The number after `name` in a label such as "asked 1, starts 1, ...", -1 when absent. [CN] 形如 “asked 1, starts 1, ...” 的标签中 `name` 后面的数字，不存在时为 -1。 */
export function cylCount(text: string, name: string): number {
  const match = text.match(new RegExp(`${name} (-?[0-9]+)`));
  return match === null ? -1 : Number(match[1]);
}
