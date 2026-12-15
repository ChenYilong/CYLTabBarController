/**
 * [EN] One loaded value per key, shared by the views that use it (B33, docs/Animated-Item.md): a list shows the same
 *      animation file in many tags, and each tag used to parse the file and decode its images again (an SVGA tag: about
 *      250 ms). `acquire` loads once per key and counts a user; `release` gives the use back. Values nobody uses are kept
 *      while their sizes (`sizeOf`, read once when the load ends) add up to at most `idleByteLimit` (a list that reuses
 *      its cells brings the same file back within moments); over that the oldest unused ones are given to `dispose`, and
 *      a value larger than the limit is never kept unused. `releaseIdle` gives every unused value to `dispose` (a memory
 *      warning). A value in use is never disposed and does not count towards the limit. A failed load is not kept.
 *      No timer, no platform API.
 * [CN] 每个 key 只加载一份值，由使用它的视图共用（B33，docs/Animated-Item.md）：列表中许多标签显示同一个动画文件，而此前每个标签都会重新
 *      解析文件并解码其中的图片（一个 SVGA 标签约 250 毫秒）。`acquire` 每个 key 只加载一次并记一次使用；`release` 归还这次使用。
 *      无人使用的值在其大小（`sizeOf`，加载结束时读取一次）之和不超过 `idleByteLimit` 时保留（复用单元格的列表很快会再次用到同一个文件）；
 *      超出时最旧的未使用值交给 `dispose`，大小超过上限的值在无人使用时不保留。`releaseIdle` 把所有未使用的值交给 `dispose`（内存警告）。
 *      使用中的值不会被释放，也不计入上限。加载失败的值不保留。不使用定时器，也不使用平台 API。
 */
class CYLAnimatedItemSharedLoad<T> {
  promise: Promise<T>;
  users: number = 0;
  loaded: boolean = false;
  value?: T;
  /** [EN] The size of the loaded value. [CN] 已加载值的大小。 */
  bytes: number = 0;
  /** [EN] Dropped from the cache while its load still ran: disposed when it ends. [CN] 加载尚未结束时已被移出缓存：加载结束后释放。 */
  dropped: boolean = false;

  constructor(promise: Promise<T>) {
    this.promise = promise;
  }
}

export class CYLAnimatedItemSharedLoads<T> {
  private readonly entries: Map<string, CYLAnimatedItemSharedLoad<T>> = new Map<string, CYLAnimatedItemSharedLoad<T>>();
  /** [EN] The loaded keys nobody uses, oldest first. [CN] 已加载且无人使用的 key，最旧的在前。 */
  private idle: string[] = [];
  private idleByteCount: number = 0;
  private readonly idleByteLimit: number;
  private readonly sizeOf: (value: T) => number;
  private readonly dispose: (value: T) => void;

  constructor(idleByteLimit: number, sizeOf: (value: T) => number, dispose: (value: T) => void) {
    this.idleByteLimit = Math.max(0, idleByteLimit);
    this.sizeOf = sizeOf;
    this.dispose = dispose;
  }

  /** [EN] The number of keys kept (in use, loading or unused). [CN] 保留的 key 数量（使用中、加载中或未使用）。 */
  get size(): number {
    return this.entries.size;
  }

  /** [EN] The summed size of the values kept that nobody uses. [CN] 保留的未使用值的大小之和。 */
  get idleBytes(): number {
    return this.idleByteCount;
  }

  /** [EN] The summed size of the loaded values in use. [CN] 使用中的已加载值的大小之和。 */
  get usedBytes(): number {
    let bytes = 0;
    this.entries.forEach((entry: CYLAnimatedItemSharedLoad<T>) => {
      if (entry.loaded && entry.users > 0) {
        bytes += entry.bytes;
      }
    });
    return bytes;
  }

  /**
   * [EN] The value of `key`, loaded by `load` when it is not kept. Every call that resolves is one use: give it back
   *      with `release(key)`. A call that rejects is no use.
   * [CN] `key` 的值；未保留时由 `load` 加载。每次成功的调用算一次使用：用 `release(key)` 归还。失败的调用不算使用。
   */
  acquire(key: string, load: () => Promise<T>): Promise<T> {
    let entry = this.entries.get(key);
    if (entry === undefined) {
      const created = new CYLAnimatedItemSharedLoad<T>(load());
      entry = created;
      this.entries.set(key, created);
      created.promise.then((value: T) => {
        created.loaded = true;
        created.value = value;
        if (created.dropped) {
          this.dispose(value);
          return;
        }
        created.bytes = Math.max(0, this.sizeOf(value));
        if (created.users <= 0) {
          // [EN] Its last view left while it loaded. [CN] 加载期间最后一个视图已经离开。
          this.becameIdle(key, created);
        }
      }, () => {
        // [EN] A failed load is tried again by the next view. [CN] 加载失败时，下一个视图会重新加载。
        if (this.entries.get(key) === created) {
          this.entries.delete(key);
        }
      });
    }
    const used = entry;
    if (used.users <= 0 && used.loaded) {
      // [EN] An unused value is in use again: it no longer counts as unused. [CN] 未使用的值再次被使用：不再计入未使用。
      const before = this.idle.length;
      this.idle = this.idle.filter((k: string) => k !== key);
      if (this.idle.length < before) {
        this.idleByteCount -= used.bytes;
      }
    }
    used.users += 1;
    return used.promise.then((value: T) => value, (error: Error) => {
      used.users -= 1;
      throw error;
    });
  }

