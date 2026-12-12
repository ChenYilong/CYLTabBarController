import { describe, it, expect } from '@ohos/hypium';
import { Driver } from '@kit.TestKit';
import { display } from '@kit.ArkUI';

/** [EN] A `$rect` of the component tree, in px. [CN] 组件树中的 `$rect`（px）。 */
interface CYLPlusTestRect {
  left: number;
  top: number;
  right: number;
  bottom: number;
}

/** [EN] The rect of the first Text of `node` showing `content`. [CN] `node` 中第一个内容为 `content` 的 Text 节点的矩形。 */
function cylPlusTextRect(node: Object, content: string): CYLPlusTestRect | undefined {
  const record = node as Record<string, Object>;
  const attrs = (record['$attrs'] ?? record) as Record<string, Object>;
  if (record['$type'] === 'Text' && attrs['content'] === content) {
    const n: number[] = ((record['$rect'] as string).match(/-?[0-9]+(\.[0-9]+)?/g) ?? []).map((value: string) => Number(value));
    return { left: n[0], top: n[1], right: n[2], bottom: n[3] };
  }
  for (const child of (record['$children'] ?? []) as Object[]) {
    const found = cylPlusTextRect(child, content);
    if (found !== undefined) {
      return found;
    }
  }
  return undefined;
}

function cylPlusTree(uiContext: UIContext): Object {
  return JSON.parse(uiContext.getFilteredInspectorTree(['content'])) as Object;
}

/**
 * [EN] CYLTabBarController on a 200 vp wide test bar: a title-only plus button draws its badge centred 2 vp right of its title's top right corner
 *      (checked on the drawn pixels, tolerance 3 vp), and a tab title too long for its slot stays on one line (tolerance 2 vp).
 * [CN] 在 200 vp 宽的测试 TabBar 上：只有标题的加号按钮把角标画在标题右上角右侧 2 vp 处（按实际像素检查，容差 3 vp）；超出槽位宽度的
 *      Tab 标题保持单行（容差 2 vp）。
 */
export default function cylPlusButtonTitleBadgeAnchorTest() {
  describe('CYLPlusButtonTitleBadgeAnchor', () => {
    it('a title-only plus button draws its badge on the title top right corner', 0, async (done: Function) => {
      await Driver.create().delayMs(1500);
      const uiContext = AppStorage.get<UIContext>('cylTestUIContext')!;
      const tree = cylPlusTree(uiContext);
      const title = cylPlusTextRect(tree, 'Publish');
      expect(title !== undefined).assertTrue();
      const bar = uiContext.getComponentUtils().getRectangleById('cyl-test-plus-bar');
      const snapshot = await uiContext.getComponentSnapshot().get('cyl-test-plus-bar');
      const size = (await snapshot.getImageInfo()).size;
      const buffer = new ArrayBuffer(snapshot.getPixelBytesNumber());
      await snapshot.readPixelsToBuffer(buffer);
      const bytes = new Uint8Array(buffer);
      const rowBytes = bytes.length / size.height;
      let left = size.width;
      let right = -1;
      let top = size.height;
      let bottom = -1;
      for (let y = 0; y < size.height; y++) {
        for (let x = 0; x < size.width; x++) {
          const at = y * rowBytes + x * 4;
          // [EN] The badge's red, in either byte order (RGBA or BGRA). [CN] 角标红色，两种字节顺序均可。
          if (bytes[at + 1] < 40 && Math.max(bytes[at], bytes[at + 2]) > 230 && Math.min(bytes[at], bytes[at + 2]) < 40) {
            left = Math.min(left, x);
            right = Math.max(right, x);
            top = Math.min(top, y);
            bottom = Math.max(bottom, y);
          }
        }
      }
      const density = display.getDefaultDisplaySync().densityPixels;
      const dx = bar.windowOffset.x + (left + right) / 2 - (title!.right + 2 * density);
      const dy = bar.windowOffset.y + (top + bottom) / 2 - title!.top;
      console.info(`[CYLAnimatedItemBadgeAnchor] plus red ${left}..${right} x ${top}..${bottom} title ${JSON.stringify(title)} bar ${JSON.stringify(bar.windowOffset)} dx ${dx} dy ${dy}`);
      expect(right >= 0).assertTrue();
      expect(Math.abs(dx) <= 3 * density).assertTrue();
      expect(Math.abs(dy) <= 3 * density).assertTrue();
      done();
    });
    it('a tab title too long for its slot stays on one line', 0, async (done: Function) => {
      await Driver.create().delayMs(500);
      const tree = cylPlusTree(AppStorage.get<UIContext>('cylTestUIContext')!);
      const short = cylPlusTextRect(tree, 'Home');
      const long = cylPlusTextRect(tree, '收藏夹与历史浏览记录');
      expect(short !== undefined && long !== undefined).assertTrue();
      console.info(`[CYLAnimatedItemBadgeAnchor] title heights short ${short!.bottom - short!.top} long ${long!.bottom - long!.top}`);
      expect(Math.abs((long!.bottom - long!.top) - (short!.bottom - short!.top)) <= 2 * display.getDefaultDisplaySync().densityPixels).assertTrue();
      done();
    });
  });
}
