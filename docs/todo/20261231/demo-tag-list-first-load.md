# Demo tag list: faster first load / 演示 TagList：加快首次加载

## [EN] Plan

The demo tag list is as tall as its content inside one table cell, so the first visit of a tab builds every section at once.

1. CollectionViewClassifyMenu gets `appendSections(_:)`, which measures and inserts only the new sections
   ([CollectionViewClassifyMenu#119](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/119), release 1.120.0).
2. `Example/` shows 5 sections first. The table's load-more footer (`CYLRefreshAutoNormalFooter`) adds the next 5.
   `Example-Swift` and `Example-Swift-04` share the file and keep showing every section.
3. Measure the first visit of each tab before and after (Time Profiler, alternating runs).
4. Only if that is not enough: let the tag list be the page's scroll view, so UIKit reuses its cells. That also moves the
   page rows, pull to refresh, the placeholders and the tab bar scroll hiding, and changes a rule in
   `docs/instructions/examples.md`.

### Status (31 Dec 2026)

- Step 1: written. The append test passes on an iOS simulator. A test for overlapping reused cells is written, not run.
- Step 2: written, not built. `Example/` and `Example-Swift-04` require CollectionViewClassifyMenu-Swift 1.120.0, which is not
  released, so they do not build until it is. `Example-Swift` pins a commit of the pull request.
- Step 3: no first-visit number exists yet. An unchanged `master` builds for the baseline.
- Step 4: not started.

### TODO

- Release CollectionViewClassifyMenu 1.120.0, then update `Package.resolved`.
- Move the `Example-Swift` pin to the released commit.
- Build and run all three examples, measure step 3, and check by hand that the footer loads every section.

## [CN] 计划

演示 TagList 放在一个表格 cell 中、高度等于内容高度，因此首次进入某个 Tab 时会一次性构建全部分组。

1. CollectionViewClassifyMenu 新增 `appendSections(_:)`，只测量并插入新分组
   （[CollectionViewClassifyMenu#119](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/119)，版本 1.120.0）。
2. `Example/` 首先显示 5 个分组，表格的上拉加载控件（`CYLRefreshAutoNormalFooter`）追加接下来的 5 个。
   `Example-Swift` 与 `Example-Swift-04` 共用该文件，仍显示全部分组。
3. 测量修改前后每个 Tab 的首次进入耗时（Time Profiler，交替多次）。
4. 仅当上述不够时：让 TagList 作为页面的滚动视图，由 UIKit 复用 cell。这需要同时迁移页面行、下拉刷新、占位图与
   TabBar 滚动隐藏，并修改 `docs/instructions/examples.md` 中的一条规则。

### 状态（2026-12-31）

- 第 1 步：已编写。追加分组的测试在 iOS 模拟器上通过；复用 cell 重叠的测试已编写、未运行。
- 第 2 步：已编写、未编译。`Example/` 与 `Example-Swift-04` 依赖尚未发布的 CollectionViewClassifyMenu-Swift 1.120.0，
  发布前无法编译。`Example-Swift` 固定到该拉取请求的一个提交。
- 第 3 步：尚无首次进入的数据；未修改的 `master` 可编译，用作基线。
- 第 4 步：未开始。

### TODO

- 发布 CollectionViewClassifyMenu 1.120.0 后更新 `Package.resolved`。
- 把 `Example-Swift` 的固定提交移到正式发布的提交。
- 编译运行三个示例，完成第 3 步测量，并手动确认上拉加载能加载全部分组。
