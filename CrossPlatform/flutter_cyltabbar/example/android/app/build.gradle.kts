plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// [EN] google-services.json (never committed, see .gitignore) configures Firebase for lib/remote_config_firebase.dart. Without it the plugin is
//      not applied: the example still builds, and the Remote Config demo uses its fake server.
// [CN] google-services.json（不提交，见 .gitignore）为 lib/remote_config_firebase.dart 配置 Firebase。没有它时不应用该插件：示例仍可构建，
//      Remote Config 演示使用 fake 服务器。
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// [EN] The Lottie tab icons of the Objective-C example (Example/Classes/Other/LottieResources), read as assets.
// [CN] Objective-C 示例的 Lottie Tab 图标（Example/Classes/Other/LottieResources），作为 assets 读取。
val cylRepository = file("$projectDir/../../../../..")

android {
    namespace = "com.cyl.tabbar.flutter_cyltabbar_example"
    sourceSets {
        getByName("main") {
            assets.srcDir("$cylRepository/Example/Classes/Other/LottieResources")
            // [EN] icons.riv of Example-SwiftUI-Rive, for the Rive tab icons (not a copy). [CN] Rive Tab 图标所用的 icons.riv（不是副本）。
            assets.srcDir("$cylRepository/Example-SwiftUI-Rive/AnimatedApp/RiveAssets")
        }
    }
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.cyl.tabbar.flutter_cyltabbar_example"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            // [EN] R8 shrinks and obfuscates the release build (Flutter adds its rules and this folder's proguard-rules.pro).
            // [CN] R8 压缩并混淆 release 包（Flutter 会加入自己的规则与本目录的 proguard-rules.pro）。
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    // [EN] The Lottie tab icons (the library plays them when lottie-android is present). [CN] Lottie Tab 图标（引入 lottie-android 时库会播放）。
    implementation(libs.lottie)
    // [EN] The Rive tab icons (the library plays them through rive-android, found by reflection; it calls Rive.init).
    // [CN] Rive Tab 图标（库通过反射找到 rive-android 播放，并调用 Rive.init）。
    implementation(libs.rive.android)
}
