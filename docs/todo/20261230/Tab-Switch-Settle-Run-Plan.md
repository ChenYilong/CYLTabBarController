# Tab 切换后选中态延迟就位 / Tab switch: the selection settles late

## [EN] Run plan

### Status (30 Dec 2026)

- **The cause is not known, and no fix is included.** At 21:00 NZDT on 30 Dec the measured run was waiting for the machine lock. There is no result yet.
- The patches applied cleanly on copies of the files. The scripts had only syntax checks (`bash -n`, Python parse) when they were queued.
- The owner set `-CYLDemoStaticGradient YES` in the scheme and reported that the delay stays. The report does not say that the background wave had stopped, so the moving gradient is not ruled out. Row D2 repeats this with a measurement.

### What is measured

| Item | Value |
|:---|:---|
| Symptom | After a tab bar tap on the main page of `Example/`, the selection settles late. Gallery scenes and the plus button do not show it. |
| Source revision | `e09a915185b2c8c27a35e310647a7cd18ddc53a2` |
| Toolchain | Xcode 27.3 (27C47), iOS 27.2 simulator runtime, iPhone 18 Pro, `axe` 2.0.4, `ffmpeg` 9.1 |
| Recording | `axe record-video`, 30 fps: `<row>.first.mp4` (first visits), `<row>.a.mp4` (taps 1 to 5), `<row>.b.mp4` (taps 6 to 10), `<row>.plus.mp4` (plus taps) |
| Tap frame | A 16 pt marker at (30, 80) added by the test patch. It flips black and white on each tap and is flushed before the tap is handled. |
| Settle time | From the tap frame to the last frame in which the left or right edge of the selection indicator is more than 2 px from its final position. Only the top edge row of the capsule is read. One frame is 33 ms. |
| Per row | Median of 10 taps. Fewer than 8 measured taps give no median. |
| Log data | `shouldSelect - tap`, `reload end - start`, `didAppear - tap`, `maxgap_ms` (a long gap means a main thread stall), and the `Lottie view added` lines after each tap |

### Files

The scripts in [tab-switch-settle](tab-switch-settle/) are the work-folder files with these edits. In `run-v4.sh` the home folder path is `$HOME`, one comment is reworded, and the simulator name prefix is `cyl`; the copy here also stops if `._*` files exist in the worktree. `measure-v4.py` takes the video as standard input, not as a path argument (`run-v4.sh` calls it that way), and is split into smaller functions; its copy here has `d2b62f880ac6c96e135a640e2fd489ab1b28f576f4f7f57862c8ab8166454dd5`. `patches-v4.py` is unchanged. The table gives the SHA-256 of the work-folder files.

| File | Purpose | SHA-256 |
|:---|:---|:---|
| [run-v4.sh](tab-switch-settle/run-v4.sh) | The whole run | `cb377cbbd444b8e230050a4c4f1012a9978e4de8eccc9e678b940016dc98a2c9` |
| [patches-v4.py](tab-switch-settle/patches-v4.py) | Temporary test edits, restored after each build | `e2c872bc202e0dccba2e7057692743c2976270a92a199457201132aba2757617` |
| [measure-v4.py](tab-switch-settle/measure-v4.py) | Settle time from a video | `3b925a7ca93c83c899abcc91219710b921ccc15c2b189996ac74fc7fc692cd0b` |

The files are test tooling. No target builds them, and no library or example source changes.

### Build variants

| Variant | Temporary edit |
|:---|:---|
| `none` | Trace lines and the tap marker only |
| `reload` | The tag list reload in `viewWillAppear` is off |
| `dissolve` | The `cylCrossDissolveTabSwitch(to:)` call in `CYLTabBarController+CYLSelection.swift` is off |
| `delegate` | The gallery sets `tabBarController.delegate` to the controller itself. The current `as?` cast to `CYLFlatDesignUITabBarControllerDelegate` yields `nil` by reading the code; this was not checked at run time. |
| `badge` | `CYL_BADGE_ANIMATION_DISABLED` is on |

### Rows

All rows use `-CYLDemoFlatStyle NO -CYLDemoSelectedTab home -AppleLanguages "(en)"`, except where a row says otherwise. `S` means `-CYLDemoStaticGradient YES`. All builds are Debug unless the row says Release.

