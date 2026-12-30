# CI/CD waiting and local verification (tag: `ci-cd`)

Added 2026-12-02 by the owner. [AGENTS.md](../../AGENTS.md#cicd-waiting-and-local-verification-tag-ci-cd) keeps the summary of this
tag; read this file whenever a task has to wait for a CI result. The commands per job are in
[testing.md](testing.md#getting-a-ci-result-local-first-github-ci-last-added-2026-12-01-owner).

1. **Trigger.** Every time you need to wait for a CI result: a pushed head, a pull request check, a job in the queue.
2. **Do not idle while CI runs.** In the same turn, start the local equivalent of each CI job that applies to the change, on the
   same commit that was pushed (or will be pushed). Start with the cheapest job that can fail. Long jobs (the SwiftPM lint, the demo
   builds) run in the background; wait for them with a monitor, not with sleep chains.
3. **Equivalent means the same command or script.** Use the table in [testing.md](testing.md) (shellcheck, `scripts/spm-lint.sh`,
   framework build and analyze, unit tests, Carthage, demo jobs) and the scripts the workflow calls (`scripts/ci-build-example.sh`,
   `scripts/ci-spm-products.sh`, `scripts/release.sh`). Read a script before running it; use only this session's simulators, by UDID.
4. **When CI fails.** Read the log of the failing job (`mcp__github__get_job_logs`, or `gh run view --log-failed` if it is allowed),
   reproduce the failure locally with the job's own command, fix it, and run the same command locally until it passes. Then push
   **once**: a push starts a new run and, does not cancel the running CI of the previous head since 2026-12-02 (rule 10: a newer push never cancels a running job, although its pending job replaces an older pending one; the only other automatic cancel is the stop job of a failed job), so batch the fixes. Never put a skip marker in a commit.
5. **Debugging order.** Local first, another session second, GitHub CI last (see testing.md). If the failure only happens on the runner
   (macOS 26 on CI, macOS 27 locally), say so and compare the two environments before changing code.
6. **Reading results.** Ask for the runs of the full head SHA (`mcp__github__actions_list`); an eight-character SHA matches nothing.
   Do not poll in short loops. A run `cancelled` because of a newer push is not a failure of the older head, but `cancelled` alone
   does not mean superseded: a failed job that has a stop job (14 jobs of `ios.yml` and `remote-config-example.yml`) cancels its
   run (rule 10). No stop job: the gate `conflict-gate` of `ios.yml` (rule 25), the five matrix jobs (`language`, `test`, `self-test`, `screenshots`, `examples`),
   `publish-platforms.yml`, the one-job workflows (`release.yml`, `docs-navigation.yml`, `android.yml`, `animation-tests.yml`, `harmonyos.yml`) and
   `wechat-miniprogram.yml`. The failed job reads `failure`; read the job results before judging a cancelled run.
7. **Stuck queue.** If jobs stay queued for a long time, the local results stand in for them; say so in the report and keep checking.
8. **Report.** Say where each check ran: GitHub CI (which runner) or locally (macOS and Xcode version), with the result line.
   A task is done only when the final head has every required run `success`, or when the report names the run that is still
   missing and why.
9. **Watch for up to 1 hour (added 2026-12-02, owner).** After a push, watch the CI run of the head for up to one hour and keep fixing CI
   errors as they appear: start a monitor that reports each change of a run's status (for example `gh run list --commit <full head SHA>
   --json name,status,conclusion` every few minutes; the monitor ends when every run is `completed`, or after 60 minutes). When a run
   fails: read its log, reproduce it locally, fix, push once, and start the watch again for the new head. A run that is still queued
   after the hour is reported as "queued", not as a pass; local results stand in for it (rule 7).
10. **Documents-only pushes skip the CI jobs (added 2026-12-02, owner; replaced the same day by the CollectionViewClassifyMenu rule, reference: `docs/prompts/ci-documents-only.md` on its `feat/harmony`, PR 32).** Goal: a push or pull request that changes only documents does not run the full CI, never stays pending, and leaves the pull request mergeable; code changes run the full CI; a documents commit never makes a red, cancelled or unfinished state look green.
    - **Documents** = any Markdown file, everything under `docs/`, and `LICENSE` (`scripts/ci-docs-only.sh <reference> <head>`, `git diff --no-renames`, so moving code into `docs/` or renaming it to `.md` is still code). Workflows, scripts, sources, resources, build and lock files are code. An empty, all-zero or unknown reference, or no change, gives `docs_only=false`.
    - **`changes` job.** Every workflow that runs on push or pull request starts with the job `changes (documents only?)` (ubuntu-latest, permissions `contents: read` and `actions: read`, checkout with `fetch-depth: 0`); its first step `id: decide` runs `bash scripts/ci-changes.sh <workflow file> >> "$GITHUB_OUTPUT"` with env `GH_TOKEN`, `BEFORE`, `HEAD_SHA`, `BASE_SHA`. The one exception in order: `ios.yml` starts with the gate `conflict-gate`, which `changes` needs (rule 25).
    - **Decision (`scripts/ci-changes.sh`).** `code=false` only when every file changed since a **reference commit** is a document **and** that reference has a completed successful run of the same workflow. The reference is the nearest commit before the head whose run of this workflow succeeded: `before`, then the pull request's base (compared from the merge base when the base moved on; the base's own run must then be green), then up to 50 first-parent commits. So an unfinished or cancelled `before` (the macOS queue keeps it unfinished for hours) no longer forces the full CI: the walk goes back to the last green commit and checks that only documents changed since. `workflow_dispatch` always runs the CI.
    - **Job-level `if`.** Every other job (not the gate `conflict-gate` of `ios.yml`, rule 25) has `needs: changes` and `if: needs.changes.outputs.code == 'true'` on the job, never only on its steps: a job skipped by its job-level `if` needs no runner and reports success. The `stop-<job>` jobs are different: each needs only its one job and runs only when that job failed. One more exception, on purpose (added 2026-12-27): the `lint summary` job of `lint.yml` runs with `if: always()`, so that a check that branch protection requires is never skipped.
    - **No workflow-level `concurrency`.** A workflow-level group keeps a whole new run, `changes` included, pending behind an older run (seen on 2026-12-02: new runs `pending` behind a queued head). Concurrency is on each gated job: `group: ${{ needs.changes.outputs.code == 'true' && format('<workflow>-{0}-<job>', github.ref) || format('<workflow>-skip-{0}-<job>', github.run_id) }}` (matrix jobs add the matrix value), `cancel-in-progress: false`, so a skipped job has a group of its own run.
    - **A newer push never cancels a running job, although its pending job replaces an older pending one; the only other automatic cancel is the stop job of a failed job.** Nobody cancels another run, another branch or a
      head's run by hand, and never a documents-only run (the one exception: the useless runs of rule 14). A watched job `<job>`
      has a second job `stop-<job>` (`needs: <job>`, `if: failure()` and the result of that job being `failure`, permissions
      `actions: write` only, no checkout) that runs `gh run cancel "$GITHUB_RUN_ID"`. Watched: `ios.yml` (`shellcheck`, `lint`,
      `framework`, `unit-tests`, `classic-bar`, `carthage`) and `remote-config-example.yml` (`android`, `ios`, `flutter`, `react-native`,
      `web-rest`, `swift-package-graph`, `flutter-ios`, `react-native-ios`). Each job added to a workflow that has
      parallel jobs gets its own `stop-<job>` (exceptions: "No early stop" below); a pull request that adds such a job (`unit-tests-ios-17-5`, or the jobs of `wrappers.yml`)
      gets the early stop for it only after it merges this rule and adds that stop job.
    - **What a stopped run reads (probe runs 52219307914 and, for the rejected self-cancel step, 52219308051, 2026-12-28).** The
      failed job reads `failure`. The `stop-<job>` job reads `cancelled` (its one step succeeds), the other unfinished jobs read
      `cancelled`, and the run reads `cancelled`. In the probe the run ended about 27 s after the failure. `gh run rerun <id> --failed`
      re-ran the failed job, the stop job and the cancelled job. A step that cancels its own run is not used: the failing job then
      reads `cancelled` too, and only its step list shows the failure. A cancelled job fails its required check and blocks the
      merge. Re-run a run cancelled by mistake. Never use a skip marker in a commit message; the `changes` job is the only way to
      skip.
    - **A skipped `stop-<job>` is expected.** Every green run shows the stop jobs as `skipped`: that is not a missing check.
      `scripts/ci-changes.sh` counts only succeeded jobs, so they do not count as tested work.
    - **No early stop.** The gate `conflict-gate` of `ios.yml` has no stop job: every other job of `ios.yml` runs after it, nothing beside it (rule 25). `publish-platforms.yml` is never stopped: its publish jobs run in parallel and must not be cancelled
      halfway, so a failure on one registry must not cancel the npm, Maven or pub.dev publish. `release.yml`,
      `docs-navigation.yml`, `android.yml`, `animation-tests.yml` and `harmonyos.yml` have one job (besides `changes`), and the
      jobs of `wechat-miniprogram.yml` run one after the other: nothing runs beside a failed job. Four matrix jobs are the only
      job with work in their workflow, so a stop job would have nothing to stop: `lint.yml` (`language`; `lint summary` only reads
      its result), `plus-child-theme-test.yml` (`test`), `scroll-hide-self-test.yml` (`self-test`) and `theme-screenshots.yml`
      (`screenshots`). A fifth matrix job, `examples` of `ios.yml`, has no stop job for another reason: in 8 of 8 sampled
      successful runs the last demo ended 1.8 to 4.4 hours after the last other job, so a stop job would have nothing to cancel
      and would only turn a demo-only failure into `cancelled`. Sampled 2026-12-28 (run id: last demo / last other job, UTC):
      52141426355: 12-28 01:36 / 12-27 22:19; 52113379778: 12-27 23:23 / 21:19; 52112605586: 12-27 23:05 / 19:29;
      52109532645: 12-27 23:20 / 20:44; 52104835007: 12-27 22:10 / 17:48; 52102634109: 12-28 03:00 / 01:03;
      52100972239: 12-27 19:15 / 17:26; 52094852624: 12-27 20:43 / 16:43. A pull request from a fork has a read-only token, so its stop jobs are skipped.
    - **Matrix jobs.** A skipped matrix job reports one check with the unexpanded name; split a matrix into one job per entry only when its checks are required. This repository has no branch protection (checked 2026-12-02), so the matrices stay (`Demo ${{ matrix.demo }}` and the style matrices). If required checks are added, tell the owner: renaming or splitting needs the owner, and whether to require only `changes` is the owner's decision.
    - **Reading results.** A skipped documents head proves nothing about the code: report the runs of the last **code** commit, not the green `skipped` checks of the documents head. After a documents-only push there is nothing to watch. `docs-navigation.yml` and `release.yml` are not gated.
11. **GitHub MCP first for every CI query (added 2026-12-02, owner).** Observed in CYLSearchViewController: a background watcher that polled `api.github.com` with `curl` hit the unauthenticated limit (60 requests per hour per IP, shared by every session on the machine), got an error body, and one version read the empty answer as "all finished" and reported a false result. The GitHub MCP is authenticated and was not limited.
    - To read the state of CI (workflow runs, jobs, job logs, check runs, pull request status, branch protection, rulesets, run cancel or re-run), use the GitHub MCP tools first: `actions_list`, `actions_get`, `get_job_logs`, `pull_request_read` (`get_status`), `list_branches`, `actions_run_trigger`. Do not use `curl`, WebFetch or the unauthenticated REST API for this.
    - `curl` against `api.github.com` is allowed only when the MCP cannot answer, and then with a token (`GH_TOKEN`) and never in a loop faster than one request per 60 seconds. An answer without the expected field (for example no `workflow_runs`), an HTTP 403 or 429, or an empty body means UNKNOWN. UNKNOWN is never "finished", never "green" and never "no failure"; report it and retry through the MCP.
    - A background watcher (Monitor with an until loop) must not decide from a bare `curl` answer. It may only (a) poll slowly with a token and treat any error as UNKNOWN, or (b) just notify when a time limit has passed, after which the agent asks the MCP. The final answer about a run always comes from an MCP call made in the agent's own turn.
    - In CI workflow files, `gh api` with `GH_TOKEN: ${{ github.token }}` is fine (the job token has its own limit).
    - When a result looks surprising (a job "finished" in a minute, a count of zero), check it once through the MCP before reporting.
12. **HTTP/1.1 for git downloads, before HTTP/2 (added 2026-12-02, owner).** Pull git over HTTP/1.1, which has priority over HTTP/2. Use `git -c http.version=HTTP/1.1 fetch|pull|clone|ls-remote ...` (or `git config http.version HTTP/1.1` once) for every download from GitHub over HTTPS, in CI scripts and local runs alike. Why: HTTP/2 streams were cancelled while the large CYLTabBarController repository (about 291 MB) was downloaded (`early EOF`, `fetch-pack: invalid index-pack output`, `RST_STREAM`), for example in a SwiftPM or CocoaPods clone; HTTP/1.1 avoids that. SSH remotes are not affected. Read [git.md](git.md) in full before the git operation (rule of the `git` tag).
13. **Gate review of 2026-12-04 (owner: "a documents-only change still runs the full CI").**
    - **Where the gate is.** Only on `feat/harmony-animated-item-engines` (pull request 824). `master` (960dc211) and `feat/cross-platform-components` (base of pull request 813) have it in none of their workflows, so every documents push there runs the full CI until pull request 824, or the gate alone, is merged.
    - **Logic bug, fixed in `scripts/ci-changes.sh` (replaces the candidate order of rule 10).** The pull request's base was tried before the commit history, so when `before` had no green run yet, the reference jumped to `master` and all branch code counted. Now: `before`, then the first-parent history, stopping at the first commit with code after it; green is asked per commit. The base is used only when it moved on. Replayed with a stand-in `gh`: two documents pushes in a row, old `code=true`, new `code=false`.
    - **Unchanged on purpose.** Documents on top of code without a successful run still run the full CI (rule 10: unfinished never looks green).
    - **Correction, later on 2026-12-04 (owner, example CYLDeallocBlockExecutor pull request 54).** The fix above still ran the full CI for a documents-only pull request whose base had no successful run. Now `scripts/ci-changes.sh` first checks the pull request itself: only documents since its merge base means `code=false`, whatever state the base is in (its own checks show that). This replaces, for pull requests only, "documents on top of code without a successful run still run the full CI". Push events, and a documents push on a pull request that has code, still need a successful reference. Replay: documents-only pull request on a base without a green run, before `code=true`, now `code=false`.
    - **Merge parents, 2026-12-04 (from CYLSearchViewController pull request 24).** The walk followed first parents only, so a green pull request head behind a merge without a green run was missed. `scripts/ci-changes.sh` now walks every parent, tries every candidate, and counts an identical tree as no code. `scripts/test-ci-changes.sh` (7 cases) failed two merge cases before the change and passes all after it.
    - **Skip-only runs and known limit, 2026-12-04.** A run whose jobs were all skipped ends in success without testing anything; after a documents-only pull request on untested code and its merge, the gate took that run as the reference and skipped. `green` now requires one succeeded job besides `changes` (case added to `scripts/test-ci-changes.sh`; it failed before). The summary job `lint summary` of `lint.yml` does not count either (added 2026-12-27): it succeeds when every language job was skipped. Nor does the gate job `Merge conflicts` (rule 25; matched as a prefix, added 2026-12-30): it succeeds when the base merges, whatever else was skipped. Release workflow check: commits and tags in temporary clones pass `-c user.name/email` (`scripts/sync-spm-mirror.sh`), so no defect there. **Known limit:** when a pull request passed and the base then got more code, a documents push on that pull request skips; the base branch's own run after the merge tests the combination. A documents-only pull request still skips on a base without a green run (owner's rule above).
14. **At every commit, check what CI is still worth running (added 2026-12-04, owner).** For **every open pull request**, list the runs that
    are not completed, **starting with the pull request of this commit**, and decide whether each still has a use. A run is useless when
    its head has been replaced, or this commit (once pushed) replaces it, or its pull request is closed, or nothing reads its result
    any more (for example a head that will no longer be tagged). Then either cancel it yourself or remind the owner with the exact
    command, for example `! gh run cancel 47236582633; gh run cancel 47218719402; gh run cancel 47239357324`, and report what was
    cancelled and why. Check the run's repository, head and pull request before cancelling; never cancel a run that something still
    waits for (a release or tag, a required check on a head that stays). This narrows rules 4 and 10 (nobody cancels a run by hand):
    they do not protect a run that is useless in the sense above. Re-run a run cancelled by mistake.
15. **Read this file in full before any CI/CD operation (added 2026-12-07, owner).** A CI/CD operation is: pushing a head
    whose CI you will wait for, watching, re-running or cancelling a run, merging a pull request after its CI, tagging a
    release (`scripts/release.sh tag`), running or approving the Release or Publish platforms workflow, and creating or
    changing an environment, a secret or a workflow file. Read every line of this file first, then run the operation. The
    `ci-cd` headings of `AGENTS.md`, `instructions.md` and `docs/instructions.md` repeat this.
16. **Release environment and publish workflow: do it on this machine (added 2026-12-07, owner).** The local `gh` login has
    the `workflow` scope (check with `gh auth status`), so the agent sets these up itself instead of asking the owner to
    click through `/settings/environments`:
    - **Create the `release` environment** with the owner as required reviewer, limited to `master` and `x.y.z` tags:

      ```sh
      R=repos/ChenYilong/<repository>/environments/release
      echo '{"reviewers":[{"type":"User","id":2911921}],"deployment_branch_policy":{"protected_branches":false,"custom_branch_policies":true}}' \
        | gh api -X PUT "$R" --input -
      gh api -X POST "$R/deployment-branch-policies" -f name=master -f type=branch
      gh api -X POST "$R/deployment-branch-policies" -f name='[0-9]*.[0-9]*.[0-9]*' -f type=tag
      ```

    - **Add the workflow file on master**: `.github/workflows/publish-platforms.yml` (the file name is part of the npm trusted
      publisher and pub.dev settings; keep it). Push it to `master` over SSH; the HTTPS token of an agent session without the
      `workflow` scope is refused. The workflow runs `scripts/publish-platforms.sh` from the tag, so the script must be in the
      tagged commit (in the release pull request), and its `check` job fails a tag without it.
    - **Secrets** (repository secrets, the same names in every ChenYilong component): `MAVEN_CENTRAL_USERNAME`,
      `MAVEN_CENTRAL_PASSWORD`, `SIGNING_KEY`, `SIGNING_PASSWORD`, `NPM_TOKEN`. The agent never reads, prints or sets their
      values; it lists the missing ones (`gh api repos/ChenYilong/<repository>/actions/secrets`) and asks the owner to add them.
    - **Maven Central namespace** `io.github.chenyilong` is already verified (artifacts exist on repo1.maven.org); nothing to do.
    - Verify: `gh api repos/ChenYilong/<repository>/environments/release` shows `required_reviewers`, and
      `gh api repos/ChenYilong/<repository>/actions/workflows` lists "Publish platforms" as `active`.
17. **pub.dev: first version by hand, on this machine (added 2026-12-07, owner).** pub.dev accepts automated publishing (GitHub
    OIDC) only for a package that already exists, so the first version is published by hand, as CYLTabBarController did with
    `cyl_tab_bar_controller` 1.101.0. In another component, use its own Flutter package folder and name:
    1. Check the package is not on pub.dev yet: `curl -s https://pub.dev/api/packages/<package>` answers `NoSuchKey`.
    2. `CHANGELOG.md` of the package has an entry for the version (pub.dev warns without it), the pubspec version equals the
       tag, and the git tree is clean (a modified tracked file is also a warning).
    3. `cd CrossPlatform/<package> && flutter pub publish --dry-run` ends with `Package has 0 warnings.`
    4. `cd CrossPlatform/<package> && dart pub publish` (for CYLTabBarController: `cd CrossPlatform/flutter_cyltabbar && dart pub publish`).
       It uses the pub login of this Mac (`~/Library/Application Support/dart/pub-credentials.json`); without one it opens a
       Google sign-in that only the owner can complete: give the owner the `! cd ... && dart pub publish` command.
    5. Turn on automated publishing at `https://pub.dev/packages/<package>/admin` (for example
       `https://pub.dev/packages/cyl_Xxx/admin`), section "Automated publishing": turn on GitHub Actions, repository
       `ChenYilong/<repository>`, tag pattern `{{version}}`. **Leave "require environment" off** (owner, 2026-12-07; this
       replaces the earlier "require the environment `release`"). This page needs the owner's Google login in the browser; the
       agent never signs in for the owner, it gives these values.
    6. Later versions are published by the `pub-dev` job of the Publish platforms workflow; it skips a version pub.dev already has.
18. **Report local CI before GitHub CI (added 2026-12-07, owner).** Every CI status report starts with the local row, then the
    GitHub CI row, in an `Item | State` table, for example:

    | Item | State |
    |:---|:---|
    | Local CI | 16 passed, 1 failed on the network (Example-Rive), Example-PAG running, spm-products and android not started |
    | GitHub CI on 3f6ae278d | Still running; it is the gate for the merge |

    Name the cause of each local failure (code, network, local toolchain) and the head SHA of the GitHub CI row.
19. **`PUB_DEV_ENABLED` turns on pub.dev publishing on the next tag (added 2026-12-07, owner).** Run on this machine, then
    confirm with the variable list:

    ```sh
    gh variable set PUB_DEV_ENABLED --body true -R ChenYilong/<repository>
    gh variable list -R ChenYilong/<repository>      # must print: PUB_DEV_ENABLED  true
    ```

    - In a component whose `release.yml` has a pub.dev job gated by `vars.PUB_DEV_ENABLED == 'true'`, the next version tag
      publishes its Flutter package to pub.dev. The pub.dev side must be ready first: the package exists (rule 17, steps 1 to 4)
      and its admin page has GitHub Actions automated publishing on, repository `ChenYilong/<repository>`, tag pattern
      `{{version}}`, "require environment" off (rule 17, step 5).
    - CYLTabBarController (2026-12-07): `PUB_DEV_ENABLED` is `true`. Its pub.dev job is the `pub-dev` job of
      `.github/workflows/publish-platforms.yml`, not `release.yml`; since master `973eeb79c` (owner's go) it carries the job-level
      `if: vars.PUB_DEV_ENABLED == 'true'`, as CollectionViewClassifyMenu gates its pub.dev steps in `release.yml`. With the
      variable unset or not `true`, the job is skipped.
    - The variable is not a secret: reading and setting it is allowed. Never put a token into a variable.
20. **Dry-run local CI alongside every CI run, keep it green, post it, and close the gaps (added 2026-12-10, owner).**
    - **Read first.** Before any CI operation, read this file (the `ci-cd` tag file) in full, every line (rule 15), then operate.
    - **Dry run in parallel.** When a head is pushed (or about to be pushed) for CI, start a dry run of the local CI on this machine
      on the same commit at the same time: the local equivalent of every CI job that applies to the change (same command or
      script, rule 3).
    - **Fix until green before GitHub CI reports.** While GitHub CI runs, fix every local failure and run the failing job again,
      as many times as needed, so that the local CI is all green before the GitHub CI result arrives. A local failure caused by the
      local toolchain or the network is named as such (rule 18) and is not counted as green.
    - **Post the dry run on the pull request.** Post the dry-run result as a comment on the pull request: the head SHA, the local
      environment (macOS and Xcode versions), and one `Item | State` row per job with its result line; update it, or post again,
      after each fix round.
    - **When GitHub CI fails, explain the gap.** Check why the local CI did not catch the failure (a job missing locally, a
      different command, toolchain or runner image, a warm cache, the network). If the two check different things, change the CI
      YAML or the local scripts in the same change so that the local CI and GitHub CI run the same checks, and say which one changed.
21. **Review the pull request after the local CI is green, then fix and reply (added 2026-12-10, owner).**
    - **Read first.** Read this file in full before the CI operation (rule 15), as for every CI step.
    - **When.** Once the dry run of rule 20 is all green on the pull request head (no failure, none caused by the toolchain or
      the network left open), review the pull request before reporting it ready.
    - **Who reviews.** Ask the advisor (a stronger reviewer model, when the session has one) to review the pull request diff.
      Without an advisor, the default model reviews it and posts the findings as review comments on the pull request: one
      comment per finding, on the file and line, with the failure scenario. A pull request with no review comments yet
      ("No comments yet") gets this review first.
    - **Fix and reply.** Then the default model changes the code according to the review feedback, runs the affected local
      jobs again until they are green, pushes once, and replies to each review comment with the fixing commit, or with the
      reason a point was not changed. Post the advisor's findings on the pull request too, so the replies have a thread.
22. **Release version floor (added 2026-12-16, owner).** A release version must be greater than or equal to the `s.version` on line 3 of the master branch's `CYLTabBarController.podspec` (`https://github.com/ChenYilong/CYLTabBarController/blob/master/CYLTabBarController.podspec#L3`). It applies to every platform: iOS, Android, HarmonyOS, WeChat Mini Program, Flutter and React Native.
    - **Before any release or version bump, read that line** with `sh scripts/version-floor.sh floor` (it reads the raw file of master, never a local copy) and choose a version at or above it. Example: a sibling project at 1.0 whose floor line reads `s.version = "1.101.2"` must release 1.101.2 or higher.
    - **Where it is enforced:** `scripts/version-floor.sh check <x.y.z>` is called by `scripts/release.sh bump` and `check-tag` (so also `scripts/release-tag.sh` and `scripts/publish-platforms.sh`, for every platform), by the `Release` workflow and by the `check` job of `publish-platforms.yml`. Versions are compared number by number (1.99.100 is lower than 1.100.0). `release.sh bump` also sets the same version in the npm, pub.dev and ohpm packages (`scripts/bump-package-versions.sh`, tested offline by `scripts/test-bump-package-versions.sh`), so `publish-platforms.sh` finds the tag in each of them.
    - **A floor that cannot be read is a failure**, never a pass (rule 11: UNKNOWN is not green). `VERSION_FLOOR_FILE` and `VERSION_FLOOR_URL` override the source for tests and mirrors; never set them in a real release.
    - **Tests:** `sh scripts/test-version-floor.sh` (no network); the `shellcheck` job of `ios.yml` runs it. A project that copies the scripts keeps the URL: the floor is always this repository's master.
23. **Simulator work in the local CI dry run uses `simslim` (Mobai) first (added 2026-12-18, owner).** Applies to the dry run of rule 20 and
    to every simulator step it needs: boot, install, launch, debugging, screenshots.
    - **Read first.** Read this file in full (rule 15), then operate. For example work, read `docs/instructions/examples.md` in full first.
    - **Install when missing.** Check `command -v simslim`. If it is not found, install it: `brew install mobai-app/tap/simslim`. On an
      arm64 Mac whose first `brew` is the Intel one (`/usr/local/bin/brew` fails with "The arm64 architecture is required"), use
      `/opt/homebrew/bin/brew install mobai-app/tap/simslim`. It needs Xcode with an iOS Simulator runtime. Checked 2026-12-18: `simslim 0.18.0`, `simslim list` works.
    - **Use it first.** Slim only a simulator of this session, by its UDID, before the dry run uses it: `simslim on <udid>` (it disables
      background daemons, so more simulators fit on the Mac; see `simslim --help`). Boot, install, debug and take screenshots on that slimmed simulator. Restore
      it with `simslim off <udid>` when the task ends, or delete a simulator the session created. Never slim, restore or reboot a simulator of another session.
    - **Fallback.** If `simslim` cannot be installed or fails on the runtime, say why in the report (rule 18) and use `xcrun simctl` with the
      rules of `cyl-verify` ("Running the simulator"). Still run `scripts/free-ram.sh` first.
24. **No CI jobs for draft pull requests (added 2026-12-27, owner).** A workflow file you modify must not run its jobs for a pull
    request that is a draft (not ready for review). Add the guard in the same change that modifies the file.
    - **Read first.** Read this file in full before any CI or CD work (rule 15).
    - **Trigger types.** Under `pull_request`, set `types: [opened, synchronize, reopened, ready_for_review]` and keep `paths` and
      `branches` as they are. `ready_for_review` is not a default type: without it, marking a draft ready starts nothing.
    - **Guard the root jobs:** every job without `needs` (`conflict-gate` in `ios.yml` since rule 25, otherwise `changes`; `check` in `docs-navigation.yml`). A job that needs a skipped
      job is skipped too, so it needs no guard of its own. Exception: a job whose `if` uses `always()`, `failure()` or `cancelled()`
      is not skipped with the job it needs, so it gets the guard itself.

      ```yaml
      if: github.event_name != 'pull_request' || github.event.pull_request.draft == false
      ```

      The guard is ANDed with an existing condition and never replaces it. A job that already has an `if` keeps it and gets the
      guard in parentheses, so that `&&` does not bind to the first half only:

      ```yaml
      if: needs.changes.outputs.code == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.draft == false)
      ```

      A job that must run even after a failure (`if: always()`, for example a summary job that gates other jobs) becomes:

      ```yaml
      if: always() && (github.event_name != 'pull_request' || github.event.pull_request.draft == false)
      ```

      A plain guard would drop `always()`: the job would then be skipped when a job it needs fails, and a skipped required check
      counts as passing.

    - **Keep the event test.** Push, tag and manual runs have no pull request and must run the jobs. The plain form
      `github.event.pull_request.draft == false` is also true on them (GitHub compares the missing value as equal to `false`);
      the event test says which events run without relying on that.
    - **Manual runs.** `workflow_dispatch` can be used to run a workflow by hand only when the workflow declares that trigger and
      the workflow file exists on the default branch.
    - **Marking a draft ready starts the checks** on its current head. Until then the checks show `skipped`: that is not a pass,
      and the local CI (rules 3 and 20) still applies. A skipped draft run has the same head SHA as the later ready run and is not
      a green result: read the ready run.
    - **A draft is never merged as a draft (added 2026-12-27, owner).** A draft pull request whose checks have not all passed is
      marked ready for review before it is merged, and the checks then run on the ready pull request; the trigger types therefore
      include `ready_for_review`.
    - **The `changes` gate stays correct.** `scripts/ci-changes.sh` takes a run as the reference only when a job other than `changes`
      and the gate `Merge conflicts` succeeded, so a run skipped for a draft never makes an untested head look green (rule 13).
    - **TODO.** `wrappers.yml` (pull request 895) is not on `master` yet and needs the guard in its own pull request; `lint.yml` is on
      `master` (read 2026-12-30) with the guard on its jobs (the `lint summary` job runs with `if: always()`, so it has the guard itself).

25. **Merge conflict gate (added 2026-12-30, owner: "learn from CYLTableViewPlaceHolder, learn how to append Merge conflicts to the ci flow").**
    A run of `ios.yml` that starts when the base branch no longer merges into the pull request head runs none of the other jobs of `ios.yml`.
    It is not a promise about every pull request: GitHub starts no `pull_request` run for a head that already conflicts, and only `ios.yml` has the
    gate. Reference: the first job `conflict-gate` of `ChenYilong/CYLTableViewPlaceHolder`, `.github/workflows/ios.yml`, and the section "Merge conflict
    gate" of its `docs/instructions/ci.md`.
    - **Read first.** Read this file in full before any CI or CD work (rule 15).
    - **The job.** `ios.yml` starts with `conflict-gate`, named `Merge conflicts` (ubuntu-latest, `permissions: contents: read`, 5 minutes,
      `actions/checkout@v4`, no other action). On a pull request it checks out the head commit (`github.event.pull_request.head.sha`, with
      `fetch-depth: 0`; the reference job's comment says a pull request with conflicts has no `refs/pull/N/merge`, not checked here) and runs the step "Merge the base branch into the pull request
      head" with `BASE_REF` set to `github.base_ref`. The step merges `origin/<base>` into the head with `--no-commit --no-ff` (the throw-away
      identity `-c user.name=ci -c user.email=ci@localhost`, no token, no write). This approximates the merge GitHub does; the merge box of the pull
      request stays authoritative. On a conflict it prints `::error::Cannot merge <base> into this pull request head...` and the conflicting files,
      and undoes the merge. Exit 1: a conflict, or a merge that failed without a conflicting file (unrelated histories). Exit 2: the test could not
      run (no base given, `origin/<base>` not fetched, a merge already in progress: nothing is touched); never a pass. An
      exit 2 shows as a red `Merge conflicts` check although no conflict was found; its `::error::` line starts "Merge conflicts: could not test, no
      conflict was found:" and names the cause. The refusal on a merge in progress protects a local run of the block; a CI checkout has none.
      `changes` has `needs: conflict-gate`, so a failed gate skips `changes` and every job behind it. The `stop-<job>` jobs keep reading only their own job and are skipped when the gate fails: the
      run ends `failure`, not `cancelled`. The gate has no `stop-` job: no job runs beside it (rule 10, "No early stop"). Its job `name` is
      `Merge conflicts`; no existing check name changed.
    - **The commands are inline, on purpose.** The step checks out the pull request head, which holds the files of the head
      only. A script of the repository would be missing in a head cut before it existed: exit 127, a red gate, every job skipped, with no conflict
      at all (deduced from how the checkout works, not seen in a run; found while the pull request was still a draft). Inline commands need no file of the repository. `scripts/test-ci-merge-conflicts.sh`
      takes the run block of that step out of the workflow file (by the step name, found at any indent; do not rename it) and runs it in throw-away repositories
      without a `scripts/` folder, so the test and the workflow run the same lines. The same test reads the structure of the gate job and of `changes`
      (the keys of the job, `permissions: contents: read`, `shell: bash`, the draft guard, `needs: conflict-gate` without `always()`, `failure()` or
      `cancelled()`, no `continue-on-error`), matching actions and runners by prefix, so a version bump or a new job between the two stays green;
      the `shellcheck` job runs it, and `scripts/test-ci-changes.sh` too.
    - **Why the event test is on the steps.** On `push` and `workflow_dispatch` there is no base to merge. The job still runs, with its steps
      skipped (`if: github.event_name == 'pull_request'` on each step), and succeeds. A job-level `if` that is false would skip the job, and
      a job that needs a skipped job is skipped too: `changes` and every job behind it would never run on `master`.
    - **Drafts (rule 24).** The job-level `if` is the draft guard `github.event_name != 'pull_request' || github.event.pull_request.draft ==
      false`, as on `changes`. A draft skips the gate, `changes` is skipped with it, and so is every other job of `ios.yml` that needs `changes`.
      Marking it ready (`ready_for_review`) runs the gate first.
    - **Before a push or any CI step by hand.** Check that the branch merges with its base: `git -c http.version=HTTP/1.1 fetch origin <base>`
      (rule 12), then `git merge-tree --write-tree origin/<base> HEAD` (git 2.38 or newer): exit 0 when it merges, 1 on a conflict, with the files in
      its output. Resolve a conflict before pushing; on a stack member follow
      `git.md`, "Stacked pull requests" (never merge the base branch into a stack member).
    - **What the gate can and cannot catch.** GitHub documents that "workflows will not run on `pull_request` activity if the pull request has a merge
      conflict" ("Events that trigger workflows", `pull_request`; the reference's `ci.md` says the same). So a run never starts for a head that
      already conflicts. The gate fails a run that does start while the base does not merge: after the base moved on, a full re-run ("Re-run all
      jobs") starts the job again: GitHub documents that a re-run "will also use the same `GITHUB_SHA` (commit SHA) and `GITHUB_REF` (git ref) of
      the original event", and that when you re-run failed jobs "jobs that aren't included keep their outputs from the previous attempt" (re-run
      page), so "Re-run failed jobs" does not run a gate that passed. That the re-run then checks out the head sha of the event and fetches the base
      as it is now is how the job is written, not seen in a real re-run. It tests the base as fetched at the start of the job; it finds textual conflicts only, not a clean merge that breaks the build; and a conflict that
      GitHub shows in the merge box is reported by GitHub, not by this job. A timeout (5 minutes) or a cancel of the gate skips all CI of the run;
      the full-history fetch of this repository runs in front of every pull request run, one more serial step (a `--no-checkout` clone from
      the development machine on 2026-12-30: 156.53 MiB pack, 22.75 s; not measured on a runner). The real workflow has not run the conflict path; the
      offline test covers the commands only (clean merge, conflict with the clean files not listed, a base
      that moved on after a clean run, up to date, strictly behind, no base, a base on origin that was not fetched, a base nowhere, unrelated
      histories, a merge in progress; the checkout is as it was after each run that is not refused), and the first
      `pull_request` run of the real workflow shows the clean path. Not verified: a pull request from a fork (whether the head sha can be fetched from
      the base repository), a base other than `master` or a stacked branch, a deleted base branch on a re-run, a fetch that fails under the HTTP/2
      early EOF of rule 12 (the gate has no retry), the new test on ubuntu-latest (the `shellcheck` job runs it, and a red there starts
      `stop-shellcheck`), and the `needs` and `if` wiring in a real run (only the assertions of the test cover it).
    - **The gate is not tested code.** It succeeds when the base merges, also when every other job is skipped; a draft run
      skips it, and runs from before the gate existed have none. `scripts/ci-changes.sh` therefore does not count it as a succeeded job (rule 13): a run in which only `changes` and the gate
      succeeded is never the reference of a documents-only push. `scripts/test-ci-changes.sh` has the case.
    - **Required checks (read 2026-12-30).** `gh api repos/ChenYilong/CYLTabBarController/rulesets` returns `[]`, and
      `branches/master/protection` returns 404 "Branch not protected": no check is required today. A skipped
      required check counts as passing, and a failed gate skips every job behind it. If the owner makes checks required, `Merge conflicts` has to be
      required with them (and `changes (documents only?)`), or a conflicting pull request shows the other required checks as passing while only the
      gate is red. GitHub itself still blocks merging a pull request with conflicts, so the gate saves CI minutes and says why; it is not the
      protection of `master`. The reference repository does not require the gate ("The gate is not a required context"); its one required job that must
      not be skipped, `iOS 15 runtime`, needs the gate and runs on ubuntu to fail in its first step when the gate fails or is cancelled. This
      repository has no such job. Changing settings is the owner's decision; an agent only reads them.
    - **Other workflows, not gated by the pull request that added this rule.** These had a `pull_request` trigger on `master` when probed on 2026-12-30 and belong to the
      lanes of their platforms; each takes the same job when its lane changes it (rule 24 applies as well): `android.yml`, `harmonyos.yml`,
      `wechat-miniprogram.yml`, `lint.yml`, `animation-tests.yml`, `plus-child-theme-test.yml`, `scroll-hide-self-test.yml`, `theme-screenshots.yml`,
      `remote-config-example.yml` and `docs-navigation.yml`. The job is self-contained: copy it as it is (the checkout step, the step with its
      inline commands, keeping the job name and the draft guard) and add `needs: conflict-gate` to the job `changes` (`docs-navigation.yml` has no
      `changes`; its job `check` takes the line). It needs no file of the repository, only git. A job whose `if` uses `always()`, `failure()` or
      `cancelled()` (`lint summary` of `lint.yml`, rule 10) is not skipped when the gate fails: it would report success over skipped jobs. Add
      `conflict-gate` to its `needs` and make it fail when `needs.conflict-gate.result` is `failure` or `cancelled`. Each copy reports a check
      named `Merge conflicts` too: if checks are ever required, name each copy after its workflow first, and `scripts/ci-changes.sh` already ignores
      any name that starts with `Merge conflicts`. The job to copy is `conflict-gate` in `.github/workflows/ios.yml`; the test reads only that file.

## What an early stop hides

The cancel of rule 10 also costs results. A cancelled job still runs its `if: always()` steps (seen in the probe with one short
step; how long GitHub allows for them is not verified).

- The step in progress in another job is stopped midway, and its later steps without a status function do not run.
- A failed run now reads `cancelled`, so anything keyed on `failure` (notifications for failed runs only, scripts) may miss it.
  Whether GitHub sends a failed-run notification for such a run is not verified: look at the first failed `master` run.
- A working stop job reads `cancelled` (it cancels its own run). If it reads `success`, check whether the run and
  the other jobs read `cancelled` before concluding that the cancel failed (`continue-on-error: true` hides a failed call, for
  example on a read-only token).
- `ios.yml`: a demo cancelled by another job's stop job has no `build/summary.md`, so its summary row may show as failed.
- `remote-config-example.yml`: one failed platform stops the tests of the others. Publishing the template is a step of the
  `android` job, so a quick failure of another job can cancel it first (a manual run with `publish`, or the first template).
- The six log uploads of `remote-config-example.yml` have `continue-on-error: true`: a lost log or screenshot passes. They are
  evidence files, not the test result.
- A flaky failure also cancels the other jobs: a re-run has to run them again.
- Pull requests from forks: no early stop (read-only token).
- The probe differs from the shipped job: its stop job had `contents: read` with `actions: write`, a bare `failure()` and no
  `continue-on-error`; the shipped one has `actions: write` only. In the probe every job had failed or been cancelled, so
  `--failed` could not be told apart from a full re-run.
- Nothing checks that a new job has its stop job: only this rule does. A check in `docs-navigation.yml` is a possible follow-up.

Unverified items: [docs/todo/20261204/Early-Stop-Of-Failed-CI-Runs.md](../todo/20261204/Early-Stop-Of-Failed-CI-Runs.md).
