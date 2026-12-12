import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = System.getenv("RAFF_SIGNING_PROPERTIES")
    ?.let { file(it) }
    ?: file("${System.getProperty("user.home")}/keys/raff/key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.hsmsoftware.raff"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.hsmsoftware.raff"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                    ?: error("keyAlias missing in external signing properties")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                    ?: error("keyPassword missing in external signing properties")
                storeFile = rootProject.file(
                    keystoreProperties.getProperty("storeFile")
                        ?: error("storeFile missing in external signing properties"),
                )
                storePassword = keystoreProperties.getProperty("storePassword")
                    ?: error("storePassword missing in external signing properties")
            }
        }
    }

    buildTypes {
        debug {
            // Debug builds always use the standard debug key and must never
            // require the external release signing properties.
            signingConfig = signingConfigs.getByName("debug")
        }
        release {
            // Only wired when the external properties exist; the guard below
            // fails release assemble/bundle tasks clearly when they do not.
            signingConfig = signingConfigs.findByName("release")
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

// Fail only when a release assemble/bundle/package task is actually in the
// task graph without external signing properties. Debug and other tasks
// (analyze, test, lint) must run without them.
gradle.taskGraph.whenReady {
    val releaseBuildRequested = allTasks.any { task ->
        (task.name.startsWith("assemble") ||
            task.name.startsWith("bundle") ||
            task.name.startsWith("package")) &&
            task.name.contains("Release")
    }
    if (releaseBuildRequested && !keystorePropertiesFile.exists()) {
        throw GradleException(
            "Release signing requires external RAFF_SIGNING_PROPERTIES " +
                "(or ~/keys/raff/key.properties). Debug builds do not need it.",
        )
    }
}
