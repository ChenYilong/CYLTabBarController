/**
 * [EN] The Lottie engine of CYLAnimatedItemView (@ohos/lottie): a canvas per item, rawfile JSON or inline JSON, image
 *      assets ("u" + "p") found next to the JSON file or at the rawfile root; speed, loop, any progress and the end of a
 *      pass. `CYLAnimatedItemLottie.register()` once makes every `CYLAnimatedItemView` without an `animationBuilder` play
 *      Lottie files. Merged from cyltabbar's `CYLLottieIcon` (named animations destroyed by name, "complete" as the end,
 *      "data_failed") and CollectionViewClassifyMenu's `CYLLottiePlayer` / `CYLLottieIconView` (inline JSON, image
 *      assets, a progress asked for before the file loaded).
 * [CN] CYLAnimatedItemView 的 Lottie 引擎（@ohos/lottie）：每个条目一个画布，rawfile JSON 或内联 JSON，图片资源（"u" + "p"）在 JSON 文件旁或
 *      rawfile 根目录查找；速度、循环、任意进度与一遍结束。调用一次 `CYLAnimatedItemLottie.register()` 后，所有未传入 `animationBuilder` 的
 *      `CYLAnimatedItemView` 都播放 Lottie 文件。由 cyltabbar 的 `CYLLottieIcon` 与 CollectionViewClassifyMenu 的 `CYLLottiePlayer` /
 *      `CYLLottieIconView` 合并而来。
 */
import lottie, { AnimationEventName, AnimationItem } from '@ohos/lottie';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import { http } from '@kit.NetworkKit';
import { LifecycleController } from 'cyl-utils';
import {
  CYLAnimatedItemEngineBinding, CYLAnimatedItemEngineState, CYLAnimatedItemEngineViews, CYLAnimatedItemPlayer,
  CYLAnimatedItemSource, cylAnimatedItemParseHexColor,
  CYL_RESOURCE_DECODE_FAILED, CYL_RESOURCE_NOT_FOUND
} from 'cyl-animated-item';
import { cylLottieOneEndPerPass } from './CYLAnimatedItemLottieEnd';

let cylLottieCount: number = 0;

/**
 * [EN] The player of a Lottie item: `lottieItem` is @ohos/lottie's `AnimationItem`.
 * [CN] Lottie 条目的播放器：`lottieItem` 为 @ohos/lottie 的 `AnimationItem`。
 */
export class CYLAnimatedItemLottiePlayer extends CYLAnimatedItemPlayer {
  readonly lottieItem: AnimationItem;
  /** [EN] The animation's name, for `destroy(name)`. [CN] 动画名称，用于 `destroy(name)`。 */
  readonly name: string;
  /** [EN] `paused` stopped a pass in progress: continue it afterwards. [CN] `paused` 停下了正在进行的一遍：之后继续播放。 */
  private heldByPause: boolean = false;
  /** [EN] A progress asked for before the file finished loading, applied once it has. [CN] 文件加载完成前请求的进度，加载后应用。 */
  private pendingProgress?: number;
  /** [EN] The colors applied (re-applied once the file has loaded). [CN] 已应用的颜色（文件加载完成后重新应用）。 */
  private colors?: Map<string, string>;
  /**
   * [EN] Loads the file again (set by the view): lottie-ohos cannot undo changeColor, so restoring the file's colors reloads.
   * [CN] 重新加载文件（由视图设置）：lottie-ohos 无法撤销 changeColor，因此恢复文件颜色时重新加载。
   */
  reload?: () => void;

  constructor(source: CYLAnimatedItemSource, item: AnimationItem, name: string) {
    super('Lottie', source);
    this.lottieItem = item;
    this.name = name;
    item.addEventListener('DOMLoaded', () => {
      const progress = this.pendingProgress;
      this.pendingProgress = undefined;
      if (progress !== undefined && this.lottieItem.isPaused) {
        this.stopAtProgress(progress);
      }
      this.applyColorsToItem();
    });
    cylLottieOneEndPerPass((event: string, callback: () => void) => {
      item.addEventListener(event as AnimationEventName, callback);
    }, () => this.didEnd());
  }

  get isPlaying(): boolean {
    return !this.lottieItem.isPaused;
  }

  get progress(): number | undefined {
    const last = Math.max(1, this.lottieItem.totalFrames - 1);
    return Math.min(1, Math.max(0, this.lottieItem.currentFrame / last));
  }

  /** [EN] lottie-ohos recolors whole layers, not key paths. [CN] lottie-ohos 按整层改色，而非按 keypath。 */
  get supportsColors(): boolean {
    return true;
  }

  /**
   * [EN] lottie-ohos recolors whole layers, not key paths: the first color paints every layer (as Android does; moved from
   *      CYLTableViewPlaceHolder's Lottie animator). undefined restores the file's colors by loading it again.
   * [CN] lottie-ohos 按整层改色，而非按 keypath：第一个颜色绘制所有图层（与 Android 相同；从 CYLTableViewPlaceHolder 的 Lottie 动画器迁移）。
   *      undefined 时重新加载文件以恢复其颜色。
   */
  applyColors(colors: Map<string, string> | undefined): void {
    const hadColors = this.colors !== undefined;
    this.colors = colors !== undefined && colors.size > 0 ? colors : undefined;
    if (this.colors === undefined) {
      if (hadColors) {
        this.reload?.();
      }
      return;
    }
    this.applyColorsToItem();
  }

