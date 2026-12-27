# Dependencies and upstream ports (tag: `dependencies`)

**Superseded 2026-12-06 (owner: remove CocoaPods completely):** projects depend through Swift Package Manager (release tag, `revision:` for a commit, or the local package). The Podfile lines below are history.

Full text of the `dependencies` rules. [AGENTS.md](../../AGENTS.md#dependencies-and-upstream-ports-tag-dependencies) keeps the summary of this tag;
read this file when a task touches the tag. Moved verbatim from AGENTS.md on 2026-11-22 (instruction files are organized
by tag; agent files are 200 lines or less, full-text tag files like this one may be longer: see [instructions.md](instructions.md)).

## Mirrors instead of library repositories (owner, 2026-12-09; issue 826)

This rule replaces the commit pins below (the CocoaPods text stays as history).

1. **Every dependency on a ChenYilong library goes through its `-Swift` mirror**: in examples (except those of rule 4), in the core's
   sub-components (`Package.swift`, `Package.resolved`, the wrapper packages `CYLTraits/` and `CYLTabBarTraits/`), in
   React Native and Flutter iOS packages, and in scripts. The mirror is the library URL with `-Swift`
   (`https://github.com/ChenYilong/CYLTabBarController-Swift.git`). Find the mirrors with
   `gh api 'users/ChenYilong/repos?per_page=100' --paginate --jq '.[].name' | grep -- '-Swift$'` (2026-12-09:
   CYLTabBarController, CYLDeallocBlockExecutor, CollectionViewClassifyMenu, CYLTableViewPlaceHolder, CYLSearchViewController).
2. **Why**: a mirror holds only `Package.swift`, the sources, LICENSE and README, and release tags. A cold SwiftPM resolve of
   CYLTabBarController went from 703 MB to about 2.8 MB (issue 826, comment of 2026-12-08). A script that fetched every
   branch of the full repository ran for more than ten minutes.
3. **Version**: SwiftPM `from: "<tag>"` with the mirror's newest release tag. `scripts/latest-cyl-commit.sh --package` prints
   the line (`git ls-remote` on the mirror: no commits or files are downloaded, about 2 s); `CYL_REPO_URL=<library url>`
   picks another library. `--source-commit` keeps the old full-repository fetch, only to check an unreleased change.
4. **Exceptions**: this repository's own demos use the local package by relative path, **every iOS example included (owner, 2026-12-24, for debugging)**, except an example that is published inside a package:
   a local path cannot work there, so it keeps the mirror URL (the three Flutter `ios/CYLTabBarTraits`, shipped in the pub.dev package
   `cyl_tab_bar_controller`; the npm package does not ship the React Native examples, `package.json` `files`).
   Where another package in the same graph asks for the mirror (ClassifyMenu, CYLTableViewPlaceHolder, the React
   Native package), the path is the symlink `Example-Swift/LocalPackages/CYLTabBarController-Swift` (`-> ../..`), so that the local
   package has the mirror's name and replaces it (SwiftPM warns "Conflicting identity"). A project that also lists the symlink as a folder in its navigator (a
   `PBXFileReference` with `lastKnownFileType = wrapper`) makes it a root package, and the warning goes (2026-12-26). The
   package that asks for a trait beyond the default ones then lists that engine's package too (`Example/CYLTraits`, the React
   Native `ios/CYLTabBarTraits`): otherwise resolution stops with "exhausted attempts". Published manifests keep the mirror URL. A library without a
   mirror, or a non-iOS port that the mirror does not contain (the HarmonyOS and Mini Program folders that
   `scripts/fetch-classifymenu.sh` and `scripts/sync-cyldeallocblockexecutor.sh` copy), keeps its repository; say so in the
   script's comment. Never mix a mirror and its library repository in one package graph (SwiftPM: "multiple similar targets").
5. **Check** before a commit that touches dependencies:
   `grep -rnE 'github.com/ChenYilong/[A-Za-z]+(\.git)?"' --include=Package.swift --include=Package.resolved --include=project.pbxproj .`
   must print nothing that is not a `-Swift` URL.

## Depending on CYLTabBarController

A project always integrates CYLTabBarController through CocoaPods. The version it depends on is always the **latest commit
of CYLTabBarController**, which can sit on any branch, not only `master` or `main`.

