/**
 * [EN] CYLTabCardItemKind: a create row has the library's "add" icon, no dot and no check mark. [CN] 创建行使用库的「添加」图标，无红点与勾选。
 */
export enum CYLTabCardItemKind {
  Normal = 0,
  Create = 1,
}

/**
 * [EN] One row of the long-press card (docs/Tab-Card.md). `action` runs after the card is gone.
 * [CN] 长按卡片的一行（docs/Tab-Card.md）。`action` 在卡片消失后执行。
 */
export class CYLTabCardItem {
  /** [EN] The row's icon; none: no icon box. [CN] 行图标；未设置时没有图标框。 */
  image?: ResourceStr | PixelMap;
  /** [EN] A dot at the row's end. [CN] 行尾红点。 */
  showsUnreadDot: boolean = false;
  /** [EN] false: 40 % opacity, does nothing. [CN] false：40% 不透明度，无任何操作。 */
  enabled: boolean = true;
  kind: CYLTabCardItemKind = CYLTabCardItemKind.Normal;
  action?: (item: CYLTabCardItem) => void;
  readonly identifier: string;
  readonly title: string;

  constructor(identifier: string, title: string) {
    this.identifier = identifier;
    this.title = title;
  }
}
