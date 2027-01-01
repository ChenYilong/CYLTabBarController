# Check the result of the disk cache delete: missing points (2026-12-30)

<!-- bound-classes: none -->

## [EN] TODO

Task: fix the SonarCloud finding `kotlin:S899` in `CYLImageCache.removeImageForURL` (Android): a cached file that
cannot be deleted is logged with `android.util.Log.w`.
Pull request [941](https://github.com/ChenYilong/CYLTabBarController/pull/941).

**Score: 90/100** (pass 60, full marks 100).

| Rubric item | Points | Scored | State |
|:---|:---|:---|:---|
| A failed delete that leaves the file is logged; public signature and memory removal unchanged | 40 | 40 | DONE |
| Unit tests red on the old code, then green, in the module's Gradle build | 30 | 25 | Green in the PR head's Gradle job; red outside Gradle |
| Gradle unit tests, lint and release build | 20 | 20 | DONE: Gradle build job of the PR head |
| Device or emulator check | 5 | 0 | TODO: NOT RUN |
| Android jobs of GitHub CI | 5 | 5 | DONE |

Missing points:

- TODO (-5): see the new test fail on the old code in the module's Gradle build.
- TODO (-5): check on a device or emulator.

Evidence:

- Evidence for the final head: the Gradle build job of the pull request head
  ([checks page](https://github.com/ChenYilong/CYLTabBarController/pull/941/checks)). It runs
  `testDebugUnitTest :tabpages:test lintDebug assembleRelease`.
- The next two ran the head tests outside Gradle (Robolectric, with a copy of the `CYLImageLoadOptions` constants):
- With `CYLImageCache.kt` of master: 15 run, 1 failed (`aFailedDiskDeleteIsLogged`).
- With the mutant `if (!file.delete()) Log.w(...)`: 15 run, 1 failed (`removingAnImageThatWasNeverCachedLogsNothing`).
- `removingAnImageThatWasNeverCachedLogsNothing` and the no-warning assert in `memoryThenDiskThenGone` are guards:
  they also pass on the old code, so they are not red evidence.

Limits, accepted for now:

- `exists()` is also false without search (execute) permission on a parent folder, so that failure is not logged.
- A benign race: `delete()` finds no file, then `storeImageData` renames its temporary file to that name before
  `exists()`. One spurious warning is logged.

## [CN] 待办

任务：修复 `CYLImageCache.removeImageForURL`（Android）中的 SonarCloud 问题 `kotlin:S899`：删不掉的缓存文件用
`android.util.Log.w` 记录。
Pull Request [941](https://github.com/ChenYilong/CYLTabBarController/pull/941)。

**得分：90/100**（及格 60，满分 100）。

| 评分项 | 分值 | 得分 | 状态 |
|:---|:---|:---|:---|
| 删除失败且文件仍在时记录日志；公开签名与内存移除不变 | 40 | 40 | DONE |
| 单元测试在旧代码上失败、修复后通过（在模块的 Gradle 构建中） | 30 | 25 | PR head 的 Gradle job 通过；失败在其外 |
| Gradle 单元测试、lint 与 release 构建 | 20 | 20 | DONE：PR head 的 Gradle build job |
| 真机或模拟器检查 | 5 | 0 | TODO：未运行 |
| GitHub CI 的 Android job | 5 | 5 | DONE |

缺失分数：

- TODO（-5）：在模块的 Gradle 构建中看到新测试在旧代码上失败。
- TODO（-5）：在真机或模拟器上检查。

证据：

- 最终 head 的证据：该 PR head 的 Gradle build job（[检查页面](https://github.com/ChenYilong/CYLTabBarController/pull/941/checks)）。
  它运行 `testDebugUnitTest :tabpages:test lintDebug assembleRelease`。
- 以下两项在 Gradle 之外运行 head 版本的测试（Robolectric，带一份 `CYLImageLoadOptions` 常量副本）：
- 用 master 的 `CYLImageCache.kt`：运行 15 个，失败 1 个（`aFailedDiskDeleteIsLogged`）。
- 用变体 `if (!file.delete()) Log.w(...)`：运行 15 个，失败 1 个（`removingAnImageThatWasNeverCachedLogsNothing`）。
- `removingAnImageThatWasNeverCachedLogsNothing` 与 `memoryThenDiskThenGone` 中“无警告”的断言是防护测试：
  在旧代码上也通过，不能作为失败阶段的证据。

限制（暂时接受）：

- 父目录缺少搜索（执行）权限时 `exists()` 也返回 false，该失败不会记录日志。
- 无害的竞态：`delete()` 时没有文件，之后 `storeImageData` 在 `exists()` 之前把临时文件重命名为该文件名，
  会多记录一次警告。
