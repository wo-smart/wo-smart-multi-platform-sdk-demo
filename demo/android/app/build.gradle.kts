import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

val useLocalAar = (findProperty("useLocalAar") as String?)?.equals("true", ignoreCase = true) == true
val rootEnvFile = rootProject.file("../../.env")
val rootEnv = Properties().apply {
    if (rootEnvFile.exists()) {
        rootEnvFile.inputStream().use { load(it) }
    }
}
val keystorePropsFile = rootProject.file("keystore.properties")
val keystoreProps = Properties().apply {
    if (keystorePropsFile.exists()) {
        keystorePropsFile.inputStream().use { load(it) }
    }
}
fun signingValue(envKey: String, propKey: String): String? =
    System.getenv(envKey)?.takeIf { it.isNotBlank() }
        ?: rootEnv.getProperty(envKey)?.takeIf { it.isNotBlank() }
        ?: keystoreProps.getProperty(propKey)?.takeIf { it.isNotBlank() }

val releaseKeystoreFile: File? = run {
    val envPath = System.getenv("ANDROID_KEYSTORE_PATH")?.takeIf { it.isNotBlank() }
        ?: rootEnv.getProperty("ANDROID_KEYSTORE_PATH")?.takeIf { it.isNotBlank() }
    val propPath = keystoreProps.getProperty("storeFile")?.takeIf { it.isNotBlank() }
    when {
        envPath != null -> rootProject.file("../../$envPath").takeIf { it.exists() } ?: file(envPath).takeIf { it.exists() }
        propPath != null -> rootProject.file(propPath).takeIf { it.exists() }
        else -> null
    }
}

android {
    namespace = "com.wosmart.ble.demo"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.wosmart.ble.demo"
        minSdk = 24
        targetSdk = 35
        versionCode = 3
        versionName = "1.3.1"
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    signingConfigs {
        val storePwd = signingValue("ANDROID_STORE_PASSWORD", "storePassword")
        val alias = signingValue("ANDROID_KEYSTORE_ALIAS", "keyAlias")
        val keyPwd = signingValue("ANDROID_KEY_PASSWORD", "keyPassword")
        if (releaseKeystoreFile != null && storePwd != null && alias != null && keyPwd != null) {
            create("release") {
                storeFile = releaseKeystoreFile
                storePassword = storePwd
                keyAlias = alias
                keyPassword = keyPwd
            }
        }
    }

    buildTypes {
        release {
            if (signingConfigs.findByName("release") != null) {
                signingConfig = signingConfigs.getByName("release")
            }
            isMinifyEnabled = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
        debug {
            isMinifyEnabled = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    buildFeatures {
        compose = true
    }

    testOptions {
        unitTests.isReturnDefaultValues = true
    }
}

dependencies {
    if (useLocalAar) {
        implementation(files("${rootProject.projectDir}/../../libs/android/ws-ble-sdk-android.aar"))
    } else {
        implementation("com.wosmart:ws-ble-sdk-android:1.3.1")
    }

    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-core:1.9.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")

    val composeBom = platform("androidx.compose:compose-bom:2024.12.01")
    implementation(composeBom)
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-tooling-preview")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
    implementation("androidx.activity:activity-compose:1.9.3")
    implementation("androidx.lifecycle:lifecycle-runtime-compose:2.8.7")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.8.7")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.7")
    implementation("androidx.core:core-ktx:1.15.0")

    debugImplementation("androidx.compose.ui:ui-tooling")

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.jetbrains.kotlinx:kotlinx-coroutines-test:1.9.0")
}
