# iOS, macOS only: Xcode, simulator, local builds (tag: `macos`)

Full text of the `macos` rules. [AGENTS.md](../../AGENTS.md#ios-macos-only-xcode-simulator-local-builds-tag-macos) keeps the summary of this tag;
read this file when a task touches the tag. Moved verbatim from AGENTS.md on 2026-11-22 (instruction files are organized
by tag; agent files are 200 lines or less, full-text tag files like this one may be longer: see [instructions.md](instructions.md)).

**Superseded 2026-12-27 (owner):** where this file says "the ObjC example", read the root example `Example/`, in whatever
language it is written; the project format, app icon and launch screen rules stay. Native iOS examples must have no
Objective-C code and no `Podfile` ([examples.md](examples.md)).

- **Xcode project files** keep the ObjC example's format (`objectVersion = 46`, `compatibilityVersion = "Xcode 3.2"`, no folder sync, deployment target below 27), or CI on Xcode 26 fails. Check before committing any `.xcodeproj` change. Full rules: the `cyl-xcode-compat` skill.
- **Clean before every build and run**: build into an empty derived data folder (delete it first, or pass a new
  `-derivedDataPath`), for apps, tests and scripts alike. The root demo does not relink after a change in the
  library only, so a reused build tests an old binary and its result means nothing (2026-11-09: two experiments ran
  stale code). Confirm a new symbol is in the app (`strings <app>/<binary> | grep <symbol>`) when in doubt.
- **Simulator**: run `scripts/free-ram.sh` before every simulator use. Details and common failures: the `cyl-verify` skill.
- **Releasing RAM by hand** (a developer step, never an agent step unless the owner asks): [docs/Release-RAM.md](../Release-RAM.md) with `scripts/release-ram.sh` (macOS) and `scripts/release-ram.ps1` (Windows); it quits apps and restarts simulators, so run it only when no session is debugging, and never shut down simulators of other sessions.

## Xcode projects: packages, app icon, launch screen

Whenever you work on a project that runs in Xcode (a demo, an example), check these and fix what is missing:

1. **Dependencies are Swift packages** (owner, 2026-12-06): no Podfile. A local `relativePath` or a release tag; non-default traits through
   a local wrapper package.
2. **Deployment target** 15.0 (React Native: its own minimum).
3. **App icon and launch screen.** If the project has no app icon or no launch screen, copy them from the ObjC example
   (`Example/CYLTabBarControllerDemo.xcodeproj`). Look at every asset catalog the target compiles, not only its own folder:
   several demos share another demo's catalog (`Example-Rive` and RN `example-rive` use `Example-SwiftUI-Rive`'s, RN
   `example-pag` uses `Example-PAG`'s), and a second `AppIcon` set makes actool warn "used by multiple app icon sets".
   A launch screen can also be a build setting (`INFOPLIST_KEY_UILaunchStoryboardName`); `UILaunchScreen_Generation`
   alone is a blank screen and counts as none.
   - App icon: `Example/Images.xcassets/AppIcon.appiconset`, copied into the project's asset catalog; set
     `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`.
   - Launch screen: `Example/Base.lproj/LaunchScreen.storyboard` and the image it shows,
     `Example/Images.xcassets/CYLTabBar.imageset`; set `UILaunchStoryboardName` to `LaunchScreen` in the Info.plist.
   - Add the copied files to the target, keeping the project format of the `cyl-xcode-compat` skill (explicit file
     lists, no folder sync).

4. **No copied sources.** SonarCloud counts every copied file as duplicated code. Before copying a file from another
   demo, reference it instead:
   - The HealthyHome demos (`Example-SwiftUI`, `Example-Swift-Carthage`, `Example-PAG`, `Example-Swift-SwiftManager`)
     compile the sources of `Example-Swift-03/HealthyHome` (file references with `sourceTree = SOURCE_ROOT` and a
     `../Example-Swift-03/HealthyHome/…` path). A demo-specific difference goes into that file behind a Swift compile
     condition set only in that demo's app target (`SWIFT_ACTIVE_COMPILATION_CONDITIONS = "$(inherited) …"`):
     `CYL_DEMO_PAG`, `CYL_DEMO_SWIFTUI`, `CYL_DEMO_FLATDESIGN_DELEGATE` (the FlatDesign delegate of Carthage and PAG).
   - Sources shared by unrelated demos go into `Example-Shared/` (e.g. `CYLPlusButtonSubclass+Layout.swift`, used by
     Example-Swift and Example-Swift-02; each keeps its own `plusButton()`). React Native examples reference
     `example/ios/…` (e.g. `SceneDelegate.swift`).
   - The sample configuration files are in `Example-Shared/Configurations/`, bundled as a folder reference.
   - Test helpers shared by several test files go into one file (Android: `CYLTestSupport.kt`; scripts:
     `scripts/configuration-tests/confined_paths.py`).

## Simulator run rules (added 2026-11-25)

- **Read this before every simulator run**; the root `AGENTS.md` and `instructions.md` point here.
- **After a simulator test or screenshot run ends, immediately kill the app and the simulator processes; start them again only when needed. Never leave an app running or a simulator booted after the task is done.**
- Stop the app with `xcrun simctl terminate <UDID> <bundle id>` and the simulator with `xcrun simctl shutdown <UDID>`, by the UDID of a simulator you booted yourself. Never `simctl shutdown all`: simulators are shared with other sessions. Kill only the Simulator.app, `xcodebuild` and `xcrun` processes you started; leave other sessions' processes alone.
- Do it as the last step of the run, after the screenshots are saved and checked, also when the run failed or was cancelled (use a trap or a final step). Boot again only when the next run needs it.
- A task is not done while an app it launched is still running or a simulator it booted is still up; say in the report that they were stopped.
- The matching skill text is in `cyl-verify`, "Running the simulator".
