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

Skill: `.agents/skills/cyl-resources/SKILL.md`.
