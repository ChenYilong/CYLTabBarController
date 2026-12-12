---
name: cyl-resources
description: "Resource images of CYLTabBarController's core libraries, the same on every platform. Use when adding, replacing or removing an image, icon or GIF in a core resource bundle or package, or when a platform shows a different built-in image than iOS."
---

# Resource images

Rules: [resources](../../../docs/instructions/resources.md) (tag `resources`). The iOS core bundles are the source.

## Do

1. Change the image in `CYLTabBarController/CYLAnimatedItem/Resources/CYLAnimatedItem.bundle` or `CYLTabBarController/Resources/CYLTabBarController.bundle`.
2. Copy that file, byte for byte, to each platform's core package. The paths are the `COPIES` table of `scripts/check-resource-parity.py`; add a row for a new image.
3. Keep tints outside the pixels: Android's placeholder is `drawable/cyl_animated_item_placeholder.xml`, a wrapper that shows the copied PNGs tinted, at 24 dp.
4. List new files in the package's `POLICY.md`.
5. Run `python3 scripts/check-resource-parity.py`.

## Launch picture

The non-iOS examples show the iOS asset `CYLTabBar`. After it changes, run `python3 scripts/sync-launch-screens.py` and the same command with
`--check`. Platform limits: the "Launch screen" section of the rules.

## Limits

- React Native and Flutter have no copies: their Android builds compile the Android resources and their iOS builds use the pods.
- The check covers the images of the two iOS core bundles. Images that exist only on another platform (for example `cyl_tab_more.xml` on Android) and example app images are outside it.
