# CYLTabBarController folder instructions

## Behavioral guidelines: read in full first (tag: `behavioral`)

- **You must read [docs/instructions/behavioral.md](docs/instructions/behavioral.md) in full, every line, before any task in this repository.** It holds the
  behavioral guidelines that reduce common LLM coding mistakes (think before coding, simplicity first, surgical changes,
  goal-driven execution). It applies to every task and every tag below.

Read this file before reading or writing files in this repository. It inherits the vault's root `instructions.md`.
Organized by tag (tag: `instructions`): each heading has its tag and a summary; the full text is in
`docs/instructions/<tag>.md`, opened when a task touches the tag; `behavioral` (before any task), `examples` (before any
example operation), `ci-cd` (before any CI/CD operation) and `git` (before any git operation) are required in full. This
file is 200 lines or less
([docs/instructions/instructions.md](docs/instructions/instructions.md)).

## Where the rules are (tag: `instructions`)

- `AGENTS.md` (loaded through `CLAUDE.md`): the agent rules of this repository, one heading per tag. Read it first.
- `docs/instructions/<tag>.md`: the full text of each tag. `docs/instructions.md`: the rules of the documentation folder.
- `docs/instructions/skills/cyl-*` (linked from `.agents/skills` and `.claude/skills`): the project skills; `cyl-docs` for documents and screenshots,
  `cyl-verify` for builds, tests, simulators and emulators.