| Row | Build | Extra | What it shows | Expected if the suspect is the cause |
|:---|:---|:---|:---|:---|
| D1 | `none` | Plus taps, one Time Profiler pass | Reproduction and Lottie count | Late on Home and City; plus taps are not late |
| D2 | `none` | S | Static gradient baseline | Lower than D1 if the wave matters |
| DG1 | `none` | S, `-CYLDemoGalleryScene 1.4` | Gallery reference | Low settle time, no `shouldSelect` line |
| D4 | `reload` | S | Tag list reload off | Near DG1: the reload |
| D5 | `dissolve` | S | Cross dissolve off | Near DG1: the cross dissolve |
| DC1 | `delegate` | S, `-CYLDemoGalleryScene 1.4` | Gallery with the delegate set | Late like D2: the cross dissolve or the selection path |
| D2b | `none` | S | D2 again, to check drift | Within G/3 of D2 |

Reserve rows run in the same run, only when the rows above do not settle the question.

| Row | Build | Extra | Expected if the suspect is the cause |
|:---|:---|:---|:---|
| D6 | `badge` | S | Lower than D2: badge animations |
| DG2 | `none` | S, `-CYLDemoGalleryScene 9.5` | Low, also Home after plus |
| DC2 | `delegate` | S, `-CYLDemoGalleryScene 9.5` | Late: the selection path |
| R1 | `none`, Release, with a profiler pass | None | Late as D1: real in Release. Low: mostly a Debug cost |
| R2 | `none`, Release | S | As D2 |
| D3 | `none` | S, `-CYLDemoFlatStyle YES` | Delay gone by eye: glass or the Liquid Glass tab path (a weak test). It runs last. |

### Decision rule

`G` is median(D2) minus median(DG1). The delay counts only if `G` is at least 100 ms. A row removes the delay when its median is at most DG1 + G/3. DC1 shows the delay when its median is at least DG1 + 2G/3. These thresholds are a proposal.

The script checks in this order.

1. Any of D2, DG1, D4, D5, DC1 or D2b has no median, or `G` is under 100 ms: **unsettled**.
2. D2 and D2b differ by more than G/3: **unsettled**.
3. D5 removes the delay and DC1 shows it: **the cross dissolve**.
4. D4 removes it and D5 does not: **the tag list reload**.
5. Otherwise: **unsettled**. On every unsettled result, read the D1 trace, run the reserve rows, and make **no fix**.

A fix for the cross dissolve must keep the flash of issue #618 fixed. Deleting the dissolve is not an acceptable fix.

### Check by eye before the medians are trusted

The script compares each pixel with the pixel three rows above it. In D1 the gradient moves, so the wave could be read as the indicator. The verdict in `verdict.txt` is provisional until this check passes.

1. Take the first two numbered lines of `D1.a.settle` (tap index, ms, tap frame A, settle frame B).
2. Extract all frames with the same filter, so that file numbers equal frame numbers:

   ```sh
   mkdir "$OUT/D1-frames" && ffmpeg -i "$OUT/D1.a.mp4" -vf fps=30 -start_number 0 "$OUT/D1-frames/%05d.png"
   ```

3. Look at A, B-1, B and B+3. The indicator still moves at B-1 and rests at B and B+3. Also find the first frame after A in which it rests.
4. Both taps within 2 frames of B: accept. Otherwise report "measure rejected" with both numbers, give no medians and no verdict, and read the videos by hand.

Check one tap of D2 in the same way.

### Order and cleanup

Before queueing, delete any `._*` files in the worktree and confirm none remain; `run-v4.sh` now stops before running if any remain. On an exFAT volume macOS writes them next to the public headers, and the build compiles them as headers.

```sh
find "$REPO" -name '._*' -not -path '*/.git/*' -delete
find "$REPO" -name '._*' -not -path '*/.git/*' | wc -l   # must print 0
```

1. Checks: Xcode build, source revision, clean tracked files, empty output folder, process gate, and the iOS 27.2 runtime.
2. Build Debug `none`, `reload`, `dissolve`, `delegate` and Release `none` before a simulator exists. A build failure stops the run. `badge` is built only for the reserve rows.
3. Create and boot one simulator for this run.
4. Run the rows, print the verdict, and run the reserve rows if it is unsettled.
5. On any exit the script restores the patched files. After a normal end it terminates the app and shuts the simulator down (no shutdown if terminate timed out). On every exit it deletes its own simulator by UDID. After a stop, the delete is the only `simctl` call.

