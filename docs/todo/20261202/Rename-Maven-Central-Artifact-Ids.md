# Rename the Maven Central artifactIds (owner's order 2026-12-08)

Same branch, PR and release as the Flutter package rename (`refactor/flutter-cyl-tab-bar-controller`, PR #840): one release, 1.101.1.
Only artifact names change, no code. Central cannot rename or delete a component, so the new artifactIds are published and the old ones get no
new versions (no relocation POMs). groupId `io.github.chenyilong`, Gradle module names, Kotlin packages and namespaces are unchanged.

| Old artifactId | New artifactId |
|:---|:---|
| `cyltabbarcontroller-utils` | `cyl-utils` |
| `cyltabbarcontroller-badge` | `cyl-badge` |
| `cyltabbarcontroller-animateditem` | `cyl-animated-item` |
| `cyltabbarcontroller` | `cyl-tab-bar-controller` |
| `cyltabbarcontroller-pages` | `cyl-tab-bar-controller-pages` |

Changed: `artifactId =` in the five publishing blocks; every `io.github.chenyilong:<old>` string (Flutter and React Native Android halves, whose default
`cylAndroidVersion` is now 1.101.1 because the new artifacts do not exist at 1.101.0); `scripts/publish-android.sh` (bundle check now covers all five
artifacts) and `scripts/publish-platforms.sh` (the already-published URL), `scripts/check-license-notices.py`; README and docs. This repository has no
`substitute(module(...))` rule (the other repositories do). Kept: `scripts/cyltabbarcontroller-xcframework.sh`, the SwiftPM package identity
`cyltabbarcontroller`, bundle ids `com.cyltabbarcontroller.*`, the `.invalid` URLs.

## Checks

| Item | State |
|:---|:---|
| `git grep -nE 'cyltabbarcontroller(-utils\|-badge\|-animateditem\|-pages)?[":]'` | only the SwiftPM identity line in `Swift-Package-Slimming.md`, this log and the migration notes |
| Staging bundle (`scripts/publish-android.sh staging`, 125 files, five artifacts) unzipped | every POM artifactId is in the table; no POM or module file contains an old id; the bundle check (sources, javadoc, checksums, POM tags) passes for all five |
| Fresh consumer app (`flutter create`, only `implementation("io.github.chenyilong:cyl-tab-bar-controller:1.101.1")`, mavenLocal) | `:app:dependencies --configuration debugRuntimeClasspath` lists cyl-tab-bar-controller, -pages, cyl-animated-item, cyl-badge, cyl-utils at 1.101.1 and no old coordinate; `flutter build apk --debug` passes |
| Unit tests and lint | `scripts/publish-android.sh local` ran `:tabpages:test :cyl*:lintRelease :cylanimateditem:testDebugUnitTest :cyltabbar:testDebugUnitTest`: BUILD SUCCESSFUL |
| Publish: tag by `scripts/release.sh tag`, the owner Drops any VALIDATED old-name deployment, then presses Publish | TODO, the owner |
