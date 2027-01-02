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
  for confirmation.** A push to a lower stack member is pushed as usual, and **Rebase stack** follows it (the owner presses it or says who does; see "Stacked pull requests"). On `master` or `main`, ask first.
- **Commit and push at the end of every turn (added 2026-11-16)**: when a question-and-answer turn ends and the current branch is not `master` or `main`, commit and push the work of that turn, without asking. This rule never pushes to `master` or `main`: the code stays on a branch. A push to a lower stack member is pushed as usual, and **Rebase stack** follows it (the owner presses it or says who does; see "Stacked pull requests"). The open pull request rule still applies to every such commit (check for an open pull request first, open one if missing). On `master` or `main`, ask first.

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
- **HTTP/1.1 first for HTTPS downloads (added 2026-12-02, owner)**: Pull git over HTTP/1.1, which has priority over HTTP/2: run `git -c http.version=HTTP/1.1 fetch|pull|clone|ls-remote ...` (or set it once with `git config http.version HTTP/1.1`). It avoids the cancelled HTTP/2 streams ("RST_STREAM", "early EOF", "fetch-pack: invalid index-pack output") seen when the large CYLTabBarController repository (about 291 MB) or its source mirror is downloaded, for example by SwiftPM, CocoaPods or a plain clone. SSH remotes are not affected. The same rule is rule 12 of the `ci-cd` tag ([ci-cd.md](ci-cd.md)). On a clone that holds a stack member use `git fetch`, never `git pull`; see Stacked pull requests.
- Branch from the latest `master` for each issue or feature; a branch that builds on an open pull request is cut from the head of the top pull request of its stack (stacked on top, or chained by base branch: see "Stacked pull requests").
- **Every new branch gets a pull request, automatically (added 2026-11-12)**: after creating a branch and pushing its first commit, open a pull request right away, without asking. Target branch: the head branch of the pull request it was cut from (the top pull request of its stack, or the one it is chained to: see "Stacked pull requests"); otherwise `master` (or `main`).
- **Gitar auto-apply after each new pull request (added 2026-12-29, owner)**: after each new pull request, comment
  `gitar auto-apply:on` on the new pull request and on each open pull request whose Gitar dashboard comment does not show
  `Auto-apply is on`. Do not repeat it on later pushes. Gitar edits or reposts its dashboard comment; it can take more than
  30 minutes after the command, so check later without short polling. Report any pull request that still does not show
  `Auto-apply is on`.
