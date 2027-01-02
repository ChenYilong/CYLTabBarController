# Agent rules for this repository (any tool)

## Behavioral guidelines: read in full first (tag: `behavioral`)

- **You must read the `behavioral` reference doc in full, every line, before any task in this repository.** It holds the
  behavioral guidelines that reduce common LLM coding mistakes (think before coding, simplicity first, surgical changes,
  goal-driven execution). It applies to every task and every tag below.

CYLTabBarController is a cross-platform tab bar library (iOS, Android, Flutter, React Native, WeChat Mini Program, and HarmonyOS) with classic, Liquid Glass, and FlatDesign styles, a raised plus button, Lottie, PAG, Rive, and GIF tab icons, and themes. Read these before touching code:

- `docs/`: one document per feature, each bound to its classes. Start from the `cyl-api-map` skill.
- The headers under `CYLTabBarController/` are the public API.

When code and `docs/` disagree, code wins, then `docs/`. Fix the wrong one in the same change, then the skill that repeats it.

## Instruction format

Every rule has a tag. Each tag has a visible heading with its summary; the full text is in `docs/instructions/<tag>.md`, linked in the final table as `reference`. Four of these files are required in full: `behavioral` (before any task), `examples` (before any example operation), `ci-cd` (before any CI/CD operation) and `git` (before any git operation). The others are by reference only, opened when a task touches the tag (a keyword of the tag appears in the task): `file-scope`, `task-workflow`, `documentation`, `code`, `accessibility-localization`, `animation`, `resources`, `plus-button`, `badges`, `cross-platform`, `dependencies`, `macos`, `windows-harmonyos`, `testing`, `screenshots`, `assets`, `docs-lookup`, `reply-greeting`, `instructions` (the simulator run rules in `macos` are read before a simulator run). An agent file (this file, `instructions.md`, `docs/instructions.md`, `CLAUDE.md`) is 200 lines or less; what does not fit goes where it fits: rules into `docs/instructions/`, how-to into the `cyl-*` skills, the code map and background into `docs/instructions/learn-codebase/`. Except for the final table, no other part of this file may contain links.

## File access scope (tag: `file-scope`)

- By default, read files only under the path of this Git repository: the project whose folder name the reply greeting carries (`<folder>` in the `reply-greeting` tag). Never go beyond this project.
- Outside it, one project-related file may be read without asking. Two or more (counted per task; any listing or search counts): ask the advisor; read if it says needed; if it cannot decide, the owner authorizes.
- Exception (owner, 2026-12-02): the attachment folder `../ChenYilong/CYLTabBarController/docs/assets/` may be read and listed without asking (tag `assets`).
- Reads only. Never credentials or unrelated folders; the advisor grants no tool permission. The hook no longer checks shell commands (owner, 2026-11-30): follow these rules for them yourself.
- Full rule: at reference of this tag (not required; do not read by default).

## Task workflow and sessions (tag: `task-workflow`)

- Before any task: list the other sessions (`ListAgents`), avoid duplicate work, tell them the files you change; `Mac*` sessions take iOS, `Win*` sessions the other platforms.
- Start with a `TODO` list and the branch; record the task in memory with the prompt verbatim and a 100 / 60 rubric; score after each step, never stop below 60; print missing points as `TODO` at the end, only on substantial progress, a score change or a new missing point (changed rows only; none for a pure notification); `DONE` only at 100.
- A hung emulator: tell the sessions that use it, restart it, then tell all sessions it is back.
- Before ending a turn with a question for the owner: check the task log, memory and `Context/`, then ask the advisor. A written instruction or past owner decision covers it: decide, cite it, list it. Else ask the owner.
- Full rule: at reference of this tag (not required; do not read by default).

## Documentation and skills (tag: `documentation`)

- Skills live in `docs/instructions/skills` (`.agents/skills` and `.claude/skills` link there); use the `cyl-*` skills; third-party skills only through `scripts/sync-agent-skills.py`. Links inside `cyl-*` skills are written for `docs/instructions/skills/<skill>/`; through `.claude/skills` open the document by the path in the link text, from the repository root.
- Every new API, feature, limit, or demo updates its `docs/` file, `README.md`, and the `cyl-*` skills (at least a `cyl-api-map` row) in the same change.
- Docs and comments are bilingual: read the `[EN]` part, skip `[CN]`; write both. Run `python3 scripts/update-docs-navigation.py` after doc changes; never edit generated blocks.
- Full rule: at reference of this tag (not required; do not read by default).