  private applyColorsToItem(): void {
    const colors = this.colors;
    if (colors === undefined || this.lottieItem.totalFrames <= 0) {
      return;
    }
    const first = Array.from(colors.values())[0];
    const color = first === undefined ? undefined : cylAnimatedItemParseHexColor(first);
    if (color !== undefined) {
      this.lottieItem.changeColor([color.red, color.green, color.blue, color.alpha / 255]);
    }
  }

  play(): void {
    this.pendingProgress = undefined;
    this.lottieItem.loop = this.loopsValue;
    this.lottieItem.setSpeed(this.speedValue);
    this.heldByPause = this.paused;
    if (this.paused) {
      this.lottieItem.goToAndStop(0, true);
    } else {
      this.lottieItem.goToAndPlay(0, true);
    }
  }

  stopAtProgress(progress: number): void {
    this.heldByPause = false;
    if (this.lottieItem.totalFrames <= 0) {
      this.pendingProgress = progress;
      return;
    }
    const last = Math.max(0, this.lottieItem.totalFrames - 1);
    this.lottieItem.goToAndStop(Math.min(1, Math.max(0, progress)) * last, true);
  }

  destroy(): void {
    super.destroy();
    // [EN] By name: lottie.destroy() without one destroys every animation of the app. [CN] 按名称：不带名称会销毁 App 的所有动画。
    this.lottieItem.destroy(this.name);
  }

  protected applySpeed(): void {
    // [EN] lottie-ohos at speed 0 pauses itself and does not continue at 1 (seen on the emulator): pause and play instead.
    // [CN] lottie-ohos 速度为 0 时会自行暂停，设回 1 也不会继续（模拟器实测）：改用 pause 与 play。
    if (this.paused) {
      if (!this.lottieItem.isPaused) {
        this.heldByPause = true;
        this.lottieItem.pause();
      }
      return;
    }
    this.lottieItem.setSpeed(this.speedValue);
    if (this.heldByPause) {
      this.heldByPause = false;
      this.lottieItem.play();
    }
  }

  protected applyLoops(): void {
    this.lottieItem.loop = this.loopsValue;
  }
}

/** [EN] The Lottie JSON at an http(s) URL, or undefined (needs ohos.permission.INTERNET). [CN] http(s) 地址的 Lottie JSON，失败时为 undefined（需要 ohos.permission.INTERNET）。 */
async function cylRemoteLottieData(url: string): Promise<Object | undefined> {
  const request = http.createHttp();
  try {
    const response = await request.request(url, { expectDataType: http.HttpDataType.STRING });
    return response.responseCode === 200 ? JSON.parse(response.result as string) as Object : undefined;
  } catch (e) {
    return undefined;
  } finally {
    request.destroy();
  }
}

/** [EN] The Lottie JSON of a source, or undefined. [CN] 来源的 Lottie JSON，没有时为 undefined。 */
function cylLottieData(context: Context, source: CYLAnimatedItemSource): Object | undefined {
  try {
    if (source.inlineJSON !== undefined) {
      return JSON.parse(source.inlineJSON) as Object;
    }
    const bytes = source.rawFileContent(context.resourceManager);
    if (bytes === undefined) {
      return undefined;
    }
    return JSON.parse(util.TextDecoder.create('utf-8').decodeToString(bytes)) as Object;
  } catch (e) {
    return undefined;
  }
}

/** [EN] The Lottie engine view. [CN] Lottie 引擎视图。 */
@Component
export struct CYLAnimatedItemLottieView {
  state: CYLAnimatedItemEngineState = new CYLAnimatedItemEngineState();
  private unlisten?: () => void;
  private cylLifecycle: LifecycleController<CYLAnimatedItemLottieView> | undefined = undefined;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context2D: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private binding: CYLAnimatedItemEngineBinding = new CYLAnimatedItemEngineBinding();
  private loadedUrl: string = '';
  /** [EN] Counts releases: a download that finishes after one is dropped. [CN] 释放次数：释放之后才完成的下载会被丢弃。 */
  private loadGeneration: number = 0;
  private canvasReady: boolean = false;

  aboutToAppear(): void {
    this.cylLifecycle = new LifecycleController<CYLAnimatedItemLottieView>(this);
    this.cylLifecycle.registry.addDeallocCallback<CYLAnimatedItemLottieView>((owner: CYLAnimatedItemLottieView) => owner.cylTeardown(), { key: 'cyl.lottie.teardown' });
    this.cylLifecycle.aboutToAppear();
    this.unlisten = this.state.listen(() => this.cylStateChanged());
  }

  aboutToDisappear(): void {
    this.cylLifecycle?.aboutToDisappear();
  }

