plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signingFile = rootProject.file("key.properties")
val releaseKeys = java.util.Properties().apply { if (signingFile.exists()) signingFile.inputStream().use { load(it) } }
val signingFields = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val hasReleaseKeys = signingFields.all { !releaseKeys.getProperty(it).isNullOrBlank() }
if (signingFile.exists() && !hasReleaseKeys) error("android/key.properties is incomplete")

val enableEosSdk = file("eos-sdk/include/eos_sdk.h").exists() && file("eos-sdk/EOSSDK.aar").exists()

android {
    if (enableEosSdk) {
        externalNativeBuild {
            cmake { path = file("../../native/eos/CMakeLists.txt") }
        }
        // The AAR and CMake imported library refer to the same SDK binary.
        packaging { jniLibs { pickFirsts.add("**/libEOSSDK.so") } }
    }
    namespace = "com.zzan.zzan"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.wonjongseo.zzan"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = maxOf(flutter.minSdkVersion, if (enableEosSdk) 26 else 23)
        manifestPlaceholders["zzanAdMobAppId"] = providers.gradleProperty("ZZAN_ADMOB_APP_ID").orElse("ca-app-pub-9712392194582442~3779834920").get()
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeys) create("storeRelease") {
            storeFile = rootProject.file(releaseKeys.getProperty("storeFile"))
            storePassword = releaseKeys.getProperty("storePassword")
            keyAlias = releaseKeys.getProperty("keyAlias")
            keyPassword = releaseKeys.getProperty("keyPassword")
        }
    }
    buildTypes {
        release {
            // No private signing credentials are committed. Without key.properties, build unsigned for QA.
            if (hasReleaseKeys) signingConfig = signingConfigs.getByName("storeRelease")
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
    if (enableEosSdk) {
        implementation(files("eos-sdk/EOSSDK.aar"))
        implementation("androidx.appcompat:appcompat:1.7.1")
    }
    implementation("com.google.android.gms:play-services-nearby:19.5.1")
}
