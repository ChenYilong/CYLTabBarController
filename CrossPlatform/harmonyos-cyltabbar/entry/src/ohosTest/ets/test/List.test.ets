import { CYLLocalizationLanguage } from 'cyl-tab-bar-controller';
import { cylRestoreLanguage } from './ParityTestSupport';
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
import cylCountdownRoundUpTest from './CYLCountdownRoundUp.test';
import cylTagListFirstMeasureTest from './CYLTagListFirstMeasure.test';
import cylAnimatedItemStackTapsTest from './CYLAnimatedItemStackTaps.test';
import pendingParityTest from './PendingParity.test';
import launchTabRestTest from './LaunchTabRest.test';
import cylKeyboardTabBarTest from './CYLKeyboardTabBar.test';
import plusSymmetryTest from './PlusSymmetry.test';

export default function testsuite() {
  // [EN] A run that died in a right-to-left case leaves the app in Arabic. [CN] 在从右到左用例中中断的运行会使应用停留在阿拉伯语。
  if (CYLLocalizationLanguage() === 'ar') {
    cylRestoreLanguage('');
  }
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
  // [EN] Last: these eleven suites replace the test window's page (testability/pages/Index) with fixture pages; the UI tests above read that page. [CN] 最后运行：这十一个套件会把测试窗口的页面（testability/pages/Index）替换为夹具页面；上面的 UI 测试读取的是该页面。
  parityBatch2Test();
  parityBatch3Test();
  parityBatch4Test();
  parityBatch5Test();
  cylAnimatedItemStackTapsTest();
  cylCountdownRoundUpTest();
  pendingParityTest();
  launchTabRestTest();
  cylTagListFirstMeasureTest();
  cylKeyboardTabBarTest();
  plusSymmetryTest();
}