  /** [EN] Gives back one use of `key`. [CN] 归还 `key` 的一次使用。 */
  release(key: string): void {
    const entry = this.entries.get(key);
    if (entry === undefined || entry.users <= 0) {
      return;
    }
    entry.users -= 1;
    if (entry.users > 0 || !entry.loaded) {
      // [EN] A value still loading is placed when its load ends. [CN] 仍在加载的值在加载结束时再处理。
      return;
    }
    this.becameIdle(key, entry);
  }

  /**
   * [EN] Disposes every value nobody uses (a memory warning). A value in use stays; one still loading without a view
   *      is disposed when its load ends.
   * [CN] 释放所有无人使用的值（内存警告）。使用中的值保留；仍在加载且没有视图的值在加载结束时释放。
   */
  releaseIdle(): void {
    Array.from(this.entries.keys()).forEach((key: string) => {
      const entry = this.entries.get(key) as CYLAnimatedItemSharedLoad<T>;
      if (entry.users > 0) {
        return;
      }
      this.entries.delete(key);
      if (entry.loaded) {
        this.dispose(entry.value as T);
      } else {
        entry.dropped = true;
      }
    });
    this.idle = [];
    this.idleByteCount = 0;
  }

  /** [EN] A loaded value lost its last user. [CN] 已加载的值失去了最后一个使用者。 */
  private becameIdle(key: string, entry: CYLAnimatedItemSharedLoad<T>): void {
    if (entry.bytes > this.idleByteLimit) {
      // [EN] Larger than the whole limit: not kept unused. [CN] 大于整个上限：无人使用时不保留。
      this.entries.delete(key);
      this.dispose(entry.value as T);
      return;
    }
    this.idle.push(key);
    this.idleByteCount += entry.bytes;
    while (this.idleByteCount > this.idleByteLimit) {
      const oldest = this.idle.shift() as string;
      const evicted = this.entries.get(oldest) as CYLAnimatedItemSharedLoad<T>;
      this.entries.delete(oldest);
      this.idleByteCount -= evicted.bytes;
      this.dispose(evicted.value as T);
    }
  }
}

/**
 * [EN] The key a file is shared by: its path for a file of the app, '' for a remote (http or https) file, which is
 *      loaded for one view alone (its content may change).
 * [CN] 文件共用时使用的 key：App 内文件为其路径；远程（http 或 https）文件为 ''，只为单个视图加载（其内容可能变化）。
 */
export function cylAnimatedItemShareKey(path: string): string {
  return /^https?:\/\//.test(path) ? '' : path;
}

/**
 * [EN] One view's use of a loaded value: `release` gives it back, once however often it is called.
 * [CN] 一个视图对已加载值的一次使用：`release` 归还它，无论调用多少次都只归还一次。
 */
export class CYLAnimatedItemSharedUse<T> {
  readonly value: T;
  private giveBack?: () => void;

  constructor(value: T, giveBack: () => void) {
    this.value = value;
    this.giveBack = giveBack;
  }

  release(): void {
    const giveBack = this.giveBack;
    this.giveBack = undefined;
    giveBack?.();
  }
}

/**
 * [EN] What a view does to show a file: takes the value of `key` from `shared` (or, with key '', loads one of its own,
 *      which `disposeOwn` releases), then asks `stillWanted`. A view that went away or changed its file while the value
 *      loaded gets `undefined` and its use is given back at once, so no use is ever left without an owner.
 * [CN] 视图显示文件时的做法：从 `shared` 取得 `key` 的值（key 为 '' 时自行加载一份，由 `disposeOwn` 释放），然后询问 `stillWanted`。
 *      加载期间已经消失或更换了文件的视图得到 `undefined`，其使用立即归还，因此不会留下没有归属的使用。
 */
export async function cylAnimatedItemUseShared<T>(shared: CYLAnimatedItemSharedLoads<T>, key: string,
  load: () => Promise<T>, stillWanted: () => boolean, disposeOwn: (value: T) => void): Promise<CYLAnimatedItemSharedUse<T> | undefined> {
  let use: CYLAnimatedItemSharedUse<T>;
  if (key === '') {
    const own = await load();
    use = new CYLAnimatedItemSharedUse<T>(own, () => disposeOwn(own));
  } else {
    use = new CYLAnimatedItemSharedUse<T>(await shared.acquire(key, load), () => shared.release(key));
  }
  if (!stillWanted()) {
    use.release();
    return undefined;
  }
  return use;
}
