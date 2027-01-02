import { describe, expect, it, jest } from '@jest/globals';

jest.mock('../CyltabbarViewNativeComponent', () => 'CyltabbarView');

// The wrapper only reads props and renders the native view: its hooks are stubbed so the element can be read directly.
jest.mock('react', () => ({
  ...(jest.requireActual('react') as object),
  useState: () => [undefined, () => {}],
  useEffect: () => {},
  useMemo: (factory: () => unknown) => factory(),
}));

import { buildConfiguration, CYLTabBar } from '../CyltabbarView.native';

type NativeElement = { props: { onTabLongPressItemSelect: (event: { nativeEvent: Record<string, unknown> }) => void } };

describe('CYLTabBar onTabLongPressItemSelect', () => {
  // [EN] The native event carries index, identifier, itemIdentifier and title; the handler gets them in that order.
  // [CN] 原生事件携带 index、identifier、itemIdentifier、title；处理函数按此顺序收到。
  it('passes the native event fields to the handler in order', () => {
    const onTabLongPressItemSelect = jest.fn();
    const element = CYLTabBar({
      items: [{ title: 'Home', image: 'home' }],
      onTabLongPressItemSelect,
    }) as unknown as NativeElement;
    element.props.onTabLongPressItemSelect({
      nativeEvent: { index: 1, identifier: 'shop', itemIdentifier: 'row-2', title: 'Shop' },
    });
    expect(onTabLongPressItemSelect).toHaveBeenCalledWith(1, 'shop', 'row-2', 'Shop');
  });

  it('is optional: a long press row chosen without a handler does nothing', () => {
    const element = CYLTabBar({ items: [{ title: 'Home', image: 'home' }] }) as unknown as NativeElement;
    expect(() =>
      element.props.onTabLongPressItemSelect({
        nativeEvent: { index: 0, identifier: 'home', itemIdentifier: 'row-1', title: 'Home' },
      }),
    ).not.toThrow();
  });
});

describe('longPressItems', () => {
  // [EN] Rows of a tab and of the plus button become CYLTabBarItemLongPressItems; the native side reads identifier and title.
  // [CN] 标签与加号按钮的行成为 CYLTabBarItemLongPressItems；原生端只读取 identifier 与 title。
  it('maps the tab rows and the plus button rows to CYLTabBarItemLongPressItems', () => {
    const configuration = buildConfiguration({
      items: [
        { title: 'Home', image: 'home' },
        { title: 'Shop', image: 'shop', longPressItems: [{ identifier: 'a', title: 'A' }] },
      ],
      plusButton: { image: 'post_normal', longPressItems: [{ identifier: 'p', title: 'P' }] },
    });
    expect(configuration.CYLTabBarControllerTabBarItemsAttributes).toEqual([
      { CYLTabBarItemTitle: 'Home', CYLTabBarItemImage: 'home' },
      { CYLTabBarItemTitle: 'Shop', CYLTabBarItemImage: 'shop', CYLTabBarItemLongPressItems: [{ identifier: 'a', title: 'A' }] },
    ]);
    expect(configuration.CYLTabBarControllerPlusButton).toEqual({
      CYLTabBarItemImage: 'post_normal',
      CYLTabBarItemLongPressItems: [{ identifier: 'p', title: 'P' }],
    });
  });

  it('omits the key when no rows are given', () => {
    const configuration = buildConfiguration({ items: [{ title: 'Home' }], plusButton: { image: 'post_normal' } });
    expect(configuration.CYLTabBarControllerTabBarItemsAttributes).toEqual([{ CYLTabBarItemTitle: 'Home' }]);
    expect('CYLTabBarItemLongPressItems' in (configuration.CYLTabBarControllerPlusButton as object)).toBe(false);
  });
});


describe('onTabLongPressItemSelect reports the chosen row, not its position', () => {
  // [EN] The first row of the card is skipped by the host (no valid identifier); the chosen row is the second one.
  // [CN] 卡片的第一行被宿主跳过（没有有效标识）；被选中的是第二行。
  it('passes the chosen row identifier when an earlier row was skipped', () => {
    const onTabLongPressItemSelect = jest.fn();
    const element = CYLTabBar({
      items: [
        {
          title: 'Home',
          image: 'home',
          longPressItems: [
            { identifier: '', title: 'Skipped' },
            { identifier: 'chosen', title: 'Chosen' },
          ],
        },
      ],
      onTabLongPressItemSelect,
    }) as unknown as NativeElement;
    element.props.onTabLongPressItemSelect({
      nativeEvent: { index: 0, identifier: 'home', itemIdentifier: 'chosen', title: 'Home' },
    });
    expect(onTabLongPressItemSelect).toHaveBeenCalledWith(0, 'home', 'chosen', 'Home');
  });
});
