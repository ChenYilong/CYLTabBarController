// [EN] UNVERIFIED (static, 2026-12-05): never compiled. Shows the ArkTS CYLTabBarController for the Dart CYLTabBar.
//      Handled: setConfiguration, setSelectedIndex, setTabBarHidden, onTabSelect. Not yet: plus button, badges, other methods.
// [CN] 未验证（静态编写，2026-12-05）：从未编译。为 Dart 的 CYLTabBar 显示 ArkTS 的 CYLTabBarController。
//      已处理：setConfiguration、setSelectedIndex、setTabBarHidden、onTabSelect。尚未处理：加号按钮、角标及其他方法。
import {
  Any,
  BinaryMessenger,
  FlutterPlugin,
  FlutterPluginBinding,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  PlatformView,
  PlatformViewFactory,
  StandardMessageCodec
} from '@ohos/flutter_ohos';
import { Params } from '@ohos/flutter_ohos/src/main/ets/plugin/platform/PlatformView';
import { common } from '@kit.AbilityKit';
import {
  CYLTabBarController,
  CYLTabBarConfiguration,
  CYLTabBarConfigurationFormat,
  CYLTabBarConfigurationParser,
  CYLTabBarConfigurationResult
} from 'cyl-tab-bar-controller';

const VIEW_TYPE = 'flutter_cyltabbar/CYLTabBar';

export default class FlutterCyltabbarOhosPlugin implements FlutterPlugin {
  getUniqueClassName(): string {
    return 'FlutterCyltabbarOhosPlugin';
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    binding.getPlatformViewRegistry()?.registerViewFactory(VIEW_TYPE,
      new CYLTabBarViewFactory(binding.getBinaryMessenger()));
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
  }
}

class CYLTabBarViewFactory extends PlatformViewFactory {
  private messenger: BinaryMessenger;

  constructor(messenger: BinaryMessenger) {
    super(StandardMessageCodec.INSTANCE);
    this.messenger = messenger;
  }

  public create(context: common.Context, viewId: number, args: Any): PlatformView {
    return new CYLTabBarPlatformView(this.messenger, viewId, args as Map<string, Object | null>);
  }
}

@Observed
export class CYLTabBarPlatformView extends PlatformView implements MethodCallHandler {
  result?: CYLTabBarConfigurationResult;
  selectedIndex: number = 0;
  tabBarHidden: boolean = false;
  private channel: MethodChannel;

  constructor(messenger: BinaryMessenger, viewId: number, params: Map<string, Object | null>) {
    super();
    this.applyConfiguration(params.get('configuration') as string | undefined);
    this.selectedIndex = Math.max(0, (params.get('selectedIndex') as number | undefined) ?? 0);
    this.tabBarHidden = params.get('tabBarHidden') === true;
    this.channel = new MethodChannel(messenger, `${VIEW_TYPE}/${viewId}`);
    this.channel.setMethodCallHandler(this);
  }

  getView(): WrappedBuilder<[Params]> {
    return new WrappedBuilder(cylTabBarBuilder);
  }

  dispose(): void {
    this.channel.setMethodCallHandler(null);
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    switch (call.method) {
      case 'setConfiguration':
        this.applyConfiguration(call.args as string);
        break;
      case 'setSelectedIndex':
        const index = call.args as number;
        if (index >= 0) {
          this.selectedIndex = index;
        }
        break;
      case 'setTabBarHidden':
        this.tabBarHidden = call.args === true;
        break;
      default:
        // [EN] Success, not notImplemented: Dart does not await these calls. [CN] 返回成功而非 notImplemented：Dart 不等待这些调用。
        break;
    }
    result.success(null);
  }

  sendSelection(index: number): void {
    if (index === this.selectedIndex) {
      return;
    }
    this.selectedIndex = index;
    const map = new Map<string, Object>();
    map.set('index', index);
    map.set('identifier', this.result?.items[index]?.identifier ?? '');
    this.channel.invokeMethod('onTabSelect', map);
  }

  private applyConfiguration(json: string | undefined): void {
    if (json === undefined) {
      return;
    }
    try {
      const configuration = CYLTabBarConfigurationParser.configurationWithString(json, CYLTabBarConfigurationFormat.JSON);
      this.result = CYLTabBarConfiguration.resultWithConfiguration(configuration, '1.0.0', false);
    } catch (error) {
      // [EN] A bad configuration keeps the last one. [CN] 配置错误时保留上一个配置。
      console.error(`flutter_cyltabbar: ${(error as Error).message}`);
    }
  }
}

@Component
struct CYLTabBarFlutterHost {
  @ObjectLink @Watch('onViewChange') view: CYLTabBarPlatformView;
  @State @Watch('onSelectedChange') selected: number = 0;

  aboutToAppear(): void {
    this.selected = this.view.selectedIndex;
  }

  onViewChange(): void {
    this.selected = this.view.selectedIndex;
  }

  onSelectedChange(): void {
    this.view.sendSelection(this.selected);
  }

  @Builder
  emptyPage(index: number, identifier: string) {
  }

  build() {
    Column() {
      if (this.view.result !== undefined) {
        CYLTabBarController({
          tabBarItemsAttributes: this.view.result.items,
          selectedIndex: $selected,
          // [EN] UNVERIFIED (static, 2026-12-21): the plugin cannot be compiled here (no OHOS Flutter SDK). '' is the library default per bar style and color mode.
          //      The plugin does not pass the bar style yet, so the Classic pair applies.
          // [CN] 未验证（静态编写，2026-12-21）：本机没有 OHOS Flutter SDK，插件无法编译。'' 表示按 TabBar 样式与颜色模式取库的默认色。
          //      插件尚未传递 TabBar 样式，因此实际取经典样式的颜色。
          tintColor: this.view.result.tintColor ?? '',
          unselectedColor: this.view.result.unselectedColor ?? '',
          iconColor: this.view.result.iconColor,
          selectedIconColor: this.view.result.selectedIconColor,
          iconRenderingMode: this.view.result.iconRenderingMode,
          tabBarBackgroundColor: this.view.result.backgroundColor ?? '',
          userInterfaceStyle: this.view.result.userInterfaceStyle,
          titlePositionAdjustment: this.view.result.titlePositionAdjustment,
          tabBarHidden: this.view.tabBarHidden,
          pageBuilder: (index: number, identifier: string) => {
            this.emptyPage(index, identifier)
          },
        })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.End)
  }
}

@Builder
function cylTabBarBuilder(params: Params) {
  CYLTabBarFlutterHost({ view: params.platformView as CYLTabBarPlatformView })
}
