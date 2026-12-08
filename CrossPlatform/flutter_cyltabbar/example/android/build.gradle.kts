allprojects {
    repositories {
        google()
        mavenCentral()
        // [EN] CYLDeallocBlockExecutor (com.github.ChenYilong) is only on JitPack: a dependency of the library sources. [CN] CYLDeallocBlockExecutor（com.github.ChenYilong）只在 JitPack 上：库源码的依赖。
        maven("https://jitpack.io") { content { includeGroup("com.github.ChenYilong"); includeGroup("com.github.ChenYilong.CYLDeallocBlockExecutor") } }
    }
}

// [EN] The root project, the app and the cyl_tab_bar_controller plugin lock their dependencies (gradle.lockfile next to each
//      build file). LENIENT: a new Flutter SDK or plugin version updates the build instead of failing it; refresh with
//      `./gradlew dependencies :app:dependencies :cyl_tab_bar_controller:dependencies --write-locks`.
// [CN] 根工程、App 与 cyl_tab_bar_controller 插件锁定依赖（各构建文件旁的 gradle.lockfile）。LENIENT：Flutter SDK 或插件升级时继续构建而不是失败；
//      用 `./gradlew dependencies :app:dependencies :cyl_tab_bar_controller:dependencies --write-locks` 更新。
allprojects {
    if (this == rootProject || name == "app" || name == "cyl_tab_bar_controller") {
        dependencyLocking {
            lockAllConfigurations()
            lockMode.set(LockMode.LENIENT)
        }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    group = "build"
    description = "Deletes the build folder of the example and its plugins."
    delete(rootProject.layout.buildDirectory)
}
