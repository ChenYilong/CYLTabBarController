# Demo tag list: faster first load / 演示 TagList：加快首次加载

## [EN] Plan

The demo tag list is as tall as its content inside one table cell, so the first visit of a tab builds every section at once.

1. CollectionViewClassifyMenu gets `appendSections(_:)`, which measures and inserts only the new sections
   ([CollectionViewClassifyMenu#119](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/119), release 1.120.0).
2. `Example/` shows 5 sections first. The table's load-more footer (`CYLRefreshAutoNormalFooter`) adds the next 5.
   `Example-Swift` and `Example-Swift-04` share the file and page the same way.
3. Measure the first visit of each tab before and after (Time Profiler, alternating runs).
4. Only if that is not enough: let the tag list be the page's scroll view, so UIKit reuses its cells. That also moves the
   page rows, pull to refresh, the placeholders and the tab bar scroll hiding, and changes a rule in
   `docs/instructions/examples.md`.

### Status (31 Dec 2026)

- Step 1: written. The append test passes on an iOS simulator. A test for overlapping reused cells is written, not run.
- Step 2: written, not built. `Example/` and `Example-Swift-04` require CollectionViewClassifyMenu-Swift 1.120.0, which is not
  released, so they do not build until it is. `Example-Swift` pins a commit of the pull request.
- Step 3: preliminary Debug numbers are in a PR comment (one round, iOS Simulator, Xcode 27.3):
  https://github.com/ChenYilong/CYLTabBarController/pull/960#issuecomment-8248787169. No Release number yet. An unchanged `master` builds for the baseline.
- Step 4: tried and removed (`79c8320c3`): it did not reduce the switch delay.

### TODO

- Release CollectionViewClassifyMenu 1.120.0, then update `Package.resolved`.
- Move the `Example-Swift` pin to the released commit.
- Build and run all three examples, measure step 3, and check by hand that the footer loads every section.
- The tag glass effect is now rebuilt only when its style or tint changes (`CYLLiquidGlass.swift`). Compiled by the
  `Example-Swift` build (simulator, Debug), not tested; no speed gain is measured. Apps that use the `CYLTabBarController-Swift` mirror get it only with a mirror release.
- The root demo no longer asks for the PAG trait (`Example/CYLTraits/Package.swift`: `traits: [.defaults, "Rive"]`), so
  `pag-ios` is not downloaded or built. The manifest parses (`swift package dump-package`); the demo is NOT built or run without it.
  Xcode 27 rewrote `Example/CYLTabBarControllerDemo.xcodeproj/project.pbxproj` on the owner's Mac (`objectVersion` 46 → 60); that change is not committed.
- CollectionViewClassifyMenu `e17c09b8` measures no tag text while the list has no width. `Example-Swift` pins it and builds
  (simulator, Debug). The library example tests pass (288). First visit timing was not measured on it, and no earlier
  measurement shows that content appears sooner.

## [EN] One consolidated test session (31 Dec 2026)

Order from the owner: write all code first, then test once. The advisor was asked for the criteria and was rate-limited, so
the criteria below are the writing session's own.

**Gate A, the session starts only when all hold:** (1) every code change is written, committed and pushed; (2) this list is
written; (3) no build or simulator job of this task is running; (4) the machine lock can be taken; (5) at least 20 GB is free.

**Scope.** Verified by the session: the three iOS examples, CollectionViewClassifyMenu (its local CI dry run) and
`release.sh 1.120.0 --dry-run`. The 5-section paging of the Mini Program, Android and HarmonyOS was verified later, see
"Android and HarmonyOS paging" and "Mini Program and HarmonyOS refresh header and footer". Flutter and
React Native demos have no sectioned tag list: nothing to page. The remote config skin pages outside iOS stay unpaged.

A pull to refresh (or a second tap on the selected tab, which starts the same header) shows the first page again and arms the load-more footer; a theme or appearance rebuild keeps the loaded pages. Only `Example` (iOS), HarmonyOS and the Mini Program demo have pull to refresh on these pages; `Example-Swift`, `Example-Swift-04` and Android have none.

| Step | What | Expected |
|:---|:---|:---|
| 1 | `check-localization-macros.py`, `check-license-notices.py`, `check-resource-parity.py`, `update-docs-navigation.py` | exit 0, no new diff |
| 2 | Build `Example`, `Example-Swift`, `Example-Swift-04` (CVCM pinned to the pull request head in a scratch copy) | BUILD SUCCEEDED, no warning in a changed file |
| 3 | `Example`, own simulator, first tab, no scroll | the "Tab Bar Gallery" tag is on screen |
| 4 | Scroll the first tab to the end | "No more data"; no stuck "Loading..."; the "Badges" section appears |
| 5 | Load every page, pull to refresh, then scroll to the end again (`Example`, first tab) | after the pull: the first 5 sections only, no "No more data"; after scrolling: every section again |
| 6 | CollectionViewClassifyMenu local CI dry run on the pull request head | every job passes |
| 7 | `scripts/release.sh 1.120.0 --dry-run` | every package's dry run passes; no tag, nothing published |

Not in the session: a physical device (no signing identity on this Mac), switch timing on a quiet machine.

## [EN] Android and HarmonyOS paging (31 Dec 2026)

Both stopped at 5 sections on some pages; fixed. All four tabs load every section on an Android emulator (debug build) and a
HarmonyOS emulator (release build).

- Android: the fill check ran once, while a hidden tab page had no height; and a page barely taller than the list never
  came to rest at its end. It now also runs when the list is laid out, and keeps 100 dp of scroll room, so a tab loads its
  second page about 100 ms after it is first shown.
- HarmonyOS: the tag list component reads its list once. The longer list is now applied to the same state.
- Mini Program: `onReachBottom` had nothing to scroll when the first 5 sections were shorter than the screen; see the
  next section for the fill and the retry.
- Not verified: an Android release build, switch timing after this change, an expanded section kept across a new page.

## [EN] Mini Program and HarmonyOS refresh header and footer (2 Jan 2027)

Both demos now match the iOS table: a pull-to-refresh header and a load-more footer (written on top of PR 960 head `5ede34b80`, committed in `e1cb6b41d`).

- Footer: "Loading more…" while sections remain, "No more data" after the last one. The strings are in
  `Example-Shared/DemoList/ui-texts.json` and `CYLDemo.strings` (en, zh-Hans, zh-Hant), so the generated string tables keep them.
- Header: "Refreshing…". Mini Program: `enablePullDownRefresh` and `onPullDownRefresh`. HarmonyOS: `Refresh` around the page
  `List` (`cylRefreshTagPage`). A refresh shows the first 5 sections again, then fills the screen.
- Mini Program fill: `cylFillViewport` retries up to 3 times, 100 ms apart, when `.cyl-page` is not found yet.
- Verified: Mini Program in WeChat DevTools (5 → 10 → 14 sections, footer text, header while refreshing, a forced
  missing-selector case still pages to the end) and HarmonyOS on the Mate 70 Pro emulator (API 21; footer at the end, header
  on a pull from the top, 0 `DispatchKeyEvent failed`). Mini Program `npm test`: 1043 pass.
- Not verified: the "Loading more…" footer text on HarmonyOS in a screenshot, other languages (they fall back to English).

## [CN] 计划

演示 TagList 放在一个表格 cell 中、高度等于内容高度，因此首次进入某个 Tab 时会一次性构建全部分组。

1. CollectionViewClassifyMenu 新增 `appendSections(_:)`，只测量并插入新分组
   （[CollectionViewClassifyMenu#119](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/119)，版本 1.120.0）。
2. `Example/` 首先显示 5 个分组，表格的上拉加载控件（`CYLRefreshAutoNormalFooter`）追加接下来的 5 个。
   `Example-Swift` 与 `Example-Swift-04` 共用该文件，分页方式相同。
3. 测量修改前后每个 Tab 的首次进入耗时（Time Profiler，交替多次）。
4. 仅当上述不够时：让 TagList 作为页面的滚动视图，由 UIKit 复用 cell。这需要同时迁移页面行、下拉刷新、占位图与
   TabBar 滚动隐藏，并修改 `docs/instructions/examples.md` 中的一条规则。

### 状态（2026-12-31）

- 第 1 步：已编写。追加分组的测试在 iOS 模拟器上通过；复用 cell 重叠的测试已编写、未运行。
- 第 2 步：已编写、未编译。`Example/` 与 `Example-Swift-04` 依赖尚未发布的 CollectionViewClassifyMenu-Swift 1.120.0，
  发布前无法编译。`Example-Swift` 固定到该拉取请求的一个提交。
- 第 3 步：PR 评论中有初步的 Debug 数据（一轮，iOS 模拟器，Xcode 27.3）：https://github.com/ChenYilong/CYLTabBarController/pull/960#issuecomment-8248787169 。尚无 Release 数据；未修改的 `master` 可编译，用作基线。
- 第 4 步：已尝试并移除（`79c8320c3`）：没有减少切换耗时。

### TODO

- 发布 CollectionViewClassifyMenu 1.120.0 后更新 `Package.resolved`。
- 把 `Example-Swift` 的固定提交移到正式发布的提交。
- 编译运行三个示例，完成第 3 步测量，并手动确认上拉加载能加载全部分组。
- 标签玻璃效果现在仅在样式或着色变化时重建（`CYLLiquidGlass.swift`）。已随 `Example-Swift` 编译（模拟器，Debug），未测试，也没有测到提速。使用
  `CYLTabBarController-Swift` 镜像的应用需等镜像发布新版本。
- 根示例不再请求 PAG trait（`Example/CYLTraits/Package.swift`：`traits: [.defaults, "Rive"]`），因此不下载也不编译 `pag-ios`。清单可解析（`swift package dump-package`）；去掉 PAG 后的示例未编译、未运行。
  Xcode 27 在所有者的 Mac 上改写了 `Example/CYLTabBarControllerDemo.xcodeproj/project.pbxproj`（`objectVersion` 46 → 60）；该改动未提交。
- CollectionViewClassifyMenu `e17c09b8` 在列表没有宽度时不测量标签文字。`Example-Swift` 固定到该提交并编译通过（模拟器，
  Debug）。组件库示例测试通过（288 个）。未在该提交上测量首次进入耗时，之前的测量也没有证明内容会更早出现。

## [CN] Android 与鸿蒙分页（2026-12-31）

两端的部分页面停在 5 个分组，已修复。在 Android 模拟器（debug 包）与鸿蒙模拟器（release 包）上，四个 Tab 都能加载全部分组。

- Android：填充检查只执行一次，此时隐藏的 Tab 页高度为 0；仅略高于列表的页面也无法在末尾停稳。现在列表布局时也会检查，并保留
  100 dp 滚动余量，因此 Tab 首次显示约 100 毫秒后会加载第二页。
- 鸿蒙：TagList 组件只读取一次列表，现在把更长的列表应用到同一个状态对象上。
- 小程序：首批 5 个分组不足一屏时 `onReachBottom` 无法触发；补充加载与重试见下一节。
- 未验证：Android release 包、本次修改后的切换耗时、加载新分页后已展开分组是否保持展开。

## [CN] 小程序与鸿蒙的下拉刷新头和上拉加载尾（2027-01-02）

两端示例现与 iOS 表格一致：下拉刷新头与上拉加载尾（在 PR 960 的 `5ede34b80` 之上编写，已提交于 `e1cb6b41d`）。

- 加载尾：还有分组时显示 “Loading more…”，最后一个分组之后显示 “No more data”。文字在 `Example-Shared/DemoList/ui-texts.json`
  与 `CYLDemo.strings`（en、zh-Hans、zh-Hant）中，生成的字符串表因此保留它们。
- 刷新头：“Refreshing…”。小程序：`enablePullDownRefresh` 与 `onPullDownRefresh`。鸿蒙：页面 `List` 外包一层 `Refresh`
  （`cylRefreshTagPage`）。刷新后重新只显示前 5 个分组，再补满一屏。
- 小程序补充加载：找不到 `.cyl-page` 时 `cylFillViewport` 最多重试 3 次，间隔 100 毫秒。
- 已验证：小程序在微信开发者工具中（5 → 10 → 14 个分组、加载尾文字、刷新中的刷新头、强制选择器为空时仍能翻到最后）；
  鸿蒙在 Mate 70 Pro 模拟器上（API 21；末尾的加载尾、从顶部下拉的刷新头、`DispatchKeyEvent failed` 为 0）。小程序 `npm test`：1043 通过。
- 未验证：鸿蒙 “Loading more…” 加载尾文字的截图，以及其他语言（回退为英文）。

## [CN] 一次性集中测试（2026-12-31）

所有者要求：先写完全部代码，再统一测试一次。已请顾问给出标准，但顾问被限流，下面的标准由编写会话自行制定。

**门槛 A（全部满足才开始）：**（1）所有代码改动已编写、提交并推送；（2）本清单已写好；（3）本任务没有正在运行的编译或模拟器任务；
（4）可以拿到机器锁；（5）至少 20 GB 空闲。

**范围。** 本次验证：三个 iOS 示例、CollectionViewClassifyMenu（本地 CI 预演）以及 `release.sh 1.120.0 --dry-run`。
小程序、Android 与鸿蒙的每页 5 个分组已在之后验证，见“Android 与鸿蒙分页”与“小程序与鸿蒙的下拉刷新头和上拉加载尾”。Flutter 与 React Native 示例没有分组 TagList，无需分页。非 iOS 的远程配置换肤页未分页。

下拉刷新（或再次点击已选中的 Tab，触发同一个刷新头）后只显示第一页，并重新启用上拉加载；切换主题或外观的重建保留已加载分页。只有 `Example`（iOS）、鸿蒙与小程序示例的这些页面带下拉刷新；`Example-Swift`、`Example-Swift-04` 与 Android 没有。

| 步骤 | 内容 | 预期 |
|:---|:---|:---|
| 1 | `check-localization-macros.py`、`check-license-notices.py`、`check-resource-parity.py`、`update-docs-navigation.py` | 退出码 0，无新增差异 |
| 2 | 编译 `Example`、`Example-Swift`、`Example-Swift-04`（临时副本中把 CVCM 固定到 PR 最新提交） | 编译成功，改动文件无警告 |
| 3 | `Example`，独立模拟器，第一个 Tab，不滚动 | 屏幕上有 “Tab Bar Gallery” Tag |
| 4 | 第一个 Tab 滚到底 | 显示 “No more data”，不停留在 “Loading...”，出现 “Badges” 分组 |
| 5 | 加载全部分页后下拉刷新，再滚到底（`Example`，第一个 Tab） | 下拉后只显示前 5 个分组，没有 “No more data”；滚动后全部分组再次出现 |
| 6 | 对 PR 最新提交做 CollectionViewClassifyMenu 本地 CI 预演 | 全部 job 通过 |
| 7 | `scripts/release.sh 1.120.0 --dry-run` | 各包预演通过；不打 tag、不发布 |

本次不做：真机（本机没有签名身份）、安静机器上的切换耗时测量。
