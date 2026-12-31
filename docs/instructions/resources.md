# Resource files (tag: `resources`)

Full text of the `resources` rules. [AGENTS.md](../../AGENTS.md#resource-files-tag-resources) keeps the summary of this tag;
read this file when a task touches the tag. Added by the owner on 2026-11-30 (the owner's words, translated from Chinese:
"Create or update a resource files tag: keep resource images the same on all platforms; copy the iOS icons to the
cross-platform side, into the resource packages of the core code, and fix inconsistent resource images.").

## Rule

1. **One source.** The images of the iOS core bundles (`CYLAnimatedItem.bundle`, `CYLTabBarController.bundle`) are the source.
2. **Every core ships the same bytes.** Copy the iOS file; never redraw, re-export or re-compress it. A platform that needs
   another look (a tint) applies it in code or in a wrapper resource, not by changing the pixels.
3. **Core packages, not examples.** The copy goes into the resources of the platform's core library:

   | Platform | Place | Notes |
   |:---|:---|:---|
   | Android | the module's `src/main/res/` | An image drawn at its own size: `drawable-xhdpi` = @2x, `drawable-xxhdpi` = @3x. An image the code scales to a size it sets: `drawable-nodpi`. Other files: `raw` |
   | HarmonyOS | the module's `src/main/resources/base/media/`; a GIF in `rawfile/` | |
   | WeChat Mini Program | the component's own folder under `src/` | The package counts toward the app's package size: report large files to the owner first |
   | React Native, Flutter | no copy | The Android build compiles the Android core resources; the iOS build uses the pods |

4. **Same change.** Adding, replacing or removing an image in an iOS core bundle updates every platform, the table in
   `scripts/check-resource-parity.py` and each package's `POLICY.md` contents list in the same change.
5. **Check.** `python3 scripts/check-resource-parity.py` compares the bytes and fails on an iOS core image that has no copies
   listed. It runs on any system and needs no platform toolchain.

## Launch screen

Added by the owner on 2026-11-30: the launch screen is the same everywhere and never a blank page. The owner then chose the picture
for this repository (translated: "this repository uses the CYLTabBar logo").

- **Source:** the iOS asset `Example/Images.xcassets/CYLTabBar.imageset/CYLTabBar.png`, shown as the iOS launch storyboards show
  it: aspect fit on white.
- **Generator:** `python3 scripts/sync-launch-screens.py` writes the launch resources of every non-iOS example;
  `--check` compares them and the wiring. Do not edit the generated files by hand.
- **Wiring:** the launcher activity uses the launch theme and switches to the app theme before `super.onCreate`.
- **Platform limits** (not worked around):

  | Platform | What the system lets the app show |
  |:---|:---|
  | Android 11 and earlier | the logo, centred on white, 360 dp wide |
  | Android 12 and later | first the system splash screen: only a centred icon (here the logo, 104 dp wide in the drawable) on white; then the window background with the 360 dp logo until the first frame, which can be too short to see |
  | HarmonyOS | the start window: a centred icon on white, the logo 768 px wide on a square canvas (drawn at its pixel size, the 2354 px picture was cropped left and right) |
  | WeChat Mini Program | nothing: WeChat draws the loading page |
  | iOS, including the iOS apps of the React Native and Flutter examples | the storyboards with the same logo; not written by this script |

Skill: `docs/instructions/skills/cyl-resources/SKILL.md`.

启动页实拍（Android 原生 4 个示例与鸿蒙示例；暗黑模式也是白底，因为 logo 图本身是白底）。Launch screens on the Android and HarmonyOS examples; white in dark mode too, because the art is white.

Android API 37 emulator (CYL_Second_API_37, assembleDebug) and HarmonyOS 6.0.0.112 Mate 70 Pro emulator (hvigor), Windows 11, CYLTabBarController 9cb6a1b3 with the uncommitted changes committed with this image, feat/harmony-animated-item-engines, 2026-11-30. Purpose: CYLTabBar logo on the launch screen

![Launch screens with the CYLTabBar logo, Android and HarmonyOS](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/launch-screen-logo-android-harmonyos.png)

React Native 与 Flutter 主示例的启动页（第二个 Windows 会话拍摄）。Launch screens of the React Native and Flutter main examples (taken by a second Windows session).

Android API 37 emulator (1080x2400, headless), Windows 11, CYLTabBarController e4647950, 2026-11-30. Purpose: React Native and Flutter Android launch screens

![Launch screens of the React Native and Flutter Android examples](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/launch-screen-android-rn-flutter.png)

Android API 37 emulator (1080x2400, headless), Windows 11, CYLTabBarController b1836328, 2026-11-30. Purpose: launch screens of the PAG and Rive examples (React Native, Flutter)

![Launch screens of the React Native and Flutter PAG and Rive examples on Android](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/launch-screen-android-rn-flutter-pag-rive.png)
