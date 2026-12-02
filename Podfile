# Uncomment the next line to define a global platform for your project
platform :ios, '15.0'
ENV['SWIFT_VERSION'] = '5'
project 'CYLTabBarController.xcodeproj'
target 'CYLTabBarController' do
  # Comment the next line if you don't want to use dynamic frameworks
  use_frameworks!

#pod 'CYLTabBarController', '~> 1.99.39'        # 默认不依赖Lottie
#pod 'CYLTabBarController/LottieObjectiveC', '~> 1.99.39'  # 依赖Lottie Objective-C库
#pod 'CYLTabBarController/LottieSwift', '~> 1.99.39'  # 依赖Lottie Swift库

#pod 'CYLTabBarController', :path => './'
#pod 'CYLTabBarController/LottieObjectiveC', :path => './'
#pod 'CYLTabBarController/LottieSwift', :path => './'
pod 'CYLTabBarController/CYLFlatDesignTabBar', :path => './'
pod 'CYLDeallocBlockExecutor', :git => 'https://github.com/ChenYilong/CYLDeallocBlockExecutor.git', :tag => '1.4.0' # CYLDeallocBlockExecutor 1.4.0 (tagged 2026-12-02; not on CocoaPods trunk yet, so the git source stays; docs/Lifecycle-Library.md)
# [EN] The animated item component's own pod (CYLAnimatedItem.podspec), by the same path until it is on the trunk.
# [CN] 动效组件独立的 pod（CYLAnimatedItem.podspec），发布到 trunk 之前按相同路径引入。
pod 'CYLUtils', :path => './'
pod 'CYLBadge', :path => './'
pod 'CYLAnimatedItem', :path => './'
# [EN] The demo sections are a ClassifyMenu tag list (docs/instructions/examples.md, "Demo lists that need sections use a ClassifyMenu tag list"). Pinned by commit; no copy of its sources.
# [CN] 演示 section 使用 ClassifyMenu 的 TagList（docs/instructions/examples.md）。按 commit 固定；不复制其源码。
# [EN] One pin for every platform: 505a1814 (ClassifyMenu fix/shared-contrast-ios, 2026-11-30; badges drawn with CYLBadge). HarmonyOS, Android and the mini
#      program read the same commit from CrossPlatform/harmonyos-cyltabbar/classifymenu.pin.
# [CN] 所有平台同一个 pin：505a1814（ClassifyMenu feat/harmony，2026-12-02，fd5b804a 在其历史重写后已不存在；角标用 CYLBadge 绘制）。鸿蒙、Android、小程序从
#      CrossPlatform/harmonyos-cyltabbar/classifymenu.pin 读取同一提交。
pod 'CollectionViewClassifyMenu', :git => 'https://github.com/ChenYilong/CollectionViewClassifyMenu.git', :commit => '505a18146a062499d2776ccff2ace1776f032420'

#only for test
#pod 'CYLTabBarController/CYLFlatDesignTabBar', :git => 'https://github.com/ChenYilong/CYLTabBarController.git', :branch => 'fix/flatdesign-tabbar-position-during-transition'
# Placeholders (empty data, no network) and pull to refresh, at the latest commit of CYLTableViewPlaceHolder on any
# branch (AGENTS.md, "Depending on CYLTableViewPlaceHolder"; find it with scripts/latest-cyl-commit.sh). Replaces MJRefresh.
pod 'CYLTableViewPlaceHolder', :git => 'https://github.com/ChenYilong/CYLTableViewPlaceHolder.git', :commit => 'bc63107c642357d20b7760b5264571fdf22e27a4'
# Every animation type of CYLTableViewPlaceHolder: each demo list uses another one (CYLDemoPlaceholderAnimation).
pod 'CYLTableViewPlaceHolder/LottieSwift', :git => 'https://github.com/ChenYilong/CYLTableViewPlaceHolder.git', :commit => 'bc63107c642357d20b7760b5264571fdf22e27a4'
pod 'CYLTableViewPlaceHolder/PAG', :git => 'https://github.com/ChenYilong/CYLTableViewPlaceHolder.git', :commit => 'bc63107c642357d20b7760b5264571fdf22e27a4'
pod 'CYLTableViewPlaceHolder/Rive', :git => 'https://github.com/ChenYilong/CYLTableViewPlaceHolder.git', :commit => 'bc63107c642357d20b7760b5264571fdf22e27a4'
pod 'CYLTableViewPlaceHolder/GIF', :git => 'https://github.com/ChenYilong/CYLTableViewPlaceHolder.git', :commit => 'bc63107c642357d20b7760b5264571fdf22e27a4'

end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings["IPHONEOS_DEPLOYMENT_TARGET"] = "15.0"
    end
  end
end
