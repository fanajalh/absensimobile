import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.isFile) {
    keystoreProperties.load(
        keystorePropertiesFile.readText(Charsets.UTF_8).removePrefix("\uFEFF").reader(),
    )
}
val configuredStoreFile = keystoreProperties.getProperty("storeFile")?.trim()
val hasReleaseKeystore = !configuredStoreFile.isNullOrEmpty() && file(configuredStoreFile).isFile

android {
    namespace = "id.griyasoft.griyasoft_absensi"
    compileSdk = flutter.compileSdkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "id.griyasoft.griyasoft_absensi"
        minSdk = maxOf(flutter.minSdkVersion, 21)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                val storeFilePath = keystoreProperties.getProperty("storeFile")?.trim()
                require(!storeFilePath.isNullOrEmpty()) {
                    "[ERR-GRADLE-01] Field 'storeFile' kosong di android/key.properties."
                }
                val ksFile = file(storeFilePath)
                require(ksFile.exists()) {
                    "[ERR-GRADLE-02] File keystore tidak ditemukan di: ${ksFile.absolutePath}"
                }
                val aliasVal = keystoreProperties.getProperty("keyAlias")?.trim()
                val keyPassVal = keystoreProperties.getProperty("keyPassword")
                val storePassVal = keystoreProperties.getProperty("storePassword")
                require(!aliasVal.isNullOrEmpty() && !keyPassVal.isNullOrEmpty() && !storePassVal.isNullOrEmpty()) {
                    "[ERR-GRADLE-03] Field keyAlias / keyPassword / storePassword belum lengkap di android/key.properties."
                }
                keyAlias = aliasVal
                keyPassword = keyPassVal
                storeFile = ksFile
                storePassword = storePassVal
            }
        }
    }

    packaging {
        jniLibs {
            // Compress native .so libs inside APK to significantly reduce sideload download size.
            useLegacyPackaging = true
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                // Fallback prototype/dev ketika android/key.properties belum disiapkan.
                // Untuk auto-update APK tanpa uninstall, siapkan 4 secret keystore di GitHub.
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = false
            isShrinkResources = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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
