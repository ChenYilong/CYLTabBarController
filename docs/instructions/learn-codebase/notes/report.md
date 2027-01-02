> Commit read: `e63965aa3` (branch `master`) · date: 2026-12-16 · status: **unverified, partial coverage**

# CYLTabBarController: codebase notes, entry point (`report.md`)

> Latest run: commit `c83110378` (`master`) · date: 2026-12-31 · status: **unverified, partial coverage**. The section below covers it; the table further down is the 2026-12-16 run.

## Run of 2026-12-31 (incremental, `e63965aa3..c83110378`)

Done by hand from the guide in [../README.md](../README.md), without the `learn-codebase` skill. Nothing was built, run or tested. Each note has an "Update 2026-12-31" section at its end.

| Area | What was read |
|---|---|
| iOS core | library and podspec diff in full; tests and examples by name |
| Android, HarmonyOS | library diffs (a read-only reader); demos and tests by name; not read parts are listed in each note |
| React Native, Flutter, Mini Program | manifests and small diffs; example projects not read |
| Scripts, CI, skills | file names, header comments, selected diffs; most of `docs/` not read |

`notes-ios-2.md`, `notes-badge-task-1.md`, `notes-progress-1.md` and the inventory files were not refreshed. These notes reach claude-mem only after the main checkout, which the watch root points at, has this change.


> **UNVERIFIED.** Static reading only: nothing was built, run or tested. Defect claims are leads. **This is not a complete read:** the table below says what was read and what was not. Re-read an area before you rely on it.

Project: CYLTabBarController · weekly run of 2026-12-16 for `claude-mem:learn-codebase`: six read-only agents, one per area, over the files changed since `05448162` (2233 files, about 112k added lines).

| Area | Note | Coverage of the changed files |
|---|---|---|
| iOS core, tests, iOS examples | [notes-ios-1.md](notes-ios-1.md), per-file table in [notes-ios-2.md](notes-ios-2.md) | 365 text files as diffs (27.5k lines); 235 small ones in full, 72 core files partly, the 3 largest files as declarations only; no file read top to bottom |
| Android | [notes-android-1.md](notes-android-1.md) | 27 files in full plus the diffs of the core classes; 109 source files and 84 test files not read |
| React Native, Flutter, Flutter HarmonyOS plugin | [notes-cross-platform-1.md](notes-cross-platform-1.md) | 96 of 173 files (core libraries and tests in full); 77 example-app files not read |
| WeChat Mini Program (all packages) | [notes-miniprogram-1.md](notes-miniprogram-1.md) | about 11% of changed lines; the core components (`cyl-tab-bar`, `cyl-animated-item`, `cyl-tab-bar-item`), tests and example pages not read: **next reader starts here** |
| HarmonyOS | [notes-harmonyos-1.md](notes-harmonyos-1.md) | 40 of 205 source files in full, 32 as outlines, 133 line-counted only |
| Repo rules, scripts, CI, skills, docs, install routes | [notes-repo-overview-1.md](notes-repo-overview-1.md) | about 30 of 201 files in full; the rest checked by script (links, paths, versions) |

Other files: [notes-badge-task-1.md](notes-badge-task-1.md) and [notes-progress-1.md](notes-progress-1.md) are from the 2026-11-29 run (commit `05448162`) and were not refreshed; [ios-core-read-order.txt](ios-core-read-order.txt), [inventory-1.tsv](inventory-1.tsv) and [inventory-2.tsv](inventory-2.tsv) are the 2026-11-29 inventory (known to miss some files).

## Open leads from this run (all unverified unless marked)

1. Android: the badge functions were renamed (`cyl_showBadge` to `cylShowBadge`, and others) with no deprecated alias; this conflicts with the "never remove a public API" rule (checked by diff and grep).
2. `CrossPlatform/flutter_cyltabbar_ohos/.dart_tool/` is tracked and its `package_config.json` holds a user-profile path: a privacy leak in a public repository (checked in source).
3. `release.sh bump` does not update `package.json`, `pubspec.yaml` or `oh-package.json5`, but `publish-platforms.sh` requires them to equal the tag (checked in source). Fixed 2026-12-17: `release.sh bump` now updates the npm, pub.dev and ohpm packages (#862; the Flutter CHANGELOG entry is in #866).
4. React Native `README.md` imports `CyltabbarView`; the package exports `CYLTabBar` (checked in source). Fixed 2026-12-17: the README uses the real component (#864).
5. Flutter HarmonyOS: asset images likely broken (`flutter-asset:` versus a rewrite that matches `"asset:`). Open: needs a device (not run).
6. iOS: with only lottie-ios 2.x installed `CYL_LOTTIE_AVAILABLE` is 1 but the Lottie animator builds nothing (macro lines in `CYLAnimatedItemMacros.h`, animator in `CYLLottieTabBarItemAnimator.m`). Fixed 2026-12-17: the macro now counts lottie-ios 2.x as absent (`scripts/test-lottie-availability.sh`).
7. Mini Program: `cylAnimationFragment` and `cylFragmentOptions` call `decodeURIComponent` unguarded. Fixed 2026-12-17: an undecodable fragment value is kept as it is (#864).
8. Docs and skills stale after this run's fixes: `docs/Usage-Guide.md` (`~> 1.100.0`, one xcframework), six docs that cite the missing `scripts/pod-lint.sh`, `docs/CocoaPods.md` (tag 1.100.0), `docs/Android-Library.md` (1.101.1), `docs/instructions/dependencies.md`, skills that cite `AGENTS.md` sections that moved to `docs/instructions/`, `AGENTS.md` lines with links outside the final table, `docs/Publishing-Platforms.md` untracked.

## Run history

One entry per run is in [CHANGES.md](CHANGES.md). Newest run: commit `e63965aa3`, 2026-12-16. Each area file keeps its own commit header (sections 1 and 7 of [../README.md](../README.md)).
