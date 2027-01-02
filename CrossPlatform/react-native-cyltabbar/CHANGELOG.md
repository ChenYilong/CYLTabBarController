# Changelog

## Unreleased

* New: `keepsItemsSymmetric` on the plus button, default true; while it is true the plus button's `index` is ignored. Set it to false to restore the previous layout.
* Changed: with a plus button and `keepsItemsSymmetric` true, an odd number of tabs, three or more, now folds into "More".
* Release: raise the native pins by hand: `Package.swift` takes `CYLTabBarController-Swift` from 1.100.6, Android `cylAndroidVersion` is 1.101.1, and `Cyltabbar.podspec` depends on `CYLTabBarController` with no version today.
