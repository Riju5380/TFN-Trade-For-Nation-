plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.tfn"
    compileSdk = flutter.compileSdkVersion
    // Pinned to the NDK already installed on this PC; Flutter 3.50's default
    // (28.2) is not installed and is a large download.
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.tfn"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // The app name shown under the launcher icon; debug builds override
        // it below so both can be told apart on one phone.
        manifestPlaceholders["appLabel"] = "Trade For Nation"
    }

    // The AGP 9.3.1 "lintVital" pass that runs before a release build crashes
    // inside its own Java doc-comment parser (a tooling bug, not an app
    // problem), which blocks `flutter build apk`. Skip it for release builds.
    lint {
        checkReleaseBuilds = false
    }

    buildTypes {
        debug {
            // Debug builds install NEXT TO a normal build instead of
            // replacing it: a different app id (and name), so a build signed
            // with another key never conflicts and no app data is lost.
            applicationIdSuffix = ".rebuild"
            manifestPlaceholders["appLabel"] = "TFN Rebuild"
        }
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
