plugins {
    alias(libs.plugins.dailyquest.android.application)
    alias(libs.plugins.kotlin.serialization)
    alias(libs.plugins.ksp)
    alias(libs.plugins.hilt)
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
    implementation(project(":features:today"))
    implementation(project(":features:checklistitem"))
    implementation(libs.activity.compose)
    implementation(libs.lifecycle.process)
    implementation(libs.lifecycle.viewmodel.navigation3)
    implementation(libs.hilt.android)
    ksp(libs.hilt.compiler)
    implementation(libs.navigation3.runtime)
    implementation(libs.navigation3.ui)
    implementation(libs.serialization.core)
    implementation(libs.coroutines.android)
    testImplementation(libs.coroutines.test)
    testImplementation(libs.sqlite.bundled.jvm)
}
