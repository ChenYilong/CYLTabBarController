#!/bin/bash
# TEMPORARY probe (not for merge). Usage: probe/run.sh  -> one "RESULT name verdict" line per C name.
cd "$(dirname "$0")/.." || exit 1
FILE=CYLTabBarControllerTests/CYLAnimatedItemTestTag.swift
DD="${DD:-build/dd}"
mkdir -p build
build() {
    xcodebuild build-for-testing -project CYLTabBarController.xcodeproj -scheme CYLTabBarController-Framework \
        -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" CODE_SIGNING_ALLOWED=NO > "build/$1.log" 2>&1
}
cp "$FILE" build/original.swift
build baseline || { echo "RESULT baseline FAILED"; grep -E "error:|SILFunction" build/baseline.log | head -20; exit 1; }
echo "RESULT baseline OK"
for name in $(sed -n 's|^// probe: ||p' probe/CYLCNameProbe.swift); do
    { cat build/original.swift; sed -n '/^import /p' probe/CYLCNameProbe.swift
      awk -v n="$name" '/^\/\/ probe: /{on = ($3 == n); next} on' probe/CYLCNameProbe.swift; } > "$FILE"
    if build "$name"; then
        object=$(/usr/bin/find "$DD" -name CYLAnimatedItemTestTag.o | head -1)
        if nm -u "$object" | grep -qx "_$name"; then echo "RESULT $name OK"; else echo "RESULT $name NOT-TESTED (C import not referenced)"; fi
    elif grep -q "SILFunction type mismatch for '$name'" "build/$name.log"; then
        echo "RESULT $name CRASH (DESERIALIZATION FAILURE, SILFunction type mismatch)"
    else
        echo "RESULT $name OTHER-ERROR"; grep -E "error:|SILFunction" "build/$name.log" | head -10
    fi
done
cp build/original.swift "$FILE"

# SwiftPM: the same blocks in an app-like consumer package (the PAG C header is visible only here).
ROOT="$PWD"; W="${SPM_DIR:-$ROOT/build/consumer}"; rm -rf "$W"; mkdir -p "$W/Sources/Consumer" "$W/Sources/Shim/include"
printf '#import <Foundation/Foundation.h>\nNS_ASSUME_NONNULL_BEGIN\nFOUNDATION_EXTERN NSArray<NSDictionary *> *CYLTabBarItemsAttributesAddingPAGFiles(NSArray<NSDictionary *> *attributes, NSArray<NSString *> *pagFileNames, NSBundle * _Nullable bundle);\nNS_ASSUME_NONNULL_END\n' > "$W/Sources/Shim/include/Shim.h"
touch "$W/Sources/Shim/shim.m"
cat > "$W/Package.swift" <<EOP
// swift-tools-version:6.1
import PackageDescription
let package = Package(
    name: "Consumer", platforms: [.iOS(.v15)],
    products: [.library(name: "Consumer", targets: ["Consumer"])],
    dependencies: [.package(name: "CYLTabBarController", path: "$ROOT", traits: [])],
    targets: [.target(name: "Shim"), .target(name: "Consumer", dependencies: ["Shim", .product(name: "CYLTabBarController", package: "CYLTabBarController")])]
)
EOP
spm() {
    (cd "$W" && xcodebuild build -scheme Consumer -destination 'generic/platform=iOS Simulator' -derivedDataPath "$W/DD" \
        -clonedSourcePackagesDirPath "$W/SP" CODE_SIGNING_ALLOWED=NO SWIFT_ENABLE_EXPLICIT_MODULES=YES > "$ROOT/build/spm-$1.log" 2>&1)
}
printf 'import Foundation\nimport CYLTabBarController\n' > "$W/Sources/Consumer/Consumer.swift"
spm baseline || { echo "RESULT spm baseline FAILED"; grep -E "error:|SILFunction" build/spm-baseline.log | head -20; exit 1; }
echo "RESULT spm baseline OK"
for name in $(sed -n 's|^// probe: ||p' probe/CYLCNameProbe.swift); do
    { printf 'import Foundation\nimport CYLTabBarController\n'
      [ "$name" = CYLTabBarItemsAttributesAddingPAGFiles ] && printf 'import Shim\n'
      awk -v n="$name" '/^\/\/ probe: /{on = ($3 == n); next} on' probe/CYLCNameProbe.swift; } > "$W/Sources/Consumer/Consumer.swift"
    if spm "$name"; then
        object=$(/usr/bin/find "$W/DD" -name Consumer.o | head -1)
        if nm -u "$object" | grep -qx "_$name"; then echo "RESULT spm $name OK"; else echo "RESULT spm $name NOT-TESTED (C import not referenced)"; fi
    elif grep -q "SILFunction type mismatch for '$name'" "build/spm-$name.log"; then
        echo "RESULT spm $name CRASH (DESERIALIZATION FAILURE, SILFunction type mismatch)"
    elif grep -q "must be unwrapped" "build/spm-$name.log"; then
        echo "RESULT spm $name NOT-REACHABLE (only the Swift overload is visible)"
    else
        echo "RESULT spm $name OTHER-ERROR"; grep -E "error:|SILFunction" "build/spm-$name.log" | head -10
    fi
done

# SwiftPM consumer of the CYLUtilsKit product, which re-exports the C declarations (CYLUtilsObjC).
sed -i '' 's|\.product(name: "CYLTabBarController", package: "CYLTabBarController")|.product(name: "CYLTabBarController", package: "CYLTabBarController"), .product(name: "CYLUtilsKit", package: "CYLTabBarController")|' "$W/Package.swift"
for name in CYLLocalizedString CYLLocalizedStringForLanguage CYLLocalizationLanguage; do
    { printf 'import Foundation\nimport CYLUtilsKit\n'
      awk -v n="$name" '/^\/\/ probe: /{on = ($3 == n); next} on' probe/CYLCNameProbe.swift; } > "$W/Sources/Consumer/Consumer.swift"
    if spm "utils-$name"; then
        object=$(/usr/bin/find "$W/DD" -name Consumer.o | head -1)
        if nm -u "$object" | grep -qx "_$name"; then echo "RESULT spm-CYLUtilsKit $name OK"; else echo "RESULT spm-CYLUtilsKit $name NOT-TESTED (C import not referenced)"; fi
    elif grep -q "SILFunction type mismatch for '$name'" "build/spm-utils-$name.log"; then
        echo "RESULT spm-CYLUtilsKit $name CRASH (DESERIALIZATION FAILURE, SILFunction type mismatch)"
    else
        echo "RESULT spm-CYLUtilsKit $name OTHER-ERROR"; grep -E "error:|SILFunction" "build/spm-utils-$name.log" | head -10
    fi
done
