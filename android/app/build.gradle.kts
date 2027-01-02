import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signingProperties = Properties()
val signingFile = rootProject.file("key.properties")
if (signingFile.exists()) signingFile.inputStream().use { signingProperties.load(it) }
val releaseRequested = gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }
val internalDebugSigning = System.getenv("SYLPHY_INTERNAL_DEBUG_SIGNING") == "1"
if (releaseRequested && !signingFile.exists() && !internalDebugSigning && System.getenv("SYLPHY_ALLOW_UNSIGNED_RELEASE") != "1") {
    throw GradleException("Release signing requires android/key.properties. Internal review may explicitly use SYLPHY_INTERNAL_DEBUG_SIGNING=1; unsigned builds require SYLPHY_ALLOW_UNSIGNED_RELEASE=1.")
}

extensions.configure<com.android.build.api.dsl.ApplicationExtension> {
    namespace = "com.ymltsh.sylphymusic"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }


    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.ymltsh.sylphymusic"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        externalNativeBuild {
            cmake { arguments += "-DANDROID_STL=c++_static" }
        }
    }

    // Ship compressed JNI libraries in APKs. Android extracts them at install
    // time; the pinned mpv/FFmpeg binaries and their codec set stay intact.
    packaging.jniLibs.useLegacyPackaging = true

    signingConfigs {
        if (signingFile.exists()) {
            create("release") {
                storeFile = rootProject.file(signingProperties.getProperty("storeFile"))
                storePassword = signingProperties.getProperty("storePassword")
                keyAlias = signingProperties.getProperty("keyAlias")
                keyPassword = signingProperties.getProperty("keyPassword")
            }
        }
    }
    buildTypes {
        release {
            if (signingFile.exists()) signingConfig = signingConfigs.getByName("release")
            else if (internalDebugSigning) signingConfig = signingConfigs.getByName("debug")
        }
    }
    externalNativeBuild {
        cmake { path = file("src/main/cpp/CMakeLists.txt"); version = "3.22.1" }
    }
}

dependencies {
    // Legacy Dart dependencies remain available to non-Android playback code.
    implementation("androidx.media:media:1.7.0")
    implementation("androidx.media3:media3-common:1.11.1")
    implementation("androidx.media3:media3-session:1.11.1")
}

flutter {
    source = "../.."
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}
