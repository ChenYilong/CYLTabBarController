require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

Pod::Spec.new do |s|
  s.name         = "Cyltabbar"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = package["license"]
  s.authors      = package["author"]

  s.platforms    = { :ios => min_ios_version_supported }
  s.source       = { :git => "https://github.com/ChenYilong/CYLTabBarController.git", :tag => "v#{s.version}" }

  s.source_files = "ios/**/*.{h,m,mm,swift,cpp}"
  s.private_header_files = "ios/**/*.h"

  # The iOS library itself. In this repository the example app takes it from the local sources
  # (`pod 'CYLTabBarController', :path => ...` in example/ios/Podfile), so a change in the library shows at once.
  s.dependency "CYLTabBarController"
  # [EN] With static libraries, the library's generated Swift header (CYLTabBarHostView and the other classes translated to
  #      Swift) is in its "Swift Compatibility Header" folder; with frameworks it is in the framework.
  # [CN] 使用静态库时，库生成的 Swift 头文件（CYLTabBarHostView 等已翻译为 Swift 的类）位于其 "Swift Compatibility Header" 目录；使用 framework 时位于 framework 中。
  #      The same for the CYLAnimatedItem pod (`CYLAnimatedItemView`, behind `CyltabbarAnimationView`): without its folder the
  #      animation view compiles empty (found on the simulator 2026-11-23). 动效组件 pod 同理（`CyltabbarAnimationView` 背后的
  #      `CYLAnimatedItemView`）：缺少其目录时动画视图会编译为空（2026-11-23 在模拟器上发现）。
  # [EN] UNVERIFIED (written 2026-12-05, not built): with static libraries the .mm files include the generated Swift headers, which
  #      bring in the modules they need with `@import` only when Objective-C++ has Clang modules. Without them the Swift classes
  #      (`CYLAnimatedItemView`, ...) stay undeclared, so modules are turned on for this pod's C++ compiles.
  # [CN] 未验证（2026-12-05 编写，未构建）：静态库下 .mm 文件包含 Swift 生成头文件，只有 Objective-C++ 开启 Clang modules 时，这些头文件才会
  #      用 `@import` 引入所需模块；否则 Swift 类（`CYLAnimatedItemView` 等）没有声明，因此为本 pod 的 C++ 编译开启 modules。
  s.pod_target_xcconfig = {
    "HEADER_SEARCH_PATHS" => "\"$(PODS_CONFIGURATION_BUILD_DIR)/CYLTabBarController/Swift Compatibility Header\" \"$(PODS_CONFIGURATION_BUILD_DIR)/CYLAnimatedItem/Swift Compatibility Header\"",
    "CLANG_ENABLE_MODULES" => "YES",
    "OTHER_CPLUSPLUSFLAGS" => "$(inherited) $(OTHER_CFLAGS) -fmodules -fcxx-modules"
  }

  install_modules_dependencies(s)
end
