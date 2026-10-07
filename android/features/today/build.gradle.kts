plugins {
    alias(libs.plugins.dailyquest.android.libraryCompose)
}

android {
    namespace = "co.kndev.dailyquest.today"
}

dependencies {
    implementation(project(":core"))
}
