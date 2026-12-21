import { CYLTagListView } from 'cyl-collection-view-classify-menu';
import { DemoTagLists } from '../../../../main/ets/demo/DemoTagList';
import { DemoRow, DemoSection } from '../../../../main/ets/demo/DemoRows';

/**
 * [EN] Fixture page of CYLTagListFirstMeasure.test (router `testability/pages/TagListFixture`): the entry's own DemoTagLists (as pages/Index uses it)
 *      over 12 sections of 30 tags (360 tags), a quarter of them with long titles. The entry's Home tab has 109 tags in 13 sections (counted on the
 *      running app with every section expanded: 2, 9, 8, 6, 3, 2, 17, 8, 4, 10, 4, 1 and 35), so the fixture has about 3.3 times as many: a harder case
 *      than the Home tab, not its size.
 * [CN] CYLTagListFirstMeasure.test 的测试页面（路由 `testability/pages/TagListFixture`）：使用 entry 自己的 DemoTagLists（与 pages/Index 相同），12 个分组、每组 30 个 Tag（共 360 个），
 *      其中四分之一的标题较长。entry 首页共有 13 个分组、109 个 Tag（在运行的应用上展开全部分组后统计：2、9、8、6、3、2、17、8、4、10、4、1、35），
 *      因此 fixture 的 Tag 数约为首页的 3.3 倍：比首页更难的情形，而不是与首页相同的规模。
 */
function fixtureSections(): DemoSection[] {
  const sections: DemoSection[] = [];
  for (let s = 0; s < 12; s++) {
    const rows: DemoRow[] = [];
    for (let r = 0; r < 30; r++) {
      const row: DemoRow = { id: `fx-${s}-${r}`, title: r % 4 === 0 ? `Tag ${s}-${r} with a longer title that wraps` : `Tag ${s}-${r}`, subtitle: `subtitle ${s}-${r}`, action: () => {} };
      rows.push(row);
    }
    const section: DemoSection = { title: `Section ${s}`, rows: rows };
    sections.push(section);
  }
  return sections;
}

@Entry
@Component
struct TagListFixture {
  @State listHeight: number = 0;
  private lists: DemoTagLists = new DemoTagLists();

  aboutToAppear(): void {
    this.lists.onHeight = (page: string, height: number): void => { this.listHeight = height; };
  }

  build() {
    List() {
      ListItem() {
        CYLTagListView({ tagList: this.lists.listFor('fixture', fixtureSections()) })
          .height(this.listHeight)
          .id('cyl-test-taglist')
      }
    }
    .width('100%')
    .height('100%')
  }
}
