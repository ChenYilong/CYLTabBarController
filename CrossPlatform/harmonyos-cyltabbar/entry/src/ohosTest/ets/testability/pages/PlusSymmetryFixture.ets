import { CYLBadge } from 'cyl-tab-bar-controller';
import { PlusSymmetryContent } from '../../../../main/ets/demo/PlusSymmetryContent';
import { CYL_SYMMETRY_TEST_KEY } from '../PlusSymmetrySettings';

/**
 * [EN] The page `PlusSymmetry.test` opens in the test ability's window: the demo's content with the case's settings, saving no
 *      order unless the case asks for it.
 * [CN] `PlusSymmetry.test` 打开的页面：按用例设置显示演示内容，除非用例要求，否则不保存顺序。
 */
@Entry
@Component
struct PlusSymmetryFixture {
  @State longTitle: boolean = false;
  // [EN] The key is CYL_SYMMETRY_SETTINGS, written out as decorators take it. [CN] key 即 CYL_SYMMETRY_SETTINGS，装饰器中直接写字面量。
  @StorageProp('cylTestSymmetry') @Watch('cylNewRun') private settings: string = '';

  cylNewRun(): void {
    this.longTitle = false;
  }

  // [EN] CYL_SYMMETRY_LIVE, written out. [CN] 即 CYL_SYMMETRY_LIVE，直接写字面量。
  @StorageProp('cylTestSymmetryLive') @Watch('cylGoLive') private live: boolean = false;
  private badgeList: CYLBadge[] = [];

  cylGoLive(): void {
    if (this.live && this.badgeList.length > 3) {
      this.badgeList[3].showBadge();
    }
  }

  private has(word: string): boolean {
    return this.settings.split(' ').indexOf(word) > 0;
  }

  /** [EN] `badged`: a dot on the second tab (shown) and on the last (under "More"). [CN] `badged`：第二个（可见）与最后一个（在「更多」下）Tab 显示红点。 */
  private badges(): CYLBadge[] {
    if (!this.has('badged')) {
      return [];
    }
    const badges: CYLBadge[] = [new CYLBadge(), new CYLBadge(), new CYLBadge(), new CYLBadge(), new CYLBadge()];
    badges[1].showBadge();
    badges[4].showBadge();
    this.badgeList = badges;
    return badges;
  }

  build() {
    Column() {
      Button('L').height(24).id('symmetry-long').onClick(() => {
        this.longTitle = !this.longTitle;
      })
      ForEach([this.settings], () => {
        PlusSymmetryContent({
          storageKey: this.has('saving') ? CYL_SYMMETRY_TEST_KEY : '',
          reordering: !this.has('plain'),
          badges: this.badges(),
          style: this.has('flat') ? 1 : (this.has('glass') ? 2 : 0),
          longTitle: this.longTitle,
          live: this.live,
          probe: this.has('probe'),
          swipes: this.has('swipe'),
          hides: this.has('hides'),
          login: this.has('login'),
          disabledTabs: this.has('offsecond') ? [1] : (this.has('offothers') ? [1, 2, 3, 4] : []),
        })
          .layoutWeight(1)
      }, (settings: string) => settings)
    }
    .width('100%')
    .height('100%')
    .direction(this.has('rtl') ? Direction.Rtl : Direction.Auto)
  }
}
