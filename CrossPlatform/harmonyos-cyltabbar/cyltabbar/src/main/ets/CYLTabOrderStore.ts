/**
 * [EN] The saved tab order of the More sheet (docs/More-Sheet.md, "Saving and applying"): a JSON text of identifiers under
 *      a key. The storage is an interface, so that this file runs without ArkUI; CYLTabOrderPreferences.ets implements it
 *      with @ohos.data.preferences. With an empty key the library stores and reads nothing. The library's UI does not use
 *      this file yet.
 * [CN] 「更多」面板保存的 Tab 顺序（docs/More-Sheet.md「Saving and applying」）：以某个 key 保存标识的 JSON 文本。存储是接口，因此本文件
 *      无需 ArkUI 即可运行；CYLTabOrderPreferences.ets 用 @ohos.data.preferences 实现它。key 为空时库不存也不读。库的界面尚未使用本文件。
 */
import { cylMoreSheetIsDefault, cylMoreSheetParse } from './CYLMoreSheetOrder';

/** [EN] The preferences store of the saved orders. [CN] 保存顺序的 preferences 名称。 */
export const CYL_TAB_ORDER_PREFERENCES_NAME: string = 'cyl_tab_order';

/** [EN] The default of `tabOrderStorageKey`. [CN] `tabOrderStorageKey` 的默认值。 */
export const CYL_DEFAULT_TAB_ORDER_STORAGE_KEY: string = 'cyl.tabOrder.CYLTabBarController';

/** [EN] A key-value store of texts; writing null removes the key. [CN] 文本键值存储；写入 null 表示删除该 key。 */
export interface CYLTabOrderStorage {
  read(key: string): string | null;

  write(key: string, value: string | null): void;
}

export class CYLTabOrderStore {
  private storage: CYLTabOrderStorage;

  constructor(storage: CYLTabOrderStorage) {
    this.storage = storage;
  }

  /** [EN] The stored JSON value, or null; `cylMoreSheetDecode` judges it. [CN] 保存的 JSON 值或 null，由 `cylMoreSheetDecode` 判断。 */
  savedOrder(key: string | null | undefined): Object | null {
    if (!key) {
      return null;
    }
    return cylMoreSheetParse(this.storage.read(key));
  }

  /** [EN] Saves `order`; null clears the saved order. [CN] 保存 `order`；null 表示清除。 */
  save(order: string[] | null, key: string | null | undefined): void {
    if (!key) {
      return;
    }
    this.storage.write(key, order === null ? null : JSON.stringify(order));
  }
}

/**
 * [EN] One move in the list: `next` is what `cylMoreSheetMoveNative` returned. A changed order is saved (the app's own
 *      order, `current`, as nothing) and reported; a refused move or an unchanged one does neither. Returns the order now.
 * [CN] 列表中的一次移动：`next` 为 `cylMoreSheetMoveNative` 的结果。顺序有变化时保存（App 自身顺序 `current` 不做存储）并上报；
 *      被拒绝或无变化时两者都不做。返回当前顺序。
 */
export function cylCommitTabOrder(store: CYLTabOrderStore, key: string, shown: string[], next: string[] | null,
  current: string[], report: (identifiers: string[]) => void): string[] {
  if (next === null || cylMoreSheetIsDefault(next, shown)) {
    return shown;
  }
  store.save(cylMoreSheetIsDefault(next, current) ? null : next, key);
  report(next.slice());
  return next;
}

/**
 * [EN] Clears the saved order and returns the app's own, `current`; reports once, and only when a saved order existed or
 *      `shown` differed.
 * [CN] 清除保存的顺序并返回 App 自身顺序 `current`；仅当原先有保存的顺序或 `shown` 不同时上报一次。
 */
export function cylClearTabOrder(store: CYLTabOrderStore, key: string, shown: string[], current: string[],
  report: (identifiers: string[]) => void): string[] {
  const hadSavedOrder = store.savedOrder(key) !== null;
  store.save(null, key);
  const next = current.slice();
  if (hadSavedOrder || !cylMoreSheetIsDefault(shown, current)) {
    report(next.slice());
  }
  return next;
}
