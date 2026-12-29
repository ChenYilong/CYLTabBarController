# Git, commits and pull requests (tag: `git`)

**Read this file in full, every line, before any git operation** (commit, push, pull, rebase, merge, branch, tag, reset,
pull request): rule added by the owner on 2026-11-22 ([instructions.md](instructions.md), rule 6).

Full text of the `git` rules. [AGENTS.md](../../AGENTS.md#git-commits-and-pull-requests-tag-git) keeps the summary of this tag;
read this file when a task touches the tag. Moved verbatim from AGENTS.md on 2026-11-22 (instruction files are organized
by tag; agent files are 200 lines or less, full-text tag files like this one may be longer: see [instructions.md](instructions.md)).

## Git and pull requests

- **Before every Commitizen-style (`git cz`) commit**, run this first in the repository root, so the vault's auto sync does not commit or push in the middle of it:

  ```sh
  touch .git/NO_AUTO_SYNC
  ```

- **`git cz` style commits, English only (added 2026-11-16)**: Every commit is a Commitizen (`git cz`) style commit (`{type}{scope}: {emoji}{subject}`, see the Commitizen rules below), and the whole commit message is written in English: subject, body, TODO notes and trailers. No Chinese characters are allowed anywhere in a commit message. When a commit refers to Chinese text (a user prompt, a document, a string), give its English translation or link the document instead. Check before every push: `git log -1 --format=%B | python3 -c "import re,sys; sys.exit(1 if re.search('[\u4e00-\u9fff]', sys.stdin.read()) else 0)"` must print nothing; reword a commit that fails.

- **On any branch other than `master` or `main`, commit and push as soon as the work is written, without asking
  for confirmation.** On `master` or `main`, ask first.
- **Commit and push at the end of every turn (added 2026-11-16)**: when a question-and-answer turn ends and the current branch is not `master` or `main`, commit and push the work of that turn, without asking. This is always safe: the code stays on a branch and is never pushed to `master` or `main`, so pushing carries no risk to worry about. The open pull request rule still applies to every such commit (check for an open pull request first, open one if missing). On `master` or `main`, ask first.

- **Never commit `._*` files.** macOS writes these AppleDouble metadata files next to every file on an external volume
  (e.g. `._.claude`, `._.git`, `._.github`, `._.gitignore`, `._.pullapprove.yml`, `._ChatKit`). `.gitignore` excludes
  `._*`. Before git commands, delete them, including the ones in `.git/objects` (`._pack-*.idx` makes git report
  `non-monotonic index`):

  ```sh
  find . -name '._*' -not -path './.git/*' -delete
  find .git/objects -type f -name '._*' -delete
  git fsck --full
  ```

  Some were committed anyway: take them out of the repository with `git rm --cached` in a new commit; an unpushed commit
  that holds only them is undone instead. Rewriting pushed history needs a force push: ask first.
- **Never commit `*.lock` files** (`Podfile.lock`, `yarn.lock`, `pubspec.lock`, `Gemfile.lock`): `.gitignore` excludes
  `*.lock`. Gradle's `gradle.lockfile` (and `settings-gradle.lockfile`) does not end in `.lock` and stays committed.
  SonarCloud's "lock file is missing" findings (`text:S8564` package.json, `text:S8568` Gemfile, `text:S8571`
  pubspec.yaml) are therefore avoided by excluding those manifests in `.sonarcloud.properties` (`sonar.exclusions`;
  automatic analysis ignores `sonar.issue.ignore.*` there), never by committing a lock file. The same applies to
  `swift:S7694` on the Flutter plugin's `Package.swift` (that one path only; added 2026-12-05).
- **Before every commit, check `docs/` for stale notes**: search every document in `docs/` (and `README.md`) for the
  keywords **`TODO`** and **`Linux`**, and for other notes left by an environment that could not run the code
  ("without Xcode", "no simulator", "no screenshots", `无法运行`, `没有截图`):

  ```sh
  grep -rn -i -E "TODO|Linux|without Xcode|no (iOS )?simulator|no screenshots?|无法(编译|运行)|没有截图|暂无(测试)?截图" docs README.md
  ```

  For each hit about a feature: test it (build, unit tests, run it on the simulator or emulator), then update the
  document with what was verified and the test screenshots (`docs/assets/`, layout as the `cyl-docs` skill says), and
  `README.md` when its section is affected. A finished TODO becomes DONE with its evidence; a TODO that only the
  maintainer can do (a repository setting, a release) stays, with what was checked and when. A bug found while testing
  is fixed in the same change. Details: the `cyl-docs` skill, "Stale notes before every commit".
