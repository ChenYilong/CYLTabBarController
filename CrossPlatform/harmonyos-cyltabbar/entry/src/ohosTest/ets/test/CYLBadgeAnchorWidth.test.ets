import { describe, it, expect } from '@ohos/hypium';
import { Driver } from '@kit.TestKit';
import { display } from '@kit.ArkUI';

/** [EN] The x of the center of the first Text showing `content` in the component tree, in px. [CN] 组件树中第一个内容为 `content` 的 Text 的中心 x（px）。 */
function cylTextCenterX(node: Object, content: string): number | undefined {
  const record = node as Record<string, Object>;
  const attrs = (record['$attrs'] ?? record) as Record<string, Object>;
  if (record['$type'] === 'Text' && attrs['content'] === content) {
    const n: number[] = ((record['$rect'] as string).match(/-?[0-9]+(\.[0-9]+)?/g) ?? []).map((value: string) => Number(value));
    return (n[0] + n[2]) / 2;
  }
  for (const child of (record['$children'] ?? []) as Object[]) {
    const found = cylTextCenterX(child, content);
    if (found !== undefined) {
      return found;
    }
  }
  return undefined;
}

function cylBadgeCenterX(): number {
  const uiContext = AppStorage.get<UIContext>('cylTestUIContext') as UIContext;
  return cylTextCenterX(JSON.parse(uiContext.getFilteredInspectorTree(['content'])) as Object, '9') ?? -1;
}

/**
 * [EN] CYLBadgeView follows its anchor's width after it was created: from 60 vp to 1 vp its center moves 59 vp toward the leading edge.
 * [CN] CYLBadgeView 在创建后跟随锚点宽度：从 60 vp 变为 1 vp 时，中心向前缘移动 59 vp。
 */
export default function cylBadgeAnchorWidthTest() {
  describe('CYLBadgeAnchorWidth', () => {
    it('the badge moves when the anchor width changes', 0, async (done: Function) => {
      const driver = Driver.create();
      await driver.delayMs(1500);
      const before = cylBadgeCenterX();
      AppStorage.setOrCreate('cylTestAnchorWidth', 1);
      await driver.delayMs(800);
      const after = cylBadgeCenterX();
      AppStorage.setOrCreate('cylTestAnchorWidth', 60);
      const density = display.getDefaultDisplaySync().densityPixels;
      console.info(`[CYLBadgeAnchorWidth] before ${before} after ${after} density ${density}`);
      expect(before >= 0 && after >= 0).assertTrue();
      expect(Math.abs(before - after - 59 * density) <= 2 * density).assertTrue();
      done();
    });
  });
}
