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
  # [EN] With static libraries Objective-C++ has no Clang modules (they clash with React's prebuilt headers), so a generated
  #      Swift header does not import what it builds on. The folders of the lower layers (CYLUtils, CYLBadge) are listed too,
  #      and the .mm files import the generated headers bottom layer first.
  # [CN] 静态库下 Objective-C++ 不开启 Clang modules（会与 React 预编译头文件冲突），因此 Swift 生成头文件不会自行导入其依赖。
  #      这里同时列出下层（CYLUtils、CYLBadge）的目录，.mm 文件按从下到上的顺序导入生成头文件。
  s.pod_target_xcconfig = {
    "HEADER_SEARCH_PATHS" => "\"$(PODS_CONFIGURATION_BUILD_DIR)/CYLTabBarController/Swift Compatibility Header\" \"$(PODS_CONFIGURATION_BUILD_DIR)/CYLAnimatedItem/Swift Compatibility Header\" \"$(PODS_CONFIGURATION_BUILD_DIR)/CYLBadge/Swift Compatibility Header\" \"$(PODS_CONFIGURATION_BUILD_DIR)/CYLUtils/Swift Compatibility Header\""
  }

  install_modules_dependencies(s)
end
