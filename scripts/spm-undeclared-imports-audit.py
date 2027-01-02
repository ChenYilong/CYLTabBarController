#!/usr/bin/env python3
# Usage: python3 scripts/spm-undeclared-imports-audit.py      (from the repository root; exit 1 when a violation is found)
#
# [EN] Package.swift row check: no Swift source of a SwiftPM target may `import` or `#if canImport(...)` a module of this package that its
#      target does not depend on (directly or through another dependency). Such an import is true only when the build order has built
#      that module first, and then an explicit module build fails at random ("Unable to resolve module dependency", seen on macos-26,
#      mirror 1.100.1). The dependency table below mirrors Package.swift; change both together.
# [CN] Package.swift 的检查：SwiftPM target 的 Swift 源码不得 `import` 或 `#if canImport(...)` 本包中其 target 没有依赖（直接或经由其他依赖）
#      的模块。这种导入只有在构建顺序先构建了该模块时才为真，此时显式模块构建会随机失败（"Unable to resolve module dependency"，
#      macos-26，镜像 1.100.1）。下面的依赖表与 Package.swift 一致；两处要一起修改。
import re, glob, os, sys
R = "CYLTabBarController"
def swift(*paths):
    out = []
    for p in paths:
        p = os.path.join(R, p)
        out += [p] if p.endswith(".swift") else glob.glob(p + "/**/*.swift", recursive=True)
    return sorted(set(out))
pkgmods = ["CYLUtilsObjC","CYLBadgeObjC","CYLAnimatedItemSwift","CYLAnimatedItem","CYLUtilsKit","CYLBadge","CYLAnimatedItemViews",
           "CYLTabBarControllerLottieSwift","CYLTabBarControllerRiveSwift","CYLTabBarControllerObjC","CYLTabBarController","CYLTabBarControllerEngine","CYLDeallocBlockExecutor","CYLTabBarControllerLegacyGlass"]
direct = {
 "CYLUtilsObjC": [], "CYLBadgeObjC": ["CYLUtilsObjC"], "CYLAnimatedItemSwift": [],
 "CYLAnimatedItem": ["CYLAnimatedItemSwift","CYLUtilsObjC"],
 "CYLUtilsKit": ["CYLUtilsObjC","CYLDeallocBlockExecutor"],
 "CYLBadge": ["CYLUtilsKit","CYLBadgeObjC"],
 "CYLAnimatedItemViews": ["CYLAnimatedItem","CYLBadge","CYLUtilsKit"],
 "CYLTabBarControllerLottieSwift": ["CYLAnimatedItem","CYLBadge","CYLUtilsKit"],
 "CYLTabBarControllerRiveSwift": ["CYLAnimatedItem","CYLAnimatedItemSwift","CYLAnimatedItemViews","CYLBadge","CYLUtilsKit"],
 "CYLTabBarControllerLegacyGlass": ["CYLTabBarController","CYLTabBarControllerObjC","CYLAnimatedItem","CYLAnimatedItemViews","CYLBadge","CYLUtilsKit"],
 "CYLTabBarControllerObjC": ["CYLAnimatedItem","CYLAnimatedItemSwift","CYLUtilsObjC","CYLBadgeObjC"],
 "CYLTabBarController": ["CYLTabBarControllerObjC","CYLAnimatedItem","CYLAnimatedItemSwift","CYLAnimatedItemViews","CYLBadge","CYLUtilsKit","CYLTabBarControllerLottieSwift"],
}
def closure(m, seen=None):
    seen = seen if seen is not None else set()
    for d in direct.get(m, []):
        if d not in seen:
            seen.add(d); closure(d, seen)
    return seen
srcs = {
 "CYLAnimatedItemSwift": swift("CYLUtils/Swift/CYLAnimationURLOptions.swift","CYLUtils/Swift/CYLAnimationKeyLookup.swift","CYLTabBarItemAnimation/Swift"),
 "CYLUtilsKit": [f for f in swift("CYLUtils/Swift") if not f.endswith(("CYLAnimationURLOptions.swift","CYLAnimationKeyLookup.swift"))],
 "CYLBadge": swift("CYLBadgeView/Swift"),
 "CYLAnimatedItemViews": swift("CYLAnimatedItem/Swift","CYLTabBarItemAnimation/GIF/CYLGIFTabBarItemAnimationView.swift"),
 "CYLTabBarControllerLottieSwift": swift("LottieSwift"),
 "CYLTabBarControllerRiveSwift": swift("RiveSwift"),
 "CYLTabBarControllerLegacyGlass": swift("LegacyGlass"),
 "CYLTabBarController": swift("Swift","CYLFlatDesignTabBar/CYLFlatDesignTabBar-ObjectiveC/Swift"),
}
bad = 0
for tgt, files in srcs.items():
    allowed = closure(tgt) | {tgt}
    for f in files:
        for n, line in enumerate(open(f, encoding="utf-8"), 1):
            m = re.match(r"\s*(?:#if\s+(?:.*\|\|\s*)?canImport\((\w+)\)|(?:@\w+\s+)*import\s+(?:\w+\s+)?(\w+))", line)
            if not m: continue
            mod = m.group(1) or m.group(2)
            if mod in pkgmods and mod not in allowed:
                kind = "canImport" if m.group(1) else "import"
                print(f"{tgt}: {f}:{n}: {kind}({mod}) not in its dependencies"); bad += 1
print("checked targets:", len(srcs), "violations:", bad)
sys.exit(1 if bad else 0)