  // [EN] The teardown block (CYLDeallocBlockExecutor), run by `aboutToDisappear`. [CN] 销毁块（CYLDeallocBlockExecutor），由 `aboutToDisappear` 运行。
  private cylTeardown(): void {
    this.unlisten?.();
    this.cylRelease();
  }

  /** [EN] Releases the handed-out player and drops a download in progress. [CN] 释放已交出的播放器，并丢弃进行中的下载。 */
  private cylRelease(): void {
    this.loadGeneration += 1;
    this.binding.release();
  }

  cylStateChanged(): void {
    if (this.state.source.url !== this.loadedUrl) {
      // [EN] A new file (e.g. the dark one after a color mode change). [CN] 新文件（如切换深色模式后的文件）。
      this.cylRelease();
      this.cylLoad();
      return;
    }
    this.binding.update(this.state);
  }

  private cylLoad(): void {
    if (!this.canvasReady) {
      return;
    }
    const source = this.state.source;
    this.loadedUrl = source.url;
    const context = this.getUIContext().getHostContext();
    cylLottieCount += 1;
    const name = `cyl-animated-item-lottie-${cylLottieCount}`;
    if (/^https?:\/\//i.test(source.path)) {
      // [EN] A remote file: @ohos/lottie reads `path` as a local asset only (seen on the emulator: "GetAsset failed", no
      //      request sent), so the item downloads the JSON itself. Until it arrives the item keeps its still image.
      // [CN] 远程文件：@ohos/lottie 只把 `path` 当本地资源读取（模拟器上为 "GetAsset failed"，没有发出请求），因此由本组件下载 JSON。
      //      下载完成前条目保留静态图片。
      const generation = this.loadGeneration;
      cylRemoteLottieData(source.path).then((remote: Object | undefined) => {
        if (generation !== this.loadGeneration) {
          return;
        }
        if (remote === undefined) {
          this.binding.failed(this.state, CYL_RESOURCE_NOT_FOUND);
          return;
        }
        const item: AnimationItem = lottie.loadAnimation({
          container: this.context2D, renderer: 'canvas', loop: false, autoplay: false, name: name, animationData: remote
        });
        item.addEventListener('data_failed', () => this.binding.failed(this.state, CYL_RESOURCE_DECODE_FAILED));
        this.cylReady(new CYLAnimatedItemLottiePlayer(source, item, name));
      });
      return;
    }
    const data = context === undefined ? undefined : cylLottieData(context, source);
    if (context === undefined || data === undefined) {
      this.binding.failed(this.state, CYL_RESOURCE_NOT_FOUND);
      return;
    }
    const directory = source.directory;
    const item: AnimationItem = lottie.loadAnimation({
      container: this.context2D,
      renderer: 'canvas',
      loop: false,
      autoplay: false,
      name: name,
      animationData: data,
      imageAssetDelegate: (imagePath: string, callback: (err: BusinessError, data: image.PixelMap) => void) => {
        const file = imagePath.split('/').pop() ?? imagePath;
        const candidates: string[] = [directory + imagePath, directory + file, file];
        for (const candidate of candidates) {
          try {
            const bytes = context.resourceManager.getRawFileContentSync(candidate);
            const imageSource = image.createImageSource(bytes.buffer as ArrayBuffer);
            imageSource.createPixelMap().then((pixelMap: image.PixelMap) => {
              imageSource.release();
              callback(new Error() as BusinessError, pixelMap);
            });
            return;
          } catch (e) {
            // [EN] Try the next location. [CN] 尝试下一个位置。
          }
        }
      }
    });
    item.addEventListener('data_failed', () => this.binding.failed(this.state, CYL_RESOURCE_DECODE_FAILED));
    this.cylReady(new CYLAnimatedItemLottiePlayer(source, item, name));
  }

  /** [EN] Hands the player out; restoring colors reloads the file through it. [CN] 交出播放器；恢复颜色时通过它重新加载文件。 */
  private cylReady(player: CYLAnimatedItemLottiePlayer): void {
    player.reload = () => {
      this.cylRelease();
      this.cylLoad();
    };
    this.binding.ready(this.state, player);
  }

  build() {
    Canvas(this.context2D)
      .width(this.state.width)
      .height(this.state.height)
      .onReady(() => {
        this.canvasReady = true;
        this.cylLoad();
      })
      // [EN] The canvas never takes the item's taps. [CN] 画布不拦截条目的点击。
      .hitTestBehavior(HitTestMode.Transparent)
      .accessibilityLevel('no')
  }
}

@Builder
function cylLottieEngineView(state: CYLAnimatedItemEngineState) {
  CYLAnimatedItemLottieView({ state: state })
}

/**
 * [EN] The Lottie engine: `register()` once (for example in `EntryAbility.onCreate`).
 * [CN] Lottie 引擎：调用一次 `register()`（例如在 `EntryAbility.onCreate` 中）。
 */
export class CYLAnimatedItemLottie {
  static register(): void {
    CYLAnimatedItemEngineViews.register('Lottie', wrapBuilder(cylLottieEngineView));
  }
}
