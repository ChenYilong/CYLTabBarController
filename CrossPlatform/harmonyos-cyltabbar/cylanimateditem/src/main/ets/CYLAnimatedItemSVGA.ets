/**
 * [EN] The SVGA engine of CYLAnimatedItemView: SVGA 2.x files (a rawfile path or an http(s) URL) parsed and drawn on an
 *      ArkUI Canvas by the component's own decoder and renderer (svga/), driven by a timed player (speed, loop, any
 *      progress, the end of a pass). No third-party library. `CYLAnimatedItemSVGA.register()` makes items play ".svga"
 *      files. Moved from cyltabbar's CYLSVGAView and CYLTableViewPlaceHolder's CYLSVGAPlaceholderItemAnimator (the same
 *      decoder and renderer; progress 1 is the last frame).
 * [CN] CYLAnimatedItemView 的 SVGA 引擎：SVGA 2.x 文件（rawfile 路径或 http(s) 地址）由组件自带的解码器与渲染器（svga/）解析并绘制在
 *      ArkUI Canvas 上，由定时播放器驱动（速度、循环、任意进度、一遍结束）。不依赖第三方库。`CYLAnimatedItemSVGA.register()` 使条目播放
 *      ".svga" 文件。从 cyltabbar 的 CYLSVGAView 与 CYLTableViewPlaceHolder 的 CYLSVGAPlaceholderItemAnimator 迁移而来（同一解码器与渲染器；进度
 *      1 为最后一帧）。
 */
import { AbilityConstant, Configuration, EnvironmentCallback } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { http } from '@kit.NetworkKit';
import { CYLAnimatedItemEngineBinding, CYLAnimatedItemTimedPlayer } from './CYLAnimatedItemPlayer';
import { CYLAnimatedItemSource } from './CYLAnimatedItemSource';
import { CYL_RESOURCE_DECODE_FAILED, CYL_RESOURCE_NOT_FOUND } from './CYLAnimatedItemMissing';
import { CYLAnimatedItemEngineState, CYLAnimatedItemEngineViews } from './CYLAnimatedItemEngine';
import { CYLSVGAMovie, cylLoadSVGAMovie } from './svga/CYLSVGAMovie';
import { CYLAnimatedItemSharedLoads, CYLAnimatedItemSharedUse, cylAnimatedItemShareKey, cylAnimatedItemUseShared } from './CYLAnimatedItemSharedLoads';
import { cylDrawSVGAFrame } from './svga/CYLSVGARenderer';
import { cylSVGADurationMs, cylSVGAFrameAt } from './CYLAnimatedItemSVGATiming';

/**
 * [EN] The bytes of an SVGA file: an http(s) URL (the app needs ohos.permission.INTERNET), else the app's rawfile.
 * [CN] SVGA 文件的字节：http(s) 地址（App 需要 ohos.permission.INTERNET），否则为 App 的 rawfile。
 */
async function cylReadSVGA(context: Context, source: CYLAnimatedItemSource): Promise<Uint8Array | undefined> {
  if (/^https?:\/\//.test(source.path)) {
    let request: http.HttpRequest;
    try {
      request = http.createHttp();
    } catch (error) {
      return undefined;
    }
    try {
      const response = await request.request(source.path, { expectDataType: http.HttpDataType.ARRAY_BUFFER });
      if (response.responseCode < 200 || response.responseCode >= 300) {
        return undefined;
      }
      return new Uint8Array(response.result as ArrayBuffer);
    } finally {
      request.destroy();
    }
  }
  return source.rawFileContent(context.resourceManager);
}

