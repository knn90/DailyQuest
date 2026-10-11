plugins {
    alias(libs.plugins.dailyquest.android.libraryCompose)
    alias(libs.plugins.ksp)
    alias(libs.plugins.hilt)
}

android {
    namespace = "co.kndev.dailyquest.checklistitem"
}

dependencies {
    implementation(project(":core"))
    implementation(libs.coroutines.android)
    implementation(libs.hilt.android)
    ksp(libs.hilt.compiler)
    implementation(libs.hilt.lifecycle.viewmodel.compose)
    implementation(libs.lifecycle.runtime.compose)
    testImplementation(libs.coroutines.test)
    testImplementation(libs.sqlite.bundled.jvm)
}
