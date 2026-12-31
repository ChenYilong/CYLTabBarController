# Testing, CI and commands (tag: `testing`)

Full text of the `testing` rules. [AGENTS.md](../../AGENTS.md#testing-ci-and-commands-tag-testing) keeps the summary of this tag;
read this file when a task touches the tag. Moved verbatim from AGENTS.md on 2026-11-22 (instruction files are organized
by tag; agent files are 200 lines or less, full-text tag files like this one may be longer: see [instructions.md](instructions.md)).

- **Verify** before pushing: `scripts/spm-lint.sh` (owner, 2026-12-04), plus a build or static check of the
  changed code. Say plainly what could not be verified.

- **Code written without a compiler (added 2026-11-23)**: when Swift or Objective-C is written where it cannot be built
  (a Linux session, no Xcode), (1) say so in the commit message ("not compiled here"); (2) run
  `python3 scripts/check-swift-protocol-bodies.py CYLTabBarController` and, for Objective-C, `clang -fsyntax-only` against stubs
  where that is possible; (3) do not rely on the Linux checks: the iOS CI build (the SwiftPM lint, the demos) is the real check,
  so look at its result before telling anyone the code works. Downstream repositories used to pin this repository's *latest commit
  on any branch*, so a commit pushed without a compiler could break an integrator before CI
  had run on it (CYLTableViewPlaceHolder, `e0d5e960`); since 2026-12-09 they depend on the `-Swift` mirror's release tags
  (`scripts/latest-cyl-commit.sh --package`), so a release tag must only be pushed after green CI. Prefer pushing such code only after the review step above, and fix a
  reported break first, then reply (`docs/instructions/code.md`, "Protocols hold requirements only").

## CI/CD and where tests run

- **GitHub CI/CD for iOS runs on macOS 26 by default.** Before you rely on a CI environment, always read
  [`.github/workflows/ios.yml` on master](https://github.com/ChenYilong/CYLTabBarController/blob/master/.github/workflows/ios.yml)
  to confirm it: its macOS jobs use `runs-on: ${{ vars.MACOS_RUNNER || 'macos-26' }}`, so the repository variable
  `MACOS_RUNNER` (e.g. `xcode-27`) can move them to another runner. Code that must pass CI builds with the Xcode of that
  runner (`xcodebuild -version` is printed in the job log).
- **Running locally ignores that limit.** "Local" means not going through GitHub CI/CD but testing directly on this Mac:
  the default local system is **macOS 27**, with **Xcode 27** (`/Applications/Xcode.app`, never Xcode-beta) and its
  simulators, which you can run directly (`xcrun simctl`, `scripts/unit-tests.sh`, the scripts under `scripts/`).
- **Before every local build, check the local environment comment** at the top of
  [`.github/workflows/ios.yml`](../../.github/workflows/ios.yml) (read that file first, as above): its first line records the local
  run environment, e.g. `# local-run-environment: macOS 27.3 (26C5035r), Xcode 27.2 (27B52)`. The local environment is
  agreed to stay the same: add the comment when it is missing, leave it when macOS and Xcode are unchanged, and rewrite it
  when either version differs. `scripts/local-run-environment.sh` does exactly that (`--check` only reports); it reads the
  Xcode of `/Applications/Xcode.app`, not the `xcode-select` default (which may be a beta). Commit a changed comment with
  the work it belongs to.
- Say in the report where a check ran: GitHub CI (which runner) or locally (macOS and Xcode version).

## Public API names (added 2026-12-26)

The job `Framework build and analyze` runs `scripts/check-ios-public-api.sh` after its build: every name of
`scripts/ios-public-api.json` must still be declared by the built frameworks (names only, not signatures). A name that
cannot be found on purpose has a line with its reason in `scripts/ios-public-api-allowlist.txt`; never add one for a removed
API. Category names and the Lottie, PAG and Rive adapters (not built by the Xcode project) are not checked. Its tests,
`scripts/test-check-ios-public-api.sh`, run offline in the job `shellcheck`.

## Commands

```sh
scripts/spm-lint.sh
scripts/unit-tests.sh "iPhone 17 Pro Max"
scripts/ci-build-example.sh <demo folder>
python3 scripts/update-docs-navigation.py
python3 scripts/sync-agent-skills.py --check
python3 scripts/check-license-notices.py
scripts/publish-android.sh staging        # Android library: build and check the Maven bundle (local | staging | central | github)
```

- **Run scripts with bash, not zsh (added 2026-11-16).** The interactive shell here is zsh, which does not split an
  unquoted variable into words: `for f in $list`, `cmd $args` or `sips $box` get one argument holding the whole
  string, where bash would pass several. A command that works in bash then fails or measures the wrong thing in zsh
  (seen: "zsh doesn't split $box into words either", and the measurement had to be run again as a bash script).
  So prefer bash for every script and every command with variables, loops or word lists:
  - run a script file with `bash script.sh` (shebang `#!/usr/bin/env bash`), never `zsh` or `sh` when it relies on
    bash behavior; run a one-off multi-line command as `bash -c '…'` or a heredoc piped to `bash`;
  - in zsh, when bash is not possible, use arrays (`files=(a b)`, `"${files[@]}"`) or `${=var}` to split on purpose;
  - quote every expansion (`"$var"`) unless splitting is wanted.

## Getting a CI result: local first, GitHub CI last (added 2026-12-01, owner)

When a task needs the result of a CI job, get it in this order. While you wait for a CI run, follow the `ci-cd` tag ([ci-cd.md](ci-cd.md)). Go to the next step only when the one before cannot give
it.

1. **This machine.** Run the same command the CI job runs, on the commit that will be pushed. Read a script before
   running it; use only this session's simulators, by UDID; run scripts with `bash`.
2. **Another session.** iOS jobs go to a session whose name starts with `mac`, every other platform to one starting with
   `win` (case ignored), of the same repository; skip offline sessions (roles: [task-workflow](task-workflow.md)). Send the
   commit and the exact job, and ask for the result line. A session never does what a permission refused here.
3. **GitHub CI**, only when neither can replace the job. It is the worst choice. Do not poll it in short loops.

| CI job (`ios.yml`) | Local command |
|:---|:---|
| shellcheck | `shellcheck scripts/*.sh`, then the `scripts/test-*.sh` steps of the job (all offline) |
| Lint gate (`lint.yml`, one job per language; [Lint](../Lint.md)) | as the job does: `bash scripts/lint.sh --self-test --only <language>`, then `bash scripts/lint.sh --only <language>`; without `--only`, every language |
| Lint summary (`lint.yml`, job `lint summary`) | none: it only reads the results of the other jobs |
| Merge conflicts (`ios.yml`, job `conflict-gate`; rule 25 of [ci-cd.md](ci-cd.md)) | `bash scripts/test-ci-merge-conflicts.sh` (the `shellcheck` job runs it, and `scripts/test-ci-changes.sh`; it runs the step's own commands and reads the structure of the workflow; needs git, python3, jq and shellcheck). By hand on a branch: `git -c http.version=HTTP/1.1 fetch origin <base>`, then `git merge-tree --write-tree origin/<base> HEAD` (git 2.38; exit 1 on a conflict) |
| SwiftPM lint | `scripts/spm-lint.sh` |
| Framework build and analyze | its two `xcodebuild` commands, `sh scripts/check-ios-public-api.sh` after the build one, then the two counts of its `Fail on warnings` step (`.m` / `.h`, and Swift under `CYLTabBarController/`), which must be 0 |
| Unit tests | `scripts/unit-tests.sh`, or `xcodebuild test` of the framework scheme on this session's simulator |
| Carthage | `scripts/release.sh xcframework`, then the job's `unzip` and JSON checks |
| Demo jobs | `scripts/ci-build-example.sh <demo>` for each demo (the SwiftPM demos may fail, as on CI) |
| Android example screenshots (`android.yml`, job `screenshots`; warning-only) | static checks only: `bash -n` and `shellcheck` of `scripts/ci-android-example-screenshots.sh`. The capture itself needs the five debug APKs, an Android SDK and a KVM-capable Linux machine |
| Docs navigation (`docs-navigation.yml`, added 2026-12-07) | the six checks of the workflow, with `bash`: `python3 scripts/update-docs-navigation.py --check`, `python3 scripts/sync-agent-skills.py --check`, `python3 scripts/sync-example-shared.py --check`, `python3 scripts/android-library-strings.py --check`, `python3 scripts/android-demo-strings.py --check`, `python3 scripts/check-swift-protocol-bodies.py CYLTabBarController`. Run them whenever `docs/`, `.agents/`, `README.md` or a public header changes; every one must exit 0 |

- `animation-tests` and `plus-child-theme-test` run here when they are macOS jobs; the docs navigation checks run here
  (row above). Why the row (2026-12-07, from the CYLSearchViewController session): a local run of the build jobs alone
  skipped them, so pull request 813 went red on GitHub only (`sync-agent-skills.py --check`: a new document without a
  `cyl-api-map` row).
  Android and the Mini Program go to a `win*` session.
- **Slow network: the `rive-runtime` submodule (added 2026-12-07).** `Demo Example-Rive` and `scripts/ci-spm-products.sh`
  (its Rive cases) failed locally with `Couldn't update repository submodules`: rive-ios clones the large
  `rive-app/rive-runtime` submodule, which timed out at about 55 KB/s. Not a code failure. Fix: make a local bare mirror
  once (`git clone --bare --no-local <a rive-ios checkout>/submodules/rive-runtime /tmp/claude-501/rive-runtime-mirror.git`,
  or `git -c http.version=HTTP/1.1 clone --bare https://github.com/rive-app/rive-runtime.git ...`), then run the job with
  `GIT_CONFIG_COUNT=3`, `url.file:///tmp/claude-501/rive-runtime-mirror.git.insteadOf=https://github.com/rive-app/rive-runtime.git`,
  `protocol.file.allow=always` and `http.version=HTTP/1.1` as `GIT_CONFIG_KEY_n`/`GIT_CONFIG_VALUE_n` (no global git
  config change). The mirror must hold the runtime commit of the resolved rive-ios tag. Result on 2ce2dc0c0: Example-Rive
  rc=0 (128 s), spm-products rc=0 (874 s, 16 cases). Android with a slow ClassifyMenu fetch: pre-fetch the pin over HTTP/1.1
  and pass `CYL_CLASSIFYMENU_CACHE`; Gradle 8.14.3 needs Java 17, not the Android Studio JBR 25.
- Record for each local result: commit, macOS and Xcode version, simulator, command, result. This machine is macOS 27 /
  Xcode 27 while CI runs macOS 26: say so.
- CI still runs on every push; never add skip markers. A merge rubric item that asks for green GitHub workflows is not
  met by local results: record both.