/** [EN] The movie's PNG images as pixel maps; a broken image is left out. [CN] 动画中的 PNG 图片转为 PixelMap；损坏的图片会被略过。 */
async function cylDecodeSVGABitmaps(movie: CYLSVGAMovie): Promise<Map<string, image.PixelMap>> {
  const bitmaps = new Map<string, image.PixelMap>();
  for (const key of Array.from(movie.images.keys())) {
    const bytes = movie.images.get(key);
    if (bytes === undefined) {
      continue;
    }
    try {
      const imageSource = image.createImageSource(bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer);
      bitmaps.set(key, await imageSource.createPixelMap());
      await imageSource.release();
    } catch (error) {
      // [EN] Skip a broken image. [CN] 略过损坏的图片。
    }
  }
  return bitmaps;
}

/** [EN] A parsed SVGA file with its decoded images. [CN] 解析后的 SVGA 文件及其解码后的图片。 */
class CYLSVGAFile {
  movie: CYLSVGAMovie;
  bitmaps: Map<string, image.PixelMap>;

  constructor(movie: CYLSVGAMovie, bitmaps: Map<string, image.PixelMap>) {
    this.movie = movie;
    this.bitmaps = bitmaps;
  }
}

/** [EN] The message of the error for a file that is not there. [CN] 文件不存在时的错误信息。 */
const CYL_SVGA_NO_BYTES = 'no bytes';

/** [EN] Reads, parses and decodes one SVGA file. [CN] 读取、解析并解码一个 SVGA 文件。 */
async function cylLoadSVGAFile(context: Context, source: CYLAnimatedItemSource): Promise<CYLSVGAFile> {
  const bytes = await cylReadSVGA(context, source);
  if (bytes === undefined) {
    throw new Error(CYL_SVGA_NO_BYTES);
  }
  const movie = await cylLoadSVGAMovie(bytes);
  return new CYLSVGAFile(movie, await cylDecodeSVGABitmaps(movie));
}

/**
 * [EN] The SVGA files of the app's rawfiles, shared by the views that show them (B33, docs/Animated-Item.md): a view only
 *      reads the movie and draws its images, so the views of one file need one parse and one set of images. Files no
 *      view shows are kept while their decoded pixels add up to at most `CYL_SVGA_IDLE_BYTES` (the owner's decision of
 *      2026-12-12, "byte cap", after "keep nothing unused" of 2026-12-11 measured no gain): 8 MB, which holds the six files of the
 *      measured screen (5.03 MB) and is less than one full-screen bitmap of the measured device (1260 x 2720 x 4 bytes,
 *      13.7 MB). Over the cap the oldest unused file is released; a file larger than the cap is released with its last
 *      view; all unused files are released when the system reports a memory level (any level). A file a view shows is
 *      never released and does not count. A remote file is not shared (its content may change).
 * [CN] App rawfile 中的 SVGA 文件，由显示它们的视图共用（B33，docs/Animated-Item.md）：视图只读取动画并绘制其中的图片，因此同一文件的
 *      多个视图只需解析一次、解码一组图片。没有视图显示的文件在其解码后像素之和不超过 `CYL_SVGA_IDLE_BYTES` 时保留（所有者 2026-12-12
 *      的决定“字节上限”，此前 2026-12-11 的“未使用的一律不保留”经测量没有收益）：8 MB，可容纳被测页面的六个文件（5.03 MB），且小于被测设备的一张全屏位图
 *      （1260 x 2720 x 4 字节，13.7 MB）。超过上限时释放最旧的未使用文件；大于上限的文件随最后一个视图释放；系统报告内存级别（任意级别）时
 *      释放所有未使用的文件。视图正在显示的文件不会被释放，也不计入上限。远程文件不共用（其内容可能变化）。
 */
const CYL_SVGA_IDLE_BYTES = 8 * 1024 * 1024;
function cylReleaseSVGAFile(file: CYLSVGAFile): void {
  file.bitmaps.forEach((bitmap: image.PixelMap) => {
    bitmap.release();
  });
  file.bitmaps.clear();
}

