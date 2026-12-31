# Early stop of failed CI runs: unverified items (2026-12-28)

<!-- bound-classes: none -->

## [EN] TODO

A `stop-<job>` job cancels the run when its job fails ([ci-cd.md](../../instructions/ci-cd.md), rule 10). Two probe runs on a
throwaway branch (2026-12-28) settled two points.

| Item | State |
|:---|:---|
| Conclusion of the failed job | DONE: `failure` with a separate stop job (run 52219307914); `cancelled` with a self-cancel step (run 52219308051), so that step is not used |
| Whether `gh run rerun --failed` re-runs the cancelled jobs | DONE: yes, in both runs |
| The stop jobs of these workflows on a failing run | TODO: not tested; check on the first failing run |
| A cancel that arrives while a job runs its post steps | TODO: unverified |
| A job that hits `timeout-minutes` reads `cancelled` and does not start its stop job | TODO: unverified |
| How long a cancelled job's `if: always()` steps may run | TODO: unverified |
| Whether a run that reads `cancelled` sends a failed-run notification | TODO: unverified; look at the first failed `master` run |
| A check that every job of a parallel workflow has its stop job | TODO: possible follow-up |

What an early stop hides is listed in [ci-cd.md](../../instructions/ci-cd.md). The probe stop job differed from the shipped one
(`contents: read` added, bare `failure()`, no `continue-on-error`), and every probe job had failed or been cancelled.

`examples` of `ios.yml` has no stop job (no early stop): in 8 of 8 sampled successful runs (2026-12-28) the last demo ended
1.8 to 4.4 hours after the last other job, so there is nothing to cancel, and a stop job would only turn a demo-only failure
into `cancelled`.

| Run id | Last demo ended (UTC) | Last other job ended (UTC) |
|:---|:---|:---|
| 52141426355 | 12-28 01:36 | 12-27 22:19 |
| 52113379778 | 12-27 23:23 | 12-27 21:19 |
| 52112605586 | 12-27 23:05 | 12-27 19:29 |
| 52109532645 | 12-27 23:20 | 12-27 20:44 |
| 52104835007 | 12-27 22:10 | 12-27 17:48 |
| 52102634109 | 12-28 03:00 | 12-28 01:03 |
| 52100972239 | 12-27 19:15 | 12-27 17:26 |
| 52094852624 | 12-27 20:43 | 12-27 16:43 |

## [CN] 待办

某个 job 失败时，由 `stop-<job>` job 取消运行（见 [ci-cd.md](../../instructions/ci-cd.md) 规则 10）。在一次性分支上的两次探测运行
（2026-12-28）确认了两点。

| 事项 | 状态 |
|:---|:---|
| 失败 job 的结论 | DONE：用单独的 stop job 时为 `failure`（运行 52219307914）；job 自己取消时为 `cancelled`（运行 52219308051），因此不采用自我取消步骤 |
| `gh run rerun --failed` 是否重跑被取消的 job | DONE：两次运行中都会重跑 |
| 本仓库这些工作流的 stop job 在失败运行上的表现 | TODO：未测试；首次失败时检查 |
| 取消到达时某个 job 正在执行 post 步骤 | TODO：未验证 |
| 触发 `timeout-minutes` 的 job 显示 `cancelled` 且不启动它的 stop job | TODO：未验证 |
| 被取消 job 的 `if: always()` 步骤最多能运行多久 | TODO：未验证 |
| 显示 `cancelled` 的运行是否发送失败通知 | TODO：未验证；查看 `master` 上第一次失败的运行 |
| 检查并行工作流的每个 job 都有 stop job | TODO：可能的后续工作 |

尽早停止会掩盖什么见 [ci-cd.md](../../instructions/ci-cd.md)。探测用的 stop job 与正式版本不同（多了 `contents: read`、
只用 `failure()`、没有 `continue-on-error`），且探测中的每个 job 都失败或被取消。

`ios.yml` 的 `examples` 没有 stop job（不提前停止）：抽样的 8 次成功运行（2026-12-28）全部是最后一个 Demo 比其他最后一个
job 晚结束 1.8 到 4.4 小时，没有可取消的 job，stop job 只会把仅 Demo 失败的结果变成 `cancelled`。

| 运行 id | 最后一个 Demo 结束（UTC） | 其他最后一个 job 结束（UTC） |
|:---|:---|:---|
| 52141426355 | 12-28 01:36 | 12-27 22:19 |
| 52113379778 | 12-27 23:23 | 12-27 21:19 |
| 52112605586 | 12-27 23:05 | 12-27 19:29 |
| 52109532645 | 12-27 23:20 | 12-27 20:44 |
| 52104835007 | 12-27 22:10 | 12-27 17:48 |
| 52102634109 | 12-28 03:00 | 12-28 01:03 |
| 52100972239 | 12-27 19:15 | 12-27 17:26 |
| 52094852624 | 12-27 20:43 | 12-27 16:43 |
