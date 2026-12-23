import { CYLAnimatedItemStackView, CYLAnimatedItemStackModel, CYLAnimatedItemStackItem } from 'cyl-animated-item';

/** [EN] A model that reports the taps of the item `cyl-st-act`, also those it runs nothing for. [CN] 报告条目 `cyl-st-act` 点击（包括不执行任何处理的点击）的模型。 */
class CYLStackTapsModel extends CYLAnimatedItemStackModel {
  onActTap: () => void = () => {};

  tapItem(item: CYLAnimatedItemStackItem): boolean {
    if (item.id === 'cyl-st-act') {
      this.onActTap();
    }
    return super.tapItem(item);
  }
}

/**
 * [EN] The page `CYLAnimatedItemStackTaps.test` opens: a stack inside a host row with its own `onClick`, the counts of what ran (`cyl-st-counts`)
 *      and a button per state. `action` counts the action of the item `cyl-st-act`, `background` the stack's background action, `row` the taps of both host rows
 *      (the second one holds a stack created with `dispatchesItemTaps` false) and of the view behind the third stack; `own` counts the calls of `tapItem` for `cyl-st-act`.
 * [CN] `CYLAnimatedItemStackTaps.test` 打开的页面：放在带自己 `onClick` 的宿主行中的堆叠、执行次数（`cyl-st-counts`）以及每种状态一个按钮。
 *      `action` 统计条目 `cyl-st-act` 的动作，`background` 统计堆叠的背景动作，`row` 统计两个宿主行的点击
 *      （第二个宿主行中是创建时 `dispatchesItemTaps` 即为 false 的堆叠）以及第三个堆叠后面的视图的点击；`own` 统计 `cyl-st-act` 的 `tapItem` 调用。
 */
@Entry
@Component
struct StackTapsFixture {
  private model: CYLStackTapsModel = new CYLStackTapsModel();
  private fixed: CYLAnimatedItemStackModel = new CYLAnimatedItemStackModel();
  private over: CYLAnimatedItemStackModel = new CYLAnimatedItemStackModel();
  @State private actions: number = 0;
  @State private backgrounds: number = 0;
  @State private rows: number = 0;
  @State private owns: number = 0;

  aboutToAppear(): void {
    this.model.onActTap = () => {
      this.owns += 1;
    };
    this.fixed.dispatchesItemTaps = false;
    const still = new CYLAnimatedItemStackItem('Still');
    still.id = 'cyl-st-still';
    this.fixed.append(still);
    const above = new CYLAnimatedItemStackItem('Over');
    above.id = 'cyl-st-over';
    this.over.append(above);
    const act = new CYLAnimatedItemStackItem('Act');
    act.id = 'cyl-st-act';
    const plain = new CYLAnimatedItemStackItem('Plain');
    plain.id = 'cyl-st-plain';
    this.model.append(act, 'go');
    this.model.append(plain);
    this.model.setHandler(() => {
      this.actions += 1;
    }, 'go');
    this.model.setHandler(() => {
      this.backgrounds += 1;
    }, 'background');
  }

  /** [EN] One state of the page; the stack stays on screen. [CN] 页面的一种状态；堆叠一直在屏幕上。 */
  private cylSet(dispatches: boolean, background: boolean, axis: string = 'vertical'): void {
    this.model.dispatchesItemTaps = dispatches;
    this.model.backgroundAction = background ? 'background' : undefined;
    this.model.axis = axis;
  }

  build() {
    Column({ space: 8 }) {
      Row() {
        CYLAnimatedItemStackView({ model: this.model })
      }
      .id('cyl-st-row')
      .width(320)
      .height(180)
      .onClick(() => {
        this.rows += 1;
      })

      Row() {
        CYLAnimatedItemStackView({ model: this.fixed })
      }
      .id('cyl-st-fixed-row')
      .width(320)
      .height(80)
      .onClick(() => {
        this.rows += 1;
      })

      // [EN] A stack over a clickable view: the taps do not reach what is behind it (they would count as `row`). [CN] 盖在可点击视图上的堆叠：点击不会到达其后面的视图（否则计入 `row`）。
      Stack() {
        Column()
          .width('100%')
          .height('100%')
          .onClick(() => {
            this.rows += 1;
          })
        CYLAnimatedItemStackView({ model: this.over })
      }
      .id('cyl-st-behind')
      .width(320)
      .height(80)

      Text(`action ${this.actions}, background ${this.backgrounds}, row ${this.rows}, own ${this.owns}`).id('cyl-st-counts')
      // [EN] Wrapped, so that the page needs no scroll. [CN] 换行排列，使页面无需滚动。
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        Button('on, with background').id('cyl-st-on').onClick(() => this.cylSet(true, true))
        Button('on, no background').id('cyl-st-on-none').onClick(() => this.cylSet(true, false))
        Button('turn dispatchesItemTaps off').id('cyl-st-switch-off').onClick(() => {
          this.model.dispatchesItemTaps = false;
        })
        Button('off, with background').id('cyl-st-off').onClick(() => this.cylSet(false, true))
        Button('off, no background').id('cyl-st-off-none').onClick(() => this.cylSet(false, false))
        Button('horizontal').id('cyl-st-horizontal').onClick(() => this.cylSet(true, false, 'horizontal'))
      }
    }
    .width('100%')
    .height('100%')
    .padding({ top: 48 })
  }
}
