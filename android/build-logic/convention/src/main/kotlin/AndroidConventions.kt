import com.android.build.api.dsl.CommonExtension
import org.gradle.api.Project
import org.gradle.kotlin.dsl.dependencies

internal fun Project.configureAndroid(android: CommonExtension) {
    android.compileSdk = libs.version("compileSdk").toInt()
    android.defaultConfig.minSdk = libs.version("minSdk").toInt()
    android.compileOptions.sourceCompatibility = javaVersion
    android.compileOptions.targetCompatibility = javaVersion
    android.lint.warningsAsErrors = true
    // Reported, not failing: warningsAsErrors would promote these to errors whenever Gradle or AGP ships a release.
    android.lint.informational += setOf("AndroidGradlePluginVersion", "GradleDependency", "NewerVersionAvailable")

    dependencies {
        add("testImplementation", libs.library("junit"))
    }
}

internal fun Project.configureCompose(android: CommonExtension) {
    applyPlugin("kotlin-compose")

    android.buildFeatures.compose = true
    android.testOptions.unitTests.isIncludeAndroidResources = true
    android.sourceSets.getByName("test").resources.srcDir(rootDir.resolve("gradle/robolectric"))

    dependencies {
        val bom = platform(libs.library("compose-bom"))
        add("implementation", bom)
        add("implementation", libs.library("compose-material3"))
        add("implementation", libs.library("compose-ui-tooling-preview"))
        add("debugImplementation", libs.library("compose-ui-tooling"))
        add("testImplementation", bom)
        add("testImplementation", libs.library("compose-ui-test-junit4"))
        add("testImplementation", libs.library("robolectric"))
    }
}
