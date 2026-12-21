import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';

/**
 * [EN] The first measure of a big tag list must not block the main thread (PR 894, pin 3d09f5c7): the fixture page builds the entry's DemoTagLists over
 *      360 tags in the test ability's window (as ParityBatch2.test does; the entry ability is not started). The router call and the UI driver
 *      answer on the same main thread, so a blocked measure shows as elapsed time (or as a dead process). The case fails when the page takes 8 s or more
 *      (the runner's own limit is 15 s), and also when the list is not really there: the list node must have a height above 0 and the first tag,
 *      CYLTagListItem-0-0, must be in the layout (an empty or zero-height list would not pass).
 * [CN] 大型 TagList 的首次测量不得阻塞主线程（PR 894，pin 3d09f5c7）：测试页面在测试 Ability 的窗口中用 entry 的 DemoTagLists 构建 360 个 Tag（与
 *      ParityBatch2.test 相同，不启动 entry Ability）。路由调用与 UI 驱动在同一主线程上应答，测量被阻塞时表现为耗时（或进程死亡）。页面耗时达到 8 秒即失败
 *      （运行器自身限制为 15 秒）；列表必须真实存在：列表节点高度大于 0，且第一个 Tag CYLTagListItem-0-0 必须在布局中（空列表或零高度列表不会通过）。
 */
export default function cylTagListFirstMeasureTest() {
  describe('CYLTagListFirstMeasure', () => {
    it('lays out a 360-tag list within 8 s, with a list of height above 0 and its first tag', 0, async (done: Function) => {
      const uiContext = AppStorage.get<UIContext>('cylTestUIContext');
      expect(uiContext !== undefined).assertTrue();
      const start = Date.now();
      await uiContext!.getRouter().pushUrl({ url: 'testability/pages/TagListFixture' });
      const driver = Driver.create();
      await driver.delayMs(1000);
      const list = await driver.findComponent(ON.id('cyl-test-taglist'));
      const firstTag = await driver.findComponent(ON.id('CYLTagListItem-0-0'));
      const elapsed = Date.now() - start;
      const listFound = list !== null && list !== undefined;
      let heightPx = 0;
      if (listFound) {
        const bounds = await list.getBounds();
        heightPx = bounds.bottom - bounds.top;
      }
      console.info(`[CYLTagListFirstMeasure] list found: ${listFound}, height ${heightPx} px, first tag found: ${firstTag !== null && firstTag !== undefined}, elapsed ${elapsed} ms`);
      expect(listFound).assertTrue();
      expect(heightPx > 0).assertTrue();
      expect(firstTag !== null && firstTag !== undefined).assertTrue();
      expect(elapsed < 8000).assertTrue();
      done();
    });
  });
}
