# CYLTabBarController for Swift Package Manager (source mirror)

This repository is a **source mirror** of [ChenYilong/CYLTabBarController](https://github.com/ChenYilong/CYLTabBarController), made for
Swift Package Manager (SwiftPM). It holds only `Package.swift`, the library sources in `CYLTabBarController/`, the `LICENSE` and the agent skills (`.agents/skills/`, `.claude-plugin/`), so adding it
to a project downloads a few megabytes, not the whole repository (see [issue 826](https://github.com/ChenYilong/CYLTabBarController/issues/826)).
Do not edit it: every file is replaced when the mirror is synced (`scripts/sync-spm-mirror.sh` in the source repository).
Issues and pull requests belong to the source repository.

This copy: branch `@BRANCH@`, source commit `@SHA@`. Products of this branch: @PRODUCTS@.

```swift
dependencies: [
    .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", branch: "@BRANCH@"),
    // @TRAITS_BEGIN@ No animation library at all (lottie-spm is neither downloaded nor linked):
    // .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", branch: "@BRANCH@", traits: []),
    // @TRAITS_END@
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
    ]),
]
```

@TRAITS_NOTE@Products, traits and what each one downloads: see
[Swift package: on-demand engines](https://github.com/ChenYilong/CYLTabBarController/blob/master/docs/Swift-Package-On-Demand-Engines.md)
in the source repository. iOS 15 or later is required; Swift tools 6.1 (Xcode 16.3) or later.

## Integrate with the agent skills

The skills in `.agents/skills/` of this tag tell your coding agent how to integrate CYLTabBarController and keep to its rules. Use the same tag for the library and the skills. The skills link to documents (`docs/`) of the source repository, which this mirror does not hold: open them there.

1. **Install the skills (Claude Code):**

   ```sh
   claude plugin marketplace add ChenYilong/CYLTabBarController-Swift#<a tag of this mirror>
   claude plugin install cyltabbarcontroller-skills@cyltabbarcontroller
   ```

   Restart the session. Other agents: copy `.agents/skills/` from the same tag into your project.
2. **Add the package** at the same tag: `.package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", exact: "<a tag of this mirror>")` (or the `branch:` form above), and set the app's deployment target to iOS 15 or later.
3. **Ask the agent**, naming the skill (Claude Code shows them as `/cyltabbarcontroller-skills:<skill>`):

   | Task | Skill | Example request |
   | --- | --- | --- |
   | Find the API and document of a feature before writing tab bar code | `cyl-api-map` | "Use cyl-api-map: which API and document cover a badge on a tab?" |
   | Register or change the raised plus button, its title and images | `cyl-plus-button` | "Use cyl-plus-button: align the plus button's title with the tab titles." |
   | Add Lottie, PAG, Rive, GIF or SVGA tab icons | `cyl-tab-animation` | "Use cyl-tab-animation to add a Lottie icon to the first tab." |
   | Switch themes (skins) in place | `cyl-theme` | "Use cyl-theme to add a dark skin." |
   | Check project settings, deployment target, Liquid Glass or FlatDesign availability | `cyl-xcode-compat` | "Use cyl-xcode-compat: which iOS versions does Liquid Glass need?" |
   | Make the tab bar accessible | `ios-accessibility`, `accessibility-audit` | "Audit my tab bar screens with accessibility-audit." |
   | Localize titles and texts | `ios-localization` | "Use ios-localization to localize my tab titles." |
4. **Update:** when you move to a new tag of the library, move the skills with it: `claude plugin marketplace update cyltabbarcontroller`, then `claude plugin update cyltabbarcontroller-skills@cyltabbarcontroller`.

The skills are guidance for an agent; check what an agent does against the headers and the source repository's README.
