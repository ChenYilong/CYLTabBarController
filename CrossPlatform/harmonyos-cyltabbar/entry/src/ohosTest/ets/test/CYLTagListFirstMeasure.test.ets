import { describe, it, expect } from '@ohos/hypium';
import { Driver, ON } from '@kit.TestKit';

/**
 * [EN] The first measure of a big tag list must not block the main thread (PR 894, pin 3d09f5c7): the fixture page builds the entry's DemoTagLists over
 *      360 tags in the test ability's window (as ParityBatch2.test does; the entry ability is not started). The router call and the UI driver
 *      answer on the same main thread, so a blocked measure shows as elapsed time (or as a dead process). The case fails at 8 s or more of timed span,
 *      which includes the case's own 1 s wait and two lookups, so the page itself has less than 7 s (the runner's own limit is 15 s). With the old pin the
 *      system killed the app (THREAD_BLOCK_6S, main thread in libmeasure) before this limit could fail the case. The limit failed once, at 9650 ms in Windows run A on 12818ec9a (attempt 2; the host load was measured only in attempt 3, 54.6 %, and in the cold starts, 60.8 %, not in attempts 1 and 2); the cause is not found. Run B there took 2971 ms; runs I and D on cf3713ebc passed with 2743 and 3433 ms (PR 893 comment 7974532861). It also fails when the list is not really there: the list node must have a height above 0 and the first tag,
 *      CYLTagListItem-0-0, must be in the layout (an empty or zero-height list would not pass). The first tag of the last section, CYLTagListItem-11-0,
 *      must be in the component tree too, so a partly built list would not pass either; it is below the screen, where the UI driver does not look, so it is
 *      read from the tree after the timed span.
 * [CN] 大型 TagList 的首次测量不得阻塞主线程（PR 894，pin 3d09f5c7）：测试页面在测试 Ability 的窗口中用 entry 的 DemoTagLists 构建 360 个 Tag（与
 *      ParityBatch2.test 相同，不启动 entry Ability）。路由调用与 UI 驱动在同一主线程上应答，测量被阻塞时表现为耗时（或进程死亡）。计时区间达到 8 秒即失败，
 *      其中包含用例自身的 1 秒等待和两次查找，所以页面本身不足 7 秒（运行器自身限制为 15 秒）。使用旧 pin 时，系统在该时限能让用例失败之前就杀掉了应用
 *      （THREAD_BLOCK_6S，主线程在 libmeasure 中）；该时限失败过一次：Windows 在 12818ec9a 上的运行 A（第 2 次尝试；主机负载只在第 3 次尝试（54.6 %）与冷启动（60.8 %）中测过，第 1、2 次尝试没有数据）为 9650 ms，原因未找到。该处运行 B 为 2971 ms；cf3713ebc 上的运行 I 与 D 通过，为 2743 与 3433 ms（PR 893 评论 7974532861）。列表必须真实存在：列表节点高度大于 0，且第一个 Tag CYLTagListItem-0-0 必须在布局中（空列表或零高度列表不会通过）。最后一个分组的第一个 Tag CYLTagListItem-11-0 也必须在组件树中，所以只构建了一部分的列表同样
 *      不会通过；它在屏幕下方，UI 驱动看不到，因此在计时区间之后从组件树读取。
 */
export default function cylTagListFirstMeasureTest() {
  describe('CYLTagListFirstMeasure', () => {
    it('lays out a 360-tag list within 8 s including its own 1 s wait, with a list of height above 0, its first tag and the first tag of its last section', 0, async (done: Function) => {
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
      // [EN] Read after the timed span: dumping the tree takes time of its own. [CN] 在计时区间之后读取：导出组件树本身也要耗时。
      const lastSectionBuilt = uiContext!.getFilteredInspectorTree(['id']).includes('"CYLTagListItem-11-0"');
      console.info(`[CYLTagListFirstMeasure] first tag of the last section in the tree: ${lastSectionBuilt}`);
      expect(listFound).assertTrue();
      expect(heightPx > 0).assertTrue();
      expect(firstTag !== null && firstTag !== undefined).assertTrue();
      expect(lastSectionBuilt).assertTrue();
      expect(elapsed < 8000).assertTrue();
      done();
    });
  });
}
