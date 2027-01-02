import { describe, it, expect } from '@ohos/hypium';
import { Driver } from '@kit.TestKit';
import { display } from '@kit.ArkUI';
import { cylRedOnScreen } from './ParityBatch3.test';
import { cylBounds } from './ParityTestSupport';

/** [EN] A `$rect` of the component tree, in px. [CN] 组件树中的 `$rect`（px）。 */
interface CYLTestRect {
  left: number;
  top: number;
  right: number;
  bottom: number;
}

/** [EN] `"[l, t],[r, b]"` as a rect. [CN] 将 `"[l, t],[r, b]"` 解析为矩形。 */
function cylRect(text: string): CYLTestRect {
  const n: number[] = (text.match(/-?[0-9]+(\.[0-9]+)?/g) ?? []).map((value: string) => Number(value));
  return { left: n[0], top: n[1], right: n[2], bottom: n[3] };
}

/** [EN] The rect of the first node of `tree` (JSON of getFilteredInspectorTree) that is a Text showing `content`. [CN] `tree` 中第一个内容为 `content` 的 Text 节点的矩形。 */
function cylTextRect(node: Object, content: string): CYLTestRect | undefined {
  const record = node as Record<string, Object>;
  const attrs = (record['$attrs'] ?? record) as Record<string, Object>;
  if (record['$type'] === 'Text' && attrs['content'] === content) {
    return cylRect(record['$rect'] as string);
  }
  const children = (record['$children'] ?? []) as Object[];
  for (const child of children) {
    const found = cylTextRect(child, content);
    if (found !== undefined) {
      return found;
    }
  }
  return undefined;
}

/**
 * [EN] A title-only CYLAnimatedItemView shows its badge, centred 2 vp right of the title's top right corner, as on iOS and Android. The item is
 *      one accessibility node, so the title and badge texts are read from the component tree, not found by the UI driver. Tolerance 2 vp.
 * [CN] 只有标题的 CYLAnimatedItemView 显示角标，其中心位于标题右上角右侧 2 vp 处，与 iOS、Android 相同。整个条目是一个无障碍节点，因此标题与
 *      角标文字从组件树读取，而不是用 UI 驱动查找。容差 2 vp。
 */
export default function cylAnimatedItemBadgeAnchorTest() {
  describe('CYLAnimatedItemBadgeAnchor', () => {
    it('with no icon the badge sits on the title top right corner', 0, async (done: Function) => {
      await Driver.create().delayMs(1500);
      const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
      expect(uiContext !== undefined).assertTrue();
      const json = uiContext!.getFilteredInspectorTree(['content']);
      const tree = JSON.parse(json) as Object;
      const title = cylTextRect(tree, 'Inbox');
      const badge = cylTextRect(tree, '7');
      if (title === undefined || badge === undefined) {
        console.info(`[CYLAnimatedItemBadgeAnchor] tree ${json.substring(0, 3000)}`);
      }
      expect(title !== undefined).assertTrue();
      expect(badge !== undefined).assertTrue();
      const density = display.getDefaultDisplaySync().densityPixels;
      const dx = (badge!.left + badge!.right) / 2 - (title!.right + 2 * density);
      const dy = (badge!.top + badge!.bottom) / 2 - title!.top;
      console.info(`[CYLAnimatedItemBadgeAnchor] title ${JSON.stringify(title)} badge ${JSON.stringify(badge)} dx ${dx} dy ${dy} density ${density}`);
      expect(Math.abs(dx) <= 2 * density).assertTrue();
      expect(Math.abs(dy) <= 2 * density).assertTrue();
      done();
    });
    // [EN] Layout rects once reported the right corner while the badge was drawn at the left, so the drawn pixels are checked too.
    // [CN] 布局矩形曾报告角标在右上角，而画面上它在左侧，因此同时检查实际绘制的像素。
    it('with no icon the badge is drawn on the trailing half of the title', 0, async (done: Function) => {
      const driver = Driver.create();
      await driver.delayMs(500);
      const box = await cylBounds(driver, 'cyl-test-title-badge-box');
      const red = await cylRedOnScreen(driver, box);
      console.info(`[CYLAnimatedItemBadgeAnchor] pixels red ${red.left}..${red.right} of box ${box.left}..${box.right}`);
      expect(red.right >= 0).assertTrue();
      expect((red.left + red.right) / 2 > (box.left + box.right) / 2).assertTrue();
      done();
    });
  });
}
