/**
 * [EN] The storage of CYLTabOrderStore in @ohos.data.preferences. A failed call is logged; a failed read gives no saved
 *      order. The library's UI does not use it yet.
 * [CN] 用 @ohos.data.preferences 实现 CYLTabOrderStore 的存储。调用失败时记录日志；读取失败视为没有保存的顺序。库的界面尚未使用它。
 */
import { preferences } from '@kit.ArkData';
import { CYL_TAB_ORDER_PREFERENCES_NAME, CYLTabOrderStorage } from './CYLTabOrderStore';

export class CYLTabOrderPreferences implements CYLTabOrderStorage {
  private store?: preferences.Preferences;

  constructor(context: Context) {
    try {
      this.store = preferences.getPreferencesSync(context, { name: CYL_TAB_ORDER_PREFERENCES_NAME });
    } catch (error) {
      this.warn('opened', error as Error);
    }
  }

  read(key: string): string | null {
    try {
      const value = this.store?.getSync(key, '') as string | undefined;
      return value ? value : null;
    } catch (error) {
      this.warn('read', error as Error);
      return null;
    }
  }

  write(key: string, value: string | null): void {
    try {
      if (value === null) {
        this.store?.deleteSync(key);
      } else {
        this.store?.putSync(key, value);
      }
      this.store?.flush().catch((error: Error) => this.warn('written to disk', error));
    } catch (error) {
      this.warn('written', error as Error);
    }
  }

  private warn(what: string, error: Error): void {
    console.warn(`CYLTabBarController: the tab order was not ${what}: ${error.message}`);
  }
}
