<p align="center"><a href="https://github.com/ChenYilong/CYLTabBarController"><img src="https://repository-images.githubusercontent.com/44896762/c1d6e880-a8d8-11e9-8bb4-2da8ebc06f0a"></a></p>


# [CN]CYLTabBarController【一行代码实现 Lottie 动画 TabBar】iOS27+ Tested
# [EN]CYLTabBarController [An animated tabBar supported by Lottie with one line of code]

## [CN]首选集成方式：用 Skills 让 AI 帮你集成（2 分钟）
## [EN]Preferred way to integrate: let your AI tool do it with a skill (2 minutes)

| 中文 | English |
|:---|:---|
| 第三方 App 可把 [`docs/skills/cyl-integrate/SKILL.md`](docs/skills/cyl-integrate/SKILL.md) 交给自己的 AI 编程工具（Claude Code、Codex 等）。这个文件可以单独复制使用，不依赖本仓库的其他文件。Claude Code 一行命令安装：`mkdir -p .claude/skills/cyl-integrate && curl -fsSL https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/master/docs/skills/cyl-integrate/SKILL.md -o .claude/skills/cyl-integrate/SKILL.md`（放到 `~/.claude/skills/` 则所有工程可用），然后说「用 cyl-integrate 集成 CYLTabBarController」。其他工具：把该文件的内容贴给它，或让它先读这个文件。合并之前该文件只在分支 `claude/cyl-integrate-skill` 上，请把命令里的 `master` 换成这个分支名。内容：用哪个镜像网址与产品、各 trait 的含义、各 Swift 版本会下载什么、已知的解析与链接问题、如何验证，以及同系列库 CollectionViewClassifyMenu、CYLTableViewPlaceHolder、CYLSearchViewController 的接入方式。每条事实都标注了读到、运行过或未验证。 | Third-party apps can give [`docs/skills/cyl-integrate/SKILL.md`](docs/skills/cyl-integrate/SKILL.md) to their AI coding tool (Claude Code, Codex, ...). The file works when copied out alone: it needs no other file of this repository. One-line install for Claude Code: `mkdir -p .claude/skills/cyl-integrate && curl -fsSL https://raw.githubusercontent.com/ChenYilong/CYLTabBarController/master/docs/skills/cyl-integrate/SKILL.md -o .claude/skills/cyl-integrate/SKILL.md` (use `~/.claude/skills/` for every project), then say "integrate CYLTabBarController with cyl-integrate". Other tools: paste the file's content, or tell the tool to read it first. Until it is merged the file exists only on the branch `claude/cyl-integrate-skill`: replace `master` in the command with that branch name. It covers which mirror URL and product to use, what each trait means, what each Swift version downloads, the known resolve and link problems, how to verify, and how the sibling libraries CollectionViewClassifyMenu, CYLTableViewPlaceHolder and CYLSearchViewController depend on this library. Every fact is marked as read, ran or unverified. |

> 不用 AI 工具？向下看「快速开始」。 / No AI tool? See "Quick start" below.



<p align="center">
<a href="https://github.com/ChenYilong/CYLTabBarController/blob/master/CYLTabBarController.podspec"><img src="https://img.shields.io/badge/Pod-GetLatestVersion-green.svg?style=flat"></a>
<a href=""><img src="https://img.shields.io/badge/Swift-core-orange.svg"></a>
<a href=""><img src="https://img.shields.io/badge/platform-iOS%2015.0%2B-ff69b5152950834.svg"></a>
<a href="https://github.com/ChenYilong/CYLTabBarController/blob/master/LICENSE"><img src="https://img.shields.io/badge/license-MIT-green.svg?style=flat"></a>

</p>


<p align="center">
<a href="https://github.com/ChenYilong/iOSBlog/issues/21"><img src="https://img.shields.io/static/v1.svg?label=QQ%E3%80%81Telegram%20Group&color=blue&message=%E7%82%B9%E5%87%BB%E8%8E%B7%E5%8F%96QQ%E3%80%81Telegram%E7%BE%A4%E4%BF%A1%E6%81%AF%20%2F%20Join%20the%20QQ%20or%20Telegram%20groups&color=green"></a>
</p>

<p align="center">
<a href="https://github.com/ChenYilong/CYLTabBarController/releases.atom"><img src="https://img.shields.io/badge/RSS feed (full text feed)-订阅仓库版本更新 %2F Subscribe to releases-yellow.svg"></a>
</p>

<p align="center">
<a href="https://github.com/ChenYilong/iOSBlog/releases.atom"><img src="https://img.shields.io/badge/RSS feed (full text feed)-订阅我的博客更新 %2F Subscribe to my blog-yellow.svg"></a>
</p>


<p align="center"><a href="https://mp.weixin.qq.com/s/A4e5h3xgIEh6PInf1Rjqsw"><img src="http://ww4.sinaimg.cn/large/006tNc79ly1g5zsnmaw40g30go04ck08.gif"></a></p>

<p align="center">
 <a href="http://ww2.sinaimg.cn/large/006tNc79ly1g5et6q6sm5j30go0goaar.jpg"><img src="http://ww1.sinaimg.cn/large/006tNc79ly1g5esb5j4oaj300w00rdfn.jpg"></a>
<a href="http://weibo.com/luohanchenyilong"><img src="https://tva1.sinaimg.cn/large/006y8mN6ly1g6um2edt3jj300w00q3y9.jpg"></a>
<a href="https://twitter.com/iOSChenYilong"><img src="http://ww3.sinaimg.cn/large/006tNc79ly1g5erhikv2kj300w00wgld.jpg"></a>
<a href="https://github.com/ChenYilong"><img src="http://ww3.sinaimg.cn/large/006tNc79gy1g5ercvzgxzj300w00wmwx.jpg"></a>
<a href="https://qm.qq.com/cgi-bin/qm/qr?k=SEdIYBh52YzquCEo8cmPwgkko1VgSAlw&authKey=sGcG%2BGB81DW%2Ba8v3dCufFSNoxhykAU61Uz%2B%2BqDiKQN2BGHP2xHYVI2tc0Cah2lpu"><img src="http://ww1.sinaimg.cn/large/006tNc79ly1g5euf38fedj300w00wjr5.jpg"></a>
<a href="https://t.me/iosobjc"><img src="http://ww2.sinaimg.cn/large/006tNc79ly1g5eus39934j300w00w0r1.jpg"></a>
<a href="http://s.zhihu.com/BU5Mp"><img src="http://ww4.sinaimg.cn/large/006tNc79ly1g5eu9melwaj300w00w3ya.jpg"></a>
</p>


--------------------------------------------

## [CN]阅读须知
## [EN]Before Reading

