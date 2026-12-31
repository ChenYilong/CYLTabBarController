# Deferred Swift localization names / 暂缓处理的 Swift 本地化名称

## TODO

[EN] Decision (owner): ship with these names deferred, with this note only. The names stay as they are in 1.120.0. A fix is a
later point, not part of this release.

[CN] 决定（owner）：暂缓处理这些名称并照常发布，只记录本说明。这些名称在 1.120.0 中保持原样。修复留待以后，不在本次发布中。

[EN] `CYLLocalizedString` and `CYLLocalizedStringForLanguage` (the `NSString` names exposed to Swift): calling them from
another module crashes the Swift compiler on Xcode 26.2 and 26.3 (`SILFunction` type mismatch, `Optional` versus non-optional
`NSString`). Seen in the framework and CocoaPods builds. On Xcode 26.6 the same calls built.

[CN] `CYLLocalizedString` 与 `CYLLocalizedStringForLanguage`（暴露给 Swift 的 `NSString` 名称）：从另一个模块调用它们，会使
Xcode 26.2 和 26.3 的 Swift 编译器崩溃（`SILFunction` 类型不匹配，`Optional` 与非可选的 `NSString`）。在 framework 构建和
CocoaPods 构建中出现。在 Xcode 26.6 上，同样的调用可以编译通过。

[EN] `CYLLocalizationLanguage`: no crash is shown. It is untested, because the probe did not exercise it: the plain name was
not referenced, and the force-unwrap and optional-chaining forms do not compile because the value is a non-optional `String`.

[CN] `CYLLocalizationLanguage`：没有显示出崩溃。它尚未经过测试，因为探测代码没有覆盖到它：没有引用不带后缀的名称；而强制解包和
可选链写法无法编译，因为该值是非可选的 `String`。
