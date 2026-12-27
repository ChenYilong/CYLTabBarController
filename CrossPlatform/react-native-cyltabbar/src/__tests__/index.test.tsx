import { describe, expect, it, jest } from '@jest/globals';

jest.mock('../CyltabbarViewNativeComponent', () => 'CyltabbarView');

import { buildConfiguration, type CYLTabBarPlusButton } from '../CyltabbarView.native';
import longPress from '../../../wrapper-fixtures/long_press_items.json';
import symmetry from '../../../wrapper-fixtures/plus_symmetry.json';

describe('buildConfiguration', () => {
  it('maps the icon rendering mode props (#787)', () => {
    const configuration = buildConfiguration({
      iconRenderingMode: 'template',
      iconColor: '#8E8E93',
      selectedIconColor: '#FF3B30',
      items: [
        { title: 'Home', image: 'home' },
        { title: 'Shop', image: 'shop', iconRenderingMode: 'original', iconColor: '#000000', selectedIconColor: '#FFFFFF' },
      ],
    });
    expect(configuration.CYLTabBarControllerIconRenderingMode).toBe('template');
    expect(configuration.CYLTabBarControllerIconColor).toBe('#8E8E93');
    expect(configuration.CYLTabBarControllerSelectedIconColor).toBe('#FF3B30');
    expect(configuration.CYLTabBarControllerTabBarItemsAttributes).toEqual([
      { CYLTabBarItemTitle: 'Home', CYLTabBarItemImage: 'home' },
      {
        CYLTabBarItemTitle: 'Shop',
        CYLTabBarItemImage: 'shop',
        CYLTabBarItemIconRenderingMode: 'original',
        CYLTabBarItemIconColor: '#000000',
        CYLTabBarItemSelectedIconColor: '#FFFFFF',
      },
    ]);
  });

  // [EN] PlusButton symmetry (docs/PlusButton-Symmetry.md): the wrapper only forwards the prop; the native host view applies
  //      rules 0 to 3 and ignores `index` while the key is true or absent.
  // [CN] 加号按钮对称（docs/PlusButton-Symmetry.md）：封装层只转发该属性；规则 0 到 3 由原生宿主视图执行，
  //      key 为 true 或缺省时原生忽略 `index`。
  describe('plusButton keepsItemsSymmetric', () => {
    const plusOf = (plusButton: CYLTabBarPlusButton) =>
      buildConfiguration({ plusButton: { image: 'post_normal', ...plusButton } }).CYLTabBarControllerPlusButton as Record<string, unknown>;

    it('unset omits the key, so the native default true applies', () => {
      const plus = plusOf({ index: 2 });
      expect('CYLPlusButtonKeepsItemsSymmetric' in plus).toBe(false);
    });

    it('true is forwarded under CYLPlusButtonKeepsItemsSymmetric', () => {
      expect(plusOf({ keepsItemsSymmetric: true }).CYLPlusButtonKeepsItemsSymmetric).toBe(true);
    });

    it('false is forwarded, not dropped (the defined rule, not truthy)', () => {
      const plus = plusOf({ keepsItemsSymmetric: false });
      expect('CYLPlusButtonKeepsItemsSymmetric' in plus).toBe(true);
      expect(plus.CYLPlusButtonKeepsItemsSymmetric).toBe(false);
    });

    it('the index is still forwarded: the native side ignores it under true', () => {
      expect(plusOf({ index: 1, keepsItemsSymmetric: true })).toEqual({
        CYLTabBarItemImage: 'post_normal',
        CYLPlusButtonIndexInTabBar: 1,
        CYLPlusButtonKeepsItemsSymmetric: true,
      });
      expect(plusOf({ index: 1, keepsItemsSymmetric: false })).toEqual({
        CYLTabBarItemImage: 'post_normal',
        CYLPlusButtonIndexInTabBar: 1,
        CYLPlusButtonKeepsItemsSymmetric: false,
      });
      expect(plusOf({ index: 1 }).CYLPlusButtonIndexInTabBar).toBe(1);
    });

    // [EN] This package does not lay the bar out. What it emits is the text the Android host view is tested with, where the index
    //      acts only under false (CYLWrapperSymmetryFixtureTest.kt).
    // [CN] 本包不做布局。它输出的内容就是 Android 宿主视图测试所用的文本：下标只在 false 时生效（CYLWrapperSymmetryFixtureTest.kt）。
    it.each(symmetry.cases)('emits the configuration of the native layout test: $name', (row) => {
      const built = buildConfiguration({
        items: ['A', 'B', 'C', 'D'].map((title) => ({ title })),
        plusButton: {
          image: 'system:ic_menu_add',
          index: 1,
          ...(row.keepsItemsSymmetric === null ? {} : { keepsItemsSymmetric: row.keepsItemsSymmetric }),
        },
      });
      expect(built).toEqual(row.configuration);
    });
  });

  // [EN] Long-press card rows (docs/Tab-Card.md): the rows are the ones CrossPlatform/wrapper-fixtures/long_press_items.json gives the
  //      Android host view, which opens the card from them (CYLWrapperLongPressFixtureTest.kt).
  // [CN] 长按卡片各行（docs/Tab-Card.md）：各行与 CrossPlatform/wrapper-fixtures/long_press_items.json 给 Android 宿主视图的相同，
  //      宿主据此打开卡片（CYLWrapperLongPressFixtureTest.kt）。
  describe('longPressItems (docs/Tab-Card.md)', () => {
    it('writes the rows of a tab and of the plus button as the fixture gives them', () => {
      const expected = longPress.cases[0]!.configuration as Record<string, unknown>;
      const expectedTabs = expected.CYLTabBarControllerTabBarItemsAttributes as Record<string, unknown>[];
      const built = buildConfiguration({
        items: [
          { title: 'Home' },
          {
            title: 'Message',
            longPressItems: [
              { identifier: 'mark', title: 'Mark as read', showsUnreadDot: true },
              { identifier: 'new', title: 'New item', kind: 'create' },
            ],
          },
          { title: 'Me' },
          { title: 'Settings' },
        ],
        plusButton: { image: 'system:ic_menu_add', longPressItems: [{ identifier: 'p1', title: 'Plus first' }] },
      });
      const tabs = built.CYLTabBarControllerTabBarItemsAttributes as Record<string, unknown>[];
      expect(tabs[1]!.CYLTabBarItemLongPressItems).toEqual(expectedTabs[1]!.CYLTabBarItemLongPressItems);
      expect('CYLTabBarItemLongPressItems' in tabs[0]!).toBe(false);
      const plus = built.CYLTabBarControllerPlusButton as Record<string, unknown>;
      expect(plus.CYLTabBarItemLongPressItems).toEqual(
        (expected.CYLTabBarControllerPlusButton as Record<string, unknown>).CYLTabBarItemLongPressItems,
      );
    });
  });
});