## Code rules (tag: `code`)

- Swift first for the iOS core; Objective-C only where Swift cannot, with the reason.
- Fix bugs in the core, never only in the example: record the bug, screenshot it, fix the component (`docs/Example-Layer-Fixes.md` only with the owner's approval).
- Never remove or change a public API; no warnings; `CYL` / `cyl_` prefixes (a `cylFoo` clash: `cyl` + module name + original name, e.g. `cylBadgeFoo`); one documentation block format for public API comments; bilingual `[EN]` / `[CN]` comments.
- Every published package ships the root `LICENSE` (`scripts/check-license-notices.py`). Swift migration of the core layer: `docs/Swift-Migration.md`.
- Swift protocols hold requirements only (no bodies, no stored properties); a new member of a released `@objc` protocol is `@objc optional`; insertion anchors are unique and include the declaration keyword; run `python3 scripts/check-swift-protocol-bodies.py CYLTabBarController` before pushing Swift written without a compiler.
- Full rule: at reference of this tag (not required; do not read by default).

## Accessibility and localization (tag: `accessibility-localization`)

- Accessibility is required in every library, component, and example (labels, roles, states; decorations hidden); UI tests find controls by label or id first.
- No Chinese string literals in code: `CYLLocalizedString(@"…")`. Localized texts: one bundle per owner, the permanent core bundle, an example bundle, and one macro per layer (`scripts/check-localization-macros.py`).
- Full rule: at reference of this tag (not required; do not read by default).

## Animated items and optional components (tag: `animation`)

- One `CYLAnimatedItemView` has one icon, and so does the plus button. The badge goes on the icon; on the title only without an icon; never both. The plus button and the tab under it count as one item.
- `CYLAnimatedItemView` (iOS pod `CYLAnimatedItem`, Android `:cylanimateditem`, HarmonyOS `cylanimateditem`) never depends on CYLTabBarController.
- Optional engines are isolated with guards (`CYL_LOTTIE_AVAILABLE`, `CYL_PAG_AVAILABLE`, …, in `CYLAnimatedItemMacros.h`); every key exists, without its engine it warns and shows the still image. FlatDesign code behind `CYL_FLATDESIGN_AVAILABLE`.
- Full rule: at reference of this tag (not required; do not read by default).

## Resource files (tag: `resources`)

- Creating or updating a resource file: resource images are the same on every platform. The iOS core bundles are the source; copy their images into each platform's core package resources, byte for byte, in the same change, and fix any mismatch.
- Run `python3 scripts/check-resource-parity.py`.
- Full rule: at reference of this tag (not required; do not read by default).

## Plus button, iOS (tag: `plus-button`)

- Read `docs/PlusButton.md` before changing plus button images, its stand-in, or theming (Liquid Glass stand-in shows only the normal image).
- `-[CYLPlusButton cyl_updateLiquidGlassMask]` and the title-keeps-lens switch are known sources of plus button bugs: turn them off first on any plus button bug.
- Full rule: at reference of this tag (not required; do not read by default).

## Badge debugging (tag: `badges`)

- While checking badge positions, build with `CYL_BADGE_ANIMATION_DISABLED` on (each platform's switch); every such control defaults to NO and is never committed on. Details: `docs/Badge-Debugging.md`.
- Full rule: at reference of this tag (not required; do not read by default).

## Examples and demos (tag: `examples`)

- iOS examples, CI and README demos take dependencies through SwiftPM versions, with no Podfile (owner, 2026-12-06). Examples import only `CYLTabBarController`; tables use the inset grouped style; demo rows never on the first tab, spread over the others; the first tab mirrors the Objective-C example. **Superseded 2026-12-27 (owner):** that is the root example `Example/`, in whatever language it is written; native iOS examples must have no `Podfile.lock` either and no Objective-C code, and use SwiftPM in every project and workspace (a workspace only where SwiftPM needs it). React Native and Flutter iOS hosts (added 2026-12-28): Swift wherever Swift can do the job (scope, named files and the exception to confirm: tag `examples`). Target names: no target of an example project has the name of a target in a Swift package it depends on (name the app target `<Name>-App`). Xcode 26.6 gave both one intermediates folder and failed with `Multiple commands produce`; Xcode 27.2 did not, so a green local build does not clear it. Check after adding or renaming a target or a package.
- Tag lists and CYLTabBarController show Liquid Glass first, with a tap control to switch to flat; pages behind the bar have a waving gradient: `#A6FFE8` → `#B8B8C9` in light mode, `#00033F` → `#005B6B` in dark mode (the owner's iTerm2 colors on a light or dark base).
- Principle: in light mode an example page has a light background, in dark mode a dark one, clearly different, so components are tested over both.
- The first tab's cover is the example app's own icon, round and 37 pt, with a light and a dark image: on iOS the resources `home_select_cover_light` and `home_select_cover_dark` (`home_select_cover` keeps the light one), the image files named `home_select_cover_ios_light` / `_ios_dark` / `_android_light` / `_android_dark`; no third-party mark without the owner's go; record where the image comes from.
- The demo adds the first tab's cover itself, later; animated icon pages offer Play all, speed, and loop; default setup: plus button with its own page, a local configuration file, a raised plus button. New demos follow `cyl-new-project`.
- A demo list that needs sections uses a CollectionViewClassifyMenu tag list (title and icon per row, a titled section header, adaptive tag width, titles wrap up to 3 lines in an example, a More / Less toggle with its built-in icon, tap as the old cell, long press shows the subtitle in an arrow callout through the tag list's long-press API; what a title says in brackets moves into the subtitle, so tag titles stay short; tags use the library's Liquid Glass style).
- **Before any example operation, read the `examples` reference doc in full, every line, then do the example work (owner, 2026-12-09).** Examples take this library by a local path, for debugging (owner, 2026-12-24; published inside a package: the mirror); other ChenYilong libraries, and the core's sub-components, come from the `<library>-Swift` mirrors (SwiftPM `from:` the newest tag), never the library repositories (issue 826).

## React Native and Flutter (tag: `cross-platform`)

- React Native and Flutter components are thin wrappers around `CYLTabBarHostView` (iOS and Android); shared behavior goes into the host view, configuration keys into both native libraries.
- Full rule: at reference of this tag (not required; do not read by default).

## Dependencies and upstream ports (tag: `dependencies`)

- Every dependency on a ChenYilong library (examples, core sub-components, scripts) goes through its `-Swift` mirror by its newest release tag (`scripts/latest-cyl-commit.sh --package`, about 2 s, no repository download); this repository by a relative path, in every iOS example too (owner, 2026-12-24; published in a package: the mirror); examples take CYLTableViewPlaceHolder-Swift by version (pull to refresh, placeholders, no MJRefresh) (owner, 2026-12-09).
- Upstream projects used for a port: bring in their open pull requests and list their open issues with a score.
- Full rule: at reference of this tag (not required; do not read by default).

## iOS, macOS only: Xcode, simulator, local builds (tag: `macos`)

- Xcode projects keep the Objective-C example's format (`objectVersion = 46`); dependencies are Swift packages (no Podfile); app icon and launch screen from the ObjC example; no copied sources. **Superseded 2026-12-27 (owner):** "the ObjC example" is the root example `Example/`, in whatever language it is written; the format, icon and launch screen rules stay.
- Clean before every build (new derived data folder); run `scripts/free-ram.sh` before the simulator; details in `cyl-verify` and `cyl-xcode-compat`.
- **Before you run a simulator you must read the simulator run rules** ([docs/instructions/macos.md](docs/instructions/macos.md#simulator-run-rules-added-2026-11-25), or the `cyl-verify` skill, "Running the simulator"), or this text: After a simulator test or screenshot run ends, immediately kill the app and the simulator processes; start them again only when needed. Never leave an app running or a simulator booted after the task is done.
- Full rule: at reference of this tag (not required; do not read by default).

## Windows and HarmonyOS (tag: `windows-harmonyos`)

- The HarmonyOS component (`CrossPlatform/harmonyos-cyltabbar/cyltabbar`) and its example (`entry`) always stay in the repository and buildable; build from an ASCII path (for example `C:\cyl-hm`).
- DevEco Studio: Hyper-V features and a Windows restart, region CN, Huawei sign-in; the emulator installs unsigned HAPs. Accessibility, localization (`scripts/harmonyos-l10n.py`), and UI tests by label: `cyl-harmonyos-a11y-l10n`.
- The local emulator is x86_64: the stock Rive and PAG libraries are arm64-only; the debug engine kit lets the emulator play them (`cylanimateditem/README.md` section 5; see `instructions.md`, "windows-harmonyos").
- Full rule: at reference of this tag (not required; do not read by default).

## Testing, CI and commands (tag: `testing`)

- Verify before pushing (`scripts/spm-lint.sh` plus a build or static check) and say what could not be verified. **A CI result (owner, 2026-12-01):** first the CI job's command on this machine; if it cannot run here, the platform's session (`mac*` iOS, `win*` others); only then wait for GitHub CI, the last choice.
- iOS CI runs on macOS 26 (read `.github/workflows/ios.yml`); local runs use macOS 27 / Xcode 27 and keep the environment comment current (`scripts/local-run-environment.sh`). Run scripts with bash, not zsh. Commands list in the full text.
- Full rule: at reference of this tag (not required; do not read by default).

## Screenshots (tag: `screenshots`)

- Every screenshot (exception: the Android example artifacts named in `docs/instructions/screenshots.md`, previews that live only in the CI run) is committed under `docs/assets/` with its document, original pixels, labeled header / captions / footer by `scripts/stitch-screenshots.py`, checked by `scripts/check-screenshot-labels.py`; one column first; 72 px above a raised plus button. Full rules: `docs/Screenshot-Guidelines.md`.
- **Since 2026-12-02 (issue 826), replacing the older "commit under `docs/assets/`" wording: new screenshots go to the image repository https://github.com/ChenYilong/ChenYilong, in the folder named like this repository plus `docs/assets`, which is `CYLTabBarController/docs/assets` (https://github.com/ChenYilong/ChenYilong/tree/master/CYLTabBarController/docs/assets), and documents link to them as `https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/<file>`; the steps are in `docs/Screenshot-Guidelines.md`, "Where screenshots are stored" (exception: the CI previews named in docs/instructions/screenshots.md). All label and layout rules stay.**
- Full rule: at reference of this tag (not required; do not read by default).

## Attachments and images (tag: `assets`)

- Attachments (screenshots and other images) live in the repository `ChenYilong/ChenYilong`, in the folder named like this repository plus `docs/assets`: `CYLTabBarController/docs/assets/`.
- To download or load an attachment, especially an image, **use the local path first**: `../ChenYilong/CYLTabBarController/docs/assets/<file>` (a sibling of this repository's folder, assumed to exist), not `https://github.com/ChenYilong/ChenYilong/blob/master/CYLTabBarController/docs/assets/<file>`.
- Not found locally: run `git pull` in `../ChenYilong`, look again; still not found: load the network resource (`https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/<file>`).
- Reads only; adding files follows the `screenshots` tag. This is the one outside path the `file-scope` tag allows for images (owner, 2026-12-02).
- Full rule: at reference of this tag (not required; do not read by default).

## CI/CD waiting and local verification (tag: `ci-cd`)

- **Before any CI/CD operation (push to watch, merge after CI, tag, release, publish, environment, secret or workflow change), read the `ci-cd` reference doc in full, then operate (owner, 2026-12-07).** Set up the `release` environment and the publish workflow on master yourself with `gh` (workflow scope); publish a new pub.dev package's first version by hand on this machine (`dart pub publish`), then give the owner the automated-publishing values (tag pattern `{{version}}`, "require environment" off); set and confirm `PUB_DEV_ENABLED=true` with `gh variable set` / `gh variable list`. Every time a task must wait for a CI result, do not idle: run the local equivalent of the CI jobs on the same commit (same command or script), and debug and fix CI failures locally first. **Watch the CI run for up to 1 hour and keep fixing CI errors as they appear** (added 2026-12-02, owner).
- Push once after the fixes (batch them; a push no longer cancels the previous head's run); no skip markers; read results by the full head SHA; do not poll in short loops. **With every CI run, dry-run the local CI on the same commit, fix it until it is all green before GitHub CI reports, post the dry-run result on the pull request, and when GitHub CI fails, find why the local CI missed it and align the CI YAML or local scripts (owner, 2026-12-10; rule 20). **Simulator work in the dry run (screenshots, debugging) uses `simslim` (Mobai) first; install it when missing: `brew install mobai-app/tap/simslim` (owner, 2026-12-18; rule 23).** Once the local CI is green, have the advisor (or, without one, the default model as review comments) review the pull request, then fix the code from the review and reply to each comment (rule 21).** **Merge conflict gate (rule 25):** every pull request workflow starts with the job `Merge conflicts`; before a push run `git -c http.version=HTTP/1.1 fetch origin <base>`, then `git merge-tree --write-tree origin/<base> HEAD` (git 2.38).
- Documents-only pushes skip the CI jobs (job `changes`, `scripts/ci-changes.sh`; documents = `*.md`, `docs/`, `LICENSE`; reference = nearest commit with a green run of that workflow; only documents since it: skipped; per-job concurrency, no workflow-level group; a newer push never cancels a running job, although its pending job replaces an older pending one; the only other automatic cancel is the stop job of a failed job, rule 10); no skip markers; after such a push there is nothing to watch: the checks show `skipped`. A workflow file you modify must not run its jobs for a draft pull request: trigger types `opened`, `synchronize`, `reopened`, `ready_for_review`, and every root job (one without `needs`) guarded with `if: github.event_name != 'pull_request' || github.event.pull_request.draft == false` (a job whose `if` uses `always()`, `failure()` or `cancelled()` keeps it, with the guard ANDed in parentheses); marking a draft ready starts the checks (owner, 2026-12-27; rule 24). A draft is made ready before it is merged, then its checks run; a skipped draft run is not a green result.
- Query CI through the GitHub MCP first (`actions_list`, `get_job_logs`, ...), never an unauthenticated curl; an error or empty answer is UNKNOWN, never finished or green.
- Say where each check ran: GitHub CI (which runner) or locally (macOS and Xcode version); report in an `Item | State` table, the `Local CI` row before the `GitHub CI on <sha>` row. **At every commit** check the running CI of every open PR (this PR first) and cancel the runs the commit makes useless, or give the owner the `! gh run cancel <id>` command (owner, 2026-12-04; rule 14).
- Full rule: at reference of this tag (required in full before any CI/CD operation).

## Git, commits and pull requests (tag: `git`)

- **Before any git operation, read the `git` reference doc in full, then run the git command.** The same holds for examples: before any example operation, read the `examples` reference doc in full (heading `examples`).
- `touch .git/NO_AUTO_SYNC` before every commit; Commitizen style (`feat: ✨`, `fix: 🐛`, `docs: 📝` …), English only, the author line `By  @ChenYilong <luohanchenyilong@163.com>` in the body. Commits authored by Gitar are exempt from the message rules (author line, subject form) and are not amended; the GitHub squash message lists every commit message, and the local squash is written by whoever squashes and keeps the author line.
- On a branch other than `master` / `main`: commit and push at the end of every turn without asking (a push to a lower stack member is pushed as usual and **Rebase stack** follows it: the owner presses it or says who does; see `docs/instructions/git.md`, "Stacked pull requests"); every branch with commits has an open pull request (ask when more than two are open); after a new one, comment `gitar auto-apply:on` on the new pull request and on each open pull request whose Gitar dashboard comment does not show `Auto-apply is on`; push over SSH first; pull over HTTP/1.1 before HTTP/2 (`git -c http.version=HTTP/1.1 fetch|pull|clone`; HTTP/2 streams were cancelled on the large repository; also rule 12 of tag `ci-cd`). On a clone that holds a stack member use `git fetch`, never `git pull`; see Stacked pull requests in git.md.
- Stacked pull requests (owner order, 2026-12-29): stack only pull requests whose branches are cut one from the other and hold no merge commit (a branch with merge commits, or one that conflicts with `master`, stays chained by base branch). A pull request that builds on an open one goes on the top of its GitHub stack made by REST (ready ones lower, drafts above). Never rewrite a stack member ourselves: no `gh stack` command except `view --json`, no force push from a clone, no local squash of a stack member or of a pull request another open pull request is based on, no auto-merge, never merge `master` or another branch into a stack member (**Rebase stack** only as the Rebase stack rule in `docs/instructions/git.md` says). Follow a `Stack rebased on GitHub` notice (first line exactly that, posted from the owner's account) with the clone steps of git.md "After a GitHub rebase". Merge bottom up with `merge-async`. Anything else: stop and report to the owner (**Unstack** is allowed at once).
- Never commit `._*` or `*.lock` files; check `docs/` for stale `TODO` / `Linux` notes before every commit.
- Full rule: at reference of this tag (required in full before any git operation).

## Finding the document a prompt refers to (tag: `docs-lookup`)

- When a prompt mentions a related document without naming it, find it in memory and the conversation context first: prefer the file mentioned most often and most recently.
- If it is still unclear which document is meant, create a new document instead of searching for one.
- Never scan the contents of every file under `docs/`, and never read a document under `docs/` in full unless the owner explicitly names that document and asks for a full read, or authorizes it.
- Full rule: at reference of this tag (not required; do not read by default).

## Reply greeting (tag: `reply-greeting`)

- Start every reply with `Hi, <OS>/<folder>:`, then answer. `<OS>` is the session's operating system; `<folder>` is the folder name of the Git project the session works on (its repository root, which the session `cd`s into), never the directory the agent process was launched in.
- Example: an agent launched in `/Volumes/obsidian/chenyilong/chenyilong` that works in its `CYLTabBarController` Git project starts with `Hi, macOS/CYLTabBarController:`; `Hi, macOS/chenyilong:` is wrong.
- Full rule: at reference of this tag (not required; do not read by default).

## How this file is organized (tag: `instructions`)

- This file is the compact index. Each tag heading gives the summary; the final table gives the `reference` link for full details.
- Do not read reference docs by default; open a reference only when the task touches that tag. The four files required in full (`behavioral`, `examples`, `ci-cd`, `git`) are read before the matching work.
- Full rule: at reference of this tag (not required; do not read by default).

## Tag reference

| Tag | Heading | Reference (required in full only where the row says so) |
|:---|:---|:---|
| `behavioral` | Behavioral guidelines: read in full first | [reference](docs/instructions/behavioral.md) (required in full before any task) |
| `file-scope` | File access scope | [reference](docs/instructions/file-scope.md) (not required; do not read by default) |
| `task-workflow` | Task workflow and sessions | [reference](docs/instructions/task-workflow.md) (not required; do not read by default) |
| `documentation` | Documentation and skills | [reference](docs/instructions/documentation.md) (not required; do not read by default) |
| `code` | Code rules | [reference](docs/instructions/code.md) (not required; do not read by default) |
| `accessibility-localization` | Accessibility and localization | [reference](docs/instructions/accessibility-localization.md) (not required; do not read by default) |
| `animation` | Animated items and optional components | [reference](docs/instructions/animation.md) (not required; do not read by default) |
| `resources` | Resource files | [reference](docs/instructions/resources.md) (not required; do not read by default) |
| `plus-button` | Plus button, iOS | [reference](docs/instructions/plus-button.md) (not required; do not read by default) |
| `badges` | Badge debugging | [reference](docs/instructions/badges.md) (not required; do not read by default) |
| `examples` | Examples and demos | [reference](docs/instructions/examples.md) (required in full before any example operation) |
| `cross-platform` | React Native and Flutter | [reference](docs/instructions/cross-platform.md) (not required; do not read by default) |
| `dependencies` | Dependencies and upstream ports | [reference](docs/instructions/dependencies.md) (not required; do not read by default) |
| `macos` | iOS, macOS only: Xcode, simulator, local builds | [reference](docs/instructions/macos.md) (not required; do not read by default) |
| `windows-harmonyos` | Windows and HarmonyOS | [reference](docs/instructions/windows-harmonyos.md) (not required; do not read by default) |
| `testing` | Testing, CI and commands | [reference](docs/instructions/testing.md) (not required; do not read by default) |
| `ci-cd` | Waiting for CI and local verification | [reference](docs/instructions/ci-cd.md) (required in full before any CI/CD operation) |
| `screenshots` | Screenshots | [reference](docs/instructions/screenshots.md) (not required; do not read by default) |
| `assets` | Attachments and images | [reference](docs/instructions/assets.md) (not required; do not read by default) |
| `git` | Git, commits and pull requests | [reference](docs/instructions/git.md) (required in full before any git operation) |
| `docs-lookup` | Finding the document a prompt refers to | [reference](docs/instructions/docs-lookup.md) (not required; do not read by default) |
| `reply-greeting` | Reply greeting | [reference](docs/instructions/reply-greeting.md) (not required; do not read by default) |
| `instructions` | How this file is organized | [reference](docs/instructions/instructions.md) (not required; do not read by default) |
