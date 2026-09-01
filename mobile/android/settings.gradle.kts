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
    id("com.android.library") version "9.0.1" apply false
    id("org.jetbrains.kotlin.android") version "2.3.20" apply false
}

// stockfish 1.8.1 still calls jcenter() and pins AGP 3.5, which Gradle 9 rejects.
gradle.beforeProject {
    if (name != "stockfish") return@beforeProject
    val file = buildFile
    if (!file.isFile) return@beforeProject
    val current = file.readText()
    val needsPatch =
        current.contains("jcenter()") ||
            current.contains("compileSdkVersion") ||
            current.contains("lintOptions")
    if (!needsPatch) return@beforeProject
    file.writeText(
        """
        plugins {
            id 'com.android.library'
        }

        group 'com.stockfish'
        version '1.0'

        android {
            namespace 'com.arjanaswal.stockfish'
            compileSdk 35
            defaultConfig {
                minSdk 21
                ndk {
                    abiFilters 'arm64-v8a', 'armeabi-v7a', 'x86_64'
                }
                externalNativeBuild {
                    cmake {
                        cppFlags '-std=c++17'
                    }
                }
            }
            lint {
                disable 'InvalidPackage'
            }
            externalNativeBuild {
                cmake {
                    path 'CMakeLists.txt'
                }
            }
        }
        """.trimIndent() + "\n",
    )
}

include(":app")
