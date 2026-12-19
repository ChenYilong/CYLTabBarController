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
import parityBatch2Test from './ParityBatch2.test';
import parityBatch3Test from './ParityBatch3.test';
import parityBatch4Test from './ParityBatch4.test';
import parityBatch5Test from './ParityBatch5.test';

export default function testsuite() {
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
  // [EN] Last: it replaces the test window's page, which the UI tests above must not see. [CN] 最后运行：它会替换测试窗口的页面，上面的 UI 测试不能受其影响。
  parityBatch2Test();
  parityBatch3Test();
  parityBatch4Test();
  parityBatch5Test();
}
