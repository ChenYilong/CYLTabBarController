/*
 * CYLConfigurationBadges.ts
 * cyltabbar
 *
 * Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
 */

/**
 * [EN] The badge keys of a configuration (docs/Configuration-File.md, "Badges in a configuration"), the same as Android's
 *      `CYLConfigurationBadges.kt`: plain TypeScript with no ArkUI import, so `node --test` runs it (cyltabbar/test). CYLTabBarConfiguration.ets
 *      turns the styles into `CYLBadge` objects.
 * [CN] 配置中的角标键（docs/Configuration-File.md，“配置中的角标”），与 Android 的 `CYLConfigurationBadges.kt` 相同：不导入 ArkUI 的纯 TypeScript，
 *      因此可以用 `node --test` 运行（cyltabbar/test）。CYLTabBarConfiguration.ets 把样式转为 `CYLBadge` 对象。
 */
export const CYLTabBarItemBadgeValue: string = 'CYLTabBarItemBadgeValue';
export const CYLTabBarItemBadgeAttributes: string = 'CYLTabBarItemBadgeAttributes';
export const CYLTabBarControllerBadgeAnimationType: string = 'CYLTabBarControllerBadgeAnimationType';
export const CYLTabBarItemBadgeBackgroundColor: string = 'CYLTabBarItemBadgeBackgroundColor';
export const CYLTabBarItemBadgePositionAdjustment: string = 'CYLTabBarItemBadgePositionAdjustment';

/** [EN] The ten `CYLBadgeAnimationType` names, in their order (index = raw value). [CN] 十个 `CYLBadgeAnimationType` 名称，按顺序（下标即原始值）。 */
const CYL_BADGE_ANIMATION_NAMES: string[] = ['none', 'scale', 'shake', 'bounce', 'breathe', 'leftrightonce', 'rightleftonce', 'fadeinonce', 'rollingonce', 'scaleonce'];

/**
 * [EN] The text of a badge value: a string as it is, a whole number without a fraction (5 and 5.0 -> "5"), anything else "".
 * [CN] 角标值的文字：字符串原样使用，整数不带小数（5 与 5.0 -> "5"），其他为 ""。
 */
export function cylBadgeText(value: Object | undefined | null): string {
  if (typeof value === 'string') {
    return value;
  }
  if (typeof value === 'number' && Number.isFinite(value)) {
    return Number.isInteger(value) ? `${Math.trunc(value)}` : `${value}`;
  }
  return '';
}

/**
 * [EN] The badge style of a tab or plus button map: its `CYLTabBarItemBadgeAttributes` with `CYLTabBarItemBadgeValue` as `value` (the value wins,
 *      so a Remote Config edit of the value keeps the style); undefined when the map sets neither key.
 * [CN] Tab 或 PlusButton map 的角标样式：其 `CYLTabBarItemBadgeAttributes`，并以 `CYLTabBarItemBadgeValue` 作为 `value`（值优先，所以 Remote Config
 *      只改值时保留样式）；两个键都没有时为 undefined。
 */
export function cylBadgeStyle(attributes: Record<string, Object> | undefined): Record<string, Object> | undefined {
  if (attributes === undefined || attributes === null) {
    return undefined;
  }
  const value = attributes[CYLTabBarItemBadgeValue];
  const map = attributes[CYLTabBarItemBadgeAttributes];
  const hasValue = value !== undefined && value !== null;
  const hasMap = map !== undefined && map !== null && typeof map === 'object' && !Array.isArray(map);
  if (!hasValue && !hasMap) {
    return undefined;
  }
  const style: Record<string, Object> = {};
  if (hasMap) {
    const record = map as Record<string, Object>;
    Object.keys(record).forEach((key: string) => {
      style[key] = record[key];
    });
  }
  style['value'] = cylBadgeText(hasValue ? value : style['value']);
  return style;
}

/**
 * [EN] The look a skin gives every tab's badge: `CYLTabBarItemBadgeBackgroundColor` as `color`, `CYLTabBarItemBadgePositionAdjustment` as
 *      `centerOffset`; the skin's value first, then the top level's. Empty when neither sets them.
 * [CN] 皮肤给所有 Tab 角标的外观：`CYLTabBarItemBadgeBackgroundColor` 作为 `color`，`CYLTabBarItemBadgePositionAdjustment` 作为 `centerOffset`；
 *      先取皮肤的值，再取顶层的值。都没有时为空。
 */
export function cylThemeBadgeStyle(theme: Record<string, Object> | undefined, configuration: Record<string, Object>): Record<string, Object> {
  const style: Record<string, Object> = {};
  const color = theme?.[CYLTabBarItemBadgeBackgroundColor] ?? configuration[CYLTabBarItemBadgeBackgroundColor];
  const offset = theme?.[CYLTabBarItemBadgePositionAdjustment] ?? configuration[CYLTabBarItemBadgePositionAdjustment];
  if (color !== undefined && color !== null) {
    style['color'] = color;
  }
  if (offset !== undefined && offset !== null) {
    style['centerOffset'] = offset;
  }
  return style;
}

/**
 * [EN] The raw value of the animation `CYLTabBarControllerBadgeAnimationType` names (a name in any letter case, or 0...9); undefined when missing
 *      or unknown, so the badges keep their own.
 * [CN] `CYLTabBarControllerBadgeAnimationType` 指定的动画的原始值（任意大小写的名称或 0...9）；缺省或无法识别时为 undefined，角标保留自己的动画。
 */
export function cylBadgeAnimationIndexOfName(value: Object | undefined | null): number | undefined {
  if (typeof value === 'number') {
    return Number.isInteger(value) && value >= 0 && value < CYL_BADGE_ANIMATION_NAMES.length ? value : undefined;
  }
  if (typeof value === 'string') {
    const index = CYL_BADGE_ANIMATION_NAMES.indexOf(value.trim().toLowerCase());
    return index >= 0 ? index : undefined;
  }
  return undefined;
}

/**
 * [EN] The style a tab's badge starts with: the skin's look, then the tab's own style over it.
 * [CN] Tab 角标的初始样式：先是皮肤的外观，其上为 Tab 自己的样式。
 */
export function cylMergedBadgeStyle(theme: Record<string, Object>, own: Record<string, Object>): Record<string, Object> {
  const merged: Record<string, Object> = {};
  Object.keys(theme).forEach((key: string) => {
    merged[key] = theme[key];
  });
  Object.keys(own).forEach((key: string) => {
    merged[key] = own[key];
  });
  return merged;
}
