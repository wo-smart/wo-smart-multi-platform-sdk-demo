pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://raw.githubusercontent.com/wo-smart/wo-smart-multi-platform-sdk-demo/maven") }
        maven { url = uri("https://gitee.com/priodigit/wo-smart-multi-platform-sdk-demo/raw/maven") }
    }
}

rootProject.name = "ws-ble-sdk-android-demo"
include(":app")