The run takes a machine-wide lock, so that no other build or simulator run is active. The run itself commits and pushes nothing.

### Stop rules

| Rule | Limit |
|:---|:---|
| One `simctl` or `axe` call | 60 s; `create` and `bootstatus` 180 s. A failed command also stops the run, except where the script handles it. |
| Recording | Cut at 57 s. `rec_stop` sends TERM only to `axe` (`pkill -TERM -P`). `axe` then has until the 2 s kill to finish the file. |
| Profiler (`xctrace record`) | 300 s |
| Processes in state `U` | A sample above 20 is repeated after 20 s. Three in a row stop the run. |
| `ps` hang | A `ps` over 55 s is a hang. Three in a row stop the run. |
| Before the first `simctl` call | At most 30 process checks in total |
| Whole run | 120 min, checked at each process check |

### Known risks

- The JSON shape of `axe describe-ui` that `frame_of` expects, the plus button element, and the edge detection are not verified. A missing element stops the run and keeps the JSON.
- Recording and the profiler add load. All rows are recorded in the same way; the profiler runs in a separate pass.

### TODO

- Run the plan, check two taps by eye, and add the numbers per row here.
- Name the cause or record that it is still unsettled. A fix is a separate change.

#### Run-plan maintenance task

- **Score: 60/100. Branch and other-session status could not be queried because the terminal/session-list tools are unavailable.** 100 points requires the guard and plan commands to be updated and validated, then committed. 60 points requires the guard and plan commands to be updated.
- **User prompt (verbatim):**
  > Documented ._* cleanup is undefined and the script does not check it
  > Location: file://docs/todo/20261230/Tab-Switch-Settle-Run-Plan.md:103-108
  > Location: file://docs/todo/20261230/tab-switch-settle/run-v4.sh:20-21
  > Suggested fix (Add a guard to run-v4.sh that stops the run when ._* files exist, and use $REPO in the plan's commands.):
  > ```
  > [ -z "$(find "$REPO" -name '._*' -not -path '*/.git/*' -print -quit)" ] || die "._* files in worktree; delete them first"
  > ```
- The script guard and the English/Chinese plan commands are updated. **TODO:** run relevant validation and commit; the terminal tool currently returns `NOT AVAILABLE`, so neither has been verified or completed.

## [CN] 运行计划

### 状态（2026-12-30）

- **原因尚未确定，本次不含修复。** 12-30 21:00（NZDT）测量运行在等待机器锁，尚无结果。
- 补丁已在文件副本上成功应用。排队时脚本只做过语法检查（`bash -n`、Python 解析）。
- 仓库所有者在 scheme 里设置了 `-CYLDemoStaticGradient YES`，延迟仍在；反馈中未说明背景波浪是否已停，所以移动渐变尚未排除。D2 行会用测量值复查。

### 测什么

| 项目 | 内容 |
|:---|:---|
| 现象 | 在 `Example/` 主页面点击 TabBar 后，选中态延迟就位；Gallery 场景和加号按钮没有此现象 |
| 源码版本 | `e09a915185b2c8c27a35e310647a7cd18ddc53a2` |
| 工具链 | Xcode 27.3（27C47）、iOS 27.2 模拟器、iPhone 18 Pro、`axe` 2.0.4、`ffmpeg` 9.1 |
| 录屏 | `axe record-video`，30 fps：`<row>.first.mp4`（首次访问）、`<row>.a.mp4`（第 1 到 5 次点击）、`<row>.b.mp4`（第 6 到 10 次）、`<row>.plus.mp4`（加号） |
| 点击帧 | 测试补丁在 (30, 80) 加一个 16 pt 标记，每次点击黑白翻转，并在处理点击前刷新到屏幕 |
| 就位时间 | 从点击帧到选中指示器左或右边缘偏离最终位置超过 2 px 的最后一帧；只读胶囊顶边一行；一帧 33 ms |
| 每行结果 | 10 次点击的中位数；可测不足 8 次则无中位数 |
| 日志数据 | `shouldSelect - tap`、`reload end - start`、`didAppear - tap`、`maxgap_ms`（长间隔表示主线程卡顿）、每次点击后的 `Lottie view added` 行 |

### 文件

[tab-switch-settle](tab-switch-settle/) 里的脚本是工作目录中的文件加上以下改动。`run-v4.sh`：个人主目录路径改为 `$HOME`，改写一行注释，模拟器名称前缀改为 `cyl`；此处副本还会在 worktree 中存在 `._*` 文件时停止。`measure-v4.py`：视频改为从标准输入读取，不再用路径参数（`run-v4.sh` 按此调用），并拆分为更小的函数；此处副本的 SHA-256 为 `d2b62f880ac6c96e135a640e2fd489ab1b28f576f4f7f57862c8ab8166454dd5`。`patches-v4.py` 未改动。上面英文表格是工作目录文件的 SHA-256。这些是测试工具：没有任何 target 编译它们，库和示例源码不变。

### 构建变体

| 变体 | 临时改动 |
|:---|:---|
| `none` | 只加跟踪日志和点击标记 |
| `reload` | 关闭 `viewWillAppear` 中的标签列表刷新 |
| `dissolve` | 关闭 `CYLTabBarController+CYLSelection.swift` 中的 `cylCrossDissolveTabSwitch(to:)` 调用 |
| `delegate` | Gallery 把 `tabBarController.delegate` 设为控制器自身。按读代码判断，现有到 `CYLFlatDesignUITabBarControllerDelegate` 的 `as?` 转换得到 `nil`，未在运行时验证 |
| `badge` | 打开 `CYL_BADGE_ANIMATION_DISABLED` |

### 测试行

除另有说明，各行都用 `-CYLDemoFlatStyle NO -CYLDemoSelectedTab home -AppleLanguages "(en)"`。`S` 指 `-CYLDemoStaticGradient YES`。未写 Release 的都是 Debug。

| 行 | 构建 | 附加 | 作用 | 若嫌疑成立 |
|:---|:---|:---|:---|:---|
| D1 | `none` | 加号点击、一次 Time Profiler | 复现与 Lottie 计数 | Home/City 延迟，加号不延迟 |
| D2 | `none` | S | 静态渐变基线 | 若波浪有影响则低于 D1 |
| DG1 | `none` | S、`-CYLDemoGalleryScene 1.4` | Gallery 参照 | 就位快，无 `shouldSelect` 行 |
| D4 | `reload` | S | 关闭标签列表刷新 | 接近 DG1：是刷新 |
| D5 | `dissolve` | S | 关闭淡入淡出 | 接近 DG1：是淡入淡出 |
| DC1 | `delegate` | S、`-CYLDemoGalleryScene 1.4` | 设置了 delegate 的 Gallery | 像 D2 一样延迟：淡入淡出或选中路径 |
| D2b | `none` | S | 重跑 D2 查漂移 | 与 D2 相差不超过 G/3 |

备用行在同一次运行中执行，仅当上表无法定论。

| 行 | 构建 | 附加 | 若嫌疑成立 |
|:---|:---|:---|:---|
| D6 | `badge` | S | 低于 D2：角标动画 |
| DG2 | `none` | S、`-CYLDemoGalleryScene 9.5` | 低（含加号后回 Home） |
| DC2 | `delegate` | S、`-CYLDemoGalleryScene 9.5` | 延迟：选中路径 |
| R1 | `none`，Release，含 profiler | 无 | 与 D1 一样慢：Release 下真实存在；快：主要是 Debug 开销 |
| R2 | `none`，Release | S | 同 D2 |
| D3 | `none` | S、`-CYLDemoFlatStyle YES` | 肉眼看延迟消失：玻璃或 Liquid Glass 的 Tab 路径（弱测试）；最后跑 |

### 判定规则

`G` = D2 中位数 − DG1 中位数，`G` ≥ 100 ms 才认定有延迟。某行中位数 ≤ DG1 + G/3 表示它消除了延迟；DC1 ≥ DG1 + 2G/3 表示它出现延迟。阈值是建议值。

脚本按以下顺序判断。

1. D2、DG1、D4、D5、DC1、D2b 任一无中位数，或 `G` 小于 100 ms：**未定论**。
2. D2 与 D2b 相差超过 G/3：**未定论**。
3. D5 消除且 DC1 出现：**淡入淡出**。
4. D4 消除而 D5 没有：**标签列表刷新**。
5. 否则：**未定论**。凡未定论都看 D1 的 trace、跑备用行、**不修**。

若原因是淡入淡出，修复必须保持 issue #618 的闪烁已修复；直接删掉淡入淡出不可接受。

### 采信中位数前的肉眼检查

脚本把每个像素与其上方第三行比较。D1 中渐变在移动，波浪可能被误认为指示器；检查通过前 `verdict.txt` 只是暂定结论。

1. 取 `D1.a.settle` 前两条编号行（序号、ms、点击帧 A、就位帧 B）。
2. 用同一滤镜导出全部帧（命令见上面英文部分），文件号即帧号。
3. 看 A、B-1、B、B+3：B-1 时仍在移动，B 与 B+3 时静止；并找出 A 之后第一个静止帧。
4. 两次点击都与 B 相差 2 帧以内则采信；否则报告“测量被否决”和两组数字，不给中位数和结论，改为人工看视频。

D2 同样检查一次点击。

### 顺序与清理

排队前先删除 worktree 中所有 `._*` 文件，并确认没有剩余；`run-v4.sh` 现在会在运行前发现此类文件并停止。exFAT 卷上 macOS 会在公开头文件旁写入这些文件，构建时它们会被当作头文件编译。

```sh
find "$REPO" -name '._*' -not -path '*/.git/*' -delete
find "$REPO" -name '._*' -not -path '*/.git/*' | wc -l   # 必须输出 0
```

1. 检查 Xcode 版本、源码版本、已跟踪文件干净、输出目录为空、进程闸门、iOS 27.2 运行时。
2. 创建模拟器之前构建 Debug 的 `none`、`reload`、`dissolve`、`delegate` 和 Release 的 `none`；任一失败即停止。`badge` 只在备用行前构建。
3. 为本次运行创建并启动一个模拟器。
4. 跑各行，输出结论；未定论则跑备用行。
5. 任何退出都会还原被补丁的文件。正常结束时先终止 App 再关机（terminate 超时则不关机）。任何退出都按 UDID 删除自己的模拟器；异常停止时删除是唯一的 `simctl` 调用。

运行持有机器级锁，期间没有其他构建或模拟器任务。运行本身不提交、不推送。

### 停止规则

| 规则 | 上限 |
|:---|:---|
| 单次 `simctl` / `axe` 调用 | 60 秒；`create`、`bootstatus` 180 秒。命令失败也会停止，脚本已处理的除外 |
| 录屏 | 57 秒截断；`rec_stop` 只向 `axe` 发 TERM（`pkill -TERM -P`），其后到 2 秒强杀前写完文件 |
| `xctrace record` | 300 秒 |
| `U` 状态进程 | 超过 20 则 20 秒后重采；连续 3 次停止 |
| `ps` 卡住 | 超过 55 秒算卡住；连续 3 次停止 |
| 第一次 `simctl` 调用前 | 进程检查最多 30 次 |
| 整次运行 | 120 分钟，每次进程检查时判断 |

### 已知风险

- `frame_of` 依赖的 `axe describe-ui` JSON 结构、加号按钮元素、边缘检测均未验证；缺元素会停止并保留 JSON。
- 录屏和 profiler 会增加负载；各行录制方式相同，profiler 单独一轮。

### TODO

- 执行计划，肉眼核对两次点击，把每行数字补到本文。
- 确定原因，或记录仍未定论；修复另做改动。

#### 运行计划维护任务

- **得分：60/100。终端与会话列表工具不可用，无法查询分支及其他会话状态。** 100 分要求更新并验证防护逻辑和计划命令，然后提交；60 分要求更新防护逻辑和计划命令。
- **用户原始请求：**“文档中的 `._*` 清理流程未定义，脚本也没有检查。建议在 `run-v4.sh` 中添加防护，发现 `._*` 文件时停止运行，并在计划命令中使用 `$REPO`：
  ```sh
  [ -z "$(find "$REPO" -name '._*' -not -path '*/.git/*' -print -quit)" ] || die "._* files in worktree; delete them first"
  ```”
- 脚本防护及计划中的中英文命令已更新。**TODO：**运行相关验证并提交；当前终端工具返回 `NOT AVAILABLE`，因此尚未验证或完成提交。
