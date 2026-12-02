# CI/CD waiting and local verification (tag: `ci-cd`)

Added 2026-12-02 by the owner. [AGENTS.md](../../AGENTS.md#cicd-waiting-and-local-verification-tag-ci-cd) keeps the summary of this
tag; read this file whenever a task has to wait for a CI result. The commands per job are in
[testing.md](testing.md#getting-a-ci-result-local-first-github-ci-last-added-2026-12-01-owner).

1. **Trigger.** Every time you need to wait for a CI result: a pushed head, a pull request check, a job in the queue.
2. **Do not idle while CI runs.** In the same turn, start the local equivalent of each CI job that applies to the change, on the
   same commit that was pushed (or will be pushed). Start with the cheapest job that can fail. Long jobs (pod lib lint, the demo
   builds) run in the background; wait for them with a monitor, not with sleep chains.
3. **Equivalent means the same command or script.** Use the table in [testing.md](testing.md) (shellcheck, pod lib lint,
   framework build and analyze, unit tests, Carthage, demo jobs) and the scripts the workflow calls (`scripts/ci-build-example.sh`,
   `scripts/ci-spm-products.sh`, `scripts/pod-lint.sh`). Read a script before running it; use only this session's simulators, by UDID.
4. **When CI fails.** Read the log of the failing job (`mcp__github__get_job_logs`, or `gh run view --log-failed` if it is allowed),
   reproduce the failure locally with the job's own command, fix it, and run the same command locally until it passes. Then push
   **once**: a push starts a new run and, since 2026-12-02 (rule 10), no longer cancels the running CI of the previous head (the stale head keeps its macOS slot), so batch the fixes. Never put a skip marker in a commit.
5. **Debugging order.** Local first, another session second, GitHub CI last (see testing.md). If the failure only happens on the runner
   (macOS 26 on CI, macOS 27 locally), say so and compare the two environments before changing code.
6. **Reading results.** Ask for the runs of the full head SHA (`mcp__github__actions_list`); an eight-character SHA matches nothing.
   Do not poll in short loops. A run `cancelled` because of a newer push is not a failure of the older head.
7. **Stuck queue.** If jobs stay queued for a long time, the local results stand in for them; say so in the report and keep checking.
8. **Report.** Say where each check ran: GitHub CI (which runner) or locally (macOS and Xcode version), with the result line.
   A task is done only when the final head has every required run `success`, or when the report names the run that is still
   missing and why.
9. **Watch for up to 1 hour (added 2026-12-02, owner).** After a push, watch the CI run of the head for up to one hour and keep fixing CI
   errors as they appear: start a monitor that reports each change of a run's status (for example `gh run list --commit <full head SHA>
   --json name,status,conclusion` every few minutes; the monitor ends when every run is `completed`, or after 60 minutes). When a run
   fails: read its log, reproduce it locally, fix, push once, and start the watch again for the new head. A run that is still queued
   after the hour is reported as "queued", not as a pass; local results stand in for it (rule 7).
10. **Documents-only pushes skip the jobs (added 2026-12-02, owner; reworked the same day after a bug).** Every CI workflow starts with a job `changes (documents only?)` that runs
    `scripts/ci-changes.sh <workflow file> <before> <head>` for the push (`github.event.before` to the head, not the whole pull request): when every
    changed file is a document (`scripts/ci-docs-only.sh`: Markdown, `docs/`, `assets/`, `LICENSE`, `.github/FUNDING.yml`) **and** the before commit has at least one run of this
    workflow and none of them is red (`failure`, `timed_out`, `startup_failure`) or `cancelled`, the other jobs show `skipped`. A before run that is queued, in progress or successful does **not** force the jobs to run.
    **The bug (found 2026-12-02):** the first version required a *completed, successful* before run; the macOS queue kept it unfinished for hours, so every documents-only push ran the full CI, and, with `cancel-in-progress: true`, cancelled the code run of the previous head. The cause was two things: that condition (compare CYLDeallocBlockExecutor's `ci.yml`, which keeps `cancel-in-progress: false`) and the cancelling concurrency; both are fixed (`cancel-in-progress: false` in every gated workflow).
    Otherwise (first push, force push, manual run, unknown before commit, no run found, an API error, a red or cancelled before run, or any code change) they run. Never use a skip marker in a commit message.
    A skipped documents head proves nothing about the code: report the runs of the last **code** commit, not the green `skipped` checks of the documents head. After a documents-only push
    there is nothing to watch. `docs-navigation.yml` is not gated (it checks the documents).
11. **GitHub MCP first for every CI query (added 2026-12-02, owner).** Observed in CYLSearchViewController: a background watcher that polled `api.github.com` with `curl` hit the unauthenticated limit (60 requests per hour per IP, shared by every session on the machine), got an error body, and one version read the empty answer as "all finished" and reported a false result. The GitHub MCP is authenticated and was not limited.
    - To read the state of CI (workflow runs, jobs, job logs, check runs, pull request status, branch protection, rulesets, run cancel or re-run), use the GitHub MCP tools first: `actions_list`, `actions_get`, `get_job_logs`, `pull_request_read` (`get_status`), `list_branches`, `actions_run_trigger`. Do not use `curl`, WebFetch or the unauthenticated REST API for this.
    - `curl` against `api.github.com` is allowed only when the MCP cannot answer, and then with a token (`GH_TOKEN`) and never in a loop faster than one request per 60 seconds. An answer without the expected field (for example no `workflow_runs`), an HTTP 403 or 429, or an empty body means UNKNOWN. UNKNOWN is never "finished", never "green" and never "no failure"; report it and retry through the MCP.
    - A background watcher (Monitor with an until loop) must not decide from a bare `curl` answer. It may only (a) poll slowly with a token and treat any error as UNKNOWN, or (b) just notify when a time limit has passed, after which the agent asks the MCP. The final answer about a run always comes from an MCP call made in the agent's own turn.
    - In CI workflow files, `gh api` with `GH_TOKEN: ${{ github.token }}` is fine (the job token has its own limit).
    - When a result looks surprising (a job "finished" in a minute, a count of zero), check it once through the MCP before reporting.
12. **HTTP/1.1 for git downloads, before HTTP/2 (added 2026-12-02, owner).** Pull git over HTTP/1.1, which has priority over HTTP/2. Use `git -c http.version=HTTP/1.1 fetch|pull|clone|ls-remote ...` (or `git config http.version HTTP/1.1` once) for every download from GitHub over HTTPS, in CI scripts and local runs alike. Why: HTTP/2 streams were cancelled while the large CYLTabBarController repository (about 291 MB) was downloaded (`early EOF`, `fetch-pack: invalid index-pack output`, `RST_STREAM`), for example in a SwiftPM or CocoaPods clone; HTTP/1.1 avoids that. SSH remotes are not affected. Read [git.md](git.md) in full before the git operation (rule of the `git` tag).
