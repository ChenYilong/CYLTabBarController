# Package-name consistency across all registries (owner's order 2026-12-08)

Replaces the Flutter-only and Maven-only prompts; same branch (`refactor/flutter-cyl-tab-bar-controller`), same PR (#840), one release tag, 1.101.1.
Only package names change, no code. Registries cannot rename: new names are published, old ones get no new versions (pub.dev discontinued with a
Suggested replacement, npm deprecated, Maven and ohpm nothing, no relocation POMs). Earlier logs: [Flutter](Rename-Flutter-Package-flutter_cyltabbar-To-cyl_tab_bar_controller.md), [Maven](Rename-Maven-Central-Artifact-Ids.md).

| Registry | Old name | New name |
|:---|:---|:---|
| pub.dev | `flutter_cyltabbar` | `cyl_tab_bar_controller` |
| pub.dev | `flutter_cyltabbar_ohos` (not published, `publish_to: none`) | `cyl_tab_bar_controller_ohos` |
| Maven Central | `cyltabbarcontroller`, `-utils`, `-badge`, `-animateditem`, `-pages` | `cyl-tab-bar-controller`, `cyl-utils`, `cyl-badge`, `cyl-animated-item`, `cyl-tab-bar-controller-pages` |
| npm | `cyl-tabbar-miniprogram` | `cyl-tab-bar-controller-miniprogram` |
| npm | `cyl-gif-miniprogram`, `cyl-lottie-miniprogram`, `cyl-pag-miniprogram`, `cyl-rive-miniprogram`, `cyl-svga-miniprogram` | `cyl-animated-item-gif-miniprogram`, `cyl-animated-item-lottie-miniprogram`, `cyl-animated-item-pag-miniprogram`, `cyl-animated-item-rive-miniprogram`, `cyl-animated-item-svga-miniprogram` |
| npm | `react-native-cyltabbar` | `cyl-tab-bar-controller-react-native` |
| ohpm (unpublished) | `cyltabbar`, `cylbadge`, `cylutils`, `cylanimateditem` | `cyl-tab-bar-controller`, `cyl-badge`, `cyl-utils`, `cyl-animated-item` |
| ohpm (unpublished) | `cylanimateditem_lottie`, `cylanimateditem_pag`, `cylanimateditem_rive` | `cyl-animated-item-lottie`, `cyl-animated-item-pag`, `cyl-animated-item-rive` |
| ohpm (unpublished) | `cylanimateditemrive` (the shared Rive engine and animation builder; collided with `cylanimateditem_rive`) | `cyl-animated-item-rive-engine` |
| ohpm (unpublished) | `cyldeallocblockexecutor` (vendored) | `cyl-dealloc-block-executor` (name only; the re-import from CYLDeallocBlockExecutor after its rename is still TODO) |

Changed: manifest names; references (oh-package.json5 dependency keys and lock files, `.ets`/`.ts`/`.mjs` import specifiers, Dart imports, RN example
imports and Gradle project name checks, tsconfig path alias, license check, workflow step names, docs and READMEs). Kept: the repository folders,
Gradle module names, `module.json5` and `build-profile.json5` names, RN podspec and SwiftPM names (Cyltabbar), the source-code error strings of the RN
package, the examples' own names, `react-native-cyltabbar-source` (an exports condition, not a package name).
One value that is both a package name and a runtime path was changed with it: the mini program wasm default paths `/cyl-animated-item-pag-miniprogram/libpag.wasm.br`
and `/cyl-animated-item-rive-miniprogram/rive.wasm.br` (the directory the app copies the asset to is the npm package name).
UNVERIFIED: ohpm accepting hyphens (the order says: if it rejects them, underscores for all ohpm names); the HarmonyOS build.

## Checks

| Item | State |
|:---|:---|
| `git grep` for every old name | TODO |
| Mini program `npm test` (both packages with tests) | TODO |
| `npm pack` of the RN package, install into a fresh RN app, Android build | TODO |
| RN iOS build | TODO, Mac session |
| HarmonyOS build | TODO, UNVERIFIED until built |
| Publish: pub.dev first versions by hand, automated publishing, Central Publish, npm first versions, `npm deprecate` of the old names | TODO, the owner approves each |

## Follow-up: deep import missed in 1.101.1 (2026-12-08)

Found by the CollectionViewClassifyMenu session on macOS (DevEco 6.0.1): `cyltabbar/src/main/ets/CYLGIFImagePlayback.ts` imported `cylanimateditem/src/main/ets/CYLAnimatedItemGIFTiming`, a deep import with a `/` suffix that the exact-specifier replacement did not match, so `:entry:default@CompileArkTS` failed with 10505001. Fixed to `cyl-animated-item/src/main/ets/...` together with the Node test resolve hook `cyltabbar/test/cyl-ts-resolve.mjs`. `git grep` for a quote, an old ohpm name and `/` now finds nothing. Node tests: cyltabbar 6, cylanimateditem 146, cylbadge 8 pass. A tag with the fix (1.101.2) needs the owner's approval. Also noted by the same session: the vendored `cyl-dealloc-block-executor` is CYLDeallocBlockExecutor 7c636dde (1.4.0 code) under the new name, not 1.5.2.
