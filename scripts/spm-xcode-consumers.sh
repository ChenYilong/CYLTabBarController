#!/bin/bash
# Usage: scripts/spm-xcode-consumers.sh [4a|4b|4d ...]      (default: all three rows)
#
# [EN] Rows 4a, 4b and 4d of docs/Swift-Package-Slimming.md: real Xcode projects that depend on this package, built with xcodebuild for the
#      iOS Simulator, each with a new package clone folder (`-clonedSourcePackagesDirPath`). Work folder: ${CYL_ROWS_DIR:-/tmp/xpr/rows}.
#      4a: Example-Swift-SwiftManager (Swift app, local package "..") with the default traits.
#      4b: the same app, its package reference moved to a local wrapper package that names `traits: []`.
#      4d: an Objective-C app (generated with the xcodeproj gem) whose only source has `@import CYLTabBarController;`.
#      Prints, per row, the build result, the "Resolved source packages" list, the checkouts and `du -sk` of the clone folder.
#      The temporary 4b project folders inside the repository are removed at the end.
# [CN] docs/Swift-Package-Slimming.md 的 4a、4b、4d 行：依赖本包的真实 Xcode 项目，用 xcodebuild 为 iOS 模拟器构建，每行使用新的包克隆目录
#      （`-clonedSourcePackagesDirPath`）。工作目录：${CYL_ROWS_DIR:-/tmp/xpr/rows}。
#      4a：Example-Swift-SwiftManager（Swift App，本地包 ".."），默认 traits。
#      4b：同一个 App，包引用改为一个写了 `traits: []` 的本地 wrapper 包。
#      4d：Objective-C App（用 xcodeproj gem 生成），唯一源文件含 `@import CYLTabBarController;`。
#      每行输出构建结果、"Resolved source packages" 列表、checkouts 与克隆目录的 `du -sk`。4b 在仓库内的临时项目目录结束时删除。
set -u
cd "$(dirname "$0")/.." || exit 1
R="$PWD"; ROWS="${CYL_ROWS_DIR:-/tmp/xpr/rows}"; STATUS=0
WANT=("$@"); [[ ${#WANT[@]} -eq 0 ]] && WANT=(4a 4b 4d)

report() { # <row> <work dir> <exit code>
    local row="$1" work="$2" code="$3"
    echo "== row $row: exit=$code"
    grep -E "BUILD (SUCCEEDED|FAILED)" "$work/build.log"
    grep -A4 "Resolved source packages" "$work/build.log" | head -5
    echo "checkouts: $(find "$work/SP/checkouts" -mindepth 1 -maxdepth 1 -exec basename {} \; 2>/dev/null | tr '\n' ' ')"
    echo "repositories: $(find "$work/SP/repositories" -mindepth 1 -maxdepth 1 -exec basename {} \; 2>/dev/null | tr '\n' ' ')"
    du -sk "$work/SP/checkouts" "$work/SP/repositories" "$work/SP/artifacts" 2>&1
    [[ "$code" -eq 0 ]] || STATUS=1
}
build() { # <work dir> <project> <target>
    local work="$1" project="$2" target="$3"
    xcodebuild build -project "$project" -target "$target" -sdk iphonesimulator -arch arm64 SYMROOT="$work/Products" OBJROOT="$work/Obj" \
        -clonedSourcePackagesDirPath "$work/SP" CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO > "$work/build.log" 2>&1
}

for row in "${WANT[@]}"; do
    W="$ROWS/$row"; rm -rf "$W"; mkdir -p "$W"
    case "$row" in
    4a)
        (cd "$R/Example-Swift-SwiftManager" && build "$W" HealthyHome.xcodeproj HealthyHome); report 4a "$W" $? ;;
    4b)
        A="$R/Example-Swift-SwiftManager-4b"; WR="$R/Example-Swift-SwiftManager-4b-Wrapper"
        rm -rf "$A" "$WR"; mkdir -p "$WR/Sources/CYLNoEngine"; cp -R "$R/Example-Swift-SwiftManager" "$A"
        cat > "$WR/Package.swift" <<EOP
// swift-tools-version:6.1
import PackageDescription
let package = Package(
    name: "CYLNoEngineWrapper", platforms: [.iOS(.v15)],
    products: [.library(name: "CYLNoEngine", targets: ["CYLNoEngine"])],
    dependencies: [.package(name: "CYLTabBarController", path: "$R", traits: [])],
    targets: [.target(name: "CYLNoEngine", dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController")])]
)
EOP
        echo '@_exported import CYLTabBarController' > "$WR/Sources/CYLNoEngine/Export.swift"
        python3 - "$A/HealthyHome.xcodeproj/project.pbxproj" <<'EOPY'
import sys
p = sys.argv[1]; t = open(p, encoding="utf-8").read()
t = t.replace("relativePath = ..;", "relativePath = ../Example-Swift-SwiftManager-4b-Wrapper;")
t = t.replace('XCLocalSwiftPackageReference ".."', 'XCLocalSwiftPackageReference "../Example-Swift-SwiftManager-4b-Wrapper"')
t = t.replace("productName = CYLTabBarController;", "productName = CYLNoEngine;")
open(p, "w", encoding="utf-8").write(t)
EOPY
        (cd "$A" && build "$W" HealthyHome.xcodeproj HealthyHome); report 4b "$W" $?
        rm -rf "$A" "$WR" ;;
    4d)
        mkdir -p "$W/ObjCApp/Sources"
        cat > "$W/ObjCApp/Sources/main.m" <<'EOM'
@import UIKit;
@import CYLTabBarController;

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation AppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    CYLTabBarController *tabBarController = [CYLTabBarController tabBarControllerWithConfiguration:@{
        CYLTabBarControllerTabBarItemsAttributes : @[ @{ CYLTabBarItemTitle : @"A" }, @{ CYLTabBarItemTitle : @"B" } ],
    }];
    self.window.rootViewController = tabBarController;
    [self.window makeKeyAndVisible];
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class])); }
}
EOM
        cat > "$W/ObjCApp/gen.rb" <<EOR
require 'xcodeproj'
proj = Xcodeproj::Project.new('ObjCApp.xcodeproj')
target = proj.new_target(:application, 'ObjCApp', :ios, '15.0')
target.add_file_references([proj.new_file('Sources/main.m')])
target.build_configurations.each do |c|
  c.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.example.objcapp'
  c.build_settings['GENERATE_INFOPLIST_FILE'] = 'YES'
  c.build_settings['CLANG_ENABLE_MODULES'] = 'YES'
end
pkg = proj.new(Xcodeproj::Project::Object::XCLocalSwiftPackageReference)
pkg.relative_path = '$R'
proj.root_object.package_references << pkg
dep = proj.new(Xcodeproj::Project::Object::XCSwiftPackageProductDependency)
dep.product_name = 'CYLTabBarController'
dep.package = pkg
target.package_product_dependencies << dep
file = proj.new(Xcodeproj::Project::Object::PBXBuildFile)
file.product_ref = dep
target.frameworks_build_phase.files << file
proj.save
EOR
        (cd "$W/ObjCApp" && ruby gen.rb && build "$W" ObjCApp.xcodeproj ObjCApp); report 4d "$W" $?
        grep -n "@import CYLTabBarController" "$W/ObjCApp/Sources/main.m" ;;
    *) echo "unknown row $row"; STATUS=1 ;;
    esac
done
exit "$STATUS"