1. **Find the latest commit before every build.** Never reuse a commit you found earlier. Run
   `scripts/latest-cyl-commit.sh` (from any folder, with the absolute path outside this repository): it fetches every
   branch of `https://github.com/ChenYilong/CYLTabBarController.git` and prints the newest commit by **commit
   timestamp** (`<sha> <date> <branch>`); `--sha` prints the sha only and `--podfile` prints the Podfile line.
2. **A project whose name is not CYLTabBarController depends on that commit:**
   `pod 'CYLTabBarController', :git => 'https://github.com/ChenYilong/CYLTabBarController.git', :commit => '<sha>'`
   (a subspec the same way: `pod 'CYLTabBarController/PAG', :git => …, :commit => '<sha>'`). Never a version number
   (`'~> 1.99'`), a branch or a tag. Put the new sha into the Podfile, run `pod install`, then build.
3. **A project whose name is CYLTabBarController (this repository, and the demos in it) depends on it locally**, by a
   relative path to the folder that holds `CYLTabBarController.podspec`: from a demo folder
   `pod 'CYLTabBarController', :path => '../'`; from `CrossPlatform/<component>/example/ios` count the folders up to the
   repository root. Never an absolute path, a commit or a version.
4. Say in the reply which commit (sha, date, branch) a build used. If the commit cannot be fetched (offline), say so and
   do not guess: keep the sha already in the Podfile and report that it may not be the latest.

### Depending on CYLTableViewPlaceHolder (every example)

Every example, existing and new, also integrates **CYLTableViewPlaceHolder** through CocoaPods at its **latest commit on
any branch**, found by commit timestamp before every build, exactly as for CYLTabBarController above:
`CYL_REPO_URL=https://github.com/ChenYilong/CYLTableViewPlaceHolder.git CYL_COMMIT_CACHE=$TMPDIR/cyl-placeholder-latest.git scripts/latest-cyl-commit.sh --sha`,
then `pod 'CYLTableViewPlaceHolder', :git => 'https://github.com/ChenYilong/CYLTableViewPlaceHolder.git', :commit => '<sha>'`
(with the `LottieSwift` subspec for animated placeholders, the same `:git` and `:commit`). Never a version, a branch or
a tag. Then, in the iOS examples:
- **Every scroll view** (table, collection, plain `UIScrollView`) supports pull to refresh (`cyl_header`, e.g.
  `CYLRefreshNormalHeader`) and shows a placeholder when it has no data (`cyl_placeholderViewBlock:`), a no-network
  placeholder when the device is offline, and a red bar at the top while offline. Prefer animated icons (the Lottie
  files in `CYLTableViewPlaceHolder.bundle/Animations/`). Follow the scenario example of CYLTableViewPlaceHolder
  (`Examples/Example-Scenarios`) for the code.
- **No MJRefresh.** Its pod is not used; its API maps to CYLTableViewPlaceHolder's refresh component by renaming
  `mj_` to `cyl_` and the `MJRefresh` class prefix to `CYLRefresh`.
- A build error that CYLTableViewPlaceHolder causes is not worked around silently: it is listed with its cause in
  `docs/CYLTableViewPlaceHolder-Integration-Issues.md`, so it can be fixed in that library.

- **Upstream projects used for translation (added 2026-11-12)**: when a document of this project links to another project's GitHub repository that is the source of a translation or port (for example the projects ported to Kotlin in the Android folder), do not translate only its default branch. (1) Pull requests: visit the upstream's open pull requests and bring them in. If the translation has not started, merge the open pull requests into the source first; if it is already done, translate each open pull request's change and merge it into our port. (2) Issues: list the upstream's open issues in a table in the related document in `docs/` (create one when none fits): column 1 the issue link, column 2 its description, column 3 the fix status (`TODO` by default). Find each issue's counterpart in our code and try to fix it. (3) Score: 100 means every listed issue is resolved; give a score after each fix and continue until 100. (4) Order: for a translation not started yet, merge the open pull requests, fix issues until the score reaches 60, translate, then fix the remaining issues up to 100; for a finished translation, translate and merge the open pull requests, then fix the issues on the translated code up to 100. The same rule applies to every platform.

**Superseded in part (owner, 2026-12-04):** examples take CYLTableViewPlaceHolder and every other dependency through SwiftPM versions,
not a CocoaPods commit pin; see [examples.md](examples.md), "SwiftPM instead of CocoaPods".
