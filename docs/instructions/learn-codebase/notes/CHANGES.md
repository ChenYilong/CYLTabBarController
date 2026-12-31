> Append-only log: one entry per learn-codebase run, newest last. This is the only file in the notes where dates accumulate.

# Changes by run

## 2026-11-29: first run (partial)

- Commit read: `05448162` (branch `feat/cross-platform-components`). A partial static reading; five area summaries and two reference files. Skills updated: none. Status: unverified.

## 2026-12-16: migration to one stable set (no new reading)

- Moved the dated folder `learn-codebase-2026-11-29/` to `notes/` with `git mv`; renamed `README.md` to `report.md`, `01-repo-overview.md` to `notes-repo-overview-1.md`, `02-ios.md` to `notes-ios-1.md`, `03-cross-platform.md` to `notes-cross-platform-1.md`, `04-badge-task-and-branch.md` to `notes-badge-task-1.md`, `05-progress-and-resume.md` to `notes-progress-1.md`. The 84 KB `file-inventory.tsv` was split into `inventory-1.tsv` and `inventory-2.tsv` (64 KB limit).
- Every note got a header (commit read, date, unverified). Nothing was re-read; no fact was checked; skills updated: none.
- Mirror sync, mirror README and the `claude plugin` manifest were added in the same pull request. Mirror commit: none yet (the first sync is an owner step, see the task entry in docs/Agent-Rules-Tasks.md).

## 2026-12-16: weekly run (partial coverage)

- Commit read: `e63965aa3` (`master`); changed since `05448162`: 2233 files. Six read-only agents, one per area; coverage per area is in [report.md](report.md) (it is partial: Mini Program core, most HarmonyOS and Android tests were not read).
- Notes updated in place: `notes-ios-1.md` (plus new `notes-ios-2.md`), `notes-cross-platform-1.md` (now React Native and Flutter only), `notes-repo-overview-1.md`. New: `notes-android-1.md`, `notes-miniprogram-1.md`, `notes-harmonyos-1.md`. Not refreshed: `notes-badge-task-1.md`, `notes-progress-1.md`.
- Skills updated (each fix checked in the source): `cyl-api-map` (`cylAnimatedItemPlayer()`), `cyl-tab-animation` (SVGA package), `cyl-harmonyos-a11y-l10n` (`badgeAccessibilityText`), `cyl-harmonyos-setup` (x86_64 guard removed 2026-11-23), `cyl-new-project` (iOS 15, SwiftPM traits). Not fixed: the `AGENTS.md` section citations in six skills (open lead 8).
- Also: `README.md` (stale SwiftPM product text) and `docs/Agent-Skills.md` (new section "Integrating with the skills: step by step").
- Watch root: the claude-mem entry for this repository points at the main checkout's `docs/learn-codebase` (added 2026-12-16); notes reach claude-mem after that checkout pulls this change.

## 2026-12-31: incremental run (partial coverage)

- Commit read: `c83110378` (`master`), from `e63965aa3`. Local branch `docs/learn-codebase-skills`; done by hand, without the `learn-codebase` skill; Android and HarmonyOS by one read-only reader.
- Notes: an "Update 2026-12-31" section added to the iOS (`notes-ios-1.md`), Android, HarmonyOS, Mini Program, cross-platform and repository notes; `report.md` updated.
- Skills: `cyl-api-map` got two rows (changing tabs at run time; FlatDesign hooks), each checked in the source. Other skills unchanged: `cyl-plus-button` already covers the vertical bar touch rule, `cyl-api-map` already covers `cylPerformStackChange` and the end of Lottie 2.x. The new Android and HarmonyOS API from the notes was not checked line by line, so no skill got it (hand-off: `cyl-api-map` owner).
- Also: `docs/Agent-Skills.md` (reading order, Objective-C and CocoaPods, documentation checks, known limits) and a pointer in `README.md`.
- Watch root: the preflight (section 0) printed MISSING for the worktree (the entry points at the main checkout). The claude-mem settings were not changed and the worker was not restarted.
- Mirror: not synced; `scripts/spm-mirror-README.md` unchanged (the plugin's skill list did not change; its versions and commands were not re-checked). `claude plugin validate` not run.
- Provenance of the two `cyl-api-map` rows, kept here and not in the skill: checked in master `c83110378`; the run-time tab change guards are not in tag 1.110.0.
