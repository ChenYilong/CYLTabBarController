/**
 * [EN] One loaded value per key, shared by the views that use it (B33, docs/Animated-Item.md): a list shows the same
 *      animation file in many tags, and each tag used to parse the file and decode its images again (an SVGA tag: about
 *      250 ms). `acquire` loads once per key and counts a user; `release` gives the use back. A value nobody uses is kept
 *      while at most `idleLimit` such values exist (a list that reuses its cells brings the same file back within moments);
 *      the oldest one over the limit is given to `dispose`. A failed load is not kept. No timer, no platform API.
 * [CN] 每个 key 只加载一份值，由使用它的视图共用（B33，docs/Animated-Item.md）：列表中许多标签显示同一个动画文件，而此前每个标签都会重新
 *      解析文件并解码其中的图片（一个 SVGA 标签约 250 毫秒）。`acquire` 每个 key 只加载一次并记一次使用；`release` 归还这次使用。
 *      无人使用的值在数量不超过 `idleLimit` 时保留（复用单元格的列表很快会再次用到同一个文件）；超出上限时最旧的一个交给 `dispose`。
 *      加载失败的值不保留。不使用定时器，也不使用平台 API。
 */
class CYLAnimatedItemSharedLoad<T> {
  promise: Promise<T>;
  users: number = 0;
  loaded: boolean = false;
  value?: T;
  /** [EN] Dropped from the cache while its load still ran: disposed when it ends. [CN] 加载尚未结束时已被移出缓存：加载结束后释放。 */
  dropped: boolean = false;

  constructor(promise: Promise<T>) {
    this.promise = promise;
  }
}

export class CYLAnimatedItemSharedLoads<T> {
  private readonly entries: Map<string, CYLAnimatedItemSharedLoad<T>> = new Map<string, CYLAnimatedItemSharedLoad<T>>();
  /** [EN] The keys nobody uses, oldest first. [CN] 无人使用的 key，最旧的在前。 */
  private idle: string[] = [];
  private readonly idleLimit: number;
  private readonly dispose: (value: T) => void;

  constructor(idleLimit: number, dispose: (value: T) => void) {
    this.idleLimit = Math.max(0, idleLimit);
    this.dispose = dispose;
  }

  /** [EN] The number of keys kept (in use or idle). [CN] 保留的 key 数量（使用中或空闲）。 */
  get size(): number {
    return this.entries.size;
  }

  /**
   * [EN] The value of `key`, loaded by `load` when no view holds it yet. Every call that resolves is one use: give it
   *      back with `release(key)`. A call that rejects is no use.
   * [CN] `key` 的值；还没有视图持有它时由 `load` 加载。每次成功的调用算一次使用：用 `release(key)` 归还。失败的调用不算使用。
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
        }
      }, () => {
        // [EN] A failed load is tried again by the next view. [CN] 加载失败时，下一个视图会重新加载。
        if (this.entries.get(key) === created) {
          this.entries.delete(key);
          this.idle = this.idle.filter((k: string) => k !== key);
        }
      });
    }
    const used = entry;
    used.users += 1;
    this.idle = this.idle.filter((k: string) => k !== key);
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
    if (entry.users > 0) {
      return;
    }
    this.idle.push(key);
    while (this.idle.length > this.idleLimit) {
      const oldest = this.idle.shift() as string;
      const dropped = this.entries.get(oldest);
      this.entries.delete(oldest);
      if (dropped === undefined) {
        continue;
      }
      if (dropped.loaded) {
        this.dispose(dropped.value as T);
      } else {
        dropped.dropped = true;
      }
    }
  }
}
