// [EN] Compile check of the merged Kotlin sources WITHOUT the Android SDK: JVM Kotlin against the old android.jar stubs from Maven Central
//      plus a stub `R`. It checks syntax and types only, not resources, manifests or run-time behavior. Run: ./check.sh
// [CN] 不需要 Android SDK 的编译检查：用 Maven Central 上旧版 android.jar 桩和一个桩 R 对 Kotlin 源码做 JVM 编译。只检查语法和类型，不检查资源、清单和运行行为。运行 ./check.sh
pluginManagement { repositories { maven("https://maven-central.storage-download.googleapis.com/maven2"); gradlePluginPortal() } }
dependencyResolutionManagement { repositories { maven("https://maven-central.storage-download.googleapis.com/maven2") } }
rootProject.name = "cyl-merged-kotlin-check"
