import { CYLTabBarItemAttributes } from './CYLTabBarItem';

/**
 * [EN] Internal (not exported by Index.ets): a tab's attributes with what `CYLTabBarConfiguration` records before the image resolver
 *      replaces the names: whether `image` / `selectedImage` was a "system:" name, so 'automatic' still treats that state's image
 *      as a template.
 * [CN] 内部类型（Index.ets 不导出）：Tab 属性加上 `CYLTabBarConfiguration` 在图片解析器替换名称前记录的信息：`image` / `selectedImage`
 *      是否为 "system:" 名称，'automatic' 据此仍把该状态的图片当作模板。
 */
export interface CYLSymbolTabBarItemAttributes extends CYLTabBarItemAttributes {
  cylImageIsSystem?: boolean;
  cylSelectedImageIsSystem?: boolean;
}
