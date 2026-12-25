/**
 * [EN] What `PlusSymmetry.test` asks of its fixture page, through AppStorage: "<run> <words>", the words among `saving`, `plain`,
 *      `badged`, `rtl`, `flat` and `glass`. A new value builds the page's content again.
 * [CN] `PlusSymmetry.test` 经 AppStorage 向夹具页面提出的设置："<run> <words>"，words 取自 `saving`、`plain`、`badged`、`rtl`、`flat`
 *      与 `glass`。新值会重新构建页面内容。
 */
export const CYL_SYMMETRY_SETTINGS: string = 'cylTestSymmetry';

/** [EN] Set to true while a sheet is open: a new title, a badge and a disabled tab. [CN] 面板打开时设为 true：新标题、角标与禁用的 Tab。 */
export const CYL_SYMMETRY_LIVE: string = 'cylTestSymmetryLive';

/** [EN] The key of the order a `saving` run stores; only the tests use it. [CN] `saving` 运行保存顺序所用的 key；仅测试使用。 */
export const CYL_SYMMETRY_TEST_KEY: string = 'cyl.tabOrder.symmetryTest';
