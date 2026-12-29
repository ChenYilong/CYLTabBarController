# Check the result of the disk cache delete: missing points (2026-12-30)

<!-- bound-classes: none -->

## [EN] TODO

Pull request [941](https://github.com/ChenYilong/CYLTabBarController/pull/941), branch `fix/sonar-delete-result`, fixes the
SonarCloud finding `kotlin:S899` in `CYLImageCache.removeImageForURL` (Android): a cached file that cannot be deleted is now
logged with `android.util.Log.w`.

Task, verbatim: "Task: fix one SonarCloud issue on master in CYLTabBarController, and open a draft PR for it."

Follow-up, verbatim: "the repo task workflow (cyl-task-workflow skill) asks for the task, its scoring rubric (100 = full
marks, 60 = pass) and the missing points as TODO in docs/, not only in the commit body."

**Score: 65/100** (pass is 60, full marks 100).

| Rubric item | Points | Scored | State |
|:---|:---|:---|:---|
| A failed delete that leaves the file is logged; public signature and memory removal unchanged | 40 | 40 | DONE: b027f8ff3 |
| Unit tests red on the old code, then green, in the module's Gradle build | 30 | 25 | DONE outside Gradle only: red 15 run, 1 failed (b3233b8cd); green 15 of 15 (b027f8ff3) |
| Gradle unit tests, lint and release build | 20 | 0 | TODO: NOT RUN, C: was under 15 GiB free |
| Device or emulator check | 5 | 0 | TODO: NOT RUN |
| Android jobs of GitHub CI | 5 | 0 | TODO: skipped while the pull request is a draft |

Pass (60): the fix, a test seen red then green on the JVM, and a draft pull request. Full marks (100): every row above.

- TODO (-20): run `gradle testDebugUnitTest :tabpages:test lintDebug assembleRelease` in `Example-Android`.
- TODO (-5): run the tests through Gradle. The runs above compiled `CYLImageCache.kt`, its test and a copy of the
  `CYLImageLoadOptions` constants with Kotlin 2.0.21, JUnit 4.13.2 and Robolectric 4.14.1 (Windows 11, JDK 17).
- TODO (-5): check on a device or emulator.
- TODO (-5): read the Android jobs of GitHub CI after the pull request is marked ready.

Not a missing point: Gitar auto-apply was confirmed on 2026-12-30 (its comment on the pull request shows `Auto-apply is on`).

## [CN] 待办

Pull Request [941](https://github.com/ChenYilong/CYLTabBarController/pull/941)（分支 `fix/sonar-delete-result`）修复
`CYLImageCache.removeImageForURL`（Android）中的 SonarCloud 问题 `kotlin:S899`：删不掉的缓存文件现在用
`android.util.Log.w` 记录。任务原文见上面的英文部分。

**得分：65/100**（及格 60，满分 100）。

| 评分项 | 分值 | 得分 | 状态 |
|:---|:---|:---|:---|
| 删除失败且文件仍在时记录日志；公开签名与内存移除不变 | 40 | 40 | DONE：b027f8ff3 |
| 单元测试在旧代码上失败、修复后通过（在模块的 Gradle 构建中） | 30 | 25 | 仅在 Gradle 之外 DONE：失败阶段运行 15 个、1 个失败（b3233b8cd）；通过阶段 15/15（b027f8ff3） |
| Gradle 单元测试、lint 与 release 构建 | 20 | 0 | TODO：未运行，C: 盘可用空间不足 15 GiB |
| 真机或模拟器检查 | 5 | 0 | TODO：未运行 |
| GitHub CI 的 Android job | 5 | 0 | TODO：PR 为草稿时跳过 |

及格（60）：完成修复、在 JVM 上看到测试先失败后通过、开出草稿 PR。满分（100）：上表全部完成。

- TODO（-20）：在 `Example-Android` 中运行 `gradle testDebugUnitTest :tabpages:test lintDebug assembleRelease`。
- TODO（-5）：用 Gradle 运行这些测试。上面的运行用 Kotlin 2.0.21、JUnit 4.13.2 与 Robolectric 4.14.1（Windows 11，JDK 17）
  编译 `CYLImageCache.kt`、它的测试和一份 `CYLImageLoadOptions` 常量副本。
- TODO（-5）：在真机或模拟器上检查。
- TODO（-5）：PR 标记为 ready 后查看 GitHub CI 的 Android job。

不算扣分项：Gitar auto-apply 已于 2026-12-30 确认（它在 PR 上的评论显示 `Auto-apply is on`）。