- **Push over SSH first**: `git push origin <branch>` (`origin` is `git@github.com:ChenYilong/CYLTabBarController.git`).
  Use HTTPS with the `gh` credential helper only when SSH fails: its token has no `workflow` scope, so GitHub rejects
  any push that changes `.github/workflows/*` ("refusing to allow an OAuth App to create or update workflow").
- **HTTP/1.1 first for HTTPS downloads (added 2026-12-02, owner)**: Pull git over HTTP/1.1, which has priority over HTTP/2: run `git -c http.version=HTTP/1.1 fetch|pull|clone|ls-remote ...` (or set it once with `git config http.version HTTP/1.1`). It avoids the cancelled HTTP/2 streams ("RST_STREAM", "early EOF", "fetch-pack: invalid index-pack output") seen when the large CYLTabBarController repository (about 291 MB) or its source mirror is downloaded, for example by SwiftPM, CocoaPods or a plain clone. SSH remotes are not affected. The same rule is rule 12 of the `ci-cd` tag ([ci-cd.md](ci-cd.md)).
- Branch from the latest `master` for each issue or feature.
- **Every new branch gets a pull request, automatically (added 2026-11-12)**: after creating a branch and pushing its first commit, open a pull request right away, without asking. Target branch: the branch it was created from (preferred); otherwise `main` or `master`.
- **Gitar auto-apply after each new pull request (added 2026-12-29, owner)**: Gitar auto-apply is enabled for every open pull
  request. After each new pull request, comment `gitar auto-apply:on` on it and on each open pull request whose Gitar
  dashboard comment does not show `Auto-apply is on`. Do not repeat it on later pushes. Gitar edits or reposts its dashboard
  comment; it can take more than 30 minutes after the command, so check later without short polling. Report any pull request
  that still does not show `Auto-apply is on`.
- **Before a push: bring in what Gitar committed (added 2026-12-29, owner)**: Gitar commits fixes onto pull request
  branches, so run `git fetch`. If `origin/<branch>` has commits you lack:
  - with nothing unpushed, use `git merge --ff-only origin/<branch>`;
  - with ordinary unpushed commits, rebase only those onto `origin/<branch>`;
  - with an unpushed merge of `master` or the base branch, do not rebase: note your ordinary unpushed commits with
    `git log --first-parent --no-merges origin/<branch>..HEAD`, run `git reset --hard origin/<branch>` (clean tree), make
    the merge again, then `git cherry-pick` those commits, oldest first (the merge of `master` or the base branch is the
    only merge commit allowed).

  Then push plainly (no force push). Finish this and push before a squash, and do not fetch between the squash and its
  `--force-with-lease` push (a fetch refreshes the lease, and the push could overwrite a new Gitar commit). If the lease
  is rejected, run `git fetch`, then `git reset --hard origin/<branch>` (clean tree; everything was pushed before the
  squash), squash again and push with `--force-with-lease`. Keep Gitar's commit messages as they are, read each diff,
  correct a wrong change in a new commit, and report a skip-CI marker.
