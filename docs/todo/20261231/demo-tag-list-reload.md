# Demo tag list: no rebuild on a plain tab switch / 演示 TagList：仅切换 Tab 时不重建

[EN] The first visit of a page still builds twice; only later switches are faster.

[CN] 页面首次显示仍会构建两次；只有之后的切换变快。

[EN] Cause: `viewWillAppear` of the example's tab pages called `CYLDemoTagList.reload()`, which reads every row and badge sample
again before it finds nothing changed. In a Time Profiler run (Debug, simulator, host load in the hundreds, Home and City
switches) a later switch spent about 135 ms there, of about 545 ms of main-thread time (about 350 ms of it in the selection
call). The pages now call `reloadIfChanged(for:)`. About 215 ms inside the selection call and about 190 ms outside it are not
explained.

[CN] 原因：示例各 Tab 页面的 `viewWillAppear` 调用 `CYLDemoTagList.reload()`，它在发现没有变化之前会重新读取每一行与每个角标样例。
在一次 Time Profiler 测量中（Debug、模拟器、主机负载数百、在首页与同城间切换），之后的每次切换约 545 ms 主线程时间（其中约 350 ms
在选中调用内）里约 135 ms 花在这里。现在页面改为调用 `reloadIfChanged(for:)`。选中调用内约 215 ms、调用外约 190 ms 原因未明。

## Result / 结果

[EN] Built at `aae76a85b` (Xcode 27.3, iOS 27.2 simulator, Debug) with no warnings in the changed files, and profiled with the
same eight Home / City switches. `CYLDemoTagList.reload()` had no main-thread samples in any switch. Main-thread time of a later
switch went from 541-579 ms to 353-386 ms, and the selection call from 339-370 ms to 178-211 ms. Caveats: the host load was in
the hundreds and differed between the two runs, so part of the difference may be load; both pages had already been visited in
the second run, so it says nothing about a first visit.

[CN] 在 `aae76a85b` 编译（Xcode 27.3、iOS 27.2 模拟器、Debug），改动文件无警告，并用同样的 8 次首页 / 同城切换做性能测量。
任何一次切换中主线程都没有 `CYLDemoTagList.reload()` 的采样。之后每次切换的主线程时间从 541-579 ms 降到 353-386 ms，
选中调用从 339-370 ms 降到 178-211 ms。注意：两次测量时主机负载都在数百且并不相同，差值中可能有一部分来自负载；第二次测量时
两个页面都已访问过，因此不能说明首次访问的情况。

## Is the delay fixed? / 延迟解决了吗？

[EN] Partly. Mean main-thread time per later switch (6 switches before, 8 after):

| | Before (`21c159de`) | After (`aae76a85b`) |
|:---|---:|---:|
| All / 全部 | 554 ms | 365 ms |
| Selection call / 选中调用 | 354 ms | 193 ms |
| `CYLDemoTagList.reload()` | 135 ms | 0 ms |

This is CPU time, not the time until the selection visibly settles, which was not measured. Example-Swift-04 builds.

[CN] 部分解决。上表为之后每次切换的主线程时间均值（修改前 6 次，修改后 8 次）。这是 CPU 时间，不是选中状态在屏幕上稳定下来所需的
时间（未测量）。Example-Swift-04 编译通过。

## Loading a large tag list / 大数据量 TagList 的加载

[EN] After the fix, about 139 ms per switch (1114 ms in 8 switches) is spent in `-[UICollectionView _didMoveFromWindow:toWindow:]`.
This is very likely the tag list: its cells hold `CYLAnimatedItemView`, which shows up under those samples. The list does not
scroll by itself and is as tall as its content, inside one table cell, so every cell exists at once and none is reused. The first
visit also pays `applyConfiguration` (about 400 ms in the first trace). Options, none built or measured:

1. Paging (owner's idea): show 5 sections at first and add more when the page is scrolled near its end. It works in the example
   alone, but each addition applies the whole configuration again.
2. A CollectionViewClassifyMenu feature request: append sections without rebuilding (`appendSections`) and a "will reach the
   end" callback, as `UITableView` allows.
3. Let the tag list be the scrolling view, so UIKit reuses its cells and only the visible ones exist. No paging is needed, but
   pull to refresh and the placeholders, which now belong to the table, must move.

Paging or reuse can lower the collection view's share. The rest of the switch time is not from this list and stays.

[CN] 修复后，每次切换仍有约 139 ms（8 次共 1114 ms）花在 `-[UICollectionView _didMoveFromWindow:toWindow:]`。很可能就是 TagList：
这些采样下出现了其 cell 持有的 `CYLAnimatedItemView`。列表自身不滚动、高度等于内容高度并放在一个表格 cell 里，因此所有 cell 同时
存在，没有复用。首次访问还要执行 `applyConfiguration`（第一次测量中约 400 ms）。可选方案（均未实现、未测量）：

1. 分页（owner 的想法）：先显示 5 个分组，滚动接近底部时再增加。只改示例即可，但每次增加都要重新应用整份配置。
2. 向 CollectionViewClassifyMenu 提功能需求：不重建即可追加分组（`appendSections`）和“即将到达底部”回调，类似 `UITableView`。
3. 让 TagList 自己作为滚动视图，由 UIKit 复用 cell，只保留可见部分。无需分页，但现在属于表格的下拉刷新与占位图要一起迁移。

分页或复用只能降低 collection view 这部分耗时，切换中的其余时间与此列表无关，仍然存在。

## TODO

[EN] Not verified.
- Check by hand: a setting toggled on one tab shows on the next; a choice in the scroll hiding action sheet shows after
  switching away and back; a change on a pushed settings page shows after going back; a skin change reaches every tab; a tapped
  badge tag clears; light / dark redraws the icons; logging in from the login page updates the login row.

[CN] 未验证。
- 手动检查：在一个 Tab 切换的设置在另一个 Tab 上可见；滚动隐藏操作表中的选择在切走再切回后可见；推入的设置页中的修改在返回后可见；
  切换皮肤作用于所有 Tab；点击的角标 Tag 清除角标；浅色 / 深色切换重绘图标；在登录页登录后登录状态行更新。