| 中文 | English |
|:---|:---|
| `[CN]` 表示中文内容。 | `[CN]` indicates Chinese content. |
| `[EN]` 表示英文内容。 | `[EN]` indicates English content. |
| [点此获取 QQ 群、Telegram 群交流信息](https://github.com/ChenYilong/iOSBlog/issues/21)。 | [Join the QQ or Telegram groups](https://github.com/ChenYilong/iOSBlog/issues/21). |
| 遇到使用问题，请先查阅 [常见问题（docs/FAQ.md）](docs/FAQ.md)；bug 与新需求请提交 issue。 | For usage questions, see the [FAQ (docs/FAQ.md)](docs/FAQ.md) first; report bugs and feature requests as issues. |
| 本 README 完整提供中英文：标题成对出现，正文为中英文对照表格；下方「导航」为双语目录，「文档索引」列出 `docs/` 中的全部文档，二者均由脚本自动生成。阅读方式见 [docs/Bilingual-Documentation.md](docs/Bilingual-Documentation.md)（[#42](https://github.com/ChenYilong/CYLTabBarController/issues/42)）。 | This README is fully bilingual: headings come in pairs and the text is in Chinese–English tables; "CONTENTS" below is a bilingual table of contents and "Documentation index" lists every document in `docs/`, both generated by a script. See [docs/Bilingual-Documentation.md](docs/Bilingual-Documentation.md) for how to read it ([#42](https://github.com/ChenYilong/CYLTabBarController/issues/42)). |
| 贡献代码前请阅读 [AGENTS.md](AGENTS.md)：每个新功能都需要中英文双语文档（`docs/` 中一份、README 中一份），截图与附件放在相应的 `assets/` 目录。 | Before contributing, read [AGENTS.md](AGENTS.md): every new feature needs bilingual documentation (one in `docs/`, one in the README), with screenshots and attachments in the matching `assets/` folder. |

<details>
<summary>双语目录截图 / Screenshot of the bilingual contents</summary>

<img src="assets/readme-bilingual-contents.png" width="480" alt="双语目录 / Bilingual contents">

</details>

## [CN]最新版本预览
## [EN]Preview of the latest version

Preview of the latest version on iOS 27+

### [CN]1.100.0 新增功能
### [EN]What's new in 1.100.0

| 中文 | English |
|:---|:---|
| 1.100.0 包含自 1.99.72 以来的全部改动。升级：CocoaPods Trunk 自 2026-12-02 起只读，1.100.0 不在 trunk 上：在 Podfile 中按 git tag 引用（见第一步）（Carthage：`github "ChenYilong/CYLTabBarController" ~> 1.100.0`）。注意 `~> 1.99.0` 只会安装 1.99.x，不会升级到 1.100.0。下面是主要内容，每项的完整说明见本节之后的列表与链接的文档。 | 1.100.0 contains every change since 1.99.72. To upgrade: CocoaPods Trunk is read-only since 2026-12-02, so 1.100.0 is not on trunk: name it by git tag in the Podfile (see Step 1) (Carthage: `github "ChenYilong/CYLTabBarController" ~> 1.100.0`). Note that `~> 1.99.0` installs 1.99.x only and never 1.100.0. The highlights are below; each one is described in full in the list after this section and in the linked documents. |
| ✅ **Tab 图标动画：Lottie、PAG、Rive、GIF**（[#782](https://github.com/ChenYilong/CYLTabBarController/pull/782)）：四种动画用法相同，各自是独立子库（`pod 'CYLTabBarController/PAG'`、`/Rive`、`/GIF`），共用 `CYLTabBarItemAnimation`，Core 不依赖它们；同一个 TabBar 中可以只有部分 Tab 有动画。页面修改自己的 `title` 时，经典 TabBar 会新建 Tab 按钮，新按钮现在会重新获得该 Tab 的动画（[#605](https://github.com/ChenYilong/CYLTabBarController/issues/605)）。先看 [Tab 动画接入指南](docs/Tab-Icon-Animation-Quick-Start.md)，再看 [Tab 图标动画](docs/Tab-Bar-Item-Animation.md)、[PAG](docs/PAG-Animation.md)、[Rive](docs/Rive-Animation.md)、[GIF](docs/GIF-Animation.md) 与 [部分 Tab 有动画](docs/Per-Tab-Animation.md)。 | ✅ **Tab icon animations: Lottie, PAG, Rive and GIF** ([#782](https://github.com/ChenYilong/CYLTabBarController/pull/782)): the four are used the same way, each is its own subspec (`pod 'CYLTabBarController/PAG'`, `/Rive`, `/GIF`), they share `CYLTabBarItemAnimation`, and Core does not depend on them; a tab bar can animate only some of its tabs. When a page changes its own `title`, the classic tab bar makes a new tab button, and the new button now gets the tab's animation back ([#605](https://github.com/ChenYilong/CYLTabBarController/issues/605)). Start with the [tab icon animation quick start](docs/Tab-Icon-Animation-Quick-Start.md), then [Tab icon animations](docs/Tab-Bar-Item-Animation.md), [PAG](docs/PAG-Animation.md), [Rive](docs/Rive-Animation.md), [GIF](docs/GIF-Animation.md) and [Animating some tabs](docs/Per-Tab-Animation.md). |
| ✅ **共用的动效 icon + title 组件**：`CYLAnimatedItemView`（iOS 独立 pod 与模块 `CYLAnimatedItem`，`import CYLAnimatedItem`；Android 模块 `cyltabbarcontroller-animateditem`，包 `com.cyl.animateditem`），不依赖 CYLTabBarController。可继承：可播放任意动效的图标、标题、自带点击的附加图标，整体支持点击 / 长按 / 拖拽。默认只支持静态图片：与扁平样式一样用编译期 guard（`CYL_ANIMATION_ENGINE_AVAILABLE`）隔离，加入组件动效引擎（如 `CYLAnimatedItemLottieSwift`，不依赖 Core：`CYLAnimatedItem` 加它不会带入 TabBar）才带入引擎与动画库并播放动效，不用动效的项目不增加包体积；TabBar 的 Core 默认依赖 `CYLAnimatedItem`，`CYLTabBarController/LottieSwift` 等子库是 Core 加对应引擎，新增动画类型只改这里。见 [接入文档](docs/Animated-Item.md)。 倒计时样式（`style = .countdown`、`startCountdown()`，短信登录的「获取验证码」按钮，按结束时间计时，后台时间也计入）：见[文档](docs/Animated-Item.md#cn倒计时样式)。 只播放一次的动画结束后显示静态图片（`showsImageWhenAnimationEnds`，Android、鸿蒙、小程序；iOS 待完成；示例：鸿蒙 `pages/AnimatedItemEnd`、小程序 cyl-lottie 页面）：见[文档](docs/Animated-Item.md#cn动画结束后显示静态图片)。 | ✅ **A shared animated icon + title component**: `CYLAnimatedItemView` (iOS: its own pod and module `CYLAnimatedItem`, `import CYLAnimatedItem`; Android module `cyltabbarcontroller-animateditem`, package `com.cyl.animateditem`), with no dependency on CYLTabBarController. Subclass it: an icon that plays any animation, a title, an accessory icon with its own tap, and tap / long press / drag on the whole view. Static images by default: like the FlatDesign tab bar, a compile-time guard (`CYL_ANIMATION_ENGINE_AVAILABLE`) brings the engine and the library only with a component engine (e.g. `CYLAnimatedItemLottieSwift`, no Core: with `CYLAnimatedItem` it brings no tab bar), so projects without animations stay small; the tab bar's Core depends on `CYLAnimatedItem` by default, and `CYLTabBarController/LottieSwift` and its siblings are Core plus the matching engine, so a new animation type changes only this. See the [integration guide](docs/Animated-Item.md). Countdown style (`style = .countdown`, `startCountdown()`, the "Get code" button of an SMS login, counted by an end date so the background counts): [Animated-Item.md](docs/Animated-Item.md#encountdown-style). Still image after a play-once animation ends (`showsImageWhenAnimationEnds`, Android, HarmonyOS and the mini program; iOS to do; demos: HarmonyOS `pages/AnimatedItemEnd`, the mini program cyl-lottie page): see the [guide](docs/Animated-Item.md#enstill-image-after-the-animation-ends). |
| ✅ **微信小程序的动效引擎 API**：`cyl-animated-item` 与鸿蒙一致：`cyl_player()` 返回条目的 `CYLAnimatedItemPlayer`（`play()`、`stopAtProgress(p)`、`speed`、`loops`、`supports…`、`isPlaying`、`onEnded(cb)`、`applyColors(colors)`），`drivesAnimationPlayback`（默认 true；false 时由宿主通过播放器播放），`restartToken`（增长即重播）。 | ✅ **Engine API of the WeChat Mini Program**: `cyl-animated-item` follows the HarmonyOS contract: `cyl_player()` returns the item's `CYLAnimatedItemPlayer` (`play()`, `stopAtProgress(p)`, `speed`, `loops`, `supports…`, `isPlaying`, `onEnded(cb)`, `applyColors(colors)`), `drivesAnimationPlayback` (default true; false means the host plays through the player and the item applies no default rule), `restartToken` (plays again when it grows). Details: `CrossPlatform/wechat-miniprogram-cyltabbar/README.md`. |
| ✅ **Android、React Native、Flutter 的动效引擎 API**：Android `CYLAnimatedItemView.animatedItemPlayer`（`play()`、`stopAtProgress(p)`、`speed`、`loops`、`supports…`、`isPlaying`、`progress`、`onEnded`、`applyColors(colors)`）、`animationRestartToken`、`drivesAnimationPlayback`（Android、RN、Flutter 视图默认 true，与 iOS、鸿蒙一致；自 2026-11-24 起 Android 默认由 false 改为 true，`CYLTabBarItemButton` 显式设为 false）、`onAnimationLoaded` / `onAnimationFailed`；RN `<CYLAnimationView ref file options selected animationSpeed animationLoops animationRestartToken drivesAnimationPlayback iconSize tintColor onAnimationLoaded onAnimationFailed onAnimationEnd>`，ref 提供 `play()`、`stopAtProgress(p)`、`restart()`；Flutter `CYLAnimationView(…, controller: CYLAnimationController())`，参数与回调相同。；RN / Flutter 另有条目背景属性 itemBackgroundStyle（flat 默认 / liquidGlass）、itemBackgroundColor、itemCornerRadius（未设置：液态玻璃为胶囊、扁平为直角；常量 cylAnimatedItemCornerRadiusCapsule = 1000）、itemBorderWidth、itemBorderColor（Flutter 的样式为枚举 CYLAnimatedItemBackgroundStyle）；所有平台新增 onResourceMissing(resource, reason)：Android / iOS CYLAnimatedItemView.onResourceMissing、鸿蒙 onResourceMissing 属性、小程序事件 resourcemissing（detail {resource, reason}）、RN 属性 onResourceMissing、Flutter CYLAnimationView.onResourceMissing；全局监听 CYLAnimationEngines.resourceMissingListener（Android、iOS）与 CYLAnimatedItemEngines.resourceMissingListener（鸿蒙）；reason 为 not found、unreadable、decode failed、engine library missing 之一 | ✅ **Engine API of Android, React Native and Flutter**: Android `CYLAnimatedItemView.animatedItemPlayer` (`play()`, `stopAtProgress(p)`, `speed`, `loops`, `supports…`, `isPlaying`, `progress`, `onEnded`, `applyColors(colors)`), `animationRestartToken`, `drivesAnimationPlayback` (false on the view, true on the React Native and Flutter views), `onAnimationLoaded` / `onAnimationFailed`; React Native `<CYLAnimationView ref file options selected animationSpeed animationLoops animationRestartToken drivesAnimationPlayback iconSize tintColor onAnimationLoaded onAnimationFailed onAnimationEnd>` with a ref offering `play()`, `stopAtProgress(p)`, `restart()`; Flutter `CYLAnimationView(…, controller: CYLAnimationController())` with the same parameters and callbacks. `CYLAnimatedItemSource.parse` reads `#` / `?` options and is tested with `CrossPlatform/animated-item-fixtures/source-options.json`.; React Native and Flutter also take the item background props itemBackgroundStyle (flat default / liquidGlass), itemBackgroundColor, itemCornerRadius (unset: capsule for glass, square for flat; constant cylAnimatedItemCornerRadiusCapsule = 1000), itemBorderWidth and itemBorderColor (Flutter's style is the enum CYLAnimatedItemBackgroundStyle); every platform gains onResourceMissing(resource, reason): Android and iOS CYLAnimatedItemView.onResourceMissing, the HarmonyOS onResourceMissing prop, the mini program event resourcemissing (detail {resource, reason}), the React Native prop onResourceMissing, Flutter CYLAnimationView.onResourceMissing; global listeners CYLAnimationEngines.resourceMissingListener (Android, iOS) and CYLAnimatedItemEngines.resourceMissingListener (HarmonyOS); reason is one of "not found", "unreadable", "decode failed", "engine library missing" |
| ✅ **iOS 的动效引擎 API 与示例页**：`CYLAnimatedItemView.animationRestartToken`、`drivesAnimationPlayback`、`onAnimationEnd`；播放器协议 `CYLTabBarItemAnimationPlayer` 的可选成员 `supportsSpeed` / `supportsLoops` / `supportsProgress` / `supportsColors`、`isPlaying`、`speed`、`onEnded`、`applyColors(_:)`；示例：Example-Rive 的 User Tab →「Engine API」按钮（全部播放、停在 50%、倍速、循环、`onAnimationEnd`）。 | ✅ **Engine API of iOS and its example page**: `CYLAnimatedItemView.animationRestartToken`, `drivesAnimationPlayback`, `onAnimationEnd`; optional members of the `CYLTabBarItemAnimationPlayer` protocol `supportsSpeed` / `supportsLoops` / `supportsProgress` / `supportsColors`, `isPlaying`, `speed`, `onEnded`, `applyColors(_:)`; example: Example-Rive, User tab, "Engine API" button (Play all, Stop at 50%, speed, loop, `onAnimationEnd`). |
| ✅ **iOS 上的 React Native 与 Flutter 视图**：React Native `CyltabbarAnimationView`（Fabric，包装 `CYLAnimatedItemView`），Flutter 视图类型与 channel `flutter_cyltabbar/CYLAnimationView[/<id>]`（`CYLFlutterAnimationView`），属性、事件、命令与 Android 一致，已在 iOS 模拟器上验证。，含条目背景属性（itemBackgroundStyle 等，经 CYLAnimatedItemView.itemCornerRadiusNumber 设置圆角），iOS 单元测试 RN 20 个、Flutter 17 个 | ✅ **React Native and Flutter views on iOS**: React Native `CyltabbarAnimationView` (Fabric, wraps `CYLAnimatedItemView`), Flutter view type and channel `flutter_cyltabbar/CYLAnimationView[/<id>]` (`CYLFlutterAnimationView`), with the same props, events and commands as Android, checked on the iOS simulator., including the item background props (itemBackgroundStyle and the rest; the radius goes through CYLAnimatedItemView.itemCornerRadiusNumber), iOS unit tests RN 20 and Flutter 17 |
| ✅ **iOS 的动效引擎 API**：`CYLAnimatedItemView` 与鸿蒙一致：`animationPlayer`（`CYLTabBarItemAnimationPlayer`）新增可选成员 `supportsSpeed` / `supportsLoops` / `supportsProgress` / `supportsColors`、`isPlaying`、`speed`、`onEnded`、`applyColors(_:)`（Lottie、PAG、GIF、SVGA、Rive）；视图新增 `drivesAnimationPlayback`（默认 true；false 时视图不再应用默认播放规则，由宿主通过 `animationPlayer` 播放）、`onAnimationEnd`（只播放一次的一遍结束）、只读的 `animationRestartToken`（每次 `restartAnimation()` 加一）。URL 的 `#` 选项按共用测试向量解析（`CYLTabBarAnimationOptionsFromURL()`）。只新增 API，Objective-C selector 不变。见[文档](docs/Animated-Item.md#cn跨端引擎-api以鸿蒙为准)。 | ✅ **Engine API on iOS**: `CYLAnimatedItemView` follows the HarmonyOS contract: `animationPlayer` (`CYLTabBarItemAnimationPlayer`) gains the optional members `supportsSpeed` / `supportsLoops` / `supportsProgress` / `supportsColors`, `isPlaying`, `speed`, `onEnded` and `applyColors(_:)` (Lottie, PAG, GIF, SVGA, Rive); the view gains `drivesAnimationPlayback` (default true; false means the view applies no default playback rule and the host plays through `animationPlayer`), `onAnimationEnd` (a play-once pass ended) and a read-only `animationRestartToken` (grows on every `restartAnimation()`). A URL's `#` options are read with the shared test vectors (`CYLTabBarAnimationOptionsFromURL()`). Additions only; Objective-C selectors unchanged. See the [guide](docs/Animated-Item.md#enengine-api-across-platforms-harmonyos-is-the-reference). |
| ✅ **iOS 引擎 API 的验证**（iPhone 18 Pro，iOS 27.2，提交 `cd6305e7`）：Example-Rive 的 Engine API 页面上，Lottie 与 PAG 的 `onAnimationEnd` 会触发（截图 `docs/assets/ios-engine-api-lottie-pag-end.png`）；关闭 `drivesAnimationPlayback` 后，React Native 与 Flutter 视图保持原帧直到调用 `play()`（`docs/assets/ios-react-native-host-driven.png`、`docs/assets/ios-flutter-host-driven.png`）；原生桥接测试：Flutter `RunnerTests`（11 个）、React Native `CyltabbarExampleTests`（12 个）。Rive 在 iOS 上不报告结束（状态机没有结束事件）。 | ✅ **iOS engine API, verified** (iPhone 18 Pro, iOS 27.2, commit `cd6305e7`): `onAnimationEnd` fires for Lottie and PAG on the Example-Rive Engine API page (screenshot `docs/assets/ios-engine-api-lottie-pag-end.png`). With `drivesAnimationPlayback` off, the React Native and Flutter views keep their frame until `play()` (`docs/assets/ios-react-native-host-driven.png`, `docs/assets/ios-flutter-host-driven.png`). Native bridge tests: Flutter `RunnerTests` (11), React Native `CyltabbarExampleTests` (12). Rive reports no end on iOS (a state machine has no end event). |
| ✅ **`showsImageWhenAnimationEnds`（动画结束后显示静态图）**：iOS、React Native、Flutter 的 `CYLAnimatedItemView` / `CYLAnimationView` 与鸿蒙、Android、微信小程序一致，默认 false；iOS 与 Android 另有只读的 `isShowingImageAfterAnimationEnd`。Example-Rive 的 Engine API 页面有「Show image when ended」开关；Android 端的 React Native / Flutter 转发待 Windows 会话验证。 |
| ✅ **Rive 的结束回调（iOS 与 Android）**：Rive 状态机的一次输入（`duration` 大于 0）在该时长结束后触发 `onAnimationEnd`，`showsImageWhenAnimationEnds` 因此也适用于 icons.riv 这类图标（iOS `CYLRiveInputPass`，Android `CYLRiveInputPass.kt`）；持续输入（`duration` 为 0）、触发器、数值输入和线性动画没有定时结束。Android 实测：Flutter 示例中 duration 2 的一遍播放后显示静态图片，回调计数加一（截图 `docs/assets/android-flutter-rive-end-timer.png`）。 |
| ✅ **`CYLAnimatedItemView` 的背景（扁平或液态玻璃，四个平台，静态编写，iOS 仅编译检查，尚未在设备上测试）**：`itemBackgroundStyle`（`flat` 默认 / `liquidGlass`）、`itemBackgroundColor`、`itemCornerRadius`（未设置：液态玻璃为胶囊、扁平为直角；`min(radius, 高度 / 2)`）、`itemBorderWidth`、`itemBorderColor`、只读 `resolvedItemBackgroundStyle`（iOS、Android）。每个示例用一个样式参数即可切换到液态玻璃（iOS `item.itemBackgroundStyle = .liquidGlass`，Android `itemBackgroundStyle = LiquidGlass`，鸿蒙 `itemBackgroundStyle: liquidGlass`，小程序 `item-background-style="liquidGlass"`）。接口与引擎 API 分开，见 [docs/Animated-Item.md](docs/Animated-Item.md)。 React Native（props）与 Flutter（CYLAnimationView 参数）也有同样的五个名称，见 docs/Animated-Item.md「桥接名称」。 `itemContentHorizontalInset`（左右内边距，在边框与内容之间；未设置：已绘制的液态玻璃为 14 pt（`CYLAnimatedItemLiquidGlassContentInset`）、扁平为 0；`resolvedItemContentHorizontalInset` 返回实际值；iOS、React Native、Flutter 同名；其他平台由 Windows 会话补充）。 Animation tint and glass inset pages (Example-Rive Search tab "Tint", Example Nearby tab "Default tint"): `animationTint` / `animationDarkTint` on Rive and Lottie items, normal and selected, light and dark — `docs/assets/ios-example-rive-animation-tint-light-dark.png`, `docs/assets/ios-example-glass-inset-normal-selected.png`, `docs/assets/ios-example-default-tint-light-dark.png`. |
| ✅ **多个动效引擎：自动注册，并确认接入成功**：每个引擎子库被引入时自动注册（与 PlusButton 相同的注册制），无需代码；`+[CYLTabBarItemAnimatorRegistry registrationReport]` 列出已接入的引擎（✅）、缺少的已知引擎及要加入的 pod（➖）和冲突（⚠️），DEBUG 构建在启动后自动打印一次；Android 为 `CYLTabBarItemAnimatorRegistry.registrationReport()`。见 [注册与选择动画库](docs/Tab-Bar-Item-Animation.md)。 | ✅ **Several animation engines: registered automatically, with a confirmation**: each engine subspec registers itself when installed (the same registration model as the plus button), with no code; `+[CYLTabBarItemAnimatorRegistry registrationReport]` lists the engines that are in (✅), the known ones that are missing with the pod to add (➖), and the conflicts (⚠️), and debug builds log it once after launch; Android: `CYLTabBarItemAnimatorRegistry.registrationReport()`. See [Registering and choosing a library](docs/Tab-Bar-Item-Animation.md#enregistering-and-choosing-a-library). |
| ✅ **一个配置文件生成 TabBarController**（[#754](https://github.com/ChenYilong/CYLTabBarController/pull/754)）：`-initWithConfiguration:`，同样的键可以写在 JSON、YAML、TOML、plist、XML、INI、Protobuf 等格式中，配置中也可以带皮肤；每个 Tab 只写一个跨端的页面 ID，由页面注册表创建页面。见 [配置文件](docs/Configuration-File.md)、[配置文件脚本](docs/Configuration-Scripts.md) 与 [按页面 ID 获得 Tab 页面](docs/Tab-Page-Registry.md)。 | ✅ **One configuration file creates a CYLTabBarController** ([#754](https://github.com/ChenYilong/CYLTabBarController/pull/754)): `-initWithConfiguration:`; the same keys can be written in JSON, YAML, TOML, plist, XML, INI, Protobuf and more, and a configuration can carry skins; each tab names one cross-platform page ID, and a page registry creates the page. See [Configuration file](docs/Configuration-File.md), [Configuration scripts](docs/Configuration-Scripts.md) and [Tab pages from page IDs](docs/Tab-Page-Registry.md). |
| ✅ **换肤**（[#216](https://github.com/ChenYilong/CYLTabBarController/issues/216)，[#755](https://github.com/ChenYilong/CYLTabBarController/pull/755)、[#777](https://github.com/ChenYilong/CYLTabBarController/pull/777)）：`CYLThemeManager` 一行代码切换皮肤，TabBar 在液态玻璃、系统 TabBar 与扁平样式中原地更新，颜色、图片、模糊效果与 layer 颜色可以跟随主题。见 [换肤](docs/Theme-Switching.md)。 | ✅ **Skins** ([#216](https://github.com/ChenYilong/CYLTabBarController/issues/216), [#755](https://github.com/ChenYilong/CYLTabBarController/pull/755), [#777](https://github.com/ChenYilong/CYLTabBarController/pull/777)): `CYLThemeManager` switches the skin in one line, the tab bar changes in place in Liquid Glass, the system tab bar and FlatDesign, and colors, images, blur effects and layer colors can follow the theme. See [Theme switching](docs/Theme-Switching.md). |
| ✅ **PlusButton 在液态玻璃下的替身规则**：有 PlusButton 子控制器时，选中图层中的替身只显示真实 PlusButton 普通状态的图片，并且按图标对齐，换肤前后图标完整、清晰；CI 的 “Plus child theme test” 在模拟器上检查。见 [PlusButton 的实现](docs/PlusButton.md) 与 [PlusButton 子控制器换肤测试](docs/Plus-Child-Theme-Switching-Test.md)。 | ✅ **The PlusButton's stand-in rule on Liquid Glass**: with a plus child view controller, the stand-in in the selected layer shows only the real plus button's normal image and lines up by icon, so the icon stays whole and sharp before and after a theme change; the CI workflow "Plus child theme test" checks it on a simulator. See [How the PlusButton works](docs/PlusButton.md) and [Plus child theme switching test](docs/Plus-Child-Theme-Switching-Test.md). |
| ✅ **Android 版**：Kotlin 与 Java，按 iOS 公开 API 一比一翻译，并有 PAG、GIF、Rive 示例与 Maven 发布脚本；超过五个 Tab 时与 iOS 一样显示「更多」，也可用仅 Android 的 `cyl_showsAllTabs` 显示全部 Tab。见 [Android 库](docs/Android-Library.md)、[Android 示例](docs/Android-Examples.md) 与 [iOS 与 Android API 对照](docs/Android-API-Map.md)。 | ✅ **An Android version**: Kotlin and Java, translated one to one from the iOS public API, with PAG, GIF and Rive examples and a Maven publishing script; past five tabs it shows "More" as iOS does, or every tab with the Android-only `cyl_showsAllTabs`. See [Android library](docs/Android-Library.md), [Android examples](docs/Android-Examples.md) and the [iOS–Android API map](docs/Android-API-Map.md). |
| ✅ **滚动时缩小或隐藏 TabBar**（[#13](https://github.com/ChenYilong/CYLTabBarController/issues/13)）：`cyl_hidesTabBarOnScroll = YES` 用于所有样式，只在阅读时隐藏，任何中断都会恢复。见 [滚动隐藏](docs/TabBar-Minimize-On-Scroll.md)。 | ✅ **Minimize or hide the tab bar on scroll** ([#13](https://github.com/ChenYilong/CYLTabBarController/issues/13)): `cyl_hidesTabBarOnScroll = YES` in every style; it hides only while the user reads and comes back on every interruption. See [Scroll hiding](docs/TabBar-Minimize-On-Scroll.md). |
| ✅ **Tab 交互与自定义工具集**（[#535](https://github.com/ChenYilong/CYLTabBarController/issues/535)、[#118](https://github.com/ChenYilong/CYLTabBarController/issues/118)）：点击动画、声音与触感、长按、左右滑动切换 Tab、双击、重复点击返回顶部、自定义点击操作、单个 Tab 的颜色与排列方式。见 [Tab 交互](docs/Tab-Interactions.md) 与 [TabBar 自定义工具集](docs/TabBar-Customization-Toolkit.md)。 | ✅ **Tab interactions and a customization toolkit** ([#535](https://github.com/ChenYilong/CYLTabBarController/issues/535), [#118](https://github.com/ChenYilong/CYLTabBarController/issues/118)): tap animations, sound and haptics, long press, swiping between tabs, double tap, reselecting to go back to the top, custom tab actions, and per-tab colors and positioning. See [Tab interactions](docs/Tab-Interactions.md) and the [tab bar customization toolkit](docs/TabBar-Customization-Toolkit.md). |
| ✅ **PlusButton 与 Tab 的健壮性**：PlusButton 的 slot 只按一条规则插入，所有样式的 Tab 数与下标一致（[#774](https://github.com/ChenYilong/CYLTabBarController/pull/774)）；原地更新 Tab 的标题、图标与 PlusButton，不重建 TabBar（[#601](https://github.com/ChenYilong/CYLTabBarController/issues/601)）。见 [PlusButton 的 slot](docs/PlusButton-Slot.md) 与 [原地更新 Tab](docs/Update-Tab-Bar-Items-In-Place.md)。 | ✅ **PlusButton and tab robustness**: the PlusButton's slot is inserted by one rule, so tab counts and indexes match in every style ([#774](https://github.com/ChenYilong/CYLTabBarController/pull/774)); tab titles, icons and the PlusButton are updated in place, without rebuilding the tab bar ([#601](https://github.com/ChenYilong/CYLTabBarController/issues/601)). See [PlusButton slot](docs/PlusButton-Slot.md) and [Updating tabs in place](docs/Update-Tab-Bar-Items-In-Place.md). |
| ✅ **AI 工具的 skill**：`cyl-new-project`、`cyl-plus-button` 等项目专属 skill，帮助基于本库快速创建项目。见 [AI 工具的 skill](docs/Agent-Skills.md)。 | ✅ **Skills for AI tools**: project skills such as `cyl-new-project` and `cyl-plus-button` help create a project with this library quickly. See [Agent skills](docs/Agent-Skills.md). |
| 📝 **研究报告**：通过配置与页面注册表注册 PlusButton 的设计方案（尚未实现），见 [PlusButton 注册研究](docs/PlusButton-Registration-Research.md)；配置中的 Tab 如何找到页面对象（已按其中选定的方案实现为页面注册表），见 [Tab 页面解析研究](docs/Tab-View-Controller-Resolution-Research.md)。 | 📝 **Research reports**: a design for registering the PlusButton through configurations and the page registry (not implemented yet), in [PlusButton registration research](docs/PlusButton-Registration-Research.md); how a tab in a configuration finds its page object (implemented as the page registry, with the option chosen there), in [Tab page resolution research](docs/Tab-View-Controller-Resolution-Research.md). |

`CYLAnimatedItemView` 的倒计时样式（「获取验证码」按钮）：待机、倒计时中、结束 / The countdown style of `CYLAnimatedItemView` (a "Get code" button): idle, running, finished ([Countdown style](docs/Animated-Item.md#encountdown-style)):

![iOS 27.2, iPhone 18 Pro simulator, macOS 27.3, Xcode 27.2 (27B52), CYLTabBarController bf242302 (countdown demo in this change), feat/cross-platform-components, 2026-11-21. Purpose: CYLAnimatedItemView countdown style in Example-GIF](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/animated-item-countdown-ios.png)


| 中文 | English |
|:---|:---|
| 较早版本（1.99.x）的说明与截图（iOS 27、iPhone Duo、运行时增删 PlusButton 等）见 [历史版本亮点](docs/Version-Highlights.md)。 | Notes and screenshots of earlier versions (1.99.x: iOS 27, iPhone Duo, adding and removing the plus button at runtime) are in [highlights of earlier versions](docs/Version-Highlights.md). |

# [CN]谁在使用？已上架 App 列表
# [EN]Who is using it? Published apps




APP name link icon | image  |APP name link icon | image
:-------------:|:-------------:|:-------------:|:-------------:
海底捞  [App Store Link](https://itunes.apple.com/cn/app/%E6%B5%B7%E5%BA%95%E6%8D%9E/id553115181?l=en&mt=8)  ![enter image description here](https://is1-ssl.mzstatic.com/image/thumb/Purple123/v4/3f/8c/b2/3f8cb27c-8a47-82b2-fa08-25ca075cee59/AppIcon-1x_U007emarketing-85-220-0-9.png/690x0w.jpg) |  ![enter image description here](https://is5-ssl.mzstatic.com/image/thumb/Purple128/v4/20/78/c4/2078c481-aa68-c263-ee3b-22b797ec2209/pr_source.jpg/690x0w.jpg) | C家 [App Store Link](https://itunes.apple.com/cn/app/c%E5%AE%B6/id1123394197?l=en&mt=8) ![enter image description here](https://is5-ssl.mzstatic.com/image/thumb/Purple113/v4/cf/9c/35/cf9c35c2-68fa-8d3a-e612-e2560501899b/AppIcon-0-1x_U007emarketing-0-0-85-220-0-5.png/690x0w.jpg) | Lottie 效果 / Lottie effect  ![](http://ww3.sinaimg.cn/large/006tNc79ly1g3aavtlekdg30ai0l2b2b.gif) |
淘必中-淘宝推出的一款具有营销购物功能的APP [App Store Link](https://itunes.apple.com/cn/app/%E6%B7%98%E5%BF%85%E4%B8%AD/id399737960?l=en&mt=8) ![enter image description here](https://is2-ssl.mzstatic.com/image/thumb/Purple125/v4/f2/8d/58/f28d5806-bf9d-b77b-4e41-5986d96d250b/AppIcon-1x_U007emarketing-85-220-4.png/690x0w.jpg ) | ![enter image description here](https://is4-ssl.mzstatic.com/image/thumb/Purple125/v4/67/04/be/6704be9c-de16-fcdd-0376-7bf66a3e3f82/pr_source.png/690x0w.png) | 慧诊健康  [App Store Link](https://itunes.apple.com/cn/app/%E6%85%A7%E8%AF%8A%E5%81%A5%E5%BA%B7/id1434271846?mt=8) ![enter image description here](https://is3-ssl.mzstatic.com/image/thumb/Purple124/v4/b4/ae/d3/b4aed30e-996e-2fcc-0234-ebff091c861d/AppIcon-0-1x_U007emarketing-0-0-85-220-0-10.png/690x0w.jpg)|![enter image description here](https://is3-ssl.mzstatic.com/image/thumb/Purple118/v4/6d/f3/33/6df33378-da60-45b3-1c2a-9d286f12ce55/mzl.vgjiebgy.png/690x0w.jpg)
究竟大学 [App Store Link](https://itunes.apple.com/us/app/%E7%A9%B6%E7%AB%9F%E5%A4%A7%E5%AD%A6/id1334531245?mt=8)  ![enter image description here](https://is3-ssl.mzstatic.com/image/thumb/Purple123/v4/d8/4a/95/d84a9596-3d02-881e-7646-e90954ffa8bc/AppIcon-0-1x_U007emarketing-0-0-85-220-6.png/690x0w.jpg) | ![enter image description here](https://is1-ssl.mzstatic.com/image/thumb/Purple123/v4/ca/4f/f4/ca4ff420-ec42-cc9d-7c8f-d7df388a184d/pr_source.png/690x0w.jpg) | 蕉片 - 短视频拍摄剪辑出电影大片   [App Store Link](https://itunes.apple.com/us/app/%E8%95%89%E7%89%87-%E7%9F%AD%E8%A7%86%E9%A2%91%E6%8B%8D%E6%91%84%E5%89%AA%E8%BE%91%E5%87%BA%E7%94%B5%E5%BD%B1%E5%A4%A7%E7%89%87/id1235972800?mt=8)  ![enter image description here](https://is1-ssl.mzstatic.com/image/thumb/Purple128/v4/2c/14/68/2c1468de-5807-253d-baa4-54cd4b43d7a3/AppIcon-1x_U007emarketing-85-220-4.png/230x0w.jpg)|![](http://ww1.sinaimg.cn/large/006tNc79ly1g3aaq6rnekj30j615hq5m.jpg)
闪剧 - 可以玩的短视频 [App Store Link](https://itunes.apple.com/us/app/%E9%97%AA%E5%89%A7-%E5%8F%AF%E4%BB%A5%E7%8E%A9%E7%9A%84%E7%9F%AD%E8%A7%86%E9%A2%91/id1360997439?mt=8) ![enter image description here](https://is2-ssl.mzstatic.com/image/thumb/Purple113/v4/e6/26/e0/e626e01e-b00d-c36c-fa3c-98c59e5b95b1/AppIcon-0-1x_U007emarketing-0-0-GLES2_U002c0-512MB-sRGB-0-0-0-85-220-0-0-0-7.png/690x0w.jpg)| ![enter image description here](https://is3-ssl.mzstatic.com/image/thumb/Purple113/v4/23/70/57/23705710-9ee4-f7f0-9763-1ad2e5cb7cf6/pr_source.jpg/690x0w.jpg) | 土狗云商城 [App Store Link](https://itunes.apple.com/cn/app/%E5%9C%9F%E7%8B%97%E4%BC%98%E4%BA%AB/id1239005385?mt=8)  ![enter image description here](https://is4-ssl.mzstatic.com/image/thumb/Purple113/v4/1c/06/93/1c0693ef-db45-de8c-5b39-1b966d58c930/AppIcon-0-1x_U007emarketing-0-0-85-220-0-7.png/690x0w.jpg)|![](http://ww4.sinaimg.cn/large/006tNc79ly1g3aaqwf078j30u01sxx6r.jpg)
Analyst.ai [App Store Link](https://itunes.apple.com/us/app/analyst-ai/id1345754742?mt=8) ![enter image description here](https://is1-ssl.mzstatic.com/image/thumb/Purple113/v4/33/89/1d/33891d65-022e-88a3-b495-7fea6fe77a32/AppIcon-0-1x_U007emarketing-0-0-85-220-0-5.png/690x0w.jpg)| ![enter image description here](https://is4-ssl.mzstatic.com/image/thumb/Purple123/v4/35/33/77/35337725-e80d-7b4c-6422-0cac61039917/pr_source.png/690x0w.jpg) | 美膳校园  [App Store Link](https://itunes.apple.com/us/app/%E7%BE%8E%E8%86%B3%E6%A0%A1%E5%9B%AD/id1447211131?mt=8)  ![enter image description here](https://is2-ssl.mzstatic.com/image/thumb/Purple113/v4/de/f7/be/def7be95-abc6-df2e-78c5-8318eae418be/AppIcon-0-1x_U007emarketing-0-0-85-220-0-2.png/690x0w.jpg)| ![enter image description here](https://is5-ssl.mzstatic.com/image/thumb/Purple128/v4/e0/e8/aa/e0e8aadf-6692-d974-7962-778160e7eb5f/pr_source.png/690x0w.png)
 全聚星 [App Store Link](https://itunes.apple.com/us/app/%E5%85%A8%E8%81%9A%E6%98%9F/id1140827531?mt=8) ![enter image description here](https://is1-ssl.mzstatic.com/image/thumb/Purple128/v4/4d/a2/57/4da25727-eda7-c7f8-8ce5-3b44591f3863/AppIcon-1x_U007emarketing-85-220-4.png/690x0w.jpg) |![enter image description here](https://is4-ssl.mzstatic.com/image/thumb/Purple118/v4/be/5f/0c/be5f0cbb-0265-b34d-bc34-ab9859f97350/mzl.bwmxymgk.jpg/690x0w.jpg) | Yesoul  [App Store Link](https://itunes.apple.com/us/app/yesoul/id1144444969?mt=8) ![enter image description here](https://is5-ssl.mzstatic.com/image/thumb/Purple113/v4/3f/0b/80/3f0b80df-e7fd-7c86-c3d2-472393304509/AppIcon-0-1x_U007emarketing-0-0-sRGB-85-220-0-7.png/690x0w.jpg) | ![enter image description here](https://is4-ssl.mzstatic.com/image/thumb/Purple123/v4/bb/96/9f/bb969f5e-48e8-b721-2db3-cf26d7b916f8/pr_source.png/460x0w.jpg)
贵州充电通 [App Store Link](https://itunes.apple.com/us/app/%E8%B4%B5%E5%B7%9E%E5%85%85%E7%94%B5%E9%80%9A/id1455932848?mt=8&app=itunes&ign-mpt=uo%3D4) ![enter image description here](https://is3-ssl.mzstatic.com/image/thumb/Purple113/v4/d5/db/44/d5db4437-d409-ff48-3c19-1feabbd7b2a1/AppIcon-0-1x_U007emarketing-0-0-sRGB-85-220-0-7.png/690x0w.jpg) | ![enter image description here](https://is4-ssl.mzstatic.com/image/thumb/Purple123/v4/17/51/23/17512338-5bf2-3f4a-bda8-c4986dfe5be6/pr_source.png/690x0w.jpg) | 卓尔购  [App Store Link](https://itunes.apple.com/cn/app/%E5%8D%93%E5%B0%94%E8%B4%AD-%E6%89%B9%E5%8F%91%E9%87%87%E8%B4%AD%E8%BF%9B%E8%B4%A7%E9%A6%96%E9%80%89/id1063104387?mt=8)  ![enter image description here](https://is3-ssl.mzstatic.com/image/thumb/Purple114/v4/3c/36/e5/3c36e51e-47e9-0526-5652-bbc6acf3739c/mzl.emuqqmck.png/690x0w.jpg) | ![enter image description here](https://is3-ssl.mzstatic.com/image/thumb/Purple125/v4/fc/eb/e2/fcebe232-3a72-93fc-ed3a-2942ac22ab79/pr_source.png/690x0w.png)
卓越管家 [App Store Link](https://itunes.apple.com/cn/app//id1268483803?mt=8) ![enter image description here](https://is4-ssl.mzstatic.com/image/thumb/Purple123/v4/b9/6a/d8/b96ad81a-3805-b1c8-3a56-83940fed4b01/AppIcon-0-1x_U007emarketing-0-85-220-5.png/690x0w.jpg) | ![enter image description here](https://is3-ssl.mzstatic.com/image/thumb/Purple113/v4/ca/f8/f8/caf8f846-ddc9-2ada-99c3-9758fc099288/pr_source.png/690x0w.jpg) | 悦守护 [App Store Link](https://itunes.apple.com/cn/app/%E6%82%A6%E5%AE%88%E6%8A%A4/id1347678565?mt=8) | ![](http://ww2.sinaimg.cn/large/006tNc79ly1g3a9upgmmjj30j615iads.jpg)
筑集采采购端 [App Store Link](https://itunes.apple.com/cn/app//id1041802973?mt=8)  ![enter image description here](https://is2-ssl.mzstatic.com/image/thumb/Purple123/v4/f4/d2/1d/f4d21df2-57da-e0a0-5de2-2c9437553fcb/AppIcon-0-1x_U007emarketing-0-0-85-220-7.png/690x0w.jpg) | ![](http://ww1.sinaimg.cn/large/006tNc79ly1g3aa9fncl1j30j60y3adb.jpg) |  筑集采供应端  [App Store Link](https://itunes.apple.com/fr/app//id1035221629?mt=8) ![enter image description here](https://is1-ssl.mzstatic.com/image/thumb/Purple113/v4/8f/ba/6e/8fba6ec9-97e2-e008-f2f2-a30a1641cfa6/AppIcon-0-1x_U007emarketing-0-0-85-220-7.png/690x0w.jpg) |  ![](http://ww3.sinaimg.cn/large/006tNc79ly1g3aaa6itrcj30j60y30xl.jpg) |
桂富宝  [App Store Link](https://itunes.apple.com/nz/app/e%E8%81%94%E7%9B%9F%E5%95%86%E5%9F%8E/id979819957)  ![enter image description here](https://is2-ssl.mzstatic.com/image/thumb/Purple113/v4/6f/62/22/6f6222c7-e54e-2ea7-feb7-ce481e562248/AppIcon-0-1x_U007emarketing-0-0-85-220-0-10.png/690x0w.jpg) | ![enter image description here](https://is5-ssl.mzstatic.com/image/thumb/Purple123/v4/4c/80/90/4c8090af-17b4-c152-2ba3-3037d5e7e905/pr_source.png/690x0w.jpg) |  小猪奔奔  [App Store Link](https://itunes.apple.com/cn/app/%E5%B0%8F%E7%8C%AA%E5%A5%94%E5%A5%94-%E7%94%A8%E6%88%B7%E7%89%88/id1124274649?mt=8) ![enter image description here](https://is5-ssl.mzstatic.com/image/thumb/Purple62/v4/78/b6/fd/78b6fde6-084b-3503-b2eb-3e85fa30beb0/AppIcon-1x_U007emarketing-85-220-4.png/690x0w.jpg) | ![enter image description here](https://is4-ssl.mzstatic.com/image/thumb/Purple118/v4/c8/d5/5e/c8d55e4d-9a39-0f12-d121-1bb15d8fed56/mzl.iizreksh.png/690x0w.jpg)
娃娃坞（开发中 / in development）![](http://ww3.sinaimg.cn/large/006tNc79ly1g3aaruxhn1j30j60j60t3.jpg) |  ![](http://ww1.sinaimg.cn/large/006tNc79ly1g3aaf0s1yhj30l005iwer.jpg) | 更多 APP 请访问 / More apps: [《使用 CYLTabBarController 做的 APP，来这里报道下吧》 / Apps built with CYLTabBarController](https://github.com/ChenYilong/CYLTabBarController/issues/314)  | 如果你正在使用，也请提交到这里 / Using it? Add your app here: [#314](https://github.com/ChenYilong/CYLTabBarController/issues/314)



## [CN]导航
## [EN]CONTENTS

<!-- navigation:start -->
<!-- Generated by scripts/update-docs-navigation.py; do not edit by hand. -->

| 中文 | English |
|:---|:---|
| [首选集成方式：用 Skills 让 AI 帮你集成（2 分钟）](#cn首选集成方式用-skills-让-ai-帮你集成2-分钟) | [Preferred way to integrate: let your AI tool do it with a skill (2 minutes)](#enpreferred-way-to-integrate-let-your-ai-tool-do-it-with-a-skill-2-minutes) |
| [阅读须知](#cn阅读须知) | [Before Reading](#enbefore-reading) |
| [最新版本预览](#cn最新版本预览) | [Preview of the latest version](#enpreview-of-the-latest-version) |
| &nbsp;&nbsp;&nbsp;&nbsp;↳ [1.100.0 新增功能](#cn11000-新增功能) | &nbsp;&nbsp;&nbsp;&nbsp;↳ [What's new in 1.100.0](#enwhats-new-in-11000) |
| [文档索引](#cn文档索引) | [Documentation index](#endocumentation-index) |
| [与其他自定义 TabBarController 的区别](#cn与其他自定义-tabbarcontroller-的区别) | [Comparison with other libraries](#encomparison-with-other-libraries) |
| [集成后的效果](#cn集成后的效果) | [Results after integration](#enresults-after-integration) |
| [项目结构](#cn项目结构) | [Project structure](#enproject-structure) |
| &nbsp;&nbsp;&nbsp;&nbsp;↳ [演示工程：各自演示什么](#cn演示工程各自演示什么) | &nbsp;&nbsp;&nbsp;&nbsp;↳ [Demo projects: what each one shows](#endemo-projects-what-each-one-shows) |
| &nbsp;&nbsp;&nbsp;&nbsp;↳ [版本要求](#cn版本要求) | &nbsp;&nbsp;&nbsp;&nbsp;↳ [Version requirements](#enversion-requirements) |
| [快速开始（Swift）](#cn快速开始swift) | [Quick start (Swift)](#enquick-start-swift) |
| &nbsp;&nbsp;&nbsp;&nbsp;↳ [第一步：导入](#cn第一步导入) | &nbsp;&nbsp;&nbsp;&nbsp;↳ [Step 1: Install](#enstep-1-install) |
| &nbsp;&nbsp;&nbsp;&nbsp;↳ [第二步：创建 TabBarController](#cn第二步创建-tabbarcontroller) | &nbsp;&nbsp;&nbsp;&nbsp;↳ [Step 2: Create the tab bar controller](#enstep-2-create-the-tab-bar-controller) |
| &nbsp;&nbsp;&nbsp;&nbsp;↳ [第三步：设为根控制器](#cn第三步设为根控制器) | &nbsp;&nbsp;&nbsp;&nbsp;↳ [Step 3: Make it the root view controller](#enstep-3-make-it-the-root-view-controller) |
| &nbsp;&nbsp;&nbsp;&nbsp;↳ [第四步（可选）：凸起的 PlusButton](#cn第四步可选凸起的-plusbutton) | &nbsp;&nbsp;&nbsp;&nbsp;↳ [Step 4 (optional): A raised plus button](#enstep-4-optional-a-raised-plus-button) |
| [更多功能](#cn更多功能) | [More features](#enmore-features) |
| [跨平台](#cn跨平台) | [Cross-platform](#encross-platform) |
| [常见问题](#cn常见问题) | [FAQ](#enfaq) |
| [Star 历史](#cnstar-历史) | [Star history](#enstar-history) |

<!-- navigation:end -->

## [CN]文档索引
## [EN]Documentation index

<!-- navigation:start -->
<!-- Generated by scripts/update-docs-navigation.py; do not edit by hand. -->

| 中文 | English |
|:---|:---|
| [文档导航（全部文档与目录结构）](docs/README.md) | [Documentation index (all documents and folder layout)](docs/README.md) |
| [Agent rules: task log \| Agent 规则任务记录](docs/Agent-Rules-Tasks.md) | [Agent rules: task log \| Agent 规则任务记录](docs/Agent-Rules-Tasks.md) |
| [AI 工具的 Skill：快速基于本库创建项目](docs/Agent-Skills.md) | [Skills for AI tools: start a project on this library quickly](docs/Agent-Skills.md) |
| [Android API 对照表](docs/Android-API-Map.md) | [The Android API map](docs/Android-API-Map.md) |
| [Android 演示迁移](docs/Android-Demo-Migration.md) | [Android demo migration](docs/Android-Demo-Migration.md) |
| [Android 版 PAG、GIF、Rive 示例](docs/Android-Examples.md) | [The Android PAG, GIF and Rive examples](docs/Android-Examples.md) |
| [Android 版 CYLTabBarController](docs/Android-Library.md) | [CYLTabBarController for Android](docs/Android-Library.md) |
| [Android 液态玻璃](docs/Android-Liquid-Glass.md) | [Android Liquid Glass](docs/Android-Liquid-Glass.md) |
| [Android 库与 QMUI_Android、XUI 的 Tab 对比](docs/Android-QMUI-Comparison.md) | [The Android library compared with QMUI_Android's and XUI's tabs](docs/Android-QMUI-Comparison.md) |
| [CYLBadge 抽离与动效 item 角标：其他平台（实施指南）](docs/Animated-Item-Badge-CrossPlatform.md) | [Extracting CYLBadge and badging animated items: the other platforms (implementation guide)](docs/Animated-Item-Badge-CrossPlatform.md) |
| [CYLBadge 独立组件与动效 item 角标（API 设计）](docs/Animated-Item-Badge.md) | [CYLBadge as an independent component, and animated item badges (API design)](docs/Animated-Item-Badge.md) |
| [动效 icon + title 共用组件：CYLAnimatedItem](docs/Animated-Item.md) | [The shared animated icon + title component: CYLAnimatedItem](docs/Animated-Item.md) |
| [角标调试](docs/Badge-Debugging.md) | [Badge debugging](docs/Badge-Debugging.md) |
| [中英文双语文档](docs/Bilingual-Documentation.md) | [Bilingual Documentation](docs/Bilingual-Documentation.md) |
| [CYLTableViewPlaceHolder 集成问题](docs/CYLTableViewPlaceHolder-Integration-Issues.md) | [CYLTableViewPlaceHolder Integration Issues](docs/CYLTableViewPlaceHolder-Integration-Issues.md) |
| [CYLUtils 通用工具：超出父视图响应点击、点击动画与图片加载](docs/CYLUtils-Helpers.md) | [CYLUtils helpers: responding outside the superview, a tap animation, and image loading](docs/CYLUtils-Helpers.md) |
| [Carthage 集成演示工程](docs/Carthage-Example.md) | [Carthage integration demo project](docs/Carthage-Example.md) |
| [使用 Carthage 集成](docs/Carthage.md) | [Integrating with Carthage](docs/Carthage.md) |
| [CocoaPods](docs/CocoaPods.md) | [CocoaPods](docs/CocoaPods.md) |
| [一个配置文件生成 TabBarController](docs/Configuration-File.md) | [One configuration file, one TabBarController](docs/Configuration-File.md) |
| [配置文件的本地化文本](docs/Configuration-Localization.md) | [Localized texts in a configuration file](docs/Configuration-Localization.md) |
| [TabBar 配置清单](docs/Configuration-Manifest.md) | [Tab bar configuration manifest](docs/Configuration-Manifest.md) |
| [配置文件相关脚本：导出、边界情况与测试](docs/Configuration-Scripts.md) | [Configuration scripts: export, edge cases and tests](docs/Configuration-Scripts.md) |
| [React Native 与 Flutter 组件](docs/Cross-Platform-Components.md) | [React Native and Flutter components](docs/Cross-Platform-Components.md) |
| [自定义 TabBar 功能清单](docs/Custom-Tab-Bar-Features.md) | [Custom Tab Bar Feature Checklist](docs/Custom-Tab-Bar-Features.md) |
| [暗黑模式适配](docs/Dark-Mode-Adaptation.md) | [Dark mode adaptation](docs/Dark-Mode-Adaptation.md) |
| [Demo 测试列表：设置分组与纯 Swift 版本](docs/Demo-Test-List.md) | [The demo test list: settings groups and a pure Swift version](docs/Demo-Test-List.md) |
| [示例层修复](docs/Example-Layer-Fixes.md) | [Example-layer fixes](docs/Example-Layer-Fixes.md) |
| [CYLTabBarController 常见问题](docs/FAQ.md) | [CYLTabBarController FAQ](docs/FAQ.md) |
| [FlatDesign × UITabBarAppearance](docs/FlatDesign-StandardAppearance.md) | [FlatDesign × UITabBarAppearance](docs/FlatDesign-StandardAppearance.md) |
| [Flutter 接入：flutter_cyltabbar](docs/Flutter-Component.md) | [Flutter integration: flutter_cyltabbar](docs/Flutter-Component.md) |
| [GIF Tab 图标：循环的图片，或点击播放一次的动画](docs/GIF-Animation.md) | [GIF tab icons: a looping image, or an animation that plays once when tapped](docs/GIF-Animation.md) |
| [鸿蒙 API 对照表](docs/HarmonyOS-API-Map.md) | [The HarmonyOS API map](docs/HarmonyOS-API-Map.md) |
| [鸿蒙端问题清单](docs/HarmonyOS-Issues.md) | [HarmonyOS issues](docs/HarmonyOS-Issues.md) |
| [鸿蒙液态玻璃对标](docs/HarmonyOS-Liquid-Glass-Parity.md) | [HarmonyOS Liquid Glass parity](docs/HarmonyOS-Liquid-Glass-Parity.md) |
| [鸿蒙端对齐](docs/HarmonyOS-Parity.md) | [HarmonyOS parity](docs/HarmonyOS-Parity.md) |
| [纯图标 Tab 的自动居中](docs/Image-Only-Tabs.md) | [Automatic centering of image-only tabs](docs/Image-Only-Tabs.md) |
| [发布包中的协议声明](docs/License-Notices.md) | [License notices in published packages](docs/License-Notices.md) |
| [生命周期库 CYLDeallocBlockExecutor](docs/Lifecycle-Library.md) | [The lifecycle library CYLDeallocBlockExecutor](docs/Lifecycle-Library.md) |
| [液态玻璃的健壮性改进](docs/Liquid-Glass-Robustness.md) | [Liquid Glass Robustness](docs/Liquid-Glass-Robustness.md) |
| [需要登录的 Tab](docs/Login-Required-Tabs.md) | [Tabs That Need Login](docs/Login-Required-Tabs.md) |
| [macOS CI/CD 调研报告：用 Mac 服务器构建本项目](docs/Mac-CI-CD.md) | [macOS CI/CD research: building this project on Mac servers](docs/Mac-CI-CD.md) |
| [交给 macOS 会话的未满分项与待办（Windows 会话 chen-yilong-b6）](docs/Mac-Handoff.md) | [Hand-off to macOS sessions: missing points and TODOs of Windows session chen-yilong-b6](docs/Mac-Handoff.md) |
| [合并到 master 的评估](docs/Merge-To-Master.md) | [Merge to master readiness](docs/Merge-To-Master.md) |
| [PAG 动画 Tab 图标（与 Lottie 用法相同）](docs/PAG-Animation.md) | [PAG animated tab icons (used like Lottie)](docs/PAG-Animation.md) |
| [只有部分 Tab 有动画（Lottie 或 PAG）](docs/Per-Tab-Animation.md) | [Only some tabs animated (Lottie or PAG)](docs/Per-Tab-Animation.md) |
| [PlusButton 子控制器换肤测试](docs/Plus-Child-Theme-Switching-Test.md) | [Plus child theme switching test](docs/Plus-Child-Theme-Switching-Test.md) |
| [液态玻璃：标题画在背景图上的 PlusButton](docs/PlusButton-Background-Image-Liquid-Glass.md) | [Liquid Glass: a PlusButton with its title on a background image](docs/PlusButton-Background-Image-Liquid-Glass.md) |
| [PlusButton 角标：每次点击都会变化](docs/PlusButton-Badge.md) | [PlusButton badge: changes on every tap](docs/PlusButton-Badge.md) |
| [有 PlusButton 时，Tab 的 Lottie 图标与 Lottie 文件对应](docs/PlusButton-Lottie-TabIcon.md) | [Lottie tab icons and their files when there is a PlusButton](docs/PlusButton-Lottie-TabIcon.md) |
| [调研：配置文件与页面注册表中的 PlusButton 注册](docs/PlusButton-Registration-Research.md) | [Research: registering the PlusButton through configurations and the page registry](docs/PlusButton-Registration-Research.md) |
| [PlusButton 的 slot：占位与数量一致](docs/PlusButton-Slot.md) | [The PlusButton Slot: Placeholders and Matching Counts](docs/PlusButton-Slot.md) |
| [PlusButton 子控件响应各自的点击事件](docs/PlusButton-Subview-Touches.md) | [Subviews of the PlusButton receive their own touches](docs/PlusButton-Subview-Touches.md) |
| [PlusButton 点击范围：扩大、按倍数放大与调试显示](docs/PlusButton-Touchable-Area.md) | [PlusButton touchable area: grow it, scale it, and see it](docs/PlusButton-Touchable-Area.md) |
| [PlusButton 的实现：真实按钮、液态玻璃替身与选中态图片](docs/PlusButton.md) | [How the PlusButton works: the real button, its Liquid Glass stand-in and selected images](docs/PlusButton.md) |
| [在任意位置获取导航控制器并 Push](docs/Push-From-Anywhere.md) | [Get the navigation controller and push from anywhere](docs/Push-From-Anywhere.md) |
| [React Native 接入：react-native-cyltabbar](docs/React-Native-Component.md) | [React Native integration: react-native-cyltabbar](docs/React-Native-Component.md) |
| [Release RAM](docs/Release-RAM.md) | [Release RAM](docs/Release-RAM.md) |
| [资源路由](docs/Resource-Routes.md) | [Resource routes](docs/Resource-Routes.md) |
| [Rive 动画 Tab 图标（与 Lottie、PAG 用法相同）](docs/Rive-Animation.md) | [Rive animated tab icons (used like Lottie and PAG)](docs/Rive-Animation.md) |
| [SVGA 动画 Tab 图标（与 Rive、PAG、Lottie 用法相同）](docs/SVGA-Animation.md) | [SVGA animated tab icons (used like Rive, PAG and Lottie)](docs/SVGA-Animation.md) |
| [截图规范](docs/Screenshot-Guidelines.md) | [Screenshot guidelines](docs/Screenshot-Guidelines.md) |
| [selectedIndex 与 PlusButton：选中的文字与图片一致](docs/SelectedIndex-PlusButton.md) | [selectedIndex and the PlusButton: the selected title and image match](docs/SelectedIndex-PlusButton.md) |
| [在 Swift 中继承本库的类](docs/Subclassing-In-Swift.md) | [Subclassing the library's classes in Swift](docs/Subclassing-In-Swift.md) |
| [Swift 编码规范](docs/Swift-Coding-Style.md) | [Swift coding style](docs/Swift-Coding-Style.md) |
| [在 Swift 项目中使用 CYLTabBarController](docs/Swift-Guide.md) | [Using CYLTabBarController in Swift](docs/Swift-Guide.md) |
| [Swift 迁移第 ③ 阶段：协议、枚举与公开头文件](docs/Swift-Migration-Phase3.md) | [Swift migration phase ③: protocols, enums and the public headers](docs/Swift-Migration-Phase3.md) |
| [iOS 核心层迁移到 Swift](docs/Swift-Migration.md) | [Migrating the iOS core layer to Swift](docs/Swift-Migration.md) |
| [Swift package: on-demand engines](docs/Swift-Package-On-Demand-Engines.md) | [Swift package: on-demand engines](docs/Swift-Package-On-Demand-Engines.md) |
| [Swift package slimming](docs/Swift-Package-Slimming.md) | [Swift package slimming](docs/Swift-Package-Slimming.md) |
| [在 SwiftUI 项目中集成 CYLTabBarController](docs/SwiftUI-Integration.md) | [Integrating CYLTabBarController in a SwiftUI app](docs/SwiftUI-Integration.md) |
| [TODO 总览与清理进度](docs/TODO-Sweep.md) | [TODO sweep: every open TODO and its status](docs/TODO-Sweep.md) |
| [Tab 的无障碍与 UI 测试](docs/Tab-Accessibility.md) | [Tab Accessibility and UI Tests](docs/Tab-Accessibility.md) |
| [TabBar 图库](docs/Tab-Bar-Gallery.md) | [Tab Bar Gallery](docs/Tab-Bar-Gallery.md) |
| [Tab 图标动画共用子库：CYLTabBarItemAnimation（面向协议，可扩展任意动画库）](docs/Tab-Bar-Item-Animation.md) | [The shared tab icon animation subspec: CYLTabBarItemAnimation (protocol-oriented, open to any library)](docs/Tab-Bar-Item-Animation.md) |
| [自定义 Tab 点击操作](docs/Tab-Custom-Action.md) | [Custom Tab Actions](docs/Tab-Custom-Action.md) |
| [Tab 动画接入指南：Lottie、PAG、Rive](docs/Tab-Icon-Animation-Quick-Start.md) | [Tab icon animation quick start: Lottie, PAG and Rive](docs/Tab-Icon-Animation-Quick-Start.md) |
| [Tab 交互：点击动画、长按、滑动切换及其他](docs/Tab-Interactions.md) | [Tab interactions: tap animations, long press, swipe, and more](docs/Tab-Interactions.md) |
| [单个 Tab 的颜色](docs/Tab-Item-Colors.md) | [Per-tab Colors](docs/Tab-Item-Colors.md) |
| [Tab 的排列方式](docs/Tab-Item-Positioning.md) | [Tab Item Positioning](docs/Tab-Item-Positioning.md) |
| [评审：页面注册表的实现是否符合最初的架构设计](docs/Tab-Page-Registry-Review.md) | [Review: does the page registry implementation match the original design](docs/Tab-Page-Registry-Review.md) |
| [按页面 ID 获得 Tab 页面（页面注册表）](docs/Tab-Page-Registry.md) | [Tab pages from page IDs (the page registry)](docs/Tab-Page-Registry.md) |
| [重复点击已选中 Tab 的内置操作](docs/Tab-Reselect.md) | [Built-in Actions for Tapping the Selected Tab](docs/Tab-Reselect.md) |
| [调研：配置文件中的 Tab 如何对应到页面对象（跨端标识、注册表与顺序）](docs/Tab-View-Controller-Resolution-Research.md) | [Research: how a tab in a configuration file finds its page object (cross-platform IDs, registries and order)](docs/Tab-View-Controller-Resolution-Research.md) |
| [TabBar 自定义工具集](docs/TabBar-Customization-Toolkit.md) | [Tab bar customization toolkit](docs/TabBar-Customization-Toolkit.md) |
| [TabBar 的 hitTest 不再返回 nil，交给 super 处理](docs/TabBar-HitTest-Super-Fallback.md) | [The tab bar's hitTest falls back to super instead of returning nil](docs/TabBar-HitTest-Super-Fallback.md) |
| [滚动时缩小或隐藏 TabBar](docs/TabBar-Minimize-On-Scroll.md) | [Minimize or hide the TabBar on scroll](docs/TabBar-Minimize-On-Scroll.md) |
| [TabBarItem 手势：再次点击、双击与长按](docs/TabBarItem-Gestures.md) | [Tab bar item gestures: reselect, double tap and long press](docs/TabBarItem-Gestures.md) |
| [选中标题：选中的 Tab 显示不同文字（如京东「刷新」）](docs/TabBarItem-Selected-Title.md) | [Selected title: a different title on the selected tab (like JD's "Refresh")](docs/TabBarItem-Selected-Title.md) |
| [换肤实现评估：与动画组件的集成、差距与改进](docs/Theme-Switching-Evaluation.md) | [Theme switching evaluation: integration with the animation components, gaps and improvements](docs/Theme-Switching-Evaluation.md) |
| [换肤实现评估：与 QMUI 的差距、架构符合度与改进建议](docs/Theme-Switching-QMUI-Evaluation.md) | [Theme switching evaluation: the gap to QMUI, fit with the original design, and what to improve](docs/Theme-Switching-QMUI-Evaluation.md) |
| [换肤（主题切换）](docs/Theme-Switching.md) | [Theme switching (skins)](docs/Theme-Switching.md) |
| [tint专项](docs/Tint-Special.md) | [tint专项](docs/Tint-Special.md) |
| [原地更新 Tab：标题、图标、网络图标与替换页面](docs/Update-Tab-Bar-Items-In-Place.md) | [Update Tabs in Place: Titles, Icons, Network Icons and Pages](docs/Update-Tab-Bar-Items-In-Place.md) |
| [CYLTabBarController 使用指南](docs/Usage-Guide.md) | [CYLTabBarController usage guide](docs/Usage-Guide.md) |
| [CYLTabBarController 历史版本亮点](docs/Version-Highlights.md) | [CYLTabBarController highlights of earlier versions](docs/Version-Highlights.md) |
| [微信小程序版 CYLTabBarController](docs/WeChat-Mini-Program.md) | [CYLTabBarController for WeChat Mini Program](docs/WeChat-Mini-Program.md) |
| [提交前准备规则](docs/commit-readiness-2026-11-09.md) | [Commit Readiness Rules](docs/commit-readiness-2026-11-09.md) |
| [文档文件夹说明](docs/instructions.md) | [Documentation Folder Instructions](docs/instructions.md) |

<!-- navigation:end -->


## [CN]与其他自定义 TabBarController 的区别
## [EN]Comparison with other libraries

| 中文 | English |
|:---|:---|
| **一行代码支持 Lottie 动画 TabBar**<br>[使用方法](https://github.com/ChenYilong/CYLTabBarController/issues/341) | **One line of code enables an animated TabBar with Lottie.**<br>[Usage](https://github.com/ChenYilong/CYLTabBarController/issues/341) |
| **低耦合，易删除**<br>TabBar 配置与业务代码完全分离；PlusButton 由独立子类管理。 | **Loosely coupled and easy to remove.**<br>TabBar configuration is independent from business code, and PlusButton is managed by a separate subclass. |
| **使用系统原生控件**<br>`TabBar` 和 `TabBarItem` 保持系统行为，并支持外观 API。 | **Uses native system controls.**<br>`TabBar` and `TabBarItem` preserve system behavior and support the appearance APIs. |
| **自动管理 PlusButton**<br>自动检测 PlusButton、计算位置并完成布局；按钮样式和 frame 由自定义类实现。 | **Automatically manages PlusButton.**<br>The library detects the PlusButton, calculates its position, and lays it out automatically. |
| **支持动态更新**<br>可以动态添加或删除 PlusButton，并更新 TabBar 样式。 | **Supports runtime updates.**<br>Add or remove the PlusButton and update the TabBar appearance at runtime. |
| **支持超出 TabBar 区域点击**<br>PlusButton 超出 TabBar 的部分仍可响应点击。 | **Supports taps outside the TabBar bounds.**<br>The portion of PlusButton extending beyond the TabBar can still receive taps. |
| **支持指定 PlusButton 位置**<br>可指定 PlusButton 的位置，并支持 Airbnb 风格布局。 | **Supports a custom PlusButton position.**<br>Place the PlusButton at a custom index and support Airbnb-style layouts. |
| **仅显示图标并垂直居中**<br>不设置标题即可只显示图标，并可自定义 TabBar 高度。 | **Icon-only, vertically centered items.**<br>Omit the title to show only icons and customize the TabBar height. |
| **支持自定义角标 View**<br>可以使用自定义 View 展示角标。 | **Supports custom badge views.**<br>Use a custom view to display badges. |
| **动效 item 自己的角标，图标居中**<br>`CYLAnimatedItemView.badgeValue` / `badgeAttributes` / `reservesBadgeSpace`：角标由 item 自己绘制，图标居中、尺寸不变，不需要把图标和角标合成一张图片；没有图标时角标锚定在标题上，早于图标设置的角标之后仍会显示（[说明](docs/Animated-Item-Badge.md)，[iOS 验收截图](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/ios-animated-item-badge-tags-ac13.png)）。 | **The animated item's own badge, the icon stays centred.**<br>`CYLAnimatedItemView.badgeValue` / `badgeAttributes` / `reservesBadgeSpace`: the item draws the badge itself, so the icon is centred and keeps its size, and no image of icon plus badge is rendered; with no icon the badge anchors on the title, and a badge set before the icon still shows ([details](docs/Animated-Item-Badge.md)). |
| **支持多 TabBar 嵌套**<br>可嵌套多个 TabBar，并指定 PlusButton 所属的 context。 | **Supports nested TabBars.**<br>Nest multiple TabBars and associate a PlusButton with a specific context. |
| **CocoaPods、Carthage、Swift Package Manager**<br>核心库用 Swift 编写，保留全部 Objective-C 接口；另有 Android、React Native、Flutter、鸿蒙与微信小程序版本。 | **CocoaPods, Carthage and Swift Package Manager.**<br>The core is written in Swift and keeps its whole Objective-C API; there are Android, React Native, Flutter, HarmonyOS and WeChat mini program versions too. |
| **支持横竖屏**<br>自动适配不同屏幕方向。 | **Supports portrait and landscape orientations.**<br>Layout adapts to both orientations. |




## [CN]集成后的效果
## [EN]Results after integration

| 中文 | English |
|:---|:---|
| 默认样式 | Default style<br>![Default style](https://tva1.sinaimg.cn/large/006y8mN6ly1g6uqwf0dm7j30ku048glt.jpg) |
| 自定义不规则 PlusButton | Custom irregular PlusButton<br>![Custom PlusButton](https://tva1.sinaimg.cn/large/006y8mN6ly1g6uqwv5bptj30ku04a74i.jpg) |
| 液态玻璃：选中的 PlusButton 在拖动放大镜时保持完整（上：修复前，PlusButton 消失；下三张：修复后选中、拖动中、拖动后）。iOS · iOS 26.1 模拟器，iPhone 17 Pro · Xcode 27.2（iOS SDK 27.2）· macOS 27.3 · 分支 `feat/cross-platform-components` · 2026-11-12 15:59 NZDT | Liquid Glass: a selected plus button stays whole while the lens is dragged (top: before the fix, the plus button is gone; next three: with the fix, selected, while dragging, after). iOS · iOS 26.1 simulator, iPhone 17 Pro · Xcode 27.2 (iOS SDK 27.2) · macOS 27.3 · branch `feat/cross-platform-components` · 2026-11-12 15:59 NZDT<br>![Plus button and the lens drag](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/plus-button-lens-mask-drag-ios.png) |
| 液态玻璃：用代码选中 PlusButton 所在 Tab 时，放大镜移动期间 PlusButton 一直完整（上两张：修复前消失、被切一半；下两张：修复后）。iOS · iOS 26.1 模拟器，iPhone 17 Pro · Xcode 27.2（iOS SDK 27.2）· macOS 27.3 · 分支 `feat/cross-platform-components` · 2026-11-12 17:08 NZDT | Liquid Glass: when the plus tab is selected in code, the plus button stays whole while the lens moves to it (top two: before, gone and half cut; bottom two: with the fix). iOS · iOS 26.1 simulator, iPhone 17 Pro · Xcode 27.2 (iOS SDK 27.2) · macOS 27.3 · branch `feat/cross-platform-components` · 2026-11-12 17:08 NZDT<br>![Plus button while the lens moves to it](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/plus-button-first-display-fixed-ios.png) |


<p align="center"><a href="https://mp.weixin.qq.com/s/A4e5h3xgIEh6PInf1Rjqsw"><img src="https://tva1.sinaimg.cn/large/006y8mN6ly1g6us68c57ig30fe0ggwj3.gif"></a></p>


| 中文 | English |
|:---|:---|
| 本仓库配套 Demo 的效果 | Demo included in this repository<br>![Demo](https://tva1.sinaimg.cn/large/006y8mN6ly1g6usablffxg30ac0j1e81.gif) |
| 另一个 Demo：[CYLTabBarControllerDemoForWeib](https://github.com/ChenYilong/CYLTabBarControllerDemoForWeib) | Another demo: [CYLTabBarControllerDemoForWeib](https://github.com/ChenYilong/CYLTabBarControllerDemoForWeib)<br>![Demo](https://tva1.sinaimg.cn/large/006y8mN6ly1g6usaqu6ulg30ac0j1ttj.gif) |


## [CN]项目结构
## [EN]Project structure

```text
├── CYLTabBarController   # 核心库（Swift，保留 Objective-C 接口）与可选子库 / The library (Swift, keeping its Objective-C API) and its optional subspecs
├── Example*/             # iOS 演示工程，见下表 / iOS demo projects, see the table below
├── Example-Android/      # Android 库（Kotlin）与示例 / The Android library (Kotlin) and its examples
├── CrossPlatform/        # React Native、Flutter、鸿蒙、微信小程序组件与示例 / React Native, Flutter, HarmonyOS and WeChat mini program components and examples
└── docs/                 # 每个功能一份双语文档 / One bilingual document per feature
```

### [CN]演示工程：各自演示什么
### [EN]Demo projects: what each one shows

| 中文 | English |
|:---|:---|
| 先打开 `Example-Swift-03`（Swift Package Manager）。仍需 CocoaPods 的示例列在 [CocoaPods 文档](docs/CocoaPods.md)。 | Start with `Example-Swift-03` (Swift Package Manager). Demos that still need CocoaPods are listed in the [CocoaPods document](docs/CocoaPods.md). |

| 工程 / Project | 演示内容 / What it shows | 集成方式 / Integration | iOS |
|:---|:---|:---|:---|
| `Example-Swift-03` | Swift 健康类 App（HealthyHome），其源码也被 SwiftUI、Carthage、PAG、SPM 示例共用 / A Swift health app (HealthyHome) whose sources the SwiftUI, Carthage, PAG and SPM demos share | SPM | 15.0 |
| `Example-Swift` | Lottie 4.x 动画 Tab 图标 / Lottie 4.x animated tab icons | SPM + `Lottie` | 15.0 |
| `Example-SwiftUI` | 在 SwiftUI App 中使用 CYLTabBarController / CYLTabBarController in a SwiftUI app | SPM | 15.0 |
| `Example-GIF` | GIF 动画 Tab 图标，与循环播放的图片对比 / GIF animated tab icons, next to a looping image | SPM | 15.0 |
| `Example-network-download` | 扁平样式，Tab 图标从网络下载 / FlatDesign, tab icons downloaded from the network | SPM | 15.0 |
| `Example-Swift-SwiftManager` | 用 Swift Package Manager 集成（HealthyHome） / Integration with Swift Package Manager (HealthyHome) | SPM | 26.0 |
| `Example-Swift-SwiftManager-FlatDesign` | SPM 集成的扁平样式 / FlatDesign through SPM | SPM | 15.0 |
| `Example-Swift-Gallery` | 纯 Swift 的 TabBar 场景合集 / A pure Swift gallery of tab bar scenes | SPM | 15.0 |
| `Example-Swift-Carthage` | 用 Carthage 集成预编译的 XCFramework / Integration of the prebuilt XCFramework with Carthage | Carthage | 15.0 |
| `Example-Shared` | 各 Swift 示例共用的源码与配置文件，不是独立工程 / Sources and configuration files shared by the Swift demos, not a project | - | - |
| `Example-Android` | Android 库（Kotlin）与示例：主示例、GIF、PAG、Rive（[文档](docs/Android-Examples.md)）/ The Android library (Kotlin) and its examples: main, GIF, PAG, Rive ([doc](docs/Android-Examples.md)) | Gradle | Android |
| `CrossPlatform/react-native-cyltabbar/example`、`example-pag`、`example-rive` | React Native 组件示例；后两个是 `Example-PAG`、`Example-Rive` 的 React Native 版本（[文档](docs/Cross-Platform-Components.md)）/ The React Native component's examples; the last two are React Native versions of `Example-PAG` and `Example-Rive` ([doc](docs/Cross-Platform-Components.md)) | npm | 15.1 |
| `CrossPlatform/flutter_cyltabbar/example`、`example_pag`、`example_rive` | Flutter 组件示例；后两个是 `Example-PAG`、`Example-Rive` 的 Flutter 版本（[文档](docs/Cross-Platform-Components.md)）/ The Flutter component's examples; the last two are Flutter versions of `Example-PAG` and `Example-Rive` ([doc](docs/Cross-Platform-Components.md)) | pub | 15.0 |
| `CrossPlatform/harmonyos-cyltabbar/entry` | 鸿蒙组件示例，一比一复刻 Objective-C 示例（[文档](docs/HarmonyOS-Parity.md)）/ The HarmonyOS component's example, a one-to-one replica of the Objective-C example ([doc](docs/HarmonyOS-Parity.md)) | ohpm | HarmonyOS 6.0.1 |
| `CrossPlatform/wechat-miniprogram-cyltabbar/example` | 微信小程序组件示例（[文档](docs/WeChat-Mini-Program.md)）/ The WeChat mini program component's example ([doc](docs/WeChat-Mini-Program.md)) | npm | WeChat |

### [CN]版本要求
### [EN]Version requirements

| 中文 | English |
|:---|:---|
| podspec 最低 iOS 15.0（2026-11-20 起，原为 12.0；所有子库均为 15.0）；SPM 需要 iOS 15。Xcode 27 只能构建 iOS 15.0 及以上，因此新工程使用 15.0。 | The podspec's minimum is iOS 15.0 (since 2026-11-20, was 12.0; every subspec is 15.0); SPM needs iOS 15. Xcode 27 only builds for iOS 15.0 and later, so new projects use 15.0. |
| iOS 26 及以上默认显示液态玻璃；`CYLTabBarStyleTypeFlatDesign` 在所有系统上保持经典布局。使用 iOS 27 SDK 构建必须采用 UIScene 生命周期。 | iOS 26 and later show Liquid Glass by default; `CYLTabBarStyleTypeFlatDesign` keeps the classic layout on every system. Building with the iOS 27 SDK requires the UIScene life cycle. |
| 用 AI 工具创建新项目时，可直接使用 [`.agents/skills`](.agents/skills) 中的 `cyl-new-project` 等 skill，见 [docs/Agent-Skills.md](docs/Agent-Skills.md)。 | When creating a new project with an AI tool, use the skills in [`.agents/skills`](.agents/skills), starting with `cyl-new-project`. See [docs/Agent-Skills.md](docs/Agent-Skills.md). |

## [CN]快速开始（Swift）
## [EN]Quick start (Swift)

| 中文 | English |
|:---|:---|
| 四步搭建主流 App 结构。代码取自 Swift 示例（`Example-Swift-04`、`Example-Rive`）。全部参数、PlusButton 协议与更多自定义见 [使用指南](docs/Usage-Guide.md)（同样为 Swift）。 | Four steps build a mainstream app structure. The code comes from the Swift demos (`Example-Swift-04`, `Example-Rive`). For every parameter, the plus button protocol and more customization, see the [usage guide](docs/Usage-Guide.md) (Swift too). |

### [CN]第一步：导入
### [EN]Step 1: Install

| 中文 | English |
|:---|:---|
| 用 Swift Package Manager 按版本依赖。需要 PAG 或 SVGA 时见 [CocoaPods 安装](docs/CocoaPods.md)。**从本版本起不再支持 Lottie 2.x（Objective-C 版 lottie-ios），请升级到 Lottie-Swift（lottie-ios 4.x，iOS 15）**：SPM 使用 `Lottie` trait，CocoaPods 使用 `CYLTabBarController/LottieSwift`（旧名 `CYLTabBarController/Lottie` 现在等同于它，`LottieObjectiveC` 已移除）。 | Depend on a version through Swift Package Manager. For PAG or SVGA see [installing with CocoaPods](docs/CocoaPods.md). **From this version on, Lottie 2.x (the Objective-C lottie-ios) is no longer supported; upgrade to Lottie-Swift (lottie-ios 4.x, iOS 15)**: use the `Lottie` trait with SPM, or `CYLTabBarController/LottieSwift` with CocoaPods (the old name `CYLTabBarController/Lottie` now means the same, and `LottieObjectiveC` is removed). |

| 中文 | English |
|:---|:---|
| Objective-C 使用 SwiftPM：`@import CYLTabBarController;`；`#import <CYLTabBarController/CYLTabBarController.h>` 从 1.100.2 之后的版本起也可用（需开启 Clang modules）。 | Objective-C with SwiftPM: `@import CYLTabBarController;`; `#import <CYLTabBarController/CYLTabBarController.h>` also works from the release after 1.100.2 (Clang modules enabled). |

**Swift Package Manager**（Xcode：File ▸ Add Package Dependencies…，或写进 `Package.swift`）/ **Swift Package Manager** (Xcode: File ▸ Add Package Dependencies…, or in `Package.swift`):

```swift
dependencies: [
    .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.3"),
    // The thin source mirror (a few MB, not the whole repository).
    // No animation library: add `traits: []` to the package line. lottie-spm and rive-ios stay out of the download only with Swift 6.3+ / Xcode 27; older toolchains still fetch them (docs/Swift-Package-On-Demand-Engines.md, "Consumer troubleshooting").
    // Rive: `traits: [.trait(name: "Rive")]`; Lottie and Rive together: `traits: [.trait(name: "Lottie"), .trait(name: "Rive")]` (naming a trait replaces the default one).
    // Use ONE of the two URLs in the whole app: both together fail to resolve (same target names). If you also use CYLTableViewPlaceHolder or CYLSearchViewController through SwiftPM, use the URL they use.
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),   // the tab bar, with badges and Lottie
        // Or only a component, without the tab bar:
        // .product(name: "CYLAnimatedItem", package: "CYLTabBarController-Swift"),   // import CYLAnimatedItemViews
        // .product(name: "CYLBadge", package: "CYLTabBarController-Swift"),          // import CYLBadge
        // .product(name: "CYLUtilsKit", package: "CYLTabBarController-Swift"),       // import CYLUtilsKit
    ]),
]
```

| 中文 | English |
|:---|:---|
| 四个产品依赖关系：`CYLTabBarController` 包含其余三个；`CYLAnimatedItem` 依赖 `CYLBadge`；`CYLBadge` 依赖 `CYLUtilsKit`。只依赖子组件产品时，TabBar 与 Lottie 不会被编译或链接（SwiftPM 解析时仍会下载 lottie-spm），同一个包里的每个子组件只有一份，不会重复。注意：SPM 的 `CYLTabBarController` 产品没有 CocoaPods 的“只有 Core”变体，总是带扁平样式与 Lottie。需要 iOS 15。三个子组件产品只在本分支的 `Package.swift` 里，合并到 master 前 `master` 只有 `CYLTabBarController` 一个产品。`from:` 版本号写法要等两件事：生命周期库 CYLDeallocBlockExecutor 打 1.4.0 标签，以及本库发布一个包含这份 `Package.swift` 的新版本（见 [使用指南](docs/Usage-Guide.md)）；在此之前请用 `branch:` 或 `revision:`。不要在同一个 App 里把本库既用 SPM 又用 CocoaPods 引入：两边各有一份同名类。按需依赖某个动效引擎的方案见 [Swift package: on-demand engines](docs/Swift-Package-On-Demand-Engines.md)（英文，尚未实现）。 | The four products: `CYLTabBarController` includes the other three; `CYLAnimatedItem` depends on `CYLBadge`; `CYLBadge` depends on `CYLUtilsKit`. A component product alone neither builds nor links the tab bar or Lottie (SwiftPM still downloads lottie-spm when it resolves), and each component is in the package once, so nothing is duplicated. Note: the SPM `CYLTabBarController` product has no Core-only variant like CocoaPods; it always brings FlatDesign and Lottie. iOS 15 is required. The three component products exist only in this branch's `Package.swift`: until it is merged, `master` has the single `CYLTabBarController` product. The `from:` version form needs two things: the lifecycle library CYLDeallocBlockExecutor tagged 1.4.0, and a new release of this library that contains this `Package.swift` (see [docs/Animated-Item-Badge.md](docs/Animated-Item-Badge.md)); until then use `branch:` or `revision:`. Do not bring this library into one app through both SPM and CocoaPods: each has its own copy of the same classes. A plan to depend on one animation engine only is in [Swift package: on-demand engines](docs/Swift-Package-On-Demand-Engines.md) (English, not implemented yet). |

### [CN]第二步：创建 TabBarController
### [EN]Step 2: Create the tab bar controller

```swift
import UIKit
import CYLTabBarController

final class MainTabBarController: CYLTabBarController {
    convenience init() {
        self.init(viewControllers: [
            UINavigationController(rootViewController: HomeViewController()),
            UINavigationController(rootViewController: MessageViewController()),
        ], tabBarItemsAttributes: [
            [cylTabBarItemTitle: "Home",
             cylTabBarItemImage: "home_normal",           // an image name (recommended) or a UIImage
             cylTabBarItemSelectedImage: "home_highlight",
             cylTabBarItemDarkImage: "home_normal_night"], // optional: Dark Mode
            [cylTabBarItemTitle: "Messages",
             cylTabBarItemImage: "message_normal",
             cylTabBarItemSelectedImage: "message_highlight"],
        ])
    }
}
```

| 中文 | English |
|:---|:---|
| 或者用一个配置文件（JSON、YAML、plist 等）描述 Tab、PlusButton 与皮肤：`try CYLTabBarController(configurationFile: path)`，见 [配置文件](docs/Configuration-File.md)。 | Or describe the tabs, the plus button and skins in one configuration file (JSON, YAML, plist and more): `try CYLTabBarController(configurationFile: path)`; see [Configuration file](docs/Configuration-File.md). |
| 不写 `CYLTabBarItemTitle` 时只显示图标并垂直居中。 | Leave out `CYLTabBarItemTitle` to show only the icon, centered vertically. |

### [CN]第三步：设为根控制器
### [EN]Step 3: Make it the root view controller

```swift
// SceneDelegate (an app built with the iOS 27 SDK must use the UIScene life cycle)
func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
           options connectionOptions: UIScene.ConnectionOptions) {
    guard let windowScene = scene as? UIWindowScene else { return }
    let window = UIWindow(windowScene: windowScene)
    window.cylSetRootViewControllerProvider { MainTabBarController() }
    window.makeKeyAndVisible()
    self.window = window
}
```

### [CN]第四步（可选）：凸起的 PlusButton
### [EN]Step 4 (optional): A raised plus button

```swift
final class PlusButton: CYLPlusButton, CYLPlusButtonSubclassing {
    static func plusButton() -> Any {
        PlusButton.cyl_plusButton(with: UIImage(named: "post_normal")!, title: "Post",
                                  selectedTitle: nil, selectedTitleColor: nil)
    }
    static func indexOfPlusButtonInTabBar() -> UInt { 2 }
    // Raised above the bar's top edge.
    static func constantOfPlusButtonCenterYOffset(forTabBarHeight _: CGFloat) -> CGFloat { -14 }
    // Optional: a page of its own, selected like a tab.
    static func plusChildViewController() -> UIViewController {
        UINavigationController(rootViewController: PublishViewController())
    }
}

// Register it before the first CYLTabBarController is created (AppDelegate, or the SwiftUI App's init).
PlusButton.register()
```

| 中文 | English |
|:---|:---|
| 不要在 `+load` 中注册。PlusButton 的全部协议方法、图片规则与限制见 [使用指南：PlusButton](docs/Usage-Guide.md) 与 [PlusButton](docs/PlusButton.md)。 | Do not register it in `+load`. For every protocol method, the image rules and the limits, see the [usage guide: plus button](docs/Usage-Guide.md) and [PlusButton](docs/PlusButton.md). |

## [CN]更多功能
## [EN]More features

| 功能 / Feature | 文档 / Document |
|:---|:---|
| 自定义 TabBar 外观、液态玻璃与扁平样式 / Tab bar appearance, Liquid Glass and FlatDesign | [使用指南](docs/Usage-Guide.md)、[扁平样式外观](docs/FlatDesign-StandardAppearance.md) |
| 点击动画、声音、触感与手势 / Tap animations, sounds, haptics and gestures | [使用指南](docs/Usage-Guide.md)、[Tab 交互](docs/TabBarItem-Gestures.md) |
| Lottie、PAG、Rive、SVGA、GIF 动画图标 / Lottie, PAG, Rive, SVGA and GIF animated icons | [动画图标快速上手](docs/Tab-Icon-Animation-Quick-Start.md) |
| 角标（CYLBadgeView）/ Badges (CYLBadgeView) | [使用指南](docs/Usage-Guide.md)；最小尺寸、内边距、文字属性、VoiceOver 描述 / minimum size, insets, text attributes, VoiceOver wording：[角标选项 / badge options](docs/Animated-Item-Badge.md)；其他平台 / other platforms：[跨平台 / cross-platform](docs/Animated-Item-Badge-CrossPlatform.md) |
| 深色模式、本地化、横竖屏 / Dark Mode, localization, orientation | [使用指南](docs/Usage-Guide.md) |
| 换肤 / Skins | [换肤](docs/Theme-Switching.md) |
| 滚动时缩小或隐藏 TabBar / Minimize or hide the bar on scroll | [滚动隐藏](docs/TabBar-Minimize-On-Scroll.md) |
| 全部文档 / Every document | 见上方「文档索引」/ see the documentation index above |

## [CN]跨平台
## [EN]Cross-platform

| 平台 / Platform | 位置 / Where | 文档 / Document |
|:---|:---|:---|
| Android（Kotlin，Java 可用 / usable from Java） | `Example-Android/cyltabbar` | [Android 库](docs/Android-Library.md) |
| React Native | `CrossPlatform/react-native-cyltabbar` | [跨端组件](docs/Cross-Platform-Components.md) |
| Flutter | `CrossPlatform/flutter_cyltabbar` | [跨端组件](docs/Cross-Platform-Components.md) |
| 鸿蒙 / HarmonyOS（ArkTS / ArkUI） | `CrossPlatform/harmonyos-cyltabbar` | [鸿蒙对照](docs/HarmonyOS-Parity.md) |
| 微信小程序 / WeChat mini program | `CrossPlatform/wechat-miniprogram-cyltabbar` | [微信小程序](docs/WeChat-Mini-Program.md) |

Flutter 与 React Native 基础示例在 iOS 上链接 Rive 后的 TabBar / The Flutter and React Native basic examples on iOS with Rive linked ([Rive](docs/Rive-Animation.md)):

![iOS 27.2, iPhone 18 Pro simulator, macOS 27.3, Xcode 27.2 (27B52), Flutter and React Native basic examples with CYLTabBarController/Rive (RiveRuntime 6.29.0), CYLTabBarController b026b0e1, feat/cross-platform-components, 2026-11-21. Purpose: the basic examples build and run with Rive linked](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/rive-flutter-rn-basic-examples-ios.png)

## [CN]常见问题
## [EN]FAQ

| 中文 | English |
|:---|:---|
| 常见问题已移到 [docs/FAQ.md](docs/FAQ.md)，包括原 README 中的问答（第 11 节）。 | The FAQ lives in [docs/FAQ.md](docs/FAQ.md), including the questions that used to be in this README (section 11). |


## [CN]Star 历史
## [EN]Star history

<a href="https://star-history.dera.page/ChenYilong/CYLTabBarController">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://star-history.dera.page/svg?repos=ChenYilong/CYLTabBarController&theme=dark" />
   <source media="(prefers-color-scheme: light)" srcset="https://star-history.dera.page/svg?repos=ChenYilong/CYLTabBarController" />
   <img alt="Star History Chart" src="https://star-history.dera.page/svg?repos=ChenYilong/CYLTabBarController" />
 </picture>
</a>

| 中文 | English |
|:---|:---|
| （更多 iOS 开发干货，欢迎关注 [微博@iOS程序犭袁](http://weibo.com/luohanchenyilong/)） | (For more iOS development tips, follow [@iOS程序犭袁 on Weibo](http://weibo.com/luohanchenyilong/).) |

--------------------------------------------

| 中文 | English |
|:---|:---|
| 发布者：[微博@iOS程序犭袁](http://weibo.com/luohanchenyilong/) & [公众号@iTeaTime技术清谈](https://mp.weixin.qq.com/s/A4e5h3xgIEh6PInf1Rjqsw) | Posted by [@iOS程序犭袁 on Weibo](http://weibo.com/luohanchenyilong/) & [@iTeaTime技术清谈 on WeChat](https://mp.weixin.qq.com/s/A4e5h3xgIEh6PInf1Rjqsw) |

| 中文 | English |
|:---|:---|
| 原创作品，版权声明：License MIT | Original work. Copyright license: MIT. |

<p align="center"><a href="http://weibo.com/u/1692391497?s=6uyXnP" target="_blank"><img border="0" src="http://service.t.sina.com.cn/widget/qmd/1692391497/b46c844b/1.png"/></a></p>
