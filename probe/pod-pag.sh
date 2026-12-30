#!/bin/bash
# TEMPORARY probe (not for merge): a CocoaPods app with the PAG subspec calls the PAG helper from another Swift module.
cd "$(dirname "$0")/.." || exit 1
ROOT="$PWD"; mkdir -p build
export LANG=en_US.UTF-8
# CYLTabBarController.podspec is ahead of the other podspecs on this branch; align it or CocoaPods cannot resolve.
V=$(sed -n 's/^ *s\.version *= *"\(.*\)".*/\1/p' CYLAnimatedItem.podspec)
sed -i '' "s/^\( *s\.version *= *\)\".*\"/\1\"$V\"/" CYLTabBarController.podspec
pod lib lint CYLTabBarController.podspec --subspec=PAG --include-podspecs='{CYLUtils,CYLBadge,CYLAnimatedItem}.podspec' \
    --allow-warnings --skip-tests --no-clean --platforms=ios --verbose > build/pod-lint.log 2>&1 \
    && echo "RESULT pod lint PAG PASSED" || { echo "RESULT pod lint PAG FAILED"; grep -E "error:|Undefined symbol|ERROR" build/pod-lint.log | head -30; }
WS=$(sed -n 's/.*Pods workspace available at `\(.*\)`.*/\1/p' build/pod-lint.log | tail -1)
MAIN=$(/usr/bin/find "$(dirname "$WS")" -name main.swift -not -path '*/Pods/*' 2>/dev/null | head -1)
[ -n "$MAIN" ] || { echo "RESULT pod consumer NOT-TESTED (no app main.swift, workspace '$WS')"; exit 0; }
cp "$MAIN" build/main.original
app() {
    xcodebuild build -workspace "$WS" -scheme App -destination 'generic/platform=iOS Simulator' \
        -derivedDataPath "$ROOT/build/dd-pod" CODE_SIGNING_ALLOWED=NO > "build/pod-$1.log" 2>&1
}
app baseline || { echo "RESULT pod baseline FAILED"; grep -E "error:|SILFunction|Undefined symbol" build/pod-baseline.log | head -20; exit 0; }
echo "RESULT pod baseline OK"
check() { # name, call
    { cat build/main.original; printf '\nimport CYLAnimatedItem\nimport CYLTabBarController\nimport CYLUtilsKit\nfunc cylPodProbe() { _ = %s }\n' "$2"; } > "$MAIN"
    if app "$1"; then
        object=$(/usr/bin/find "$ROOT/build/dd-pod" -name main.o -path '*App.build*' | head -1)
        if nm -u "$object" | grep -qx "_$1"; then echo "RESULT pod $1 OK"; else echo "RESULT pod $1 NOT-TESTED (C import not referenced)"; fi
    elif grep -q "SILFunction type mismatch for '$1'" "build/pod-$1.log"; then
        echo "RESULT pod $1 CRASH (DESERIALIZATION FAILURE, SILFunction type mismatch)"
    else
        echo "RESULT pod $1 OTHER-ERROR"; grep -E "error:|SILFunction|Undefined symbol" "build/pod-$1.log" | head -10
    fi
}
check CYLTabBarAnimationOptionsFromURL 'CYLTabBarAnimationOptionsFromURL(nil)'
check CYLTabBarItemsAttributesAddingPAGFiles 'CYLTabBarItemsAttributesAddingPAGFiles([], [], nil)'
check CYLLocalizedString 'CYLLocalizedString(Optional("a") as String?)'
check CYLLocalizedStringForLanguage 'CYLLocalizedStringForLanguage(Optional("a") as String?, Optional("en") as String?)'
check CYLLocalizationLanguage 'CYLLocalizationLanguage() ?? ""'
