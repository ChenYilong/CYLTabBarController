// Merged pull-to-refresh library (SmartRefreshLayout + android-Ultra-Pull-To-Refresh + SVPullToRefresh in Kotlin).
// [EN] CYLTabBarController is integrated by LOCAL PATH: its :cyltabbar module is used in place and shares the version catalog of Example-Android.
//      A Gradle commit reference (sourceControl / JitPack) was not tried here: see docs/Android-Merged-Pull-To-Refresh.md.
// [CN] 以本地路径集成 CYLTabBarController：直接使用其 :cyltabbar 模块，并与 Example-Android 共用版本目录。
//      Gradle 的提交引用（sourceControl / JitPack）在此未尝试，见 docs/Android-Merged-Pull-To-Refresh.md。
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
        maven("https://jitpack.io") { content { includeGroup("com.github.ChenYilong"); includeGroup("com.github.ChenYilong.CYLDeallocBlockExecutor") } }
    }
    versionCatalogs {
        create("libs") { from(files("../../Example-Android/gradle/libs.versions.toml")) }
    }
}
rootProject.name = "CYLMergedRefresh"
include(":library")
include(":cyltabbar")
project(":cyltabbar").projectDir = file("../../Example-Android/cyltabbar")
