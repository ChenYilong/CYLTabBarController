// CYLTabBarController for Android: the iOS library's public API, in Kotlin and Java (docs/Android-API-Map.md).
// Android 版 CYLTabBarController：iOS 库的公开 API，用 Kotlin 与 Java 实现（docs/Android-API-Map.md）。
plugins {
    alias(libs.plugins.android.library)
    alias(libs.plugins.kotlin.android)
    `maven-publish`
    signing
}

android {
    namespace = "com.cyl.tabbar"
    compileSdk = 35

    defaultConfig {
        minSdk = 23
        consumerProguardFiles("consumer-rules.pro")
        // [EN] The tab icon pixel check on a device or emulator, run with `adb shell am instrument`. [CN] 设备或模拟器上的 Tab 图标像素检查，用 `adb shell am instrument` 运行。
        testInstrumentationRunner = "com.cyl.tabbar.CYLTintDeviceRunner"
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
        // [EN] Interface bodies are JVM default methods (and `DefaultImpls` stays): a Java implementer, or a class compiled against an
        //      earlier release, needs no new method.
        // [CN] 接口方法体编译为 JVM 默认方法（并保留 `DefaultImpls`）：Java 实现类或基于早期版本编译的类无需实现新方法。
        freeCompilerArgs += "-Xjvm-default=all-compatibility"
    }

    publishing {
        singleVariant("release") {
            withSourcesJar()
        }
    }

    testOptions {
        // Robolectric runs the view tests on the JVM. Robolectric 在 JVM 上运行视图测试。
        unitTests.isIncludeAndroidResources = true
        // [EN] The default test heap (512 MB) is too small for this many view tests; the run then hangs.
        // [CN] 默认的测试堆（512 MB）容纳不下这么多视图测试；运行会因此挂起。
        unitTests.all { it.maxHeapSize = "2g" }
    }
}

dependencies {
    // The page registry and the configuration rules (pure Kotlin). 页面注册表与配置规则（纯 Kotlin）。
    api(project(":tabpages"))
    api(project(":cylanimateditem"))
    // [EN] The badge (and, below it, the utils and the lifecycle library) comes through `:cylanimateditem`; named here as the tab bar uses it directly.
    // [CN] 角标（以及其下的 utils 与生命周期库）经由 `:cylanimateditem` 得到；这里写出是因为 TabBar 直接使用它。
    api(project(":cylbadge"))
    implementation(libs.androidx.appcompat)
    implementation(libs.androidx.fragment.ktx)
    // [EN] D8: the lifecycle library (CYLDeallocBlockExecutor) comes through `:cylutils`, the only module that declares it.
    // [CN] D8：生命周期库（CYLDeallocBlockExecutor）经由 `:cylutils` 得到，只有它声明该库。
    // [EN] Only for `cyl_setupWithViewPager2`: an app that uses it adds ViewPager2 itself. [CN] 仅用于 `cyl_setupWithViewPager2`：使用它的 App 自行添加 ViewPager2。
    compileOnly(libs.androidx.viewpager2)
    testImplementation(libs.androidx.viewpager2)
    testImplementation(libs.junit)
    testImplementation(libs.robolectric)
    // [EN] Only to test the Lottie animator found by reflection; apps add Lottie themselves. [CN] 仅用于测试通过反射找到的 Lottie animator；App 自行添加 Lottie。
    testImplementation(libs.lottie)
    // [EN] Only to test the system tab bar height read from Material themes. [CN] 仅用于测试从 Material 主题读取的系统 TabBar 高度。
    testImplementation(libs.material)
    testImplementation(libs.androidx.test.core)
    testImplementation(kotlin("test"))
}

tasks.withType<Test> {
    // The shared configuration file of the iOS library, and Robolectric's Android jars from Google's Maven Central mirror.
    // iOS 库共用的配置文件；Robolectric 的 Android jar 从 Google 的 Maven Central 镜像下载。
    systemProperty("cyl.sharedConfiguration", rootProject.file("../Example-Shared/Configurations/cyl_tabbar_configuration.json").absolutePath)
    // The shared PlusButton symmetry case table, read by the unit test of the layout function on every platform.
    // 共享的 PlusButton 对称用例表，每个平台的布局函数单元测试都会读取它。
    systemProperty("cyl.symmetryCases", rootProject.file("../docs/PlusButton-Symmetry-Cases.json").absolutePath)
    // The file is an input of the test task: an edit of the table alone runs the tests again instead of leaving them UP-TO-DATE.
    // 该文件是测试任务的输入：只改动用例表时也会重新运行测试，而不是显示 UP-TO-DATE。
    inputs.file(rootProject.file("../docs/PlusButton-Symmetry-Cases.json")).withPropertyName("symmetryCases")
    // The shared More sheet case table (docs/More-Sheet.md), read by the unit test of the order model.
    // 共享的「更多」面板用例表（docs/More-Sheet.md），顺序模型的单元测试读取它。
    systemProperty("cyl.moreSheetCases", rootProject.file("../docs/More-Sheet-Cases.json").absolutePath)
    inputs.file(rootProject.file("../docs/More-Sheet-Cases.json")).withPropertyName("moreSheetCases")
    // The shared case table of the scrollable mode and of the swipe (docs/Tab-Bar-Scroll.md).
    // 滚动模式与滑动的共享用例表（docs/Tab-Bar-Scroll.md）。
    systemProperty("cyl.tabBarScrollCases", rootProject.file("../docs/Tab-Bar-Scroll-Cases.json").absolutePath)
    inputs.file(rootProject.file("../docs/Tab-Bar-Scroll-Cases.json")).withPropertyName("tabBarScrollCases")
    // The configuration React Native and Flutter emit, read by CYLWrapperSymmetryFixtureTest.
    // React Native 与 Flutter 输出的配置，由 CYLWrapperSymmetryFixtureTest 读取。
    systemProperty("cyl.wrapperSymmetry", rootProject.file("../CrossPlatform/wrapper-fixtures/plus_symmetry.json").absolutePath)
    inputs.file(rootProject.file("../CrossPlatform/wrapper-fixtures/plus_symmetry.json")).withPropertyName("wrapperSymmetry")
    systemProperty("robolectric.dependency.repo.url", "https://maven-central.storage-download.googleapis.com/maven2")
    systemProperty("robolectric.dependency.repo.id", "central-mirror")
}

// [EN] Published as io.github.chenyilong:cyl-tab-bar-controller (scripts/publish-android.sh). Maven Central needs a javadoc jar:
//      the Kotlin API is documented in docs/, so the jar carries those documents.
// [CN] 发布为 io.github.chenyilong:cyl-tab-bar-controller（scripts/publish-android.sh）。Maven Central 需要 javadoc jar：Kotlin API
//      的文档在 docs/ 中，因此该 jar 包含这些文档。
val javadocJar by tasks.registering(Jar::class) {
    archiveClassifier.set("javadoc")
    from(rootProject.file("../docs")) {
        include("Android-Library.md", "Android-API-Map.md", "Configuration-File.md")
    }
}

afterEvaluate {
    publishing {
        publications {
            create<MavenPublication>("release") {
                artifactId = "cyl-tab-bar-controller"
                from(components["release"])
                artifact(javadocJar)
            }
        }
    }
}
