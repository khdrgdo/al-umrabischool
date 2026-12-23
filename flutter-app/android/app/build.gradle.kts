plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "sd.alumrabi.parent_flutter"
    compileSdk = 34
    ndkVersion = "26.1.10909125"
    packaging { jniLibs { useLegacyPackaging = true } }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    // Never assign this private installation the school's production signing identity.
    val keyPath = providers.environmentVariable("ALUMRABI_PREVIEW_KEYSTORE").orNull
    val passwordPath = providers.environmentVariable("ALUMRABI_PREVIEW_STOREPASS_FILE").orNull
    val keyAliasValue = "alumrabi-preview"
    require((keyPath == null) == (passwordPath == null))
    if (keyPath != null && passwordPath != null) {
        val pass = file(passwordPath).readText().trim()
        signingConfigs {
            create("production") {
                storeFile = file(keyPath)
                storePassword = pass
                keyAlias = keyAliasValue
                keyPassword = pass
                storeType = "PKCS12"
            }
        }
        buildTypes.getByName("release").signingConfig = signingConfigs.getByName("production")
    }
    // A separate Android sandbox preserves the installed preview and its data.
    buildTypes.getByName("release").apply {
        applicationIdSuffix = ".feedbacktest"
        manifestPlaceholders["alumrabiAppLabel"] = "العمرابي (اختبار مستقل)"
    }
    buildTypes.getByName("debug").apply {
        applicationIdSuffix = ".internal"
        manifestPlaceholders["alumrabiAppLabel"] = "العمرابي (اختبار داخلي)"
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "sd.alumrabi.parent.flutterpreview"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = 34
        // Continue the private Android release sequence (Build 17 used code 2017).
        versionCode = 2000 + flutter.versionCode
        versionName = flutter.versionName
    }

}

flutter {
    source = "../.."
}