- **Before a push: bring in what Gitar committed (added 2026-12-29, owner)**: Gitar commits fixes onto pull request
  branches. Before the fetch, if the branch is in a stack, read the comments on the lowest open pull request of the
  stack. The notice is the newest one from the owner's account whose first line is exactly `Stack rebased on GitHub`.
  For each stack member you hold (a local branch) that it names, run `git merge-base --is-ancestor <sha> <branch>` with
  its `<sha>`. If it exits non-zero for any (the SHA may not be in your clone yet), do the clone steps in "Stacked pull
  requests" instead of the fetch below. Otherwise run `git fetch`. If it shows a forced update of a stack member that
  your clone holds or you are about to push, stop and report to the owner: see "Stacked pull requests". If
  `origin/<branch>` has commits you lack:
  - with nothing unpushed, use `git merge --ff-only origin/<branch>`;
  - with ordinary unpushed commits, rebase only those onto `origin/<branch>`. On a stack member that the newest notice
    names, do that only if its `<sha>` is an ancestor of both `<branch>` and `origin/<branch>`. On a stack member that no
    notice names, do that only if `git merge-base --fork-point origin/<branch> <branch>` prints the same SHA as
    `git merge-base origin/<branch> <branch>` (if it prints nothing, stop and report). Otherwise stop and report;
  - with an unpushed merge of `master` or the base branch, do not rebase: note your ordinary unpushed commits with
    `git log --first-parent --no-merges origin/<branch>..HEAD`, then, for a pull request that is in a stack, stop and
    report to the owner; otherwise run `git reset --hard origin/<branch>` (clean tree), make the merge again, then
    `git cherry-pick` those commits, oldest first (the merge of `master` or the base branch is the only merge commit
    allowed).

  After each Gitar push on a stack member run `git log --merges --oneline <base>..<branch>` (`<base>` as in the "When"
  bullet). If it lists one, that stack member took a merge commit after it was stacked. Stop and report (see "Stacked
  pull requests"). If it lists none, push plainly (no force push). Finish this and push before a squash. Push a squash
  only with the `--force-with-lease=<branch>:<sha>` form of the squash bullet, never the bare flag: a fetch moves a bare
  lease to the new remote head, and the push could overwrite a new Gitar commit. If the lease is rejected, run
  `git fetch`, then `git reset --hard origin/<branch>` (clean tree; everything was pushed before the squash), squash
  again and push the same way. Keep Gitar's commit messages as they are, read each diff, correct a wrong change in a new
  commit, and report a skip-CI marker. A pull request that is in a stack, or that another open pull request is based on,
  is not squashed locally; one that is in a stack also takes no merge of `master` or of its base branch: see "Stacked
  pull requests".
- **Stacked pull requests (added 2026-12-29, the owner ordered it)**: how to open, link, update and merge pull requests
  that build on one another. Read this whole bullet before any of these operations; GitHub's pages are at
  <https://docs.github.com/en/pull-requests/get-started/about-stacked-prs>.
  - **When.** Stack only pull requests whose branches are cut one from the other and hold no merge commit. Check with
    `git log --merges --oneline <base>..<branch>`; it lists nothing. `<base>` is `origin/` plus the branch below, or
    `origin/master`. GitHub merges a stack only with a fully linear history between its branches. Its page on
    `gh stack modify` requires a linear history before that command starts, with no merge commits and no diverged
    branches. The pages on merging do not define linear, so we follow what we observed on 29 Dec. A pull request with
    merge commits inside a stack showed merge conflicts and got no CI run. It showed mergeable again after it left the
    stack (observed; the pages do not describe it). A branch that already has merge commits, or a pull request that
    conflicts with `master`, stays an ordinary pull request chained by base branch.
  - **Shape and order.** The bottom pull request targets `master`; each next pull request targets the head branch of the
    pull request below and is cut from that head. A pull request that builds on an open pull request goes on the top of
    its stack. If the top is a tracking pull request, stop and report to the owner. If the top is a draft, the new pull
    request is opened as a draft. Ready pull requests lower, draft pull requests above (a draft cannot be merged, and
    `merge-async` merges every open pull request below the pull request it is asked for). A tracking pull request (the
    draft that collects the points left by merged pull requests) only on the top; a release pull request never. A pull
    request that only edits the same files as another stays on `master` until the owner decides. Never put a pull
    request between two others: the REST add only appends. This narrows the "Branch from the latest `master`" and
    "Target branch" bullets.
  - **Create and extend with the REST API only**; every REST call here carries the header
    `X-GitHub-Api-Version: 2026-03-10`. `POST /repos/ChenYilong/CYLTabBarController/stacks` with body
    `{"pull_requests":[<bottom>,...,<top>]}` (each base ref equals the head ref below). Extend with
    `POST .../stacks/<stack-number>/add`. Its body has the same form and holds only the new numbers, from the current
    top upward. `<stack-number>` is the `number` of the stack object in the reply of
    `GET /repos/ChenYilong/CYLTabBarController/stacks?pull_request=<n>`. Send the body as JSON (`gh api ... --input -`
    with the body on stdin), not with `-f`, which sends strings (a `gh` note, not from GitHub's pages). Note each head
    SHA before the call; then read the stack back with
    `GET /repos/ChenYilong/CYLTabBarController/stacks?pull_request=<n>` and check that no head SHA moved; if one moved,
    stop and report.
  - **No rewrite of a stack member by us.**
    - No `gh stack` command except `gh stack view --json`; Unstack goes through the website or the REST call. The CLI
      page says `gh stack view` opens a full-screen view in an interactive terminal and prints static output otherwise.
      Its `--json` flag prints to standard output in either. For a stack made by REST, check it with
      `GET .../stacks?pull_request=<n>`. No auto-merge on a stack member (it merges the whole group below) and no force
      push from a clone. No local squash for a pull request that is in a stack or that another open pull request is
      based on. Check with `GET /repos/ChenYilong/CYLTabBarController/stacks?pull_request=<n>` and
      `gh pr list --base <this pull request's head branch>`. The squash and `--force-with-lease` step below does not
      apply to it. Never merge `master` or another branch into a stack member. Never use the Update branch button on a
      stack member. Never run `git pull` on one (use `git fetch` and the steps here). The observation above (not
      documented by GitHub) is why a stack member gets no merge commit.
    - Allowed by the owner (29 Dec 2026): GitHub's own server-side rebase of a stack. It runs from the **Rebase stack**
      button or automatically after a bottom merge. The pages show the button on the website only; the REST pages list
      no rebase call. Our own rule, on who presses it and when: the owner presses **Rebase stack**, or an agent the
      owner told to for that stack. An agent that was not told asks the owner and does not press it. A told agent that
      has no browser asks the owner. Whoever presses it does so only in three cases. (a) The stack is reviewed and green
      except for its history. (b) A push went to a lower stack member, one that has another one above it (Gitar commits
      count). (c) `master` moved ahead before the next `merge-async`. An agent that asked the owner still posts the
      notice after the rebase shows on GitHub and runs the clone steps. GitHub's page says **Rebase stack** force-pushes
      each rebased branch and starts CI again; the automatic rebase after a bottom merge is expected to do the same (not
      documented). After either, read each head SHA, its checks and its reviews again before `merge-async`.
    - After a GitHub rebase. Whoever pressed **Rebase stack**, asked the owner to press it, or merged the bottom pull
      request tells the others after the rebase shows on GitHub. The notice is a comment on the lowest open pull request
      of the stack. Its first line is exactly `Stack rebased on GitHub`, followed by one line `origin/<branch> <sha>`
      for every unmerged member. The newest such comment from the owner's account, ChenYilong, is the one that counts.
      The Gitar bullet tests each branch you hold against it; no fetch time is used. An agent that pressed the button
      posts from that same account, so the notice counts whoever pressed. A Gitar commit is not a rebase; use the Gitar
      bullet. Then, in each clone:
      1. Check that the tree is clean (if not, stop and report to the owner). For every stack member you hold, before
         any `git fetch` (this comes before the Gitar fetch above), run `git log --oneline origin/<branch>..<branch>`.
         Unpushed work after a rebase notice is a stop. If any lists a commit (your work, or old commits after another
         fetch), stop and report to the owner.
      2. Otherwise run `git fetch`.
      3. For each of those branches in turn (skip one whose pull request is merged), check that the head SHA named in the
         notice is `origin/<branch>` or an ancestor of it (`git merge-base --is-ancestor <sha> origin/<branch>`). If it is
         not, stop and report to the owner. Then check the branch out and run
         `git reset --hard origin/<branch>`. After the loop, check out the branch you were working on.
  - **Merge bottom up, one pull request at a time.** Merging an upper stack member merges every open stack member below
    it. So each stack member from the bottom needs its own independent review and green checks on its exact head. The
    synchronous merge endpoints and mutations cannot merge a stack (GitHub's pages do not name `gh pr merge`; do not use
    it on a stack member). Use `PUT /repos/ChenYilong/CYLTabBarController/pulls/<n>/merge-async` with `sha`,
    `merge_method` `squash` and `merge_action` `direct_merge`; pass no `commit_title` and no `commit_message`. `sha` is
    the reviewed head of `<n>`. The pages do not say it pins the heads below, so check them just before. The 202 reply
    holds a uuid: poll `GET /repos/ChenYilong/CYLTabBarController/pulls/<n>/merge-async/<uuid>` slowly (every 30 seconds
    or more, our own limit) while it reads `pending`. The result is kept 24 hours after its last update. The other
    results follow. `merged`: the pull request is in its base branch. `enqueued`: it joined a merge queue, which is
    final for that request and does not mean merged (this repository has no merge queue). `failed`: read the message and
    report to the owner; retry only after the cause is fixed. Any other reply to the PUT (200, 400, 403, 404, 409, 422)
    or to the poll (403, 404, 5xx): stop and report to the owner. After a merge, read each head SHA and its checks again
    before the next one.
  - **Anything else.** Stop and report to the owner when: the merge box shows conflicts; **Rebase stack** fails; a stack
    member has no run on its current head (see CI); a pull request is in the wrong order or closed in the middle (it
    blocks every stack member above it); a stack member took a merge commit after it was stacked. **Unstack** is allowed
    at once, then report to the owner. Use the website, or `POST .../stacks/<stack-number>/unstack`. On the website it
    removes the open, draft and closed pull requests from the stack (the REST page says the unmerged ones). Each keeps
    its base; merged and queued ones stay in it. The pages say each one keeps its base and is no longer linked, and do
    not say whether a head moves. We saw no head move when we unstacked on 29 Dec (observed). A stack can be created
    again only while each base ref equals the head ref below. Do not stack a branch that took a merge commit (our own
    rule, from the observation above).
    - **If Unstack ran and the owner says to go on (not before)**, the unstacked pull requests are ordinary again, with
      ordinary merge rules (independent review, green checks, `--match-head-commit`). Then merge as in the chain-merge
      bullet below.
  - **CI.** Every stack member runs the workflows as if it targeted `master`; stack data is in
    `github.event.pull_request.stack` (`number`, `size`, `position`, `base`). GitHub's pages do not say what changing a
    base does to CI. Our workflows trigger on `opened`, `synchronize`, `reopened` and `ready_for_review`. So no new run
    is expected from a base change. Check the run list after creating a stack and after every base change. A run whose
    jobs are all skipped (a draft, a documents-only change) counts as a run; only an absent run is the stop case above.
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
  A push after a squash names the commit it expects on `origin`: `git push --force-with-lease=<branch>:<sha> origin <branch>`,
  where `<sha>` is your local `<branch>`, pushed and read before the squash (read it again after any reset). If
  `origin/<branch>` differs from it, do not squash yet: run `git fetch`, bring in what Gitar committed as above, push,
  then read `<sha>` again.
  On someone else's branch, merge `master` in instead of rebasing.
  No local squash for a pull request that is in a stack, or that another open pull request is based on; and no merge of
  `master` or of its base branch into one that is in a stack: see "Stacked pull requests".
- **Chain merge.** A chain is pull requests chained by base branch (not in a stack). Its bottom pull request is the
  lowest one. It and the one above it are merged with these steps once each is ready to merge by the usual rules
  (independent review, green checks). Anything beyond the bottom pull request and the next one waits for the owner.
  1. Check that the bottom one targets `master`; if it does not, stop and report to the owner.
  2. Merge it with `gh pr merge <n> --squash --match-head-commit <sha>` (no local squash, no `--force-with-lease`: for
     these two pull requests this replaces the squash step of the squash bullet).
  3. Change the next one's base to `master` (`gh pr edit <n> --base master`).
  4. Merge `master` into its branch with a plain push (if that conflicts, stop and report to the owner).
  5. Wait for fresh checks, then merge it the same way.
- After opening the PR, comment on the issue (in the issue's language) with the changes, the commit link, and an
  invitation to try the latest version.
- **Every branch with commits has an open pull request (added 2026-11-16).** After creating a branch, any commit on it
  must be in a pull request. Never create a branch and keep committing to it without one: commits on a branch with no
  pull request are ignored, because nothing ever merges them.
  - **Before every commit**, check that the current branch has an open pull request
    (`gh pr list --state open --head <branch>`). If it has none (never opened, closed or merged), open a new one right
    after pushing (`gh pr create --base <target> --head <branch>`).
  - **Target branch**: the head branch of the pull request it was cut from (the top pull request of its stack, or the
    one it is chained to: see "Stacked pull requests"); otherwise `master` (or `main`).
  - **More than two open pull requests: ask first.** When the repository already has more than two open pull requests,
    do not open another one on your own: ask the owner whether to create a new branch and pull request or to keep
    committing on the current branch. More than two open branches make merging hard and leave no sensible target for
    each branch. A pull request on a stack counts like any other open pull request.
  - Push only to branches that have an open pull request; do not recreate a branch that was deleted after its pull
    request was closed or merged.

## Screenshot storage (added 2026-12-02)

- **Since 2026-12-02 (issue 826), replacing the older "commit under `docs/assets/`" wording: new screenshots go to the image repository https://github.com/ChenYilong/ChenYilong, in the folder named like this repository plus `docs/assets`, which is `CYLTabBarController/docs/assets` (https://github.com/ChenYilong/ChenYilong/tree/master/CYLTabBarController/docs/assets), and documents link to them as `https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/<file>`; the steps are in `docs/Screenshot-Guidelines.md`, "Where screenshots are stored" (exception: the CI previews named in docs/instructions/screenshots.md). All label and layout rules stay.**
- **A release tag goes on both repositories (added 2026-12-06, owner)**: this one and the SwiftPM mirror
  `CYLTabBarController-Swift`. Tag only with `scripts/release.sh tag <x.y.z>` on the merged commit of `master`, after CI
  passed on that head; never `git tag` and push by hand.
