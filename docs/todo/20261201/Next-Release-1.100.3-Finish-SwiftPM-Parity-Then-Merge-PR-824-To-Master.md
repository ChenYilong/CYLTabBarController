# Handover (week 1 of December 2026): release 1.100.3, finish SwiftPM parity, then merge PR #824 to master

Written 2026-12-04 by the departing developer (Windows session, non-iOS platforms). English only, on purpose.
Folder name rule: year + month + week of month, week = ceil(day / 7). 4 December 2026 is week 1, so `20261201`.

- Repository: https://github.com/ChenYilong/CYLTabBarController
- Working branch (PR #824, targets `master`): https://github.com/ChenYilong/CYLTabBarController/tree/feat/harmony-animated-item-engines
- Previous handover (older, still useful for background): [20261104](../20261104/Handover-Finish-PR-824-Then-Color-Roles-Dark-Mode-And-Device-Verification.md)
- Commit ids older than the history rewrite (section 3) may not resolve. Facts below were read at `b45cbdf43` unless a row says otherwise. Rows marked "carried over" were not re-verified for this document.

---

## 0. What you do next, in this order

1. **Read the CI of PR #824 on its newest head.** At writing time, on `b45cbdf43`: 17 checks passed, 13 pending, 2 skipped, none failed. The pushes made after it by this handover are documents only.
2. **Release 1.100.3** (iOS / SwiftPM, Mac needed): finish the P0 list in [Swift-Package-Slimming.md](../../Swift-Package-Slimming.md) (section "Next plan"), tag, watch `release.yml`, cold-resolve the `-Swift` mirror for each trait. The tag list read from GitHub showed no `1.100.3` yet.
3. **P1 SwiftPM parity:** move the animation engine animators into the `CYLAnimatedItem` product (decision: 1.101.0, the tag needs the owner's approval, see [Swift-Package-On-Demand-Engines.md](../../Swift-Package-On-Demand-Engines.md)); make the Flutter plugin's `Package.swift` work; check resource bundles and the Objective-C angle-bracket import.
4. **Merge decision.** The owner asked "merge all PRs into master, master is authoritative" and then stopped that request before any action. **Do not merge anything until the owner says how** (order, what "master wins" means for conflicts, whether PR #813 is included). The merge gates are in [Merge-To-Master.md](../../Merge-To-Master.md) and are not all met.
5. **Run the on-device batch** (section 4, T1) and then the colour-role port (T2).

---

## 1. Project score and distance to the release standard

**The owner asked for the advisor (a stronger reviewer model) to score the project. On 2026-12-04 the advisor was rate-limited, so there is NO new advisor score. Do that first when you can and replace this section.**

Scores on record:

| Date | Source | Scale | Score |
|---|---|---|---|
| 2026-11-26 | Advisor, provisional, at `ff2ada53` | old release standard | 62 (65 with the Sonar gate rule) |
| 2026-11-30 | Advisor, at `ea33be8d` | merge-to-master rubric (pass 60, release 100) | **48 / 100** (latest advisor figure) |
| 2026-12-01 | Mac session recount (only iOS row re-measured) | same rubric | 50 / 100 |
| 2026-12-04 | Advisor | SwiftPM vs CocoaPods feature completeness only | 72 / 100 |
| 2026-12-04 | Departing developer's own estimate (not the advisor, likely optimistic) | merge-to-master rubric | **about 57 / 100: below the pass line** |

Own estimate by rubric area, with the missing points:

| Area (weight) | Estimate | Missing points |
|---|---|---|
| A. CI green on one head (15) | 5 | PR #824 head had checks pending; nothing may be pushed after the green head (gate G1). |
| B. iOS core (15) | 14 | iOS 17.5 still had 21 failing tests on 2026-12-01 (CI does not run 17.5). |
| C. Dependents re-pinned to CYLBadge (20) | 9 | Dependents (CYLTableViewPlaceHolder, CollectionViewClassifyMenu, CYLSearchViewController) are not all moved to released versions; only CYLDeallocBlockExecutor 1.4.0 has a release. |
| D. Badge behaviour and edge cases (15) | 12 | Title-only badge on a UIKit tab button (open core defect), badge set before the bar is on screen, HarmonyOS right-to-left badge. |
| E. Other platforms (10) | 7 | No combined device batch; React Native and Flutter hosts not re-run after the latest changes; HarmonyOS not re-run for the glass skin change. |
| F. Static analysis (5) | 3 | Sonar issues triaged but not all fixed. |
| G. Documents (5) | 4 | Stale and unscored task-log rows. |
| H. Release and owner decisions (15) | 3 to 5 | PR #788 route decided; publish chain, flat-tint review and other decisions open. |

Hard gates still not met (see Merge-To-Master.md): G1 one fully green head; G3 no Critical or Major bug open (not formally classified); G4 dependency pins converge; G5 publish chain decided (CYLUtils, CYLBadge, CYLAnimatedItem pods are not on CocoaPods trunk, and trunk is now read-only).

---

## 2. Open branches (table 1)

"Unique" = commits whose patch is not in `feat/harmony-animated-item-engines` (`git log --cherry-pick`). Percentages are estimates of closeness to "done and can be closed".

| Branch | Progress | TODO |
|---|---|---|
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/harmony-animated-item-engines (PR #824 -> master) | 80% | Sections 0, 4, 6. This is where all work happens. |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/firebase-remote-config (PR #813 -> feat/cross-platform-components) | 70% | 30 unique commits. All six workflows passed at `3f778261`. Remote Config step 1 only. Dealloc is now 1.4.0 here but through the main library URL, while #824 uses the thin `-Swift` mirror: reconcile. HarmonyOS ohosTest 77 of 78 (B1). Retarget and merge only after the 1.100.3 tag. Needs the owner for step 2. |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/android-icu-brace-5ef485a5 (PR #825, shown as merged) | 95% | Its content went into #813. 25 patches differ from #824 (older pins). Verify, then delete (owner). |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/cross-platform-components | 95% | No unique commits; kept only because #813 targets it. Delete after #813 is retargeted or merged. |
| https://github.com/ChenYilong/CYLTabBarController/tree/claude/cylanimateditemview-countdown-lha9jq | 100% | No unique commits: delete (owner). |
| https://github.com/ChenYilong/CYLTabBarController/tree/docs/miniprogram-rive-loop-todo | 100% | No unique commits: delete. Its Rive loop bug is still open (B12). |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/animated-item-miniprogram-playback | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/dealloc-block-executor-dependency (PR #823, closed) | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/glass-backdrop-source | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/harmonyos-animated-item-icon-color | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/harmonyos-demo-7-flatdesign | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/harmonyos-flatdesign-item | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/harmonyos-launch-options | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/harmonyos-plus-button-configuration | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/android-lottie-merge-paths | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/animated-item-item-style | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/harmonyos-badge-border-width | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/harmonyos-liquid-badge | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/harmonyos-nav-title | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/harmonyos-screenshot-issues-followup | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/harmonyos-screenshot-issues-round2 | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/miniprogram-engines-fill-box | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/miniprogram-lottie-reload-loop | 100% | delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/refactor/item-color-roles | 100% | Merged (iOS part). The Android / HarmonyOS / Mini Program ports are TODO T2. delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/tmp-none | 100% | Throwaway: delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/docs/harmonyos-emulator-screenshots | 90% | 4 unique documents commits (HarmonyOS re-check notes). Compare, keep what is still true, delete. |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/harmonyos-flatdesign-api | 85% | 2 unique commits (FlatDesign API rows, skin tint without light blur). Compare with current HarmonyOS code; port or delete. |
| https://github.com/ChenYilong/CYLTabBarController/tree/feat/harmonyos-svga | 90% | 1 unique commit (removes misaligned screenshots). Probably obsolete. |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/flutter-plus-title-hidden | 50% | 3 unique commits (React Native viewpager2 source build, a C++ declaration fix, Flutter plus title evidence). Compare before deleting; relates to B17. |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/harmonyos-screenshot-issues | 90% | 1 unique commit (old agent-file rules, superseded). delete |
| https://github.com/ChenYilong/CYLTabBarController/tree/fix/lottie-unplayable-file | 90% | 1 unique commit (LICENSE inside every published package). Check that every package has a LICENSE, then delete. |

Local-only work on the departing developer's Windows machine (not on GitHub, you will not have it): a local branch holding a rule commit about the WeChat AppID file (waits for the owner's approval to push) and a few pre-rewrite local branches. Ask the owner whether anything there is still wanted.

---

## 3. Repository events you must know

- **History was rewritten (force push) in late November / early December** to shrink the repository ([issue 826](https://github.com/ChenYilong/CYLTabBarController/issues/826)). Never push or merge a clone made before that. Old commit SHAs in older documents may not exist.
- **Screenshots no longer live in this repository.** They are in https://github.com/ChenYilong/ChenYilong/tree/master/CYLTabBarController/docs/assets. Rules: [assets.md](../../instructions/assets.md). Never overwrite an image; use a new file name.
- **The reply to issue 826 is drafted and held** until every acceptance command passes.
- **CYLDeallocBlockExecutor 1.4.0 is released** and used by #824 and #813. It no longer defines the animation and badge event names; each owner defines them (same strings, naming `<owner>.<moment>`).
- CI skips documents-only pushes.

---

## 4. All open TODO items

### 4.1 Release, packaging, repository

| # | Item | Where |
|---|---|---|
| R1 | Release 1.100.3 and check the mirror; `master` does not contain the mirror step of `release.yml` yet | Swift-Package-Slimming.md |
| R2 | 1.101.0: engine animators into `CYLAnimatedItem` (feature row 13) | Swift-Package-On-Demand-Engines.md |
| R3 | Flutter plugin `Package.swift` fails (path, include), row 16 | Swift-Package-Slimming.md |
| R4 | Rows 14 and 15: runtime check of 3 resource bundles / 33 languages; `#import <CYLTabBarController/...>` | same |
| R5 | `Lottie` 2.5.3 / `LottieObjectiveC` and `PAGEnterprise` have no Swift package; mark as replaced or check | same |
| R6 | PAG and SVGA have no engine in some SwiftPM cases (binary-target decision of the owner); SVGA duplicate Protobuf symbols and NOTICE not checked | same |
| R7 | Notify dependent projects to use version dependencies whenever a new release appears (only Dealloc 1.4.0 so far) | this file |
| R8 | Make the CI checks required on `master`; replace the CocoaPods trunk token that once appeared in a chat | [TODO-Sweep.md](../../TODO-Sweep.md) D1 |
| R9 | After a release: check the xcframework zip and run `carthage update --use-xcframeworks` | TODO-Sweep.md D2 |
| R10 | Delete merged branches (section 2) after the owner agrees | section 2 |
| R11 | Another repository (`CYLTabBarController-SPM`) deletion and an old private assets repository: owner's actions | ask the owner |

### 4.2 Non-iOS platforms (Windows work)

| # | Item | State |
|---|---|---|
| T1 | One combined device batch: double-sheen fix, last-frame fix, "More" icon tint, tab icon alpha (Android); original-mode and fill+stroke SVG icons, system dark switch (HarmonyOS); contrast floor in WeChat DevTools | not run (carried over) |
| T2 | Finish and verify the colour-role refactor and one animation policy (Automatic with one-colour detection) on Android, HarmonyOS, Mini Program; follow the tint priority table in [Tint-Special.md](../../Tint-Special.md); other platforms still use the old glass default `0.5 / 0.14` instead of iOS `0.10 / 0.04` (check) | partly done: `fb2490722` (2026-11-28) added HarmonyOS colour roles and a Mini Program flat unselected tint; Android and the rest need a code check |
| T3 | After the glass skin change `6cde9f177`: run HarmonyOS ohosTest; take screenshots of Dark skin + light system on Liquid Glass on every platform, including one iOS proof shot | not run |
| T4 | HarmonyOS and Mini Program parity rows for badge corner radius and regular text weight | open |
| T5 | Check HarmonyOS and Mini Program keep badges across a skin change the way Android now does (HarmonyOS was seen keeping them; no test) | open |
| T6 | HarmonyOS vendored lifecycle library 1.4.0 changed behaviour (window-size subscription removed, page-hide before detach): rotate the screen on the emulator | not tried |
| T7 | Flutter and React Native Android example builds after the Dealloc 1.4.0 move; Mini Program in WeChat DevTools | not run |
| T8 | Android and HarmonyOS API map `--check` report stale; CI does not run them: `scripts/android-api-map.py`, `scripts/harmonyos-api-map.py` | open |
| T9 | Playback controls on Android, RN, Flutter, HarmonyOS, Mini Program (TODO-Sweep E1) | needs runs |
| T10 | Badge options: screenshots and missing ports (Merge-To-Master "Steps" 5 to 10) | open |
| T11 | CollectionViewClassifyMenu pin / HarmonyOS cyltabbar vendored copy must move with each re-pin; ask the owner before moving pins | open |
| T12 | Adopt `cylanimateditemrive` in the dependent projects | open (carried over) |
| T13 | Upstream PRs and issues of the projects ported to Kotlin (TODO-Sweep A5) | open |
| T14 | Remaining launch-screen checks (Flutter, RN Android, RN OHOS, iOS storyboards) and iOS screenshots of them | open |
| T15 | Sonar: non-iOS issues remaining, including two ArkTS `Array.at` that the compiler rejects (accept with a reason) | open |
| T16 | HarmonyOS idle redraw count of the glass-over-host feature not measured; FlatDesign with three-button navigation has no screenshot | open |

### 4.3 iOS (Mac needed)

| # | Item | Where |
|---|---|---|
| I1 | Finish the Swift migration of the core; SVGA in Core | TODO-Sweep.md A1, A7 |
| I2 | Runtime checks B1 to B6: theme and configuration edge cases, Liquid Glass plus button, iPad landscape (#561), long-press freeze (#781), five unconfirmed screenshot items | TODO-Sweep.md |
| I3 | Real-device checks: offline placeholder, haptics, Mini Program on a phone | TODO-Sweep.md C1 |
| I4 | Review of the flat tint work (commit `a868d237` in documents; that id predates the history rewrite) and acceptance of its visible changes | Merge-To-Master.md |
| I5 | Convert the remaining iOS / RN / Flutter examples to the ClassifyMenu tag list; untested flat toggles | [examples.md](../../instructions/examples.md) |
| I6 | CYLTableViewPlaceHolder integration issues 1, 2, 4, 5 | [CYLTableViewPlaceHolder-Integration-Issues.md](../../CYLTableViewPlaceHolder-Integration-Issues.md) |
| I7 | New example strings are English only; native-speaker review of translations | Animated-Item.md |
| I8 | 36 open GitHub issues; maintainer priority tier 1: #658, #671, #646, #779 | https://github.com/ChenYilong/CYLTabBarController/issues |

---

## 5. Decisions the owner has NOT made (do not implement before an answer)

| # | Question | Recommendation |
|---|---|---|
| D1 | How to merge to `master` (section 0, item 4) | Merge #824 first on a fully green head; then retarget #813. |
| D2 | Publish chain: CYLUtils, CYLBadge, CYLAnimatedItem (CocoaPods trunk is read-only now) | Git-tag installs and SwiftPM. |
| D3 | 1.101.0 tag approval; binary targets for PAG / SVGA | Decide after 1.100.3. |
| D4 | Which Dealloc URL PR #813 should use (main repository or `-Swift` mirror) | The mirror, as #824. |
| D5 | HarmonyOS plus button accessibility label (new public API) | Add it. |
| D6 | HarmonyOS FlatDesign bar sits below the pages instead of floating (changes every host's layout) | Decide with a screenshot pair. |
| D7 | Lottie file: tint versus `CYLTabBarAnimationColors` on the same shape, which wins | Keep: custom colour wins. |
| D8 | White text on the selected orange fill is 2.89:1 | Darker fill. |
| D9 | 8-digit hex order (`#RRGGBBAA` unified tint, HarmonyOS filter reads `#AARRGGBB`) | Unify on `#RRGGBBAA` with a compatibility note. |
| D10 | Flat style: unselected icons without an icon colour. `fb2490722` changed the Mini Program ("D2 flat unselected tint"); confirm the intended rule on every platform | One rule everywhere, documented. |
| D11 | Dark glass is darker than iOS on Android / HarmonyOS | Decide after the device batch. |
| D12 | Accessory `.topTrailing` sits on the badge corner | Move the accessory. |
| D13 | Should `CYLTabBarControllerUserInterfaceStyle` (not the skin) keep forcing the style on glass, also with a dark theme identifier (BUG B8) | Check on a simulator first. |
| D14 | Push the local WeChat AppID-file rule commit | Yes, if its text contains no AppID value. |

Already decided, for reference: static icons stay opt-in for tint (2026-11-27); core dark default for the bar on every platform (2026-11-27; verify non-iOS); animations default to `automatic`; Android default tab spacing 64 dp; PR #788 closed; a skin's interface style has no effect on Liquid Glass (as iOS).

---

## 6. Bugs (table 2)

Document links: base `https://github.com/ChenYilong/CYLTabBarController/blob/feat/harmony-animated-item-engines/docs/`.
M = [Merge-To-Master.md](../../Merge-To-Master.md), A = [Animated-Item.md](../../Animated-Item.md), T = [Tint-Special.md](../../Tint-Special.md).

### 6.1 Open

| # | Bug | Why not fixed | Plan and idea | Docs |
|---|---|---|---|---|
| B1 | PR #813: HarmonyOS test "with no icon the badge sits on the title top right corner" fails (77/78); it also fails without the 1.4.0 change; #824 passes 87/87 | Found at the end, outside the task | Port #824's HarmonyOS anchor fixes (the 1 vp title anchor, `CYLBadgeView` sizing) or merge #824 first | M |
| B2 | UIKit tab button with a title and no icon shows no badge (iOS core, blocks per the owner) | Not done | Make `cyl_getActualBadgeSuperView` fall back to the title view; cover title/icon changes and glass button copies; add tests | M |
| B3 | A badge set before the tab bar is on screen does nothing | Older than this branch; workaround exists | Queue the value and apply in `performWhenTabBarItemsReady:` | M |
| B4 | iOS 17.5: about 21 unit tests fail (host view, tint probes, glass background, GIF) | CI does not run 17.5 | Run on 17.5, group by cause | M |
| B5 | First tab's cover (and icon) disappears after a skin pick on iOS 17.5 classic bar | Older, cause unknown | Dump the view tree after the skin change; compare with iOS 26 | M |
| B6 | Liquid Glass selection lens covers the raised plus button when its page is selected | Reported by another session, not reproduced | Reproduce on 27.2; exclude the plus slot from the lens | M |
| B7 | Whole app stayed dark after system switched to light (ObjC demo) | Not reproducible in 64 controlled steps | Keep logging trait changes; retry after Flat / Glass button use | M |
| B8 | `CYLTabBarControllerUserInterfaceStyle` with a dark theme identifier may keep the dark theme after the system turns light | Code reading only | Reproduce; read the system traits from the window, not from the forced controller | M |
| B9 | FlatDesign tab button without icon: title anchor rule does not run (`CYLFlatDesignTabBarButton.layoutContent`) | Not traced | Call the shared anchor placement in the override | M |
| B10 | `lottie-ios` cannot be left out of an Xcode consumer's download even with `traits: []` | SwiftPM limitation | Owner decision on a Lottie-free source mirror | Swift-Package-Slimming.md |
| B11 | Selected tab title on glass below 4.5:1 contrast | Accent colour is an owner decision (D8) | Adjust after D8 | T |
| B12 | Some Rive icons play once and never again (Mini Program, also iOS) | Not investigated deeply | Reproduce with the fixture; check state reset at the end of the state machine | A |
| B13 | Mini Program: stray clipped text above the status bar | Low priority, may not be ours | Reproduce in DevTools | A |
| B14 | Mini Program contrast floor is calculated, never measured | No WebView measuring tool | Measure in DevTools, set from the number | A |
| B15 | HarmonyOS example freezes (`APP_INPUT_BLOCK`) after tapping the second Liquid Glass tab | Cause unknown; older than recent changes | Take repeated stack samples; one pointed at `measureTextSize` in the tag list: cache widths | M |
| B16 | HarmonyOS example freezes when Flat is chosen under the Dark skin | Cause unknown; reproduces without skin code | Same method as B15 | M |
| B17 | Flutter plus button title disappears on its own page | Not reproduced | Compare with branch `fix/flutter-plus-title-hidden` | TODO-Sweep.md |
| B18 | HarmonyOS right-to-left: capped badge reads `+99`; glass pill stays under the leftmost tab | Reported by another session, not reproduced | Run with app language `ar`; use an LTR mark for the badge; mirror the pill offset | M |
| B19 | HarmonyOS plus button: taps above the bar are ignored; `touchableAreaOutsets` no effect | Reported, not reproduced | Include outsets in `cylPlusResponseRegion` | M |
| B20 | HarmonyOS title widths cached until bar width changes (font scale change not handled) | Not verified | Invalidate on font scale change | M |
| B21 | Android: a replaced controller keeps following skins until its activity is destroyed | Not covered by the destroy fix | Remove the theme listener when the controller's view is detached for good | M |
| B22 | Native Android example: seconds of black screen after light/dark switch | Cause is in CollectionViewClassifyMenu (`displayedTitleForTitle` runs a grapheme regex each call) | Fix there (cache), then re-pin | M |
| B23 | Android pages-container id fix not yet seen on React Native | Not run | Run the RN example that remounts `<CYLTabBar>` | M |
| B24 | HarmonyOS crash in `libohos_rive.so` on the animations page: fix in, unverified | Needs an arm64 device | Capture a screenshot on a device | [HarmonyOS-Issues.md](../../HarmonyOS-Issues.md) |
| B25 | x86_64 HarmonyOS emulator has no Rive/PAG; the emulator process sometimes dies | Environment limit | Use an arm64 device | [windows-harmonyos.md](../../instructions/windows-harmonyos.md) |
| B26 | HarmonyOS ohosTest 76/78 once right after a boot | Cause not isolated | Wake and unlock before the run; watch for repeats | M |
| B27 | Android glass view inside its own backdrop source crashes: code written, not device-tested | Not run | Device batch | A |
| B28 | Android shows the other end frame of a selected Lottie tag than iOS (check against the later last-frame fix) | Reported, may already be fixed | Compare in the device batch | A |
| B29 | CYLTableViewPlaceHolder: refresh icon overlaps text and related | Belongs to that library | See its document | CYLTableViewPlaceHolder-Integration-Issues.md |

### 6.2 GitHub issues labelled `bug`

None of these were triaged in this period: no root cause is claimed. Link: `https://github.com/ChenYilong/CYLTabBarController/issues/<number>`. Related docs: [TODO-Sweep.md](../../TODO-Sweep.md) (priority list).

| Issue | Summary | Why not fixed | Plan and idea |
|---|---|---|---|
| #779 | iOS 26+: small badge dot is grey | not triaged | Check the dot color against the iOS 26 tab item appearance |
| #671 | Tab bar jumps and flickers on push | not triaged | Reproduce; check `hidesBottomBarWhenPushed` transitions |
| #658 | iOS 27 flat style: bar appears late after a system-navigation pop | tier 1, not started | Reproduce on iOS 27; restore the bar with the transition coordinator |
| #646 | iOS 26 glass: bar background glitches with a bottom-attached scroll view | tier 1, not started | Check scroll edge effects and content insets |
| #562 | Tab button disappears with EasyNavigationController | third-party interaction | Reproduce with the library |
| #547 | Conflict with FDFullscreenPopGesture | third-party interaction | Reproduce, document a workaround |
| #544 | Problem on iOS 14.1+ | description too short | Ask the reporter or close |
| #513 | Tab bar background image problem on iOS 13 | old OS | Verify on the minimum supported OS, else close |
| #511 | Center plus button not centered with three items | not triaged | Add a layout test with 2 items + plus |
| #507 | Tab bar disappears after custom navigation animation | not triaged | Reproduce with a custom animator |
| #505 | Last item clipped after adding the center button | not triaged | Same test as #511 |
| #491 | First push: bar hides one second late | old | Re-check on current iOS, close if gone |
| #464 | Item offset when switching between several tab bar controllers | not triaged | Check shared plus button state |
| #449 | Bar disappearing and animation display problem | not triaged | Reproduce or close |
| #439 | Xcode 11 / iOS 13: images shifted or not tappable | old toolchain | Verify on current, close |
| #436, #431 | iOS 13 separator line cannot be hidden or styled | old | Document `shadowImage` through `UITabBarAppearance` |
| #422 | iOS 11+: blank navigation bar | not triaged | Reproduce or close |

Other open issues (feature requests and questions): #826, #787, #612, #607, #561 and older ones.

### 6.3 Fixed recently, verify only

| Bug | Fix | Still to check |
|---|---|---|
| Android badges disappeared when a skin was applied | `d91a94a0f`, 2 tests (not run red before the fix) | on a device |
| Skin style applied on Liquid Glass unlike iOS | `6cde9f177` | HarmonyOS run, screenshots |
| HarmonyOS badge did not follow `anchorWidth` | `c8046c323` | - |
| Android default manager listener lost | `12ed138da` | - |
| Android launch crash from an unescaped regex brace | `d24d47876` and `aed3c8cda` | - |
| Dependency pins unreachable after history rewrite | repinned on #813 and #824 | - |

---

## 7. Working rules

- Read `AGENTS.md`, `docs/instructions/instructions.md`, `docs/instructions/behavioral.md`, and `docs/instructions/git.md` before work.
- Write the code statically first, then one combined test batch, then one push. Log owner prompts in the task log before the work.
- Commits: English Commitizen with an emoji (`git cz`), then the author line used in history. No force push. Never commit lock files that are not already tracked, private files or the WeChat AppID.
- Fetch and compare before every push; another (Mac) session pushes to the same branch.
- Documents check: `py -3 -X utf8 scripts/update-docs-navigation.py` (never edit `docs/README.md` by hand).
- Commands: Android `Example-Android`: `testDebugUnitTest :tabpages:test lintDebug assembleRelease`; after dependency changes `--write-locks dependencies` for all projects. Mini Program: `npm test`. HarmonyOS: `scripts/harmonyos-build.sh`, then ohosTest on an emulator. React Native: `yarn typecheck && yarn test`. Flutter: `flutter test`.
- Shared Windows machine: take the lock directory before heavy builds or emulators; stop emulators only with `adb -s emulator-<port> emu kill`.
- Merges to `master`, deletions, releases and pin moves in other repositories are the owner's decisions.

## 8. Where things are

- Merge readiness, rubric, open defects: [Merge-To-Master.md](../../Merge-To-Master.md)
- SwiftPM slimming and release: [Swift-Package-Slimming.md](../../Swift-Package-Slimming.md), [Swift-Package-On-Demand-Engines.md](../../Swift-Package-On-Demand-Engines.md)
- Task and bug log of the animated item: [Animated-Item.md](../../Animated-Item.md)
- Themes and dark mode: [Theme-Switching.md](../../Theme-Switching.md), [Dark-Mode-Adaptation.md](../../Dark-Mode-Adaptation.md)
- Platforms: [Android-Library.md](../../Android-Library.md), [HarmonyOS-Parity.md](../../HarmonyOS-Parity.md), [WeChat-Mini-Program.md](../../WeChat-Mini-Program.md), [React-Native-Component.md](../../React-Native-Component.md), [Flutter-Component.md](../../Flutter-Component.md)

---

## 9. iOS / Mac addendum (2026-12-04, Mac session). Where it differs from sections 0 to 8, this section wins

### 9.1 Next focus, in order

1. Get all 8 workflows green on one head of PR #824. At `b45cbdf43`: Android, Animation tests, Theme screenshots, Docs navigation and Mini Program succeeded; **iOS, Plus child theme test and Scroll hiding self-test were still queued**. The SwiftPM demo matrix and the SwiftPM lint have never passed on CI's Xcode 26.x (local: Xcode 27.2 only).
2. Tag `1.100.3` on that green head (the owner asked for this release on 2026-12-04; not done). Watch `release.yml`, then resolve the mirror cold for each trait (`[]`, `Lottie`, `Rive`, `PAG`, `SVGA`).
3. Send the tag, mirror commit and source commit to the waiting dependents: CYLTableViewPlaceHolder PR 46, CollectionViewClassifyMenu PR 53, CYLSearchViewController PR 25 (also wants a Flutter git ref), CYLDeallocBlockExecutor PR 55.
4. 1.101.0: engines in product `CYLAnimatedItem` (plan and requirements R1 to R7 in [Swift-Package-On-Demand-Engines.md](../../Swift-Package-On-Demand-Engines.md)). The tag needs the owner.
5. Fix the Flutter plugin under SwiftPM; decide the six CocoaPods demos; retarget or merge PR #813.

### 9.2 Project score (advisor estimate at `b45cbdf43`, CI pending; not a measurement). This replaces the author estimate in section 1

Release standard: all 8 workflows green on one head; no open Critical or Major bug; a published mirror tag checked cold; shipped features checked on a device or emulator on every platform; owner decisions closed; PR #824 merged to `master`; a main-repository tag.

**57 / 100 (pass 60, release 100).**

| Area | Weight | Score | Missed points |
|---|---|---|---|
| iOS core and tests | 20 | 15 | 21 failing tests on iOS 17.5; open badge-before-bar, lost cover, forced-dark key and lens defects; `CYLAnimatedItem` alone registers no engine |
| Other platforms | 20 | 11 | HarmonyOS 2 freezes, right-to-left badge, plus-button taps; colour roles and tint priority not ported; device batch never run; Flutter SwiftPM fails |
| CI on one head | 15 | 7 | no fully green head; SwiftPM jobs unproven on CI; documents-only skip unproven |
| Static analysis | 10 | 7 | Sonar not re-read since 2026-11-26 (97 open then) |
| Examples | 10 | 6 | six iOS demos and Flutter still on CocoaPods; tag-list and flat toggles open |
| Documents | 10 | 8 | stale TODO scores, several task logs still TODO |
| Release | 15 | 3 | `1.100.3` not tagged; #824 not merged; issue 826 reply held; dependents waiting |

Path: green head + published `1.100.3` about 68; `1.101.0`, Flutter SwiftPM and the demos about 76; device batch, freezes, iOS 17.5, Sonar about 88; owner decisions, merge, tag, issue reply 100. SwiftPM feature completeness (separate ledger): 72 now, 77 after `1.100.3`, 89 after rows 13 and 16.

### 9.3 Corrections to the sections above

| Where | Correct statement |
|---|---|
| R5 | `PAGEnterprise` **does** have a Swift package (`libpag/pag-enterprise-ios`, a binary target). Planned for 1.101.0 after checking module name, no download when off, and refusing `PAG` + `PAGEnterprise` together. Lottie 2.5.3 has none. |
| R6 | Traits `PAG` and `SVGA` exist on the branch and pass 6 simulator tests per trait choice (7 choices); **unpublished**. Not checked: frames advancing on screen, duplicate Protobuf symbols, SVGA NOTICE. |
| B10 | An app that reaches this package only through a package declaring `traits: []` does **not** clone `lottie-spm` (Xcode 27.2). A direct Xcode project reference uses the default trait, and any requester's trait applies to the whole graph. |
| Section 0, item 4 | An earlier owner order of 2026-12-04 was "merge every open PR into PR #824, keep one PR". It is not done. Ask the owner which order stands before merging anything. |
| Section 2 | A local ref `xpc` does not exist on GitHub. By `git cherry`: `fix/android-icu-brace-5ef485a5` has 20 patches not in #824, `feat/firebase-remote-config` 24 (other counting methods give other numbers). Compare content before deleting either. |

### 9.4 More open TODO items (iOS and release)

| # | Item | State |
|---|---|---|
| M1 | Issue 826 reply: held until every acceptance command passes and the final head is green; start the reply with the Xcode caveat above | held |
| M2 | CocoaPods demos left, outside CI: root `Example`, `Example-Swift-02`, `Example-Swift-04`, `Example-PAG`, `Example-Rive`, `Example-SwiftUI-Rive` | owner decision |
| M3 | Flutter on SwiftPM: plugin `Package.swift` path `../../../..` breaks through Flutter's symlink; then `'CYLTabBarController/CYLTabBarController.h' file not found`; use the mirror URL and `@import`. Release script part for Flutter too. React Native stays as is | not started |
| M4 | Rows 14, 15: resource bundles at run time; Objective-C `#import <CYLTabBarController/...>` under SwiftPM | not checked |
| M5 | `LottieSwift` alias trait (1.101.0) | not started |
| M6 | CYLDeallocBlockExecutor request item 5: from a fresh clone, `carthage build` and `xcodebuild -list` | not checked |
| M7 | Xcode "Multiple commands produce": no example target shares a name with a package target (21 projects compared); rule is in `AGENTS.md`; not yet proven on CI's older Xcode | verify on CI |
| M8 | The plus-button demo builds a foreground image only under the theme test arguments; other runs keep the background image | by design, know it |
| M9 | Task logs still TODO in Merge-To-Master.md: issue 826, slimming plan, documents-only skip, iOS SwiftPM move, PAG/SVGA release, release script and Flutter, replace pod lint | open |

### 9.5 More owner decisions

| # | Question | Recommendation |
|---|---|---|
| D15 | CocoaPods ships no engine by default; SwiftPM turns `Lottie` on | keep (changing it breaks consumers) |
| D16 | A thin PAG binary repository (PAG on costs about 373 MB clone + 196 MB artifacts) | decide after 1.100.3 |
| D17 | Move or keep the six CocoaPods demos | convert, lowest priority |

### 9.6 More bugs

| # | Bug | Why not fixed | Plan and idea | Docs |
|---|---|---|---|---|
| B30 | Linking only `CYLAnimatedItem` plays no animation (no engine registers) | needs a package layout change | move the five animators into a target of that product (1.101.0) | [On-demand engines](../../Swift-Package-On-Demand-Engines.md) |
| B31 | A **path** package dependency with two requesters asking for different trait sets fails to resolve ("exhausted attempts") | SwiftPM / Xcode behaviour | depend by URL; for local checks use a tagged `file://` copy | same |
| B32 | Flutter plugin fails to build with SwiftPM | see M3 | see M3 | [Slimming](../../Swift-Package-Slimming.md) |
| B33 | iOS 26.x simulators: only the badge tests were run for some changes; Liquid Glass lens, dark-mode and cover defects (B5 to B8) unchanged | not reproduced or cause unknown | as in section 6 | [Merge-To-Master](../../Merge-To-Master.md) |

### 9.7 How to repeat the SwiftPM checks

- `scripts/spm-lint.sh` (replaces `pod lib lint` in CI); `scripts/release.sh` (version, tag check, SwiftPM and Carthage steps).
- `scripts/ci-spm-products.sh` (build and download size per trait); `scripts/ci-spm-runtime.sh` (needs `CYL_SIM_UDID` for your own simulator and `CYL_PAG_SAMPLE`, any `.pag` file, for example one under `Example-Shared/PAGResources`).
- `scripts/spm-xcode-consumers.sh` (real Xcode consumers). UI tests: `STYLE=Default|FlatDesign scripts/plus-child-theme-test.sh "<simulator name>"`, also `theme-screenshots.sh`, `scroll-hide-self-test.sh`.
- Trait union and forwarding check (script not in Git): copy `Package.swift`, `CYLTabBarController`, `LICENSE` into a new git repository, tag it, and depend on it by `file://` URL from two small packages with different `traits:`.
- Push over SSH when HTTPS is slow; use HTTP/1.1 for fetches. Never put a token value in a document, commit or chat.

---

## 10. TODO: uncommitted work saved as patches (2026-12-04, departing developer's Windows machine)

The leftover uncommitted changes and stashes of that machine are saved as patch files in
[docs/wip-patches/20261204](../../wip-patches/20261204). **Nothing is applied to the code, nothing here was built or tested.**
Each row is a TODO: decide to apply (`git apply -3 <patch>`), rewrite, or drop, then delete the patch file.

| TODO | Patch | Taken on top of | Content | Applies to the current head |
|---|---|---|---|---|
| P1 | `tbbis-B.patch` | `6f563ef4f` | Android: do not redraw a Rive tint that is already applied | yes |
| P2 | `tbbis-C.patch` | `6f563ef4f` | Android: staged edit of `CYLTabBar.kt` and the content inset demo; it also deletes `CYLTabBarNightSwitchTest.kt`. Looks like an experiment | no |
| P3 | `cyl-mp.patch` | `419c43238` | Mini Program example: which `cyl-lottie` / `cyl-svga` component two pages use | no |
| P4 | `cyl-wx-824.patch` | `c5ba90a3d` | HarmonyOS badge samples (the vendored lifecycle library changes of that tree are left out: superseded by 1.4.0) | no |
| P5 | `stash-0.patch` | `f45a8f1d1` | Mini Program tab bar draft ("my-index-patch-draft") with two tests | no |
| P6 | `stash-2.patch` | `c5e436e1d` | A HarmonyOS `BuildProfile.ets` (probably generated by the build) | yes |

Left out on purpose:

- A change of the Mini Program example's `package.json` that points at a temporary file on that machine and has local data.
- Lock files and build output (`.cxx` folders, `oh-package-lock.json5`, `package-lock.json`).
- Binary test assets, to keep the repository small: two Rive files of 1.7 MB and 0.8 MB with a NOTICE (Android `example-rive` `assets/riv-test`), four `*.svga.bin` files of the Mini Program example.
- Two 30-byte `index.wxss` files of the example pages `message` and `publish`, and an empty file `CrossPlatform/harmonyos-cyltabbar/C`.
- Changes already in the current head (Flutter examples' Kotlin plugin version, one Flutter Android file).
- The vendored lifecycle library edits of an old tree (superseded by 1.4.0).

TODO P7: local branches with commits that are on no remote branch still exist on that machine (35 of them, mostly built on
the history from before the rewrite). They were **not** pushed: pushing them would bring the removed history back. The newest
ones are `feat/harmony-animated-item-engines-win`, `win-badge-824-launch`, `win-appid-824` (one commit, a WeChat AppID file
rule, waits for the owner), `win-813-merge`, `win-badge-824`. If anything is wanted, cherry-pick it onto the current history
before the machine is handed back.

## 11. TODO: uncommitted work saved as patches (2026-12-04, Mac)

Same folder as section 10: [docs/wip-patches/20261204](../../wip-patches/20261204), files named `mac-*`. **Nothing is applied, built or
tested.** Each row is a TODO: apply (`git apply -3 <patch>`, `gunzip` the `.gz` first), rewrite, or drop, then delete the patch. The local
changes and stashes on the Mac were left in place. The `mac-stash-*` files are old (several predate the Swift migration and still touch
Objective-C files), so expect conflicts; they are kept for reference. The Mac main working tree (`/tmp/xpr/cyl-slim`) had nothing uncommitted.

| TODO | Patch | Taken on top of | Content |
|---|---|---|---|
| Q1 | `mac-agent-rules.patch` | `b10037c6` | reply-greeting rule: name the Git project folder, not the launch folder |
| Q2 | `mac-badge-test.patch` | `6bb91067` | test for a badge set before the tab bar is on screen (open bug B3) |
| Q3 | `mac-ci-local.patch` | `6c0e8edc` | project-file changes of a local CI verification tree (its other changes are already in the head) |
| Q4 | `mac-gif-project.patch` | `357c314b` | `Example-GIF` project-file change |
| Q5 | `mac-stash-0.patch` | stash of `718363f` | HarmonyOS demo and accessibility skill edits |
| Q6 | `mac-stash-1.patch` | Android flat design branch | `AGENTS.md` rules |
| Q7 | `mac-stash-2.patch` | stash of `00daa11` | badge and flat design edits (in-place item updates, #601) |
| Q8 | `mac-stash-3.patch` (stash 4 was identical) | `#636` branch | example plus button |
| Q9 | `mac-stash-5.patch.gz` (stash 6 was identical) | `5f3bb8b` | large plus-button / UI compatibility mode work |
| Q10 | `mac-stash-7.patch`, `mac-stash-8.patch`, `mac-stash-9.patch` | `d0898a3`, `40cd938`, `d0e2e9f` | plus button, `CYLTabBarController.m` and `Podfile`, templates and project files |

Left out: three scratch clones whose index shows every file as deleted (broken checkouts, no work in them).

## 12. TODO: two new tasks of the owner (2026-12-04, Linux cloud session, no Android SDK, no KVM, no Xcode)

Both are registered with their verbatim request, readings and scoring rubric. Nothing in them is finished unless its document says so.

| TODO | Task | Document | Score at registration |
|---|---|---|---|
| A1 | Android only: translate SmartRefreshLayout, android-Ultra-Pull-To-Refresh and SVPullToRefresh to Kotlin under `android/`, merge them into `android/merged`, show them in the Android tab bar, align the API with the iOS SVPullToRefresh | [Android-Merged-Pull-To-Refresh.md](../../Android-Merged-Pull-To-Refresh.md) | 60 / 100 (pass rubric; Kotlin compiles with the stub check, no Android build) |
| A2 | Core (Swift, Mac session): per-library API tables for five Android search libraries, fill the gaps in the core, then Swift examples | [Search-Library-API-Parity.md](../../Search-Library-API-Parity.md) | 0 / 100 |
| A3 | Send the handover link to the colleague: this session has no channel; the owner sends https://github.com/ChenYilong/CYLTabBarController/blob/docs/handover-wip-20261204/docs/todo/20261201/Next-Release-1.100.3-Finish-SwiftPM-Parity-Then-Merge-PR-824-To-Master.md (it breaks if PR #827's branch is deleted after merging) | this section | n/a |
