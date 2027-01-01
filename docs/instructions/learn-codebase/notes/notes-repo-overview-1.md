# Repository overview, install routes and agent rules (notes-repo-overview-1)

- commit read: e63965aa3 (branch master); previous snapshot read: 05448162 · update of 2026-12-31 read at c83110378 (section at the end)
- date: 2026-12-16
- status: **unverified**. Nothing was built, run, installed or published. Registry state (what is really on Maven Central, npm, pub.dev, ohpm, CocoaPods trunk) was NOT queried; every "published" statement below comes from repository text only.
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
- **One version number for everything: 1.101.2** (CYLUtils, CYLBadge, CYLAnimatedItem, CYLTabBarController podspecs; Flutter, React Native, six mini program npm packages, HarmonyOS modules; the Android Maven version is read from the podspec). Exceptions: the vendored lifecycle library is 1.4.0 (ohpm cyl-dealloc-block-executor, mini program cyl-dealloc-block-executor-miniprogram, SwiftPM CYLDeallocBlockExecutor-Swift from 1.4.0); the HarmonyOS example 'entry' is 1.0.0; the Flutter OHOS plugin cyl_tab_bar_controller_ohos is 0.1.0 and unpublished (publish_to: none).
- iOS layering (bottom to top): CYLUtils (module CYLUtilsKit) <- CYLBadge <- CYLAnimatedItem <- CYLTabBarController. The lifecycle library comes only through CYLUtils (decision D8). Sources stay in CYLTabBarController/ subfolders; the podspecs and Package.swift select them.
- **The release is a git tag** (x.y.z, no prefix) on both this repository and the SwiftPM mirror CYLTabBarController-Swift. Flow (scripts/release.sh, docs/Mac-CI-CD.md): `release.sh bump x.y.z` on a branch (sets s.version in the four podspecs, adds the Carthage entry to CYLTabBarController.json, rewrites the Cartfile of Example-Swift-Carthage, rewrites `from:` of this repository's and the mirror's URL in README.md and docs/*.md, regenerates navigation) -> PR -> CI -> merge -> `release.sh tag x.y.z` (tags the mirror first, then this repository; refuses unless HEAD is the tip of master and the tree is clean) -> workflows **Release** (macOS runner, 150 min: check-tag, versions, GitHub Release, mirror sync, Carthage XCFramework upload, PR for version files) and **Publish platforms** (see section 3).
- Docs: 102 top-level docs/*.md, each listed in README.md, docs/README.md and cyl-api-map (checked by script: no doc is missing from any index). Navigation and bound-class blocks are generated by scripts/update-docs-navigation.py; the pre-commit hook (.githooks/pre-commit, installed by scripts/install-git-hooks.sh) checks screenshot labels, the navigation and `sync-agent-skills.py --check` when a commit adds, deletes or renames a file under docs/.
- AGENTS.md is a tag-formatted index (199 lines): every rule is a tag with a summary and a reference file docs/instructions/<tag>.md; 23 tags in the final table. New since 05448162: tags `file-scope`, `resources`, `assets`, `ci-cd`; `examples` must be read in full before any example operation; `ci-cd` must be read before any CI/CD, tag, release or publish operation; `git` before any git operation; `behavioral` always.
- CI workflows (11): android, animation-tests, docs-navigation, harmonyos, ios (jobs: changes, shellcheck, lint, framework, unit-tests, carthage, examples), plus-child-theme-test, publish-platforms, release, remote-config-example (jobs android, ios, flutter, react-native, web-rest, swift-package-graph; uses Firebase secrets), scroll-hide-self-test, theme-screenshots, wechat-miniprogram (ui-tests on a self-hosted runner). Most have a `changes` job (scripts/ci-changes.sh) so documents-only pushes skip the jobs. Runner macOS: `vars.MACOS_RUNNER || 'macos-26'`.

## 2. Public install routes and exact coordinates (as of e63965aa3)

Everything is version **1.101.2** unless noted. "Documented" means the repository text says so; "published" was not checked.

| Route | Coordinate / command | Notes |
|:---|:---|:---|
| **Swift Package Manager (recommended, README)** | `.package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.101.2")`, products `CYLTabBarController`, `CYLAnimatedItem` (import CYLAnimatedItemViews), `CYLBadge`, `CYLUtilsKit` | Thin source mirror. swift-tools-version 6.1 (Xcode 16.3+). iOS 15. Traits: `Lottie` (default on), `Rive`, `PAG`, `SVGA` (off); `traits: []` drops lottie-spm (only with Swift 6.3 / Xcode 27 per README); naming a trait replaces the default. GIF built in. The main repository URL also resolves (docs/Swift-Guide.md uses it) but the owner rule (2026-12-09) is: mirrors only; never both URLs in one graph (duplicate targets). Dependencies of the package: lottie-spm from 4.5.1, rive-ios from 6.29.0, pag-ios from 4.5.106, SVGAPlayer-Lite (a fork) from 1.0.8, CYLDeallocBlockExecutor-Swift from 1.4.0. |
| **CocoaPods** | by git tag only: `cyl = { :git => 'https://github.com/ChenYilong/CYLTabBarController.git', :tag => '<ver>' }` then `pod 'CYLUtils', cyl`, `pod 'CYLBadge', cyl`, `pod 'CYLAnimatedItem', cyl`, `pod 'CYLTabBarController', cyl`, optional subspecs `/Lottie` (= LottieSwift), `/LottieSwift`, `/PAG`, `/PAGEnterprise` (pick one of the two), `/Rive`, `/SVGA`, `/GIF`, `/CYLFlatDesignTabBar` | CocoaPods Trunk has been read-only since 2026-12-02 (README, docs/CocoaPods.md): the four pods are not on trunk for new versions. Podspec min iOS 15.0, Swift 5.0, static_framework, default_subspec Core. Subspec `Lottie` is an alias of LottieSwift; LottieObjectiveC (Lottie 2.x) is removed. Also subspecs named `CYLUtils`, `CYLBadgeView`, `CYLAnimationEngine`, `CYLAnimatedItem`, `CYLAnimatedItem<Engine>`, `CYLTabBarItemAnimation` (compat names). Deps: lottie-ios >= 4.5.1, libpag >= 4.0 (or libpag-enterprise), RiveRuntime ~> 6.29, SVGAPlayerLite ~> 1.0 >= 1.0.8, CYLDeallocBlockExecutor (latest). |
| **Carthage** | `binary "https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/master/CYLTabBarController.json" ~> 1.101.2`; `carthage update --use-xcframeworks --platform iOS` | CYLTabBarController.json lists 1.100.3 to 1.101.2 (7 versions) as release-asset URLs of `CYLTabBarController.xcframework.zip`. The zip built by release.sh holds **four** xcframeworks: CYLTabBarController, CYLAnimatedItem, CYLBadge, CYLUtilsKit; no Lottie/PAG/Rive. Versions up to 1.100.0 used `github "ChenYilong/CYLTabBarController"`. There is no Cartfile at the repository root (removed to avoid a dependency cycle). |
| **Maven Central (Android)** | `io.github.chenyilong:cyl-tab-bar-controller:1.101.2` (aar) | Five artifacts under group io.github.chenyilong: cyl-tab-bar-controller, cyl-tab-bar-controller-pages (jar), cyl-animated-item, cyl-badge, cyl-utils. Renamed in 1.101.1 (old ids cyltabbarcontroller... get no new versions). Built by scripts/publish-android.sh from Example-Android (Gradle modules :tabpages :cylutils :cylbadge :cylanimateditem :cyltabbar), minSdk 23 / compileSdk 35. docs/Android-Library.md says it was **not yet uploaded** to Central or GitHub Packages (needs namespace verification and credentials). Upload is USER_MANAGED (a person presses Publish on the Central Portal). |
| **npm: React Native** | `cyl-tab-bar-controller-react-native` 1.101.2 | Fabric component; podspec name `Cyltabbar` and SwiftPM package `Cyltabbar` kept. docs/React-Native-Component.md still installs it by `yarn add ...@file:<path>`. Android half takes the local Example-Android source if found, else Maven `io.github.chenyilong:cyl-tab-bar-controller` (default `cylAndroidVersion`). |
| **pub.dev: Flutter** | `cyl_tab_bar_controller` 1.101.2 (was flutter_cyltabbar) | docs/Flutter-Component.md: "not on pub.dev yet; reference by path or git". First version is to be published by hand; automated publishing only after that and only when repository variable PUB_DEV_ENABLED=true. iOS side: Swift package `ios/cyl_tab_bar_controller/Package.swift` depends on the mirror. `cyl_tab_bar_controller_ohos` 0.1.0 is local only. |
| **npm: WeChat Mini Program** | `cyl-tab-bar-controller-miniprogram` 1.101.2 plus optional engines `cyl-animated-item-lottie-miniprogram`, `-pag-`, `-rive-`, `-svga-`, `-gif-miniprogram` (all 1.101.2); `cyl-dealloc-block-executor-miniprogram` 1.4.0 (vendored in src) | Old names (cyl-tabbar-miniprogram, cyl-gif-miniprogram...) get no new versions. docs/WeChat-Mini-Program.md line 710 still carries a TODO about verifying the npm build ("build npm" in Chinese) in DevTools. |
| **ohpm: HarmonyOS** | modules `cyl-utils`, `cyl-badge`, `cyl-animated-item`, `cyl-tab-bar-controller` (1.101.2), engines `cyl-animated-item-lottie`, `cyl-animated-item-pag`, `cyl-animated-item-rive`, shared `cyl-animated-item-rive-engine`, `cyl-dealloc-block-executor` (1.4.0) | **Manual publish only** (DevEco Studio, build HARs, `ohpm publish`, lowest layer first); scripts/publish-platforms.sh harmonyos only prints the steps. Names with hyphens are unverified against ohpm rules (the 2026-12-08 order says fall back to underscores if rejected). Folders on disk keep old names (cyltabbar, cylutils, cylbadge, cylanimateditem, cylanimateditem_lottie, cylanimateditem_pag, cylanimateditem_rive, cylanimateditemrive). |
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
2. Integrators of the Swift package use the **-Swift mirror**; the owner rule (2026-12-09, issue 826) forbids mixing a mirror and the library repository in one graph. Examples inside this repository use the local package `..`. The newest mirror tag: `scripts/latest-cyl-commit.sh --package` (`--sha` and `--podfile` were removed).
3. **No Podfile in examples** (owner 2026-12-06): iOS examples, CI and README demos use SwiftPM; the React Native examples are the exception. CocoaPods remains supported only by git tag.
4. Minimum iOS is **15.0** everywhere (podspecs, Package.swift `.iOS(.v15)`, README). Xcode 27 builds only iOS 15+. Apps built with the iOS 27 SDK need the UIScene life cycle.
5. Lottie 2.x is gone; `Lottie` means Lottie-Swift 4.x. PAG and SVGA are SwiftPM traits and CocoaPods subspecs; PAG and PAGEnterprise are mutually exclusive.
6. SwiftPM `CYLTabBarController` product always includes FlatDesign (no Core-only variant), unlike CocoaPods.
7. Attachments (screenshots) live in the separate image repository, folder CYLTabBarController/docs/assets; documents link to raw URLs (tag `assets`, `screenshots`); the pre-commit hook still checks labels of any docs/assets file.
8. Instruction files stay under 200 lines; AGENTS.md may contain links only in its final table (tag `instructions`).
9. A new doc needs: README and docs/README index rows (generated), a cyl-api-map row (checked by `sync-agent-skills.py --check`, in CI job "Docs navigation" and the hook).
10. Documents-only pushes skip CI jobs (`scripts/ci-changes.sh`); a doc-only reference commit is the nearest commit with a green run of that workflow.

## 4. Defects and leads (all about repository text; none reproduced; nothing was run)

Legend: **S** = checked in source (file text read or script-checked), **U** = unverified guess.

### 4.1 Wrong or stale statements in docs and skills (S)

1. **docs/Usage-Guide.md** (lines 150, 205, 1259): install with `pod 'CYLTabBarController', '~> 1.100.0'`, `pod repo update`, `pod search`. 1.100.0+ is not on trunk (README, CocoaPods.md say so) and `~> 1.100.0` is a 1.100.x range. Step 1 of the Usage Guide is still CocoaPods-first while README says SwiftPM first. (S)
2. **docs/Usage-Guide.md** line 273, **docs/Carthage.md** (lines 66, 72, 95, 108), **docs/Carthage-Example.md** line 63, and 12 more mentions across Animated-Item.md, Animated-Item-Badge.md, Mac-CI-CD.md, Swift-Migration.md name `scripts/pod-lint.sh` (bump, carthage, xcframework) and `scripts/pod-lint.xcconfig`. Neither exists; release.sh and release.xcconfig replaced them. (S, script-checked: scripts/pod-lint.sh referenced in 4 docs, 12 times; pod-lint.xcconfig in 4 docs)
3. **docs/Carthage.md** says the zip holds CYLTabBarController.xcframework and CYLAnimatedItem.xcframework and tells the user to drag both; docs/Usage-Guide.md tells to drag only CYLTabBarController.xcframework; scripts/release.sh builds and zips **four** (adds CYLBadge, CYLUtilsKit), and ios.yml has a carthage job. (S)
4. **README.md line 363** (the SwiftPM table row): says the three component products exist "only in this branch's Package.swift" and "until merged, master has the single CYLTabBarController product", that `from:` "needs two things" (1.4.0 tag and a new release) and to use branch:/revision: until then, and that on-demand engines are "English, not implemented yet". Package.swift at this commit has all four products and the four traits, README line 344 already shows `from: "1.101.2"`, and release.yml puts tags on the mirror. The row is stale. (S)
5. **docs/CocoaPods.md** line 35 pins `:tag => '1.100.0'` (current 1.101.2) and the "Earlier Swift Package Manager lines" block advertises `branch: "master"` and a mirror branch "feat/harmony-animated-item-engines". (S)
6. **docs/Android-Library.md** line 168: `io.github.chenyilong:cyl-tab-bar-controller:1.101.1` (current 1.101.2; 1.101.1 may be the first version of the new ids); also the `--version 1.100.1` example. (S)
7. **docs/Flutter-Component.md** line 104 says the plugin's Package.swift uses `from: "1.100.4"`, line 125 shows `1.101.2`. (S) Check which is current.
8. **.agents/skills/cyl-new-project/SKILL.md** table: "podspec 12.0; use 15.0", "package iOS 13", "subspec 14.0" (Rive), "Swift Package Manager ... (Core + FlatDesign + Lottie 4.x; no PAG or Rive)". Package.swift is `.iOS(.v15)`; every podspec subspec is 15.0; SwiftPM has PAG, SVGA and Rive traits. (S)
9. **Skills cite AGENTS.md sections that no longer exist** (AGENTS.md is a tag index now; the text moved to docs/instructions/<tag>.md): "Git and pull requests", "Commit messages", "CI/CD and where tests run", "Localization (i18n / l10n) file structure", "No copied sources", "How the examples set CYLTabBarController up", "Comments on public API", "License notice in every published package", "Code rules" (this one still exists as a heading). Affected: cyl-verify, cyl-docs, cyl-new-project, cyl-plus-button, cyl-xcode-compat, cyl-harmonyos-*. The same pattern is in scripts (local-run-environment.sh, check-public-api-comments.py, check-license-notices.py) and docs (Mac-CI-CD, Example-Layer-Fixes, CYLTableViewPlaceHolder-Integration-Issues, Cross-Platform-Components, Animated-Item, WeChat-Mini-Program). (S)
10. **docs/instructions/dependencies.md**: the section "Depending on CYLTabBarController" still orders CocoaPods commit pins and `scripts/latest-cyl-commit.sh --sha/--podfile`; the script rejects those flags. A banner at the top says superseded, but the text is the opposite of the current rule. (S)
11. **AGENTS.md** breaks its own rule "no part may contain links except the final table": line 107 has a Markdown link and line 126 has raw URLs. (S)
12. **NO_AUTO_SYNC path**: AGENTS.md and docs/instructions/git.md say `touch .git/NO_AUTO_SYNC`; docs/Animated-Item-Badge.md line 893 says `.git/hooks/NO_AUTO_SYNC`. In a linked worktree `.git` is a file, so `touch .git/NO_AUTO_SYNC` fails there (U). (S for the mismatch)
13. **docs/Swift-Guide.md** links ../Example-Swift/Podfile; docs/PlusButton-Badge.md and docs/Tab-Icon-Animation-Quick-Start.md link ../Example/MainTabBarController.m. Neither file exists in git (Example/ has MainTabBarController.swift). (S)
14. Comment in Example-Swift-Carthage/Cartfile still says 1.100.0 has no XCFramework "so the line below still builds it from source", while the line is already the binary spec at 1.101.2. (S)
15. Package.swift line 7: "SPM mirrors the CocoaPods CYLFlatDesignTabBar subspec: Core + FlatDesign + LottieSwift ... there is no Core-only variant" is outdated now that traits and component products exist (U: partly still true for the CYLTabBarController product).

### 4.2 Missing files referenced by tracked text (S, script-checked)

- **docs/Publishing-Platforms.md** is referenced by scripts/publish-platforms.sh (header, two error messages) and .github/workflows/publish-platforms.yml (header) as the place for secrets and registry set-up, but it is **not tracked** at this commit (it appears as untracked in the owner's main checkout). A CI error message therefore points at a missing document.
- docs/prompts/ci-documents-only.md (docs/instructions/ci-cd.md, docs/Merge-To-Master.md; one more misspelled docs/prompts/ci-documengs-only.md) and scripts/test-ci-docs-only.sh (Merge-To-Master.md) do not exist (scripts/ci-docs-only.sh and test-ci-changes.sh exist).
- scripts/ci-spm.sh (Swift-Package-Slimming.md), docs/Swift-Package-Manager.md, docs/Swift-Naming.md, docs/WeChat-MiniProgram.md, docs/animated-icon-component.md, docs/component-architecture.md, docs/animated-item-migration.md, docs/issue-progress.md, docs/tag-item-tint-unification.md, docs/harmony-verification.md, docs/Lifecycle-Callbacks.md, docs/Cross-Platform-API.md, docs/Observing-and-Debugging.md, docs/CYLTabBarController-Integration.md and docs/instructions/Behavioral_guidelines_to_reduce_common_LLM_coding_mistakes.md (Agent-Skills.md) are mentioned in prose but not tracked. Several are probably other repositories' documents (Lifecycle-Library.md talks about a sibling library); U.
- scripts/cyltabbarcontroller-xcframework.sh (Animated-Item.md) does not exist; the rename log says it was "kept" - check.

### 4.3 Release and publish leads

1. scripts/publish-platforms.sh (npm and Flutter checks) says versions are "set by `release.sh bump`" and the error text says "run scripts/release.sh bump". But `bump_version` only edits the four podspecs, the Carthage JSON/Cartfile and the SPM `from:` lines. package.json, pubspec.yaml and oh-package.json5 versions are **not** bumped by it. The next release will fail the npm and Flutter version check unless somebody edits 8 package.json files, pubspec.yaml and 9 oh-package.json5 files by hand, or release.sh gains that step. (S; the 1.101.2 values were set by hand or by another script that was not found.) Docs-check: docs/Mac-CI-CD.md was not read.
2. `check-tag` covers the four podspecs only, not the non-iOS manifests; `publish-platforms.sh` compares each npm/pubspec version to the tag but the Android version comes from the podspec through `-PcylVersion`. (S)
3. release.yml: the header comment has a "3b" mirror step and numbering that does not match the CN text (the CN list has no mirror step). The mirror step fails the whole job when no mirror token is set, after the GitHub Release has been created (earlier steps are idempotent). (S)
4. release.sh `xcframework`: Carthage build is retried three times because Carthage can skip a scheme and exit 0 (seen in 1.100.6 and PR 832). Known flaky; the check lists four frameworks. (S)
5. The Maven bundle check in publish-android.sh needs all five artifacts signed; the staging step signs only if a key exists. docs say a real upload was never done. (S)
6. plugin.json version is 0.1.0 and is not bumped by `release.sh bump`; the mirror README says to "use the same tag for the library and the skills". (S, U on effect)
7. wechat-miniprogram.yml still triggers on pushes to branch feat/cross-platform-components; ui-tests job needs a self-hosted runner labelled wechat-devtools. (S)
8. docs/learn-codebase/notes is the OUTPUT_DIR and is inside docs/; the pre-commit docs check treats files under docs/ as navigation input (docs/learn-codebase is excluded from my link scan; whether update-docs-navigation.py lists it was not checked). (U)

## 5. Open questions

1. Is docs/Publishing-Platforms.md meant to be committed with this branch (it exists untracked in the main checkout)? Until it is, three tracked files point at nothing.
2. Which registries really hold 1.101.2 today (Maven Central ids, npm names, pub.dev package, ohpm, CocoaPods trunk for CYLDeallocBlockExecutor 1.4.0)? Repository text says Maven and pub.dev were not yet published; npm and ohpm status is unknown.
3. Should `release.sh bump` also set versions in package.json, pubspec.yaml, oh-package.json5 (and plugin.json)? Several scripts and docs claim it does.
4. Is the README row 363 intentionally kept as a record, or should it be rewritten now that the mirror has the four products and traits?
5. Should cyl-new-project be added to plugin.json (README and the mirror README both recommend it)?
6. Do the pod-lint.sh references in 6 docs refer to a script removed on purpose (CocoaPods removal, 2026-12-06)? If yes, the docs need a rename to release.sh.
7. Which Flutter iOS pin is right: from "1.100.4" (Flutter-Component.md line 104) or "1.101.2" (line 125 and the plugin)?

## 6. Hand-over facts for skill and README writers

- Install order for new integrators: SwiftPM on the -Swift mirror; CocoaPods only by git tag; Carthage binary JSON; Maven/npm/pub.dev/ohpm names above (new names since 1.101.1, old ones frozen).
- The 8 plugin skills are listed in section 2; cyl-new-project is not one of them.
- Never describe CocoaPods trunk installs or `~> 1.100.0` as working.

## Update 2026-12-31: e63965aa3..c83110378 (master)

Unverified; mostly file names, header comments and selected diffs of `scripts/`, `.github/`, `lint/`, `.claude-plugin/`.

- Skills moved to `docs/instructions/skills`; `.agents/skills` and `.claude/skills` are symlinks (checked by `scripts/sync-agent-skills.py`).
- `.claude-plugin/plugin.json` names 8 skills under `docs/instructions/skills` (from line 10); `scripts/sync-spm-mirror.sh` rewrites the mirror's copy to `.agents/skills` (line 91).
- New lint gate: `scripts/lint.sh`, `lint/`, `.github/workflows/lint.yml`.
- Release: `scripts/release.sh` checks `scripts/version-floor.sh` (lines 169, 197) and the Flutter changelog (line 182), and `bump` runs `scripts/bump-package-versions.sh` (line 211).
- CI: `ios.yml` has the job `conflict-gate` ("Merge conflicts", line 32); the Android workflow captures example screenshots.
- Not read: the other changed scripts and workflows, and most of `docs/` (493 changed paths).
