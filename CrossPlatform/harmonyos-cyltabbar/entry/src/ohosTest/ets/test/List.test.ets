import cylSystemColorModeTest from './CYLSystemColorMode.test';
import cylAnimatedItemFallbackTest from './CYLAnimatedItemFallback.test';
import cylRiveLoopPolicyTest from './CYLRiveLoopPolicy.test';
import cylRiveOptionsTest from './CYLRiveOptions.test';
import cylTabBarHeightTest from './CYLTabBarHeight.test';
import demoTeardownTest from './DemoTeardown.test';
import cylGlassHighlightTest from './CYLGlassHighlight.test';
import cylAnimatedItemContrastTest from './CYLAnimatedItemContrast.test';
import cylAnimatedItemColorResolverTest from './CYLAnimatedItemColorResolver.test';
import cylIconRenderingModeTest from './CYLIconRenderingMode.test';
import cylAnimatedItemFlatContrastTest from './CYLAnimatedItemFlatContrast.test';
import cylAnimatedItemBadgeAnchorTest from './CYLAnimatedItemBadgeAnchor.test';
import cylBadgeAnchorWidthTest from './CYLBadgeAnchorWidth.test';
import cylPlusButtonTitleBadgeAnchorTest from './CYLPlusButtonTitleBadgeAnchor.test';
import cylSkinUserInterfaceStyleTest from './CYLSkinUserInterfaceStyle.test';
import cylTabSlotWidthsTest from './CYLTabSlotWidths.test';
import cylColorOrderTest from './CYLColorOrder.test';
import parityBatch2Test from './ParityBatch2.test';
import parityBatch3Test from './ParityBatch3.test';
import parityBatch4Test from './ParityBatch4.test';
import parityBatch5Test from './ParityBatch5.test';
import cylTagListFirstMeasureTest from './CYLTagListFirstMeasure.test';
import cylLiquidGlassLongPageTest from './CYLLiquidGlassLongPage.test';
import cylKeyboardTabBarTest from './CYLKeyboardTabBar.test';
import liquidGlassSwitchTest from './LiquidGlassSwitch.test';
import cylScrollHidePagesTest from './CYLScrollHidePages.test';

export default function testsuite() {
  // [EN] First: the key 'cyl_systemColorMode' must be read before any case changes the color mode. [CN] 第一个：必须在任何用例改变颜色模式之前读取 'cyl_systemColorMode'。
  cylSystemColorModeTest();
  cylAnimatedItemFallbackTest();
  cylRiveLoopPolicyTest();
  cylRiveOptionsTest();
  cylTabBarHeightTest();
  demoTeardownTest();
  cylGlassHighlightTest();
  cylAnimatedItemContrastTest();
  cylAnimatedItemColorResolverTest();
  cylIconRenderingModeTest();
  cylAnimatedItemFlatContrastTest();
  cylAnimatedItemBadgeAnchorTest();
  cylBadgeAnchorWidthTest();
  cylPlusButtonTitleBadgeAnchorTest();
  cylSkinUserInterfaceStyleTest();
  cylTabSlotWidthsTest();
  // [EN] Last: these nine suites replace the test window's page (testability/pages/Index) with fixture pages; the UI tests above read that page. [CN] 最后运行：这九个套件会把测试窗口的页面（testability/pages/Index）替换为夹具页面；上面的 UI 测试读取的是该页面。
  parityBatch2Test();
  parityBatch3Test();
  parityBatch4Test();
  parityBatch5Test();
  cylTagListFirstMeasureTest();
  cylLiquidGlassLongPageTest();
  cylKeyboardTabBarTest();
  liquidGlassSwitchTest();
  cylScrollHidePagesTest();
  // [EN] Absolutely last: it replaces the test window's page like the suites above. [CN] 绝对最后：与上面的套件一样，它会替换测试窗口的页面。
  cylColorOrderTest();
}
