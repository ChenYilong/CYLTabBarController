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
import { image } from '@kit.ImageKit';
import { http } from '@kit.NetworkKit';
import { CYLAnimatedItemEngineBinding, CYLAnimatedItemTimedPlayer } from './CYLAnimatedItemPlayer';
import { CYLAnimatedItemSource } from './CYLAnimatedItemSource';
import { CYL_RESOURCE_DECODE_FAILED, CYL_RESOURCE_NOT_FOUND } from './CYLAnimatedItemMissing';
import { CYLAnimatedItemEngineState, CYLAnimatedItemEngineViews } from './CYLAnimatedItemEngine';
import { CYLSVGAMovie, cylLoadSVGAMovie } from './svga/CYLSVGAMovie';
import { CYLAnimatedItemSharedLoads } from './CYLAnimatedItemSharedLoads';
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
 * [EN] The SVGA files of the app's rawfiles in use, shared by the views that show them (B33, docs/Animated-Item.md): a view
 *      only reads the movie and draws its images, so the views of one file need one parse and one set of images. Up to
 *      `CYL_SVGA_IDLE_FILES` files no view shows are kept, for a list that brings the same file back while it scrolls.
 *      A remote file is not shared (its content may change).
 * [CN] 正在使用的 App rawfile 中的 SVGA 文件，由显示它们的视图共用（B33，docs/Animated-Item.md）：视图只读取动画并绘制其中的图片，
 *      因此同一文件的多个视图只需解析一次、解码一组图片。最多保留 `CYL_SVGA_IDLE_FILES` 个没有视图显示的文件，供滚动时反复出现同一文件的列表使用。
 *      远程文件不共用（其内容可能变化）。
 */
const CYL_SVGA_IDLE_FILES = 8;
const CYL_SVGA_FILES: CYLAnimatedItemSharedLoads<CYLSVGAFile> =
  new CYLAnimatedItemSharedLoads<CYLSVGAFile>(CYL_SVGA_IDLE_FILES, (file: CYLSVGAFile) => {
    file.bitmaps.forEach((bitmap: image.PixelMap) => {
      bitmap.release();
    });
    file.bitmaps.clear();
  });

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
    // [EN] A rawfile is shared by its path; a remote file is loaded for this view alone. [CN] rawfile 按路径共用；远程文件只为本视图加载。
    const key = /^https?:\/\//.test(source.path) ? '' : source.path;
    let file: CYLSVGAFile;
    try {
      file = key === '' ? await cylLoadSVGAFile(context, source)
        : await CYL_SVGA_FILES.acquire(key, () => cylLoadSVGAFile(context, source));
      this.cylMissingFile = false;
    } catch (error) {
      this.cylMissingFile = (error as Error).message === CYL_SVGA_NO_BYTES;
      throw error as Error;
    }
    const movie = file.movie;
    const bitmaps = file.bitmaps;
    const releaseShared: (() => void) | undefined = key === '' ? undefined : () => CYL_SVGA_FILES.release(key);
    // [EN] Also a view that went away while the file loaded: its binding was released before there was a player, so a
    //      player built now would never be destroyed and its use of the file never given back.
    // [CN] 文件加载期间已经消失的视图同样如此：它的 binding 在播放器出现之前就已释放，此时创建的播放器永远不会被销毁，对文件的使用也永远不会归还。
    if (this.disappeared || source.url !== this.loadedUrl) {
      if (releaseShared !== undefined) {
        releaseShared();
      } else {
        bitmaps.forEach((bitmap: image.PixelMap) => bitmap.release());
      }
      return;
    }
    const player = new CYLAnimatedItemSVGAPlayer(source, movie, bitmaps, releaseShared);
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