- **Before you run a simulator you must read the simulator run rules** ([docs/instructions/macos.md](docs/instructions/macos.md#simulator-run-rules-added-2026-11-25), or the `cyl-verify` skill, "Running the simulator"), or this text: After a simulator test or screenshot run ends, immediately kill the app and the simulator processes; start them again only when needed. Never leave an app running or a simulator booted after the task is done.

## Screenshots (tag: `screenshots`)

- Original pixels, labeled header / captions / footer by `scripts/stitch-screenshots.py`, checked by
  `scripts/check-screenshot-labels.py` and the pre-commit hook; one column first; 72 px above a raised plus button.
- Full text: [docs/instructions/screenshots.md](docs/instructions/screenshots.md) and `docs/Screenshot-Guidelines.md`.

## CI/CD waiting and local verification (tag: `ci-cd`)

- **Before any CI/CD operation (push to watch, merge after CI, tag, release, publish, environment, secret or workflow change), read [docs/instructions/ci-cd.md](docs/instructions/ci-cd.md) in full, then operate (added 2026-12-07, owner).**
- Set up the `release` environment and the publish workflow on master on this machine with `gh` (it has the `workflow` scope); a new pub.dev package's first version is published by hand here (`dart pub publish`), then automated publishing is turned on: tag pattern `{{version}}`, "require environment" off (rules 16 and 17 of the full text). Set `PUB_DEV_ENABLED=true` and confirm it with `gh variable list` (rule 19).
- Report CI in an `Item | State` table: the `Local CI` row first, then `GitHub CI on <sha>` (rule 18). With every CI run, dry-run the local CI on the same commit, fix it until it is all green before GitHub CI reports, post the result on the pull request, and when GitHub CI fails, find why the local CI missed it and align the CI YAML or local scripts (owner, 2026-12-10; rule 20). Once the local CI is green, have the advisor (or, without one, the default model as review comments) review the pull request, then fix the code from the review and reply to each comment (rule 21).
- Every time a task must wait for a CI result: run the local equivalent of the CI jobs on the same commit meanwhile, and debug and fix CI failures locally first. Watch the CI run for up to 1 hour and keep fixing CI errors as they appear (added 2026-12-02, owner).
- Documents-only pushes skip the CI jobs (job `changes`, `scripts/ci-changes.sh`: the jobs are skipped when only documents changed since a commit (`before`, or one of the last 50 of the head's history) whose run of that workflow succeeded with a job besides `changes`, or when a pull request changes only documents since its merge base, even on a red base; otherwise, and on a manual run, they run); after such a push the checks show `skipped`, nothing to watch. A workflow file you modify must not run its jobs for a draft pull request: trigger types `opened`, `synchronize`, `reopened`, `ready_for_review`, and every root job (one without `needs`) guarded with `if: github.event_name != 'pull_request' || github.event.pull_request.draft == false` (a job whose `if` uses `always()`, `failure()` or `cancelled()` keeps it, with the guard ANDed in parentheses); marking a draft ready starts the checks (owner, 2026-12-27; rule 24). A draft is made ready before it is merged, then its checks run; a skipped draft run is not a green result.
- Query CI through the GitHub MCP first, never an unauthenticated curl (60 requests per hour per IP); an error or empty answer is UNKNOWN, never finished or green.
- Push once after the fixes; no skip markers; read results by the full head SHA; say where each check ran (CI runner or local macOS/Xcode).
- Full text: [docs/instructions/ci-cd.md](docs/instructions/ci-cd.md).

## Attachments and images (tag: `assets`)

- Attachments (screenshots and other images) live in the repository `ChenYilong/ChenYilong`, in the folder named like this repository plus `docs/assets`: `CYLTabBarController/docs/assets/`.
- To download or load an attachment, especially an image, **use the local path first**: `../ChenYilong/CYLTabBarController/docs/assets/<file>` (a sibling of this repository's folder, assumed to exist), not `https://github.com/ChenYilong/ChenYilong/blob/master/CYLTabBarController/docs/assets/<file>`.
- Not found locally: run `git pull` in `../ChenYilong`, look again; still not found: load the network resource (`https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/<file>`).
- Full text: [docs/instructions/assets.md](docs/instructions/assets.md).

## Code rules, iOS (tag: `code`)

- The iOS core is Swift; every new piece of code is Swift first (added 2026-11-19, owner); Objective-C only where Swift
  cannot do the job, with the reason; native iOS examples take no Objective-C at all (tag `examples`). Full text: [docs/instructions/code.md](docs/instructions/code.md).

## Sessions (tag: `task-workflow`)

- Session roles by name (added 2026-11-19): `Mac*` sessions take iOS, `Win*` sessions the other platforms; assign by
  message when both are active. Full text: [docs/instructions/task-workflow.md](docs/instructions/task-workflow.md).

## HarmonyOS x86_64 emulator, Rive and PAG (tag: `windows-harmonyos`)

- The local HarmonyOS emulator is x86_64; @ohos/rive and @tencent/libpag ship arm64-v8a only. `cylanimateditem` owns the
  x86_64 test path: `CYLAnimatedItemEngines` ABI check (still images on x86_64), the `emulator` build target,
  `tools/cyl_hap_x86_64.py` (`cylanimateditem/README.md`, "x86_64 emulator").
- Owner's two plans for arm64-only tests (added 2026-11-22): Plan 1, x86_64 builds of the Rive and PAG libraries from
  GitHub inside `cylanimateditem`, guarded by the device architecture, compile and no crash first, behind a debug build
  option until verified (removing it needs the owner's approval); Plan 2, if it fails, the macOS (arm64) session tests.
- Plan 1 status (2026-11-22, superseded by the 2026-11-23 line below): Rive done behind the debug guard (the debug engine kit in
  `cylanimateditem/x86_64-debug-engines/`, `CYLAnimatedItemEngines.loadX86_64DebugEngines`); PAG done the same way
  (`x86_64-debug-engines/pag`, libpag 4.4.31); the debug guard stays until the owner approves removing it.
- Plan 1 status (2026-11-23): the debug-build guard was removed with the owner's approval (commit 51f0a31d8);
  `CYLAnimatedItemEngines.loadX86_64DebugEngines` reads the marker in debug and release builds; the marker rawfile
  `cyl_x86_64_debug_engines.json` and the device's x86_64 ABI remain the guards (`cylanimateditem/README.md` section 5).
- Full text: [docs/instructions/windows-harmonyos.md](docs/instructions/windows-harmonyos.md), "From instructions.md".

## Examples and demos (tag: `examples`)

- **Before any example operation, read [docs/instructions/examples.md](docs/instructions/examples.md) in full, then do
  the example work** (owner, 2026-12-09).
- iOS (added 2026-12-27, owner): a native iOS example must have no `Podfile` or `Podfile.lock` and no Objective-C code
  (new or ported code is Swift), and use Swift Package Manager in every Xcode project and workspace, a workspace only
  where SwiftPM needs it. The scope, the named Objective-C files and the exception to confirm are in the full text.
- React Native and Flutter iOS hosts (added 2026-12-28), under `CrossPlatform/`: Swift wherever Swift can do the job.

## Git (tag: `git`)

- Before any git operation (commit, push, pull, rebase, merge, branch, tag, reset, pull request), read
  [docs/instructions/git.md](docs/instructions/git.md) in full, then run the git command (added 2026-11-22, owner). The same holds for example operations (heading `examples`).