const CYL_SVGA_FILES: CYLAnimatedItemSharedLoads<CYLSVGAFile> =
  new CYLAnimatedItemSharedLoads<CYLSVGAFile>(CYL_SVGA_IDLE_BYTES, (file: CYLSVGAFile) => {
    let bytes = 0;
    file.bitmaps.forEach((bitmap: image.PixelMap) => {
      bytes += bitmap.getPixelBytesNumber();
    });
    return bytes;
  }, cylReleaseSVGAFile);

/** [EN] The process's memory levels release the unused files. [CN] 进程的内存级别通知会释放未使用的文件。 */
const CYL_SVGA_MEMORY_LISTENER: EnvironmentCallback = {
  onConfigurationUpdated(config: Configuration): void {
  },
  onMemoryLevel(level: AbilityConstant.MemoryLevel): void {
    CYL_SVGA_FILES.releaseIdle();
  }
};

let cylSVGAListensForMemory = false;

/** [EN] Listens for memory levels, once per process. [CN] 监听内存级别，每个进程一次。 */
function cylListenForMemory(context: Context): void {
  if (cylSVGAListensForMemory) {
    return;
  }
  cylSVGAListensForMemory = true;
  try {
    context.getApplicationContext().on('environment', CYL_SVGA_MEMORY_LISTENER);
  } catch (error) {
    // [EN] Without the listener the byte cap still bounds the unused files. [CN] 没有监听时，字节上限仍然限制未使用的文件。
  }
}

/**
 * [EN] The player of an SVGA movie: `onFrame` draws a frame.
 * [CN] SVGA 动画的播放器：`onFrame` 绘制一帧。
 */
export class CYLAnimatedItemSVGAPlayer extends CYLAnimatedItemTimedPlayer {
  readonly movie: CYLSVGAMovie;
  readonly bitmaps: Map<string, image.PixelMap>;
  onFrame?: (frame: number) => void;
  private shownFrame: number = -1;
  /** [EN] Gives shared images back; without it the player owns `bitmaps` and releases them. [CN] 归还共用的图片；没有它时播放器拥有 `bitmaps` 并负责释放。 */
  private releaseShared?: () => void;

  constructor(source: CYLAnimatedItemSource, movie: CYLSVGAMovie, bitmaps: Map<string, image.PixelMap>, releaseShared?: () => void) {
    super('SVGA', source);
    this.movie = movie;
    this.bitmaps = bitmaps;
    this.releaseShared = releaseShared;
  }

  protected get durationMs(): number {
    return cylSVGADurationMs(this.movie.frames, this.movie.fps);
  }

  protected render(): void {
    const frame = cylSVGAFrameAt(this.movie.frames, this.progressValue);
    if (frame !== this.shownFrame) {
      this.shownFrame = frame;
      this.onFrame?.(frame);
    }
  }

  destroy(): void {
    super.destroy();
    this.onFrame = undefined;
    const releaseShared = this.releaseShared;
    if (releaseShared !== undefined) {
      // [EN] Other views of the file still draw these images. [CN] 该文件的其他视图仍在绘制这些图片。
      this.releaseShared = undefined;
      releaseShared();
      return;
    }
    this.bitmaps.forEach((bitmap: image.PixelMap) => {
      bitmap.release();
    });
    this.bitmaps.clear();
  }
}

/** [EN] The SVGA engine view. [CN] SVGA 引擎视图。 */
@Component
export struct CYLAnimatedItemSVGAView {
  state: CYLAnimatedItemEngineState = new CYLAnimatedItemEngineState();
  private unlisten?: () => void;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private binding: CYLAnimatedItemEngineBinding = new CYLAnimatedItemEngineBinding();
  private loadedUrl: string = '';
  private canvasReady: boolean = false;
  /** [EN] The view is gone: a load that ends now gives its file back and builds no player. [CN] 视图已经消失：此时结束的加载归还文件，不再创建播放器。 */
  private disappeared: boolean = false;

  aboutToAppear(): void {
    this.unlisten = this.state.listen(() => this.cylStateChanged());
  }

