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
- Branch from the latest `master` for each issue or feature; a branch that builds on an open pull request is cut from that pull request's head (see "Stacked pull requests").
- **Every new branch gets a pull request, automatically (added 2026-11-12)**: after creating a branch and pushing its first commit, open a pull request right away, without asking. Target branch: the branch it was created from (preferred); otherwise `main` or `master`. A branch that builds on an open pull request goes on the top of its stack (see "Stacked pull requests").
- **Gitar auto-apply after each new pull request (added 2026-12-29, owner)**: after each new pull request, comment
  `gitar auto-apply:on` on the new pull request and on each open pull request whose Gitar dashboard comment does not show
  `Auto-apply is on`. Do not repeat it on later pushes. Gitar edits or reposts its dashboard comment; it can take more than
  30 minutes after the command, so check later without short polling. Report any pull request that still does not show
  `Auto-apply is on`.
- **Before a push: bring in what Gitar committed (added 2026-12-29, owner)**: Gitar commits fixes onto pull request
  branches, so run `git fetch`. If `origin/<branch>` has commits you lack:
  - with nothing unpushed, use `git merge --ff-only origin/<branch>`;
  - with ordinary unpushed commits, rebase only those onto `origin/<branch>`;
  - with an unpushed merge of `master` or the base branch, do not rebase: note your ordinary unpushed commits with
    `git log --first-parent --no-merges origin/<branch>..HEAD`, run `git reset --hard origin/<branch>` (clean tree), make
    the merge again, then `git cherry-pick` those commits, oldest first (the merge of `master` or the base branch is the
    only merge commit allowed).

  Then push plainly (no force push). Finish this and push before a squash
  (not for a pull request in a stack or one that another open pull request is based on, see "Stacked pull requests"), and
  do not fetch between the squash and its `--force-with-lease` push (a fetch refreshes the lease, and the push could
  overwrite a new Gitar commit). If the lease is rejected, run `git fetch`, then `git reset --hard origin/<branch>` (clean tree; everything was pushed before the
  squash), squash again and push with `--force-with-lease`. Keep Gitar's commit messages as they are, read each diff,
  correct a wrong change in a new commit, and report a skip-CI marker.
