plugins {
    alias(libs.plugins.dailyquest.android.libraryCompose)
    alias(libs.plugins.ksp)
}

android {
    namespace = "co.kndev.dailyquest.core"
}

ksp {
    arg("room.schemaLocation", "$projectDir/schemas")
}

dependencies {
    implementation(libs.room.runtime)
    ksp(libs.room.compiler)
    implementation(libs.sqlite.bundled)
    testImplementation(libs.sqlite.bundled.jvm)
    testImplementation(libs.coroutines.test)
}
