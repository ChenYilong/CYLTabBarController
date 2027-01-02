#!/bin/bash
# TEMPORARY probe (not for merge): calls CYLLocalizationLanguage from Swift in another module, from three consumers.
# One compile per form. CONTROL is CYLLocalizedString with a String? argument; its known compiler crash is expected.
cd "$(dirname "$0")/.." || exit 1
ROOT="$PWD"; mkdir -p build; export LANG=en_US.UTF-8
FORMS=(control plain force chain)
call() {
    case "$1" in
        control) echo 'func cylProbe(_ key: String?) { _ = CYLLocalizedString(key) }' ;;
        plain) echo 'func cylProbe() { _ = CYLLocalizationLanguage() }' ;;
        force) echo 'func cylProbe() { _ = CYLLocalizationLanguage()! }' ;;
        chain) echo 'func cylProbe() { _ = CYLLocalizationLanguage()?.count }' ;;
    esac
}
verdict() { # consumer form exit-code log object
    name=CYLLocalizationLanguage; [ "$2" = control ] && name=CYLLocalizedString
    if [ "$3" = 0 ]; then
        if nm -u "$5" | grep -qx "_$name"; then echo "RESULT $1 $2 $name OK (C name referenced)"; else echo "RESULT $1 $2 $name NOT-TESTED (C name not referenced)"; fi
    elif grep -q "SILFunction type mismatch for '$name'" "$4"; then
        message=$(grep -m1 "SILFunction type mismatch for '$name'" "$4")
        if [ "$2" = control ]; then
            echo "RESULT $1 $2 $name EXPECTED-CONTROL-FAILURE: $message"
        else
            echo "RESULT $1 $2 $name CRASH: $message"
        fi
    else
        echo "RESULT $1 $2 $name COMPILE-ERROR: $(grep -m1 -E 'error:|SILFunction' "$4" | sed "s|.*/||")"
    fi
}

# 1. framework test target
FILE=CYLTabBarControllerTests/CYLAnimatedItemTestTag.swift
cp "$FILE" build/original.swift
fw() {
    xcodebuild build-for-testing -project CYLTabBarController.xcodeproj -scheme CYLTabBarController-Framework \
        -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd-fw CODE_SIGNING_ALLOWED=NO > "build/fw-$1.log" 2>&1
}
if fw baseline; then
    echo "RESULT framework baseline OK"
    for f in "${FORMS[@]}"; do
        { cat build/original.swift; printf 'import Foundation\nimport CYLAnimatedItem\nimport CYLTabBarController\n'; call "$f"; } > "$FILE"
        fw "$f"; code=$?
        verdict framework "$f" "$code" "build/fw-$f.log" "$(/usr/bin/find build/dd-fw -name CYLAnimatedItemTestTag.o | head -1)"
    done
else
    echo "RESULT framework baseline FAILED"; grep -E "error:|SILFunction" build/fw-baseline.log | head -20
fi
cp build/original.swift "$FILE"

# 2. SwiftPM consumer (products CYLTabBarController and CYLUtilsKit)
W="$ROOT/build/consumer"; mkdir -p "$W/Sources/Consumer"
cat > "$W/Package.swift" <<EOP
// swift-tools-version:6.1
import PackageDescription
let package = Package(
    name: "Consumer", platforms: [.iOS(.v15)],
    products: [.library(name: "Consumer", targets: ["Consumer"])],
    dependencies: [.package(name: "CYLTabBarController", path: "$ROOT", traits: [])],
    targets: [.target(name: "Consumer", dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController"), .product(name: "CYLUtilsKit", package: "CYLTabBarController")])]
)
EOP
spm() {
    (cd "$W" && xcodebuild build -scheme Consumer -destination 'generic/platform=iOS Simulator' -derivedDataPath "$W/DD" \
        -clonedSourcePackagesDirPath "$W/SP" CODE_SIGNING_ALLOWED=NO SWIFT_ENABLE_EXPLICIT_MODULES=YES > "$ROOT/build/spm-$1.log" 2>&1)
}
printf 'import Foundation\nimport CYLTabBarController\nimport CYLUtilsKit\n' > "$W/Sources/Consumer/Consumer.swift"
if spm baseline; then
    echo "RESULT swiftpm baseline OK"
    for f in "${FORMS[@]}"; do
        { printf 'import Foundation\nimport CYLTabBarController\nimport CYLUtilsKit\n'; call "$f"; } > "$W/Sources/Consumer/Consumer.swift"
        spm "$f"; code=$?
        verdict swiftpm "$f" "$code" "build/spm-$f.log" "$(/usr/bin/find "$W/DD" -name Consumer.o | head -1)"
    done
else
    echo "RESULT swiftpm baseline FAILED"; grep -E "error:|SILFunction" build/spm-baseline.log | head -20
fi

# 3. CocoaPods app. CYLTabBarController.podspec is ahead of the other podspecs; align it or CocoaPods cannot resolve.
V=$(sed -n 's/^ *s\.version *= *"\(.*\)".*/\1/p' CYLAnimatedItem.podspec)
sed -i '' "s/^\( *s\.version *= *\)\".*\"/\1\"$V\"/" CYLTabBarController.podspec
if pod lib lint CYLTabBarController.podspec --subspec=PAG --include-podspecs='{CYLUtils,CYLBadge,CYLAnimatedItem}.podspec' \
    --allow-warnings --skip-tests --no-clean --platforms=ios --verbose > build/pod-lint.log 2>&1; then
    echo "RESULT cocoapods lint PASSED"
else
    echo "RESULT cocoapods lint FAILED"
    grep -E "error:|Undefined symbol|ERROR" build/pod-lint.log | head -30
fi
# shellcheck disable=SC2016 # The backticks are literal delimiters matched by sed.
WS=$(sed -n 's/.*Pods workspace available at `\(.*\)`.*/\1/p' build/pod-lint.log | tail -1)
MAIN=$(/usr/bin/find "$(dirname "$WS")" -name main.swift -not -path '*/Pods/*' 2>/dev/null | head -1)
[ -n "$MAIN" ] || { echo "RESULT cocoapods NOT-TESTED (no app main.swift, workspace '$WS')"; exit 0; }
cp "$MAIN" build/main.original
app() {
    xcodebuild build -workspace "$WS" -scheme App -destination 'generic/platform=iOS Simulator' \
        -derivedDataPath "$ROOT/build/dd-pod" CODE_SIGNING_ALLOWED=NO > "build/pod-$1.log" 2>&1
}
app baseline || { echo "RESULT cocoapods baseline FAILED"; grep -E "error:|SILFunction|Undefined symbol" build/pod-baseline.log | head -20; exit 0; }
echo "RESULT cocoapods baseline OK"
for f in "${FORMS[@]}"; do
    { cat build/main.original; printf '\nimport CYLAnimatedItem\nimport CYLTabBarController\nimport CYLUtilsKit\n'; call "$f"; } > "$MAIN"
    app "$f"; code=$?
    verdict cocoapods "$f" "$code" "build/pod-$f.log" "$(/usr/bin/find build/dd-pod -name main.o -path '*App.build*' | head -1)"
done
