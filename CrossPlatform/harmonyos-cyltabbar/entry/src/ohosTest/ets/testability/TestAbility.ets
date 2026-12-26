import { UIAbility, Want, AbilityConstant } from '@kit.AbilityKit';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { window } from '@kit.ArkUI';
import { Hypium } from '@ohos/hypium';
import testsuite from '../test/List.test';

/**
 * [EN] Runs the hypium suites, then shows the fallback page the UI test reads (testability/pages/Index).
 * [CN] 运行 hypium 测试套件，然后显示 UI 测试读取的回退页面（testability/pages/Index）。
 */
export default class TestAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam) {
    const delegator = abilityDelegatorRegistry.getAbilityDelegator();
    const args = abilityDelegatorRegistry.getArguments();
    Hypium.hypiumTest(delegator, args, testsuite);
  }

  onWindowStageCreate(windowStage: window.WindowStage) {
    windowStage.loadContent('testability/pages/Index', () => {
      // [EN] For tests that read the component tree (CYLAnimatedItemBadgeAnchor.test). [CN] 供读取组件树的测试使用。
      AppStorage.setOrCreate('cylTestUIContext', windowStage.getMainWindowSync().getUIContext());
      // [EN] For the test that opens a second window (CYLKeyboardTabBar.test). [CN] 供打开第二个窗口的测试使用（CYLKeyboardTabBar.test）。
      AppStorage.setOrCreate('cylTestWindowStage', windowStage);
    });
  }
}
