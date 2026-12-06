pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.0.1" apply false
    id("org.jetbrains.kotlin.android") version "2.3.20" apply false
}

include(":app")

// This project lives in iCloud Drive. iCloud conflict copies are named like
// "launch_background 2.xml", and Android resource names cannot contain spaces.
// Keep the Flutter/Gradle build directory outside iCloud.
val projectRootDir = settingsDir.parentFile
val buildLink = projectRootDir.resolve("build").toPath()
val externalBuild =
    file("${System.getProperty("user.home")}/Library/Caches/peakform_ai/build").toPath()

java.nio.file.Files.createDirectories(externalBuild)

val linkIsCorrect =
    java.nio.file.Files.isSymbolicLink(buildLink) &&
        buildLink.parent.resolve(java.nio.file.Files.readSymbolicLink(buildLink)).normalize() ==
        externalBuild.normalize()

if (!linkIsCorrect) {
    if (java.nio.file.Files.isSymbolicLink(buildLink)) {
        java.nio.file.Files.delete(buildLink)
    } else if (java.nio.file.Files.exists(buildLink)) {
        projectRootDir.resolve("build").deleteRecursively()
    }
    java.nio.file.Files.createSymbolicLink(buildLink, externalBuild)
}