- **Stacked pull requests (added 2026-12-29, owner)**: how to open, link, update and merge pull requests that build on one
  another ([GitHub documentation](https://docs.github.com/en/pull-requests/get-started/about-stacked-prs)). Read it before
  any of these operations.
  - **Shape.** A stack is one chain of pull requests of this repository: the bottom one targets `master`, each next one
    targets the head branch of the one below. A pull request that builds on another open pull request, or edits the same
    files, goes on top of it. A pull request that depends on none stays on `master` and is not stacked; this narrows the two
    "Target branch" bullets. Siblings on one branch cannot all be in one stack. Exception: a ready pull request whose
    checks are queued or green on its head stays where it is until its head changes anyway (a `master` merge, a fix); then
    it moves on top of the pull request it overlaps.
  - **Order.** Ready pull requests lower, drafts above them: a draft cannot be merged, and merging a pull request merges
    every one below it, so a draft below blocks all above. A tracking pull request goes only at the top. A release pull
    request is never in a stack.
  - **Create and extend with the REST API only**, with header `X-GitHub-Api-Version: 2026-03-10`:
    `POST /repos/ChenYilong/CYLTabBarController/stacks` with `pull_requests` = the numbers from bottom to top (each base
    ref equals the head ref below), and `POST .../stacks/<number>/add` with only the new numbers, from the current top
    upward. Then read `.stack` on each pull request and check that no head SHA moved. Changing a base starts no CI: the
    `pull_request` trigger types of our workflows are `opened`, `synchronize`, `reopened` and `ready_for_review`.
  - **Keep the stack linear without a force push from a clone.** When `master` or a lower branch has moved—including when
    Gitar commits to a lower branch, which makes the stack non-linear because branches above lack that commit—merge each
    lower branch into the branch immediately above it, proceeding bottom-up, and push each update before relying on
    GitHub's **Rebase stack** button. The only merge commits allowed are the ones that bring `master` or the base branch of
    that pull request into it. A stack merges only with a linear history between its branches; GitHub's pages name a rebase
    as the way back to one and do not say whether such a merge commit counts. So check the merge box: if it still shows
    **Rebase stack**, use that button (allowed, see below).
  - **Allowed by the owner (29 Dec 2026):** GitHub's own server-side rebase of a stack (after the bottom pull request is
    merged, or with the **Rebase stack** button). Our own pushes stay plain: never `gh stack rebase`, `push` or `sync`,
    never a force push from a clone. After a GitHub rebase, a clone runs `git fetch` and then
    `git reset --hard origin/<branch>` on a clean tree.
  - **What follows.** A GitHub rebase rewrites and force-pushes the branches above, so reset only a clone with nothing
    unpushed. Do not run `gh stack modify` either (it rebases). Because a clone never force-pushes a stacked branch, the
    squash-and-`--force-with-lease` step before merging (below) does not apply to a pull request in a stack: the `squash`
    merge method still lands one commit for each pull request.
  - **Merge bottom up.** Merging an upper pull request merges every pull request below it, so each layer first needs its
    own independent review and green checks on its exact head. The synchronous merge endpoint, which `gh pr merge` uses,
    cannot merge a stack. Use `PUT /repos/ChenYilong/CYLTabBarController/pulls/<n>/merge-async` with `sha` (the reviewed
    head of `<n>`; GitHub's pages do not say it pins the heads below, so check them just before), `merge_method` `squash`
    and `merge_action` `direct_merge`, then poll `GET .../merge-async/<uuid>` while it reads `pending` (not finished yet).
    The other results: `merged`, the pull request is in its base branch; `enqueued`, it was added to a merge queue, which
    is final for that request and does not mean merged (this repository has no merge queue); `failed`, read the message
    and do not retry blindly. Pass no title or body: the squash message is the one of the repository setting. Or unstack
    first (**Unstack** on the website removes the open, draft and closed pull requests from the stack; each keeps its
    base) and merge the usual way, bottom first, changing the next pull request's base to `master` before merging it.
  - **CI.** Every pull request of a stack runs the workflows as if it targeted `master`. Stack data is in
    `github.event.pull_request.stack` (`number`, `size`, `position`, `base`), present only for a stacked pull request.
- **Every commit message carries the author line** `By  @ChenYilong <luohanchenyilong@163.com>` (exactly as written,
  two spaces after `By`) on its own line in the body, after the description and before any trailers such as
  `Claude-Session:` or `Co-authored-by:`. A commit without it is incomplete: amend it before pushing. Exception: commits
  authored by Gitar (auto-apply fixes) are exempt from the message rules (author line, subject form) and are not amended;
  the GitHub squash message lists every commit message, and the local squash is written by whoever squashes and keeps the
  author line.
- Commit messages are in English, Conventional Commits as configured for commitizen in `package.json`
  (`feat: ✨ …`, `fix: 🐛 …`, `docs: 📝 …`).
- Follow the Commitizen defaults: emojis are enabled and the format is
  `{type}{scope}: {emoji}{subject}`. Scope is optional and there are no
  predefined scopes. The configured message length is 3–64 characters. The
  examples use a space between the emoji and subject. The
  interactive types, in order, are `test`, `feat`, `fix`, `chore`, `docs`,
  `refactor`, `style`, `ci`, and `perf`; `release` is defined but not listed.
- Default type meanings and emojis: `chore` (build or auxiliary tools, 🤖),
  `ci` (CI changes, 🎡), `docs` (documentation only, ✏️), `feat` (new feature,
  🎸), `fix` (bug fix, 🐛), `perf` (performance improvement, ⚡️), `refactor`
  (neither a feature nor fix, 💡), `style` (markup or formatting only, 💄),
  `test` (adding missing tests, 💍), and `release` (release commit, 🏹).
- The question sequence is `type`, `scope`, `subject`, `body`, `breaking`,
  `issues`, and `lerna`. Prompts request a change type, optional scope, a short
  imperative subject, longer description, breaking changes, issues closed (for
  example `#123`), and affected packages. Use this repository's established
  emoji mappings when they differ from defaults: `feat: ✨`, `fix: 🐛`,
  `docs: 📝`, `chore: 🔧`, and `refactor: ♻️`. Keep commit text in English.
- Before every commit, review the changed scope and its issue, comparison, and implementation-status documents.
  Record each incomplete or unverified item in the commit under a `TODO` heading in the most relevant existing
  `docs/` document. State the current score or status, remaining work, implementation constraints, known defects,
  API design and compatibility risks, optimization opportunities, and verification required for completion.
  Reserved keys, stubs, and successful compilation alone are not completion evidence.
- The Conventional Commit subject summarizes completed work in English; put details and pending tasks in the body.
  If the detailed description exceeds 50 characters, create or update a suitable `docs/` note and link it in the
  commit body. Reuse existing trackers and avoid duplicate documents.
- Push early and open the pull request once the change is substantial; the PR body closes the issue (`Closes #N`).
- Before merging, squash the PR into a single commit and push with `--force-with-lease` (never a plain force push).
  On someone else's branch, merge `master` in instead of rebasing.
- After opening the PR, comment on the issue (in the issue's language) with the changes, the commit link, and an
  invitation to try the latest version.
- **Every branch with commits has an open pull request (added 2026-11-16).** After creating a branch, any commit on it
  must be in a pull request. Never create a branch and keep committing to it without one: commits on a branch with no
  pull request are ignored, because nothing ever merges them.
  - **Before every commit**, check that the current branch has an open pull request
    (`gh pr list --state open --head <branch>`). If it has none (never opened, closed or merged), open a new one right
    after pushing (`gh pr create --base <target> --head <branch>`).
  - **Target branch**: the branch of the pull request that was active (open) before this one was created; only when
    there is none, `master` (or `main`); and link them as a stack, see above ("Stacked pull requests").
  - **More than two open pull requests: ask first.** When the repository already has more than two open pull requests,
    do not open another one on your own: ask the owner whether to create a new branch and pull request or to keep
    committing on the current branch. More than two open branches make merging hard and leave no sensible target for
    each branch.
  - Push only to branches that have an open pull request; do not recreate a branch that was deleted after its pull
    request was closed or merged.

## Screenshot storage (added 2026-12-02)

- **Since 2026-12-02 (issue 826), replacing the older "commit under `docs/assets/`" wording: new screenshots go to the image repository https://github.com/ChenYilong/ChenYilong, in the folder named like this repository plus `docs/assets`, which is `CYLTabBarController/docs/assets` (https://github.com/ChenYilong/ChenYilong/tree/master/CYLTabBarController/docs/assets), and documents link to them as `https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/<file>`; the steps are in `docs/Screenshot-Guidelines.md`, "Where screenshots are stored". All label and layout rules stay.**
- **A release tag goes on both repositories (added 2026-12-06, owner)**: this one and the SwiftPM mirror
  `CYLTabBarController-Swift`. Tag only with `scripts/release.sh tag <x.y.z>` on the merged commit of `master`, after CI
  passed on that head; never `git tag` and push by hand.
