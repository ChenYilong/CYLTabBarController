# Changelog

## Unreleased

* New: `keepsItemsSymmetric` on the plus button, default true; while it is true the plus button's `index` is ignored. Set it to false to restore the previous layout.
* New: `longPressItems` on each tab and on the plus button (the rows of the long-press card) and the `onTabLongPressItemSelect` callback, which reports the chosen row. Android only so far (written, not run); iOS does not show the rows yet.
