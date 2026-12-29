# Check the result of the disk cache delete: missing points (2026-12-30)

<!-- bound-classes: none -->

## [EN] TODO

Task: fix the SonarCloud finding `kotlin:S899` in `CYLImageCache.removeImageForURL` (Android): a cached file that cannot be
deleted is logged with `android.util.Log.w`. Pull request [941](https://github.com/ChenYilong/CYLTabBarController/pull/941).

**Score: 65/100** (pass 60, full marks 100).

| Rubric item | Points | Scored | State |
|:---|:---|:---|:---|
| A failed delete that leaves the file is logged; public signature and memory removal unchanged | 40 | 40 | DONE: b027f8ff3 |
| Unit tests red on the old code, then green, in the module's Gradle build | 30 | 25 | DONE outside Gradle only, see evidence |
| Gradle unit tests, lint and release build | 20 | 0 | TODO: NOT RUN |
| Device or emulator check | 5 | 0 | TODO: NOT RUN |
| Android jobs of GitHub CI | 5 | 0 | TODO: skipped while the pull request is a draft |

Missing points:

- TODO (-20): run `gradle testDebugUnitTest :tabpages:test lintDebug assembleRelease` in `Example-Android`.
- TODO (-5): run the tests through Gradle.
- TODO (-5): check on a device or emulator.
- TODO (-5): read the Android jobs of GitHub CI after the pull request is marked ready.

Evidence (test code of fabb2057b, `CYLImageCacheTest` compiled and run with Robolectric outside Gradle, with a copy of the
`CYLImageLoadOptions` constants):

- Red, with `CYLImageCache.kt` of master: 15 run, 1 failed (`aFailedDiskDeleteIsLogged`).
- Green, with the fix: 15 run, 15 passed.
- `removingAnImageThatWasNeverCachedLogsNothing` is a guard: it also passes on the old code, so it is not red evidence.

Known gap, accepted for now: `exists()` is false when the parent folder is unreadable, so that delete failure is not logged.

## [CN] 待办

任务：修复 `CYLImageCache.removeImageForURL`（Android）中的 SonarCloud 问题 `kotlin:S899`：删不掉的缓存文件用
`android.util.Log.w` 记录。Pull Request [941](https://github.com/ChenYilong/CYLTabBarController/pull/941)。

**得分：65/100**（及格 60，满分 100）。

| 评分项 | 分值 | 得分 | 状态 |
|:---|:---|:---|:---|
| 删除失败且文件仍在时记录日志；公开签名与内存移除不变 | 40 | 40 | DONE：b027f8ff3 |
| 单元测试在旧代码上失败、修复后通过（在模块的 Gradle 构建中） | 30 | 25 | 仅在 Gradle 之外 DONE，见证据 |
| Gradle 单元测试、lint 与 release 构建 | 20 | 0 | TODO：未运行 |
| 真机或模拟器检查 | 5 | 0 | TODO：未运行 |
| GitHub CI 的 Android job | 5 | 0 | TODO：PR 为草稿时跳过 |

缺失分数：

- TODO（-20）：在 `Example-Android` 中运行 `gradle testDebugUnitTest :tabpages:test lintDebug assembleRelease`。
- TODO（-5）：用 Gradle 运行这些测试。
- TODO（-5）：在真机或模拟器上检查。
- TODO（-5）：PR 标记为 ready 后查看 GitHub CI 的 Android job。

证据（测试代码为 fabb2057b；`CYLImageCacheTest` 在 Gradle 之外用 Robolectric 编译运行，带一份 `CYLImageLoadOptions` 常量副本）：

- 失败阶段（master 的 `CYLImageCache.kt`）：运行 15 个，失败 1 个（`aFailedDiskDeleteIsLogged`）。
- 通过阶段（修复后）：15/15。
- `removingAnImageThatWasNeverCachedLogsNothing` 是防护测试：在旧代码上也通过，不能作为失败阶段的证据。

已知缺口（暂时接受）：父目录不可读时 `exists()` 返回 false，这种删除失败不会记录日志。
