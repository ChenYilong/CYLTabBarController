// [EN] The standalone Remote Config demo (docs/Configuration-File.md, "Firebase Remote Config"): the tab bar starts from the file shipped in
//      the app, then the values a remote source delivered replace it. The default source is a fake Remote Config server on the device (no network), see FakeRemoteConfig.kt, a template URL, or
//      Firebase Remote Config over its REST API (no Firebase SDK, no google-services.json).
// [CN] 独立的 Remote Config 演示（docs/Configuration-File.md，“Firebase Remote Config”）：TabBar 先使用 App 内的文件，再由远程来源下发的值覆盖。
//      来源可以是内置模板（无需网络）、模板 URL，或通过 REST API 访问的 Firebase Remote Config（不需要 Firebase SDK 与 google-services.json）。
//      The skin demo (docs/Remote-Config-Example.md), verified on the Android emulator on 2026-12-08. 已在 Android 模拟器上验证（2026-12-08）。
plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
}

// [EN] The Firebase project values come from a Gradle property (-PcylFirebaseProjectId=…, ~/.gradle/gradle.properties) or from the environment
//      (CYL_FIREBASE_PROJECT_ID, which CI fills from GitHub secrets). Empty: the bundled template is used. None of them is a secret that
//      a client may not hold: they ship in any Firebase app; the API key should still be restricted to this package in the Google Cloud console.
// [CN] Firebase 项目的值来自 Gradle 属性（-PcylFirebaseProjectId=…、~/.gradle/gradle.properties）或环境变量（CYL_FIREBASE_PROJECT_ID，CI 从
//      GitHub secrets 填入）。为空时使用内置模板。它们都不是客户端不能持有的机密：任何 Firebase App 都会带上它们；API key 仍应在 Google Cloud 控制台中限制为本包名。
fun setting(property: String, variable: String): String =
    providers.gradleProperty(property).orElse(providers.environmentVariable(variable)).orElse("").get().replace("\"", "")

android {
    namespace = "com.cyl.tabbar.example.remoteconfig"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.cyl.tabbar.example.remoteconfig"
        minSdk = 23
        targetSdk = 35
        versionCode = 1
        versionName = "1.0.0"
        buildConfigField("String", "FIREBASE_PROJECT_ID", "\"${setting("cylFirebaseProjectId", "CYL_FIREBASE_PROJECT_ID")}\"")
        buildConfigField("String", "FIREBASE_API_KEY", "\"${setting("cylFirebaseApiKey", "CYL_FIREBASE_API_KEY")}\"")
        buildConfigField("String", "FIREBASE_APP_ID", "\"${setting("cylFirebaseAppIdAndroid", "CYL_FIREBASE_APP_ID_ANDROID")}\"")
        buildConfigField("String", "TEMPLATE_URL", "\"${setting("cylRemoteConfigTemplateUrl", "CYL_REMOTE_CONFIG_TEMPLATE_URL")}\"")
    }

    buildFeatures {
        buildConfig = true
    }

    buildTypes {
        release {
            // R8 shrinks and obfuscates the release build. R8 压缩并混淆 release 包。
            isMinifyEnabled = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    androidResources {
        // [EN] The iOS folders an app does not need: app icons and the bundle's translations. [CN] App 不需要的 iOS 目录：App 图标与 bundle 的翻译。
        ignoreAssetsPatterns += listOf("!<dir>AppIcon.appiconset", "!<dir>*.lproj", "!<dir>Configurations", "!Info.plist")
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
    }
}

dependencies {
    implementation(project(":demokit"))
    implementation(project(":classifymenu"))
    implementation(libs.androidx.appcompat)
    implementation(libs.androidx.fragment.ktx)
    implementation(libs.material)
    testImplementation(libs.junit)
    testImplementation(libs.robolectric)
    testImplementation(libs.androidx.test.core)
}
