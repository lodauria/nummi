import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release keys, kept out of git in android/key.properties (see docs/development.md › Signing):
// App Bundles for Google Play are signed with the upload key, APKs with the app signing key
// (the one Google Play signs with too). A missing key falls back to the debug key.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val buildsBundle = gradle.startParameter.taskNames.any { it.contains("bundle", ignoreCase = true) }

android {
    namespace = "it.nummi.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "it.nummi.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        for (name in listOf("upload", "signing")) {
            if (keyProperties.containsKey("$name.storeFile")) {
                create(name) {
                    storeFile = file(keyProperties.getProperty("$name.storeFile"))
                    storePassword = keyProperties.getProperty("$name.storePassword")
                    keyAlias = keyProperties.getProperty("$name.keyAlias")
                    keyPassword = keyProperties.getProperty("$name.keyPassword")
                }
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName(if (buildsBundle) "upload" else "signing")
                ?: signingConfigs.getByName("debug")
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
    // AppCompat theme for the fingerprint prompt (local_auth on Android 7/8).
    implementation("androidx.appcompat:appcompat:1.7.0")
}
