# Repository overview, install routes and agent rules (notes-repo-overview-1)

- commit read: e63965aa3 (branch master); previous snapshot read: 05448162
- date: 2026-12-16
- Nothing was built, run, installed or published. For the release, CocoaPods trunk (29 Dec 2026, UTC) and Maven Central (30 Dec 2026, UTC) were queried with read-only requests, as the release pull request reports. npm, pub.dev and ohpm were not queried; every other "published" statement below comes from repository text only.
- scope: scripts, .github, .agents, .claude-plugin, root files, top-level docs/*.md, docs/instructions. Old content of this note (session chatter from the 2026-11-29 run) was replaced; the facts that stay valid are folded in.

## 0. Coverage (honest)

201 files in the area changed since 05448162 (after excluding docs/assets, docs/wip-patches, docs/learn-codebase; about 8.3 MB). Full line-by-line reading of all of them was **not** possible in one pass. What was done:

- **Read in full or almost in full** (the table below), chosen because they define install routes, release and agent rules.
- **Machine-checked, not read**: every Markdown link in tracked docs, README, skills and docs/instructions (target exists?), every `scripts/...` or `docs/...` path mentioned in docs, skills, scripts and workflows (exists in git?), index consistency (every docs/*.md listed in README.md, docs/README.md and cyl-api-map), the manifests' name and version fields of all non-iOS packages, workflow triggers and job names.
- **Not re-read**: the large documents (Animated-Item.md 657 lines / 708 KB, HarmonyOS-API-Map, HarmonyOS-Parity, Android-API-Map, WeChat-Mini-Program, Merge-To-Master, Swift-Migration, Configuration-File, FAQ, Swift-Package-Slimming, Animated-Item-Badge*), the other 10 docs/instructions files, the 11 other skills, 16 of the scripts, 8 of the workflows (only triggers and jobs), the 4 JSON data files (ios-public-api.json 11285 lines, harmonyos-*.json), docs/todo handovers (only the two Rename-* files were read).
- Skipped as generated or data: scripts/ios-public-api.json, scripts/harmonyos-api-map.json, harmonyos-l10n.json, harmonyos-issues.json, harmonyos-parity.json, docs/HarmonyOS-API-Map.md and docs/Android-API-Map.md (generated API tables).

| file | total lines | lines read |
|:---|---:|---:|
| CYLTabBarController.json | 9 | 9 |
| CYLUtils.podspec | 37 | 37 |
| CYLBadge.podspec | 30 | 30 |
| CYLAnimatedItem.podspec | 148 | 148 (comments dropped) |
| CYLTabBarController.podspec | 309 | about 230 (comment lines after line 219 dropped; lines 1-219 seen with a cut in the middle) |
| CrossPlatform/react-native-cyltabbar/Cyltabbar.podspec | 38 | 38 |
| Package.swift | 295 | 295 |
| .claude-plugin/plugin.json, marketplace.json | 19 + 19 | 19 + 19 |
| docs/CocoaPods.md | 60 | 60 |
| README.md | 497 | about 470 (lines 156-179 of the index cut) |
| AGENTS.md | 199 | 199 |
| docs/Usage-Guide.md | 1306 | 276 (install part), headings of the rest |
| scripts/release.sh | 214 | 214 |
| scripts/release-tag.sh | 74 | 74 |
| scripts/publish-platforms.sh | 144 | 144 |
| scripts/publish-android.sh | 193 | about 150 |
| scripts/latest-cyl-commit.sh | 51 | 51 |
| scripts/spm-mirror-README.md | 55 | 55 |
| scripts/sync-spm-mirror.sh | unknown | 40 (header) |
| scripts/install-git-hooks.sh, .githooks/pre-commit | 22, 40+ | 22, 40 |
| .github/workflows/release.yml | 122 | 122 |
| .github/workflows/publish-platforms.yml | 125 | about 120 |
| other 10 workflows | 1700+ | triggers, jobs, secret names only |
| docs/instructions/dependencies.md | 74 | 74 (long lines cut at 900 chars) |
| docs/todo/20261202/Rename-Maven..., Rename-Package-Names... | 29, 41 | 29, 41 |
| .agents/skills/cyl-new-project/SKILL.md | 141 | 141 (lines cut at 700 chars) |
| docs/Android-Library.md | 232 | 36 (Maven part) |
| docs/Carthage.md | 108 | about 15 (grep) |

## 1. What the area is and how it is built

- The repository is one product, CYLTabBarController, in six platform ports (iOS, Android, Flutter, React Native, WeChat Mini Program, HarmonyOS). iOS is the reference; the others translate its public API and configuration keys.
- **One version number for everything: 1.120.0** (CYLUtils, CYLBadge, CYLAnimatedItem, CYLTabBarController podspecs; Flutter, React Native, six mini program npm packages, HarmonyOS modules; the Android Maven version is read from the podspec, and Maven Central has 1.110.0, not 1.120.0). Exceptions: the vendored lifecycle library is 1.4.0 (ohpm cyl-dealloc-block-executor, mini program cyl-dealloc-block-executor-miniprogram, SwiftPM CYLDeallocBlockExecutor-Swift from 1.4.0); the HarmonyOS example 'entry' is 1.0.0; the Flutter OHOS plugin cyl_tab_bar_controller_ohos is 0.1.0 and unpublished (publish_to: none).
- iOS layering (bottom to top): CYLUtils (module CYLUtilsKit) <- CYLBadge <- CYLAnimatedItem <- CYLTabBarController. The lifecycle library comes only through CYLUtils (decision D8). Sources stay in CYLTabBarController/ subfolders; the podspecs and Package.swift select them.
- **The release is a git tag** (x.y.z, no prefix) on both this repository and the SwiftPM mirror CYLTabBarController-Swift. Flow (scripts/release.sh, docs/Mac-CI-CD.md): `release.sh bump x.y.z` on a branch (sets s.version in the four podspecs, adds the Carthage entry to CYLTabBarController.json, rewrites the Cartfile of Example-Swift-Carthage, rewrites `from:` of this repository's and the mirror's URL in README.md and docs/*.md, regenerates navigation) -> PR -> CI -> merge -> `release.sh tag x.y.z` (tags the mirror first, then this repository; refuses unless HEAD is the tip of master and the tree is clean) -> workflows **Release** (macOS runner, 150 min: check-tag, versions, GitHub Release, mirror sync, Carthage XCFramework upload, PR for version files) and **Publish platforms** (see section 3).
- Docs: 102 top-level docs/*.md, each listed in README.md, docs/README.md and cyl-api-map (checked by script: no doc is missing from any index). Navigation and bound-class blocks are generated by scripts/update-docs-navigation.py; the pre-commit hook (.githooks/pre-commit, installed by scripts/install-git-hooks.sh) checks screenshot labels, the navigation and `sync-agent-skills.py --check` when a commit adds, deletes or renames a file under docs/.
- AGENTS.md is a tag-formatted index (199 lines): every rule is a tag with a summary and a reference file docs/instructions/<tag>.md; 23 tags in the final table. New since 05448162: tags `file-scope`, `resources`, `assets`, `ci-cd`; `examples` must be read in full before any example operation; `ci-cd` must be read before any CI/CD, tag, release or publish operation; `git` before any git operation; `behavioral` always.
- CI workflows (11): android, animation-tests, docs-navigation, harmonyos, ios (jobs: changes, shellcheck, lint, framework, unit-tests, carthage, examples), plus-child-theme-test, publish-platforms, release, remote-config-example (jobs android, ios, flutter, react-native, web-rest, swift-package-graph; uses Firebase secrets), scroll-hide-self-test, theme-screenshots, wechat-miniprogram (ui-tests on a self-hosted runner). Most have a `changes` job (scripts/ci-changes.sh) so documents-only pushes skip the jobs. Runner macOS: `vars.MACOS_RUNNER || 'macos-26'`.

## 2. Public install routes and exact coordinates (as of e63965aa3; version numbers updated for 1.120.0)

Everything is version **1.120.0** unless noted. "Documented" means the repository text says so; "published" was not checked.

| Route | Coordinate / command | Notes |
|:---|:---|:---|
| **Swift Package Manager (recommended, README)** | `.package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.120.0")`, products `CYLTabBarController`, `CYLAnimatedItem` (import CYLAnimatedItemViews), `CYLBadge`, `CYLUtilsKit` | Thin source mirror. swift-tools-version 6.1 (Xcode 16.3+). iOS 15. Traits: `Lottie` (default on), `Rive`, `PAG`, `SVGA` (off); `traits: []` drops lottie-spm (only with Swift 6.3 / Xcode 27 per README); naming a trait replaces the default. GIF built in. The main repository URL also resolves (docs/Swift-Guide.md uses it) but use the mirrors only; never both URLs in one graph (duplicate targets). Dependencies of the package: lottie-spm from 4.5.1, rive-ios from 6.29.0, pag-ios from 4.5.106, SVGAPlayer-Lite (a fork) from 1.0.8, CYLDeallocBlockExecutor-Swift from 1.4.0. |
| **CocoaPods** | by git tag only: `cyl = { :git => 'https://github.com/ChenYilong/CYLTabBarController.git', :tag => '<ver>' }` then `pod 'CYLUtils', cyl`, `pod 'CYLBadge', cyl`, `pod 'CYLAnimatedItem', cyl`, `pod 'CYLTabBarController', cyl`, optional subspecs `/Lottie` (= LottieSwift), `/LottieSwift`, `/PAG`, `/PAGEnterprise` (pick one of the two), `/Rive`, `/SVGA`, `/GIF`, `/CYLFlatDesignTabBar` | CocoaPods Trunk has been read-only since 2026-12-02 (README, docs/CocoaPods.md): the four pods are not on trunk for new versions. Podspec min iOS 15.0, Swift 5.0, static_framework, default_subspec Core. Subspec `Lottie` is an alias of LottieSwift; LottieObjectiveC (Lottie 2.x) is removed. Also subspecs named `CYLUtils`, `CYLBadgeView`, `CYLAnimationEngine`, `CYLAnimatedItem`, `CYLAnimatedItem<Engine>`, `CYLTabBarItemAnimation` (compat names). Deps: lottie-ios >= 4.5.1, libpag >= 4.0 (or libpag-enterprise), RiveRuntime ~> 6.29, SVGAPlayerLite ~> 1.0 >= 1.0.8, CYLDeallocBlockExecutor (latest). |
| **Carthage** | `binary "https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/master/CYLTabBarController.json" ~> 1.120.0`; `carthage update --use-xcframeworks --platform iOS` | CYLTabBarController.json lists 1.100.3 to 1.120.0 (9 versions) as release-asset URLs of `CYLTabBarController.xcframework.zip`. The zip built by release.sh holds **four** xcframeworks: CYLTabBarController, CYLAnimatedItem, CYLBadge, CYLUtilsKit; no Lottie/PAG/Rive. Versions up to 1.100.0 used `github "ChenYilong/CYLTabBarController"`. There is no Cartfile at the repository root (removed to avoid a dependency cycle). |
| **Maven Central (Android)** | `io.github.chenyilong:cyl-tab-bar-controller:1.110.0` (aar) | Five artifacts under group io.github.chenyilong: cyl-tab-bar-controller, cyl-tab-bar-controller-pages (jar), cyl-animated-item, cyl-badge, cyl-utils. Renamed in 1.101.1 (old ids cyltabbarcontroller... get no new versions). Built by scripts/publish-android.sh from Example-Android (Gradle modules :tabpages :cylutils :cylbadge :cylanimateditem :cyltabbar), minSdk 23 / compileSdk 35. docs/Android-Library.md says it was uploaded to Maven Central, not yet to GitHub Packages (that needs the maintainer's credentials). Upload is USER_MANAGED (a person presses Publish on the Central Portal). |
| **npm: React Native** | `cyl-tab-bar-controller-react-native` 1.120.0 | Fabric component; podspec name `Cyltabbar` and SwiftPM package `Cyltabbar` kept. docs/React-Native-Component.md still installs it by `yarn add ...@file:<path>`. Android half takes the local Example-Android source if found, else Maven `io.github.chenyilong:cyl-tab-bar-controller` (default `cylAndroidVersion`). |
| **pub.dev: Flutter** | `cyl_tab_bar_controller` 1.120.0 (was flutter_cyltabbar) | docs/Flutter-Component.md: "not on pub.dev yet; reference by path or git". First version is to be published by hand; automated publishing only after that and only when repository variable PUB_DEV_ENABLED=true. iOS side: Swift package `ios/cyl_tab_bar_controller/Package.swift` depends on the mirror. `cyl_tab_bar_controller_ohos` 0.1.0 is local only. |
| **npm: WeChat Mini Program** | `cyl-tab-bar-controller-miniprogram` 1.120.0 plus optional engines `cyl-animated-item-lottie-miniprogram`, `-pag-`, `-rive-`, `-svga-`, `-gif-miniprogram` (all 1.120.0); `cyl-dealloc-block-executor-miniprogram` 1.4.0 (vendored in src) | Old names (cyl-tabbar-miniprogram, cyl-gif-miniprogram...) get no new versions. docs/WeChat-Mini-Program.md line 710 says the npm build ("build npm" in Chinese) still has to be verified in DevTools. |
| **ohpm: HarmonyOS** | modules `cyl-utils`, `cyl-badge`, `cyl-animated-item`, `cyl-tab-bar-controller` (1.120.0), engines `cyl-animated-item-lottie`, `cyl-animated-item-pag`, `cyl-animated-item-rive`, shared `cyl-animated-item-rive-engine`, `cyl-dealloc-block-executor` (1.4.0) | The HARs are built by hand in DevEco Studio; `scripts/publish-platforms.sh harmonyos` rewrites the `file:` dependencies in copies of the built HARs and runs `ohpm prepublish`, or `ohpm publish` with `--publish`, lowest layer first. Names with hyphens are unverified against ohpm rules (fall back to underscores if they are rejected). Folders on disk keep old names (cyltabbar, cylutils, cylbadge, cylanimateditem, cylanimateditem_lottie, cylanimateditem_pag, cylanimateditem_rive, cylanimateditemrive). |
| **Claude Code plugin** | `claude plugin marketplace add ChenYilong/CYLTabBarController-Swift#<tag>` then `claude plugin install cyltabbarcontroller-skills@cyltabbarcontroller` | Marketplace name `cyltabbarcontroller`; plugin `cyltabbarcontroller-skills` version 0.1.0 (not bumped with releases). The mirror ships .agents/skills and .claude-plugin, so the plugin comes from the mirror, not from the main repository. |

### The 8 skills in .claude-plugin/plugin.json

1. cyl-api-map, 2. cyl-plus-button, 3. cyl-tab-animation, 4. cyl-theme, 5. cyl-xcode-compat (all five exist under .agents/skills), 6. ios-accessibility, 7. accessibility-audit, 8. ios-localization (third-party copies under .agents/skills; all eight paths exist). Not in the plugin although they exist in .agents/skills: cyl-new-project, cyl-docs, cyl-naming, cyl-resources, cyl-task-workflow, cyl-verify, cyl-harmonyos-a11y-l10n, cyl-harmonyos-setup (13 cyl-* skills in total; 5 shipped). README.md line 320 and scripts/spm-mirror-README.md tell integrators to use cyl-new-project, which the plugin does not install.

### Release automation per registry (publish-platforms.yml, tag trigger `[0-9]+.[0-9]+.[0-9]+` or manual dispatch with an existing tag)

- Gate job `check`: `release.sh check-tag` (tag equals s.version of all four podspecs).
- Every upload job runs in GitHub environment `release` (required reviewer) and first asks its registry whether the version exists (repair runs are safe).
- Android: needs secrets MAVEN_CENTRAL_USERNAME, MAVEN_CENTRAL_PASSWORD, SIGNING_KEY, SIGNING_PASSWORD; Gradle 8.14.3, JDK 17.
- npm (react-native, six mini program packages): NPM_TOKEN only for a package's first publish, then trusted publishing (GitHub OIDC, Node 24, no registry-url in setup-node).
- pub.dev: OIDC; job skipped unless vars.PUB_DEV_ENABLED == 'true'.
- Mirror sync needs SWIFT_MIRROR_TOKEN or SPM_MIRROR_TOKEN.

## 3. Behaviours and invariants docs and skills should state

1. All published packages of one release carry the **same x.y.z**; the tag must equal s.version in all four podspecs (`check-tag`). Release tag on the mirror first, then on this repository; tags are never moved.
2. Integrators of the Swift package use the **-Swift mirror**; never mix a mirror and the library repository in one graph (issue 826). Examples inside this repository use the local package `..`. The newest mirror tag: `scripts/latest-cyl-commit.sh --package` (`--sha` and `--podfile` were removed).
3. **No Podfile in examples**: iOS examples, CI and README demos use SwiftPM; the React Native examples are the exception. CocoaPods remains supported only by git tag.
4. Minimum iOS is **15.0** everywhere (podspecs, Package.swift `.iOS(.v15)`, README). Xcode 27 builds only iOS 15+. Apps built with the iOS 27 SDK need the UIScene life cycle.
5. Lottie 2.x is gone; `Lottie` means Lottie-Swift 4.x. PAG and SVGA are SwiftPM traits and CocoaPods subspecs; PAG and PAGEnterprise are mutually exclusive.
6. SwiftPM `CYLTabBarController` product always includes FlatDesign (no Core-only variant), unlike CocoaPods.
7. Attachments (screenshots) live in the separate image repository, folder CYLTabBarController/docs/assets; documents link to raw URLs (tag `assets`, `screenshots`); the pre-commit hook still checks labels of any docs/assets file.
8. Instruction files stay under 200 lines; AGENTS.md may contain links only in its final table (tag `instructions`).
9. A new doc needs: README and docs/README index rows (generated), a cyl-api-map row (checked by `sync-agent-skills.py --check`, in CI job "Docs navigation" and the hook).
10. Documents-only pushes skip CI jobs (`scripts/ci-changes.sh`); a doc-only reference commit is the nearest commit with a green run of that workflow.

## 4. Known problems in repository text (none reproduced; nothing was run)

### 4.1 Wrong or stale statements in docs and skills

- **docs/Usage-Guide.md**: the CocoaPods blocks now pin the pods by git tag 1.120.0. Lines 107 and 119 keep `pod search` and `pod repo update`, and the guide starts with CocoaPods while README says SwiftPM first.
- `scripts/pod-lint.sh` and `scripts/pod-lint.xcconfig` do not exist; release.sh and release.xcconfig replaced them. Outside `docs/instructions/`, 8 documents still name `scripts/pod-lint.sh` on 31 lines: Merge-To-Master.md (9), Animated-Item-Badge.md (6), Lifecycle-Library.md (5), Animated-Item.md (4), Swift-Package-Slimming.md (2), Mac-CI-CD.md (2), Carthage-Example.md (2) and Swift-Migration.md (1), all under `docs/`. Animated-Item.md and Swift-Migration.md also name `scripts/pod-lint.xcconfig` (counted with `git grep`).
- **docs/Carthage.md** says the zip holds CYLTabBarController.xcframework and CYLAnimatedItem.xcframework and tells the user to drag both; docs/Usage-Guide.md tells to drag only CYLTabBarController.xcframework; scripts/release.sh builds and zips **four** (adds CYLBadge, CYLUtilsKit), and ios.yml has a carthage job.
- **README.md** SwiftPM table row: line 346 shows `from: "1.120.0"`.
- **docs/CocoaPods.md**: line 35 pins `:tag => '1.120.0'` and there are no branch lines.
- **docs/Android-Library.md**: line 168 shows 1.110.0, the latest on Maven Central. Line 163 has the `--version 1.100.1` example.
- **docs/Flutter-Component.md**: line 126 shows `from: "1.120.0"`. Line 105 says `from: "1.100.4"`, which is the minimum in the plugin's Package.swift (line 20), so the two do not conflict.
- **docs/instructions/skills/cyl-new-project/SKILL.md** (`.agents/skills` links to that folder), table at lines 26 to 36: the rows say "podspec 15.0", "subspec 15.0" and "use 15.0". The SwiftPM row says "(Core + FlatDesign + Lottie 4.x by default; traits `Rive`, `PAG` and `SVGA` add the other engines)" and "package iOS 13; use 15.0", while `Package.swift` is `.iOS(.v15)`.
- **Skills cite AGENTS.md sections that no longer exist** (AGENTS.md is a tag index now; the text moved to docs/instructions/<tag>.md): "Git and pull requests", "Commit messages", "CI/CD and where tests run", "Localization (i18n / l10n) file structure", "No copied sources", "How the examples set CYLTabBarController up", "Comments on public API", "License notice in every published package", "Code rules" (this one still exists as a heading). Affected: cyl-verify, cyl-docs, cyl-new-project, cyl-plus-button, cyl-xcode-compat, cyl-harmonyos-*. The same pattern is in scripts (local-run-environment.sh, check-public-api-comments.py, check-license-notices.py) and docs (Mac-CI-CD, Example-Layer-Fixes, CYLTableViewPlaceHolder-Integration-Issues, Cross-Platform-Components, Animated-Item, WeChat-Mini-Program).
- **docs/instructions/dependencies.md**: the section "Depending on CYLTabBarController" still orders CocoaPods commit pins and `scripts/latest-cyl-commit.sh --sha/--podfile`; the script rejects those flags. A banner at the top says superseded, but the text is the opposite of the current rule.
- **AGENTS.md** breaks its own rule "no part may contain links except the final table": line 107 has a Markdown link and line 126 has raw URLs.
- **NO_AUTO_SYNC path**: AGENTS.md and docs/instructions/git.md say `touch .git/NO_AUTO_SYNC`; docs/Animated-Item-Badge.md line 894 says `.git/hooks/NO_AUTO_SYNC`. In a linked worktree `.git` is a file, so `touch .git/NO_AUTO_SYNC` fails there (not tried).
- **docs/Swift-Guide.md** line 70 links to `Example-Swift/Podfile` and **docs/PlusButton-Badge.md** line 110 links to `Example/MainTabBarController.m`, both as absolute GitHub blob URLs pinned to a commit (`9b206c66e4` and `fb9434a190`); neither file exists in git now. **docs/Tab-Icon-Animation-Quick-Start.md** line 107 names `Example/MainTabBarController.m` only in a code-block comment.
- Comment in Example-Swift-Carthage/Cartfile about 1.100.0: the file has no such comment.
- Package.swift line 7: "SPM mirrors the CocoaPods CYLFlatDesignTabBar subspec: Core + FlatDesign + LottieSwift ... there is no Core-only variant" is outdated now that traits and component products exist (it may still be partly true for the CYLTabBarController product; not checked).

### 4.2 Missing files referenced by tracked text (checked by script)

- **docs/Publishing-Platforms.md** is referenced by scripts/publish-platforms.sh (header, two error messages) and .github/workflows/publish-platforms.yml (header) as the place for secrets and registry set-up, but it is **not tracked** at this commit (it appears as untracked in a local checkout). A CI error message therefore points at a missing document.
- docs/prompts/ci-documents-only.md (docs/instructions/ci-cd.md, docs/Merge-To-Master.md; one more misspelled docs/prompts/ci-documengs-only.md) and scripts/test-ci-docs-only.sh (Merge-To-Master.md) do not exist (scripts/ci-docs-only.sh and test-ci-changes.sh exist).
- scripts/ci-spm.sh (Swift-Package-Slimming.md), docs/Swift-Package-Manager.md, docs/Swift-Naming.md, docs/WeChat-MiniProgram.md, docs/animated-icon-component.md, docs/component-architecture.md, docs/animated-item-migration.md, docs/issue-progress.md, docs/tag-item-tint-unification.md, docs/harmony-verification.md, docs/Lifecycle-Callbacks.md, docs/Cross-Platform-API.md, docs/Observing-and-Debugging.md, docs/CYLTabBarController-Integration.md and docs/instructions/Behavioral_guidelines_to_reduce_common_LLM_coding_mistakes.md (Agent-Skills.md) are mentioned in prose but not tracked. Several are probably other repositories' documents (Lifecycle-Library.md talks about a sibling library); not checked.
- scripts/cyltabbarcontroller-xcframework.sh (Animated-Item.md) does not exist; the rename log says it was "kept" - check.

### 4.3 Release and publishing

- scripts/publish-platforms.sh (npm and Flutter checks) says versions are "set by `release.sh bump`" and the error text says "run scripts/release.sh bump". `bump_version` in scripts/release.sh does that: at line 211 it calls `scripts/bump-package-versions.sh`, which sets the version in `CrossPlatform/*/package.json`, `CrossPlatform/harmonyos-cyltabbar/*/oh-package.json5` and `CrossPlatform/flutter_cyltabbar/pubspec.yaml` when the file has the old version, and writes the Flutter CHANGELOG entry when the pubspec was changed. `git ls-tree` lists 7 such package.json files and 10 such oh-package.json5 files; 8 of the 10 are at 1.120.0 (`cyldeallocblockexecutor` is 1.4.0 and `entry` is 1.0.0, so the script leaves them).
- `check-tag` covers the four podspecs only, not the non-iOS manifests; `publish-platforms.sh` compares each npm/pubspec version to the tag but the Android version comes from the podspec through `-PcylVersion`.
- release.yml: the header comment has a "3b" mirror step and numbering that does not match the CN text (the CN list has no mirror step). The mirror step fails the whole job when no mirror token is set, after the GitHub Release has been created (earlier steps are idempotent).
- release.sh `xcframework`: Carthage build is retried three times because Carthage can skip a scheme and exit 0 (seen in 1.100.6 and PR 832). Known flaky; the check lists four frameworks.
- The Maven bundle check in publish-android.sh needs all five artifacts signed; the staging step signs only if a key exists.
- plugin.json version is 0.1.0 and is not bumped by `release.sh bump`; the mirror README says to "use the same tag for the library and the skills". The effect was not checked.
- wechat-miniprogram.yml still triggers on pushes to branch feat/cross-platform-components; ui-tests job needs a self-hosted runner labelled wechat-devtools.
- docs/learn-codebase/notes is the OUTPUT_DIR and is inside docs/; the pre-commit docs check treats files under docs/ as navigation input (the link check made for these notes excluded docs/learn-codebase; whether update-docs-navigation.py lists it was not checked).

## 5. Open questions

1. Is docs/Publishing-Platforms.md meant to be committed with this branch (it exists untracked in the main checkout)? Until it is, three tracked files point at nothing.
2. Which registries really hold 1.120.0 today (Maven Central ids, npm names, pub.dev package, ohpm, CocoaPods trunk for CYLDeallocBlockExecutor 1.4.0)? Repository text says Maven Central has 1.110.0, not 1.120.0, and that the Flutter package is not on pub.dev yet; npm and ohpm status is unknown.
3. Should `release.sh bump` also set versions in package.json, pubspec.yaml, oh-package.json5 (and plugin.json)? Several scripts and docs claim it does.
4. Is the README row 363 intentionally kept as a record, or should it be rewritten now that the mirror has the four products and traits?
5. Should cyl-new-project be added to plugin.json (README and the mirror README both recommend it)?
6. Do the pod-lint.sh references in 8 documents outside docs/instructions/ refer to a script removed on purpose (CocoaPods removal, 2026-12-06)? If yes, the docs need a rename to release.sh.
7. Flutter iOS pins: the plugin's Package.swift keeps the minimum `from: "1.100.4"`; install lines show 1.120.0.

## 6. Hand-over facts for skill and README writers

- Install order for new integrators: SwiftPM on the -Swift mirror; CocoaPods only by git tag; Carthage binary JSON; Maven/npm/pub.dev/ohpm names above (new names since 1.101.1, old ones frozen).
- The 8 plugin skills are listed in section 2; cyl-new-project is not one of them.
- Never describe CocoaPods trunk installs or `~> 1.100.0` as working.
