/**
 * [EN] The texts of the More sheet in the example's language, under the keys the bar reads from its `strings` (docs/More-Sheet.md, "Strings"): the one place that maps them, shared by the
 *      main bar, the Symmetry page and the More sheet page, so every bar shows the sheet alike: every text in en, zh-Hans and zh-Hant; in another language what shared/strings_more.js has, else English. "Done" is the button, not the status word of the check-in days.
 * [CN] More 面板在示例语言中的文字，使用 TabBar 从 `strings` 读取的键（docs/More-Sheet.md「Strings」）：映射只在这里一处，主 TabBar、Symmetry 页面与 More 面板页面共用，因此每个 TabBar 显示的面板一致：en、zh-Hans、zh-Hant 有全部文字；其他语言显示 shared/strings_more.js 中已有的文字，其余为英文。
 *      「Done」是按钮，不是签到天数的状态词。
 */
const { t } = require('./cyl_demo_localization');

// [EN] The bar's string key -> the key of the example's tables. [CN] TabBar 的字符串键 -> 示例表中的键。
const CYL_SHEET_TEXTS = {
  Done: 'Done (button)',
  RestoreOrder: 'Restore order',
  Pinned: 'Pinned',
  NotInTheBar: 'Not in the bar',
  MoreSheetExplainer: 'Drag the handles to change the order. Rows above the line take the bar\'s slots.',
  ExpandSheet: 'Expand',
  CollapseSheet: 'Collapse',
  MoveUp: 'Move up',
  MoveDown: 'Move down',
};

/** [EN] The sheet's texts for the bar's `strings`, in the language in use. [CN] 供 TabBar 的 `strings` 使用的面板文字，使用当前语言。 */
function cylSheetStrings() {
  const strings = {};
  Object.keys(CYL_SHEET_TEXTS).forEach((key) => {
    strings[key] = t(CYL_SHEET_TEXTS[key]);
  });
  return strings;
}

module.exports = { CYL_SHEET_TEXTS, cylSheetStrings };