  aboutToDisappear(): void {
    this.disappeared = true;
    this.unlisten?.();
    this.binding.release();
  }

  cylStateChanged(): void {
    if (this.state.source.url !== this.loadedUrl) {
      this.binding.release();
      if (this.canvasReady) {
        this.context.clearRect(0, 0, this.state.width, this.state.height);
        this.cylLoad();
      }
      return;
    }
    this.binding.update(this.state);
  }

  /** [EN] The last read found no file (the reason of a failure is "not found"). [CN] 最近一次读取没有找到文件（失败原因为 "not found"）。 */
  private cylMissingFile: boolean = false;

  private cylLoad(): void {
    const source = this.state.source;
    this.loadedUrl = source.url;
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.binding.failed(this.state);
      return;
    }
    this.cylDecode(context, source).catch(() => {
      if (source.url === this.loadedUrl) {
        this.binding.failed(this.state, this.cylMissingFile ? CYL_RESOURCE_NOT_FOUND : CYL_RESOURCE_DECODE_FAILED);
      }
    });
  }

  private async cylDecode(context: Context, source: CYLAnimatedItemSource): Promise<void> {
    // [EN] A rawfile is shared by its path; a remote file is loaded for this view alone. A view that went away or took
    //      another file while this one loaded gets no use (its binding was released before there was a player, so a
    //      player built now would never be destroyed): `cylAnimatedItemUseShared` gives the file back.
    // [CN] rawfile 按路径共用；远程文件只为本视图加载。加载期间已经消失或换了文件的视图得不到使用（它的 binding 在播放器出现之前就已
    //      释放，此时创建的播放器永远不会被销毁）：`cylAnimatedItemUseShared` 会归还文件。
    const key = cylAnimatedItemShareKey(source.path);
    if (key !== '') {
      cylListenForMemory(context);
    }
    let use: CYLAnimatedItemSharedUse<CYLSVGAFile> | undefined;
    try {
      use = await cylAnimatedItemUseShared<CYLSVGAFile>(CYL_SVGA_FILES, key, () => cylLoadSVGAFile(context, source),
        () => !this.disappeared && source.url === this.loadedUrl, cylReleaseSVGAFile);
      this.cylMissingFile = false;
    } catch (error) {
      this.cylMissingFile = (error as Error).message === CYL_SVGA_NO_BYTES;
      throw error as Error;
    }
    if (use === undefined) {
      return;
    }
    const held: CYLAnimatedItemSharedUse<CYLSVGAFile> = use;
    const movie = held.value.movie;
    const bitmaps = held.value.bitmaps;
    const player = new CYLAnimatedItemSVGAPlayer(source, movie, bitmaps, () => held.release());
    player.onFrame = (frame: number) => {
      cylDrawSVGAFrame(this.context, movie, bitmaps, frame, this.state.width, this.state.height);
    };
    cylDrawSVGAFrame(this.context, movie, bitmaps, 0, this.state.width, this.state.height);
    this.binding.ready(this.state, player);
  }

  build() {
    Canvas(this.context)
      .width(this.state.width)
      .height(this.state.height)
      .accessibilityLevel('no')
      .hitTestBehavior(HitTestMode.Transparent)
      .onReady(() => {
        this.canvasReady = true;
        this.cylLoad();
      })
  }
}

@Builder
function cylSVGAEngineView(state: CYLAnimatedItemEngineState) {
  CYLAnimatedItemSVGAView({ state: state })
}

/**
 * [EN] The SVGA engine: `register()` once (for example in `EntryAbility.onCreate`) and items play SVGA files.
 * [CN] SVGA 引擎：调用一次 `register()`（例如在 `EntryAbility.onCreate` 中），条目即可播放 SVGA 文件。
 */
export class CYLAnimatedItemSVGA {
  static register(): void {
    CYLAnimatedItemEngineViews.register('SVGA', wrapBuilder(cylSVGAEngineView));
  }
}
