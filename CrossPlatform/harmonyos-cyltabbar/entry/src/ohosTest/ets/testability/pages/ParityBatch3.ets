import { ParityBatch3Content } from '../../../../main/ets/demo/ParityBatch3Content';

/**
 * [EN] The page `ParityBatch3.test` opens in the test ability's window (router `testability/pages/ParityBatch3`): one part of the content of the
 *      demo page pages/ParityBatch3, named by the router parameter `part`, so the UI driver reads and presses the same components and a case
 *      needs no scroll search. The column's id `cyl-p3-part-<part>` tells a case whether its part is on screen. Without a parameter: the whole content.
 * [CN] `ParityBatch3.test` 在测试 Ability 的窗口中打开的页面：演示页 pages/ParityBatch3 内容的一个分区，由路由参数 `part` 指定，因此 UI 驱动读取并点击的是
 *      同一批组件，且用例无需滚动查找。列的 id `cyl-p3-part-<part>` 让用例判断其分区是否在屏幕上。没有参数时显示全部内容。
 */
@Entry
@Component
struct ParityBatch3Fixture {
  private part: string = '';

  aboutToAppear(): void {
    const params = this.getUIContext().getRouter().getParams() as Record<string, string> | undefined;
    this.part = params?.['part'] ?? '';
  }

  build() {
    Column() {
      ParityBatch3Content({ part: this.part })
    }
    .width('100%')
    .height('100%')
    .id(`cyl-p3-part-${this.part}`)
  }
}
