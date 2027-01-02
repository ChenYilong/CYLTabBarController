# Changelog

## Unreleased

* New: `answeredTapNumber`, and the third argument of `onTabSelect` (`tapNumber`): the number of each tap goes out with `onTabSelect`, and an answer to an older tap is not applied (Android and iOS). Leave `answeredTapNumber` out (0) when the app chooses the tab itself.
* Changed on iOS, as on Android: the selection is applied only when `selectedIndex` or `answeredTapNumber` changes. A render in which neither changed applies nothing; before, a change of another prop moved the tab back to the old index. To decline a tap, keep the index and pass the new `tapNumber` back as `answeredTapNumber`.
* Requires a CYLTabBarController release with `tapNumber` and `answeredTapNumber`: 1.110.0 and master's 1.130.0 do not have them. With an older core the number of `onTabSelect` is 0 on iOS, a late answer applies as before, and declining a tap cannot be enforced.
* New: `keepsItemsSymmetric` on the plus button, default true; while it is true the plus button's `index` is ignored. Set it to false to restore the previous layout.
* Changed: with a plus button and `keepsItemsSymmetric` true, an odd number of tabs, three or more, now folds into "More".
* Release: raise the native pins by hand: `Package.swift` takes `CYLTabBarController-Swift` from 1.100.6, Android `cylAndroidVersion` is 1.101.1, and `Cyltabbar.podspec` depends on `CYLTabBarController` with no version today.
