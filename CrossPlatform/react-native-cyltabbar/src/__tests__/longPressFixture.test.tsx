import { describe, expect, it, jest } from '@jest/globals';
import { readFileSync } from 'fs';
import { join } from 'path';

jest.mock('../CyltabbarViewNativeComponent', () => 'CyltabbarView');

import { buildConfiguration } from '../CyltabbarView.native';
import fixture from '../../../wrapper-fixtures/long_press_items.json';

type Case = {
  name: string;
  tabs: Parameters<typeof buildConfiguration>[0]['items'];
  plusButton: Parameters<typeof buildConfiguration>[0]['plusButton'];
  expectedTabRows: (unknown[] | null)[];
  expectedPlusRows: unknown[] | null;
};

describe('wrapper-fixtures/long_press_items.json', () => {
  // [EN] Both cases of the shared fixture: the rows written for each tab and for the plus button.
  // [CN] 共用用例的两个场景：每个 Tab 与加号按钮写入的行。
  for (const row of fixture.cases as unknown as Case[]) {
    it(`writes the expected long press rows: ${row.name}`, () => {
      const configuration = buildConfiguration({ items: row.tabs, plusButton: row.plusButton }) as Record<string, unknown>;
      const attributes = configuration.CYLTabBarControllerTabBarItemsAttributes as Record<string, unknown>[];
      row.expectedTabRows.forEach((rows, index) => {
        expect(attributes[index]?.CYLTabBarItemLongPressItems).toEqual(rows ?? undefined);
      });
      const plusButton = configuration.CYLTabBarControllerPlusButton as Record<string, unknown>;
      expect(plusButton.CYLTabBarItemLongPressItems).toEqual(row.expectedPlusRows ?? undefined);
    });
  }
});

describe('Android forwards a chosen long press row', () => {
  // [EN] No Android unit test runs here: this reads the Kotlin source, so a view that does not forward the event fails the test.
  // [CN] 这里没有 Android 单元测试：本测试读取 Kotlin 源码，未转发该事件的视图会使测试失败。
  it('sets didSelectLongPressItem and registers topTabLongPressItemSelect', () => {
    const androidRoot = join(__dirname, '../../android/src/main/java/com/cyltabbar');
    const view = readFileSync(join(androidRoot, 'CyltabbarView.kt'), 'utf8');
    const manager = readFileSync(join(androidRoot, 'CyltabbarViewManager.kt'), 'utf8');
    expect(view).toContain('didSelectLongPressItem = ');
    expect(view).toContain('TabLongPressItemSelectEvent(');
    expect(manager).toContain('"topTabLongPressItemSelect" to mapOf("registrationName" to "onTabLongPressItemSelect")');
  });
});
