import { describe, expect, it, jest } from '@jest/globals';

jest.mock('../CyltabbarViewNativeComponent', () => 'CyltabbarView');

// The wrapper only reads props and renders the native view: its hooks are stubbed so the element can be read directly.
jest.mock('react', () => ({
  ...(jest.requireActual('react') as object),
  useState: () => [undefined, () => {}],
  useEffect: () => {},
  useMemo: (factory: () => unknown) => factory(),
}));

import { CYLTabBar } from '../CyltabbarView.native';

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
