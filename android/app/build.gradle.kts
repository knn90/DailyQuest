plugins {
    alias(libs.plugins.dailyquest.android.application)
}

android {
    namespace = "co.kndev.dailyquest"

    defaultConfig {
        applicationId = "co.kndev.dailyquest"
        targetSdk = libs.versions.targetSdk.get().toInt()
        versionCode = libs.versions.appVersionCode.get().toInt()
        versionName = libs.versions.appVersionName.get()
    }

    lint {
        disable += "MissingApplicationIcon"
    }
}

dependencies {
    implementation(project(":core"))
    implementation(libs.activity.compose)
}
