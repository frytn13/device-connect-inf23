plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.inf23.device_connect"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.inf23.device_connect"

        minSdk = flutter.minSdkVersion

        // Required for direct Bluetooth adapter control.
        // Intended for local coursework distribution.
        targetSdk = 32

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    lint {
        // Local coursework APK, not Google Play distribution.
        disable.add("ExpiredTargetSdkVersion")
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget =
            org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
