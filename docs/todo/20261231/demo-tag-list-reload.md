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

## TODO

[EN] Not verified: not built and not run.
- Build `Example/` and Example-Swift-04.
- Profile again: the tag list's share of a later switch should be about 0.
- Check by hand: a setting toggled on one tab shows on the next; a choice in the scroll hiding action sheet shows after
  switching away and back; a change on a pushed settings page shows after going back; a skin change reaches every tab; a tapped
  badge tag clears; light / dark redraws the icons; logging in from the login page updates the login row.

[CN] 未验证：未编译、未运行。
- 编译 `Example/` 与 Example-Swift-04。
- 重新做性能测量：TagList 在之后每次切换中的占比应接近 0。
- 手动检查：在一个 Tab 切换的设置在另一个 Tab 上可见；滚动隐藏操作表中的选择在切走再切回后可见；推入的设置页中的修改在返回后可见；
  切换皮肤作用于所有 Tab；点击的角标 Tag 清除角标；浅色 / 深色切换重绘图标；在登录页登录后登录状态行更新。
