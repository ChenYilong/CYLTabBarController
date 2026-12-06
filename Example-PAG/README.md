# [CN]CYLTabBarController PAG 动画示例
# [EN]CYLTabBarController PAG animation demo

| 中文 | English |
|:---|:---|
| 本示例由 `Example-Swift-03` 复制而来，Tab 图标改用 PAG 动画（腾讯 libpag，[#604](https://github.com/ChenYilong/CYLTabBarController/issues/604)）：trait `PAG`，Tab 属性使用 `CYLTabBarItemsAttributesAddingPAGFiles` 与 `CYLTabBarPAGSize`。说明见 [docs/PAG-Animation.md](../docs/PAG-Animation.md)。 | Copied from `Example-Swift-03`, with PAG tab icons (Tencent libpag, [#604](https://github.com/ChenYilong/CYLTabBarController/issues/604)): trait `PAG`, and the tab attributes use `CYLTabBarItemsAttributesAddingPAGFiles` and `CYLTabBarPAGSize`. See [docs/PAG-Animation.md](../docs/PAG-Animation.md). |
| 运行：打开 `HealthyHome.xcodeproj`（SwiftPM，未验证）；先执行 `python3 ../scripts/fetch-animation-resources.py PAGResources`。 | To run: open `HealthyHome.xcodeproj` (SwiftPM, unverified); run `python3 ../scripts/fetch-animation-resources.py PAGResources` first. |
| 4 个 Tab 使用的 `.pag` 文件（`Example-Shared/PAGResources/tab-icons` 中的 `tab_home`、`tab_health`、`tab_moments`、`tab_me`，取自 Tencent/libpag 与 libpag/pag-ios 的官方示例，Apache License 2.0，由 `scripts/fetch-animation-resources.py` 下载。 | The `.pag` files of the 4 tabs (`1`, `2`, `22` and `test2` in `Example-Shared/PAGResources/pag-ios`, from [libpag/pag-ios](https://github.com/libpag/pag-ios), Apache License 2.0) are not in the repository: `pod install` downloads them from the Podfile's `pre_install` (`scripts/fetch-animation-resources.py`, pinned and SHA-256 checked). |