- **Stacked pull requests (added 2026-12-29, owner)**: how to open, link, update and merge pull requests that build on one
  another. Read this whole bullet before any of these operations; GitHub's pages are at
  <https://docs.github.com/en/pull-requests/get-started/about-stacked-prs>.
  - **Shape.** A stack is one chain of pull requests of this repository: the bottom one targets `master`, each next one
    targets the head branch of the one below, and its own branch is cut from that head. A pull request that builds on an
    open pull request, or edits the same files, goes on the top of that stack; the REST add below only appends, so never
    put one between two layers. A pull request that depends on none stays on `master` and is not stacked; this narrows
    the "Branch from the latest `master`" and "Target branch" bullets. Siblings on one branch cannot all be in one stack:
    the first goes in, the others wait for it to merge or for the owner's decision. Exception: a ready pull request whose
    checks are queued or green on its head stays where it is until its head changes anyway (a `master` merge, a fix);
    then it is added on the top of the stack it overlaps.
  - **Order.** Ready pull requests lower, drafts above them: a draft cannot be merged, and merging a pull request merges
    every one below it, so a draft below blocks all above. A tracking pull request (the draft that collects the points
    left by merged pull requests) goes only on the top. A release pull request is never in a stack. A stack in the wrong
    order is unstacked (see **Unstack** below), the bases are fixed with `gh pr edit <n> --base <branch>`, and it is
    created again; no head moves. A closed pull request in the middle blocks every one above it: unstack, then create the
    stack again without it.
  - **Create and extend with the REST API only**, with header `X-GitHub-Api-Version: 2026-03-10`:
    `POST /repos/ChenYilong/CYLTabBarController/stacks` with body `{"pull_requests":[<bottom>,...,<top>]}` (each base ref
    equals the head ref below), and `POST .../stacks/<number>/add` with a body of the same form that holds only the new
    numbers, from the current top upward. Then read `.stack` on each pull request and check that no head SHA moved.
    GitHub's pages do not say what changing a base does to CI; our workflows trigger on `opened`, `synchronize`,
    `reopened` and `ready_for_review`, so none is expected: check the run list after creating a stack.
  - **Linear history, by GitHub's rebase and not by merge commits.** A stack merges only with a fully linear history
    between its branches, and a push to a lower branch (a Gitar commit too) or a move of `master` makes it non-linear.
    GitHub's way back is its cascading rebase: the **Rebase stack** button in the merge box, allowed by the owner (next
    bullet). GitHub's pages call a history linear when it has no merge commits (the `gh stack modify` page) and do not
    say that a merge commit between two branches of a stack counts, so do not merge a lower branch into the one above to
    make the stack linear. Plain pushes stay allowed, and the only merge commits allowed are the ones that bring `master`
    or the base branch of that pull request into it, for a conflict. Press **Rebase stack** when the stack is ready to
    merge, not before: it rewrites and force-pushes each unmerged branch that is not already on top of the one below (the
    bottom one too, when `master` moved), and CI starts again on them.
  - **Allowed by the owner (29 Dec 2026):** GitHub's own server-side rebase of a stack (automatic after the bottom pull
    request is merged, or with the **Rebase stack** button). Our own pushes stay plain: never `gh stack rebase`, `push`,
    `sync` or `modify`, never a force push from a clone. **Rebase stack** and **Unstack** are website buttons, pressed by
    the owner or in a browser session; the REST pages list `POST .../stacks/<number>/unstack` and no rebase call.
  - **After a GitHub rebase** the unmerged branches of the stack have new commits. In each clone run `git fetch`, then
    `git cherry -v origin/<branch> HEAD`: a line with `+` is a commit of yours whose change is not in the pull request, a
    line with `-` is an old copy of a commit that GitHub rewrote. Note the ids of the `+` commits, run
    `git reset --hard origin/<branch>`, and cherry-pick the noted commits, oldest first; with no `+` line, only reset.
    This rule is for a branch that origin rewrote; when origin only has a new Gitar commit on top of yours, the Gitar
    bullet above applies.
  - **No local squash and no force push** for a pull request that is in a stack or that another open pull request is based
    on: the squash-and-`--force-with-lease` step below does not apply to it. The `squash` merge method of GitHub still
    lands one commit for each pull request.
  - **Merge bottom up, one pull request at a time.** Merging an upper pull request merges every open pull request below it,
    so each one from the bottom needs its own independent review and green checks on its exact head. The synchronous merge
    endpoints and mutations cannot merge a stack (GitHub's pages do not name `gh pr merge`; do not use it on a stack
    member). Use `PUT /repos/ChenYilong/CYLTabBarController/pulls/<n>/merge-async` with `sha` (the reviewed head of
    `<n>`; the pages do not say it pins the heads below, so check them just before), `merge_method` `squash` and
    `merge_action` `direct_merge`; pass no title or body. The 202 reply holds a uuid: poll
    `GET .../merge-async/<uuid>` while it reads `pending` (not finished yet). The other results: `merged`, the pull
    request is in its base branch; `enqueued`, it joined a merge queue, which is final for that request and does not mean
    merged (this repository has no merge queue); `failed`, read the message and do not retry blindly. A 400 means a draft
    or closed pull request, a 409 that a merge of it is already pending. After a merge GitHub rebases the pull requests
    above: wait for it, read each head SHA and its checks again, then take the next one.
  - **Unstack** (website, or `POST .../stacks/<number>/unstack`) is the fallback. It removes the open, draft and closed
    pull requests from the stack, each keeps its base; merged and queued ones stay in it and cannot be unstacked. Then
    merge the bottom one the usual way (`gh pr merge <n> --squash --match-head-commit <sha>`), change the next one's base
    to `master` (`gh pr edit <n> --base master`), merge `master` into its branch, push plainly, wait for the checks on
    that exact head, and repeat. Never force-push any of these branches.
  - **CI.** Every pull request of a stack runs the workflows as if it targeted `master`. Stack data is in
    `github.event.pull_request.stack` (`number`, `size`, `position`, `base`), present only for a stacked pull request.
    A bottom merge and **Rebase stack** start CI again on the branches they rewrite.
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
- Before merging, squash the PR into a single commit and push with `--force-with-lease` (never a plain force push)
  (not for a pull request in a stack or one that another open pull request is based on, see "Stacked pull requests").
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
    there is none, `master` (or `main`); a pull request that builds on that one, or edits the same files, goes on the top of its stack, any other targets `master` (see "Stacked pull requests").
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
