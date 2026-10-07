import com.android.build.api.dsl.LibraryExtension
import org.gradle.api.Plugin
import org.gradle.api.Project
import org.gradle.kotlin.dsl.configure
import org.gradle.kotlin.dsl.dependencies

class AndroidLibraryComposeConventionPlugin : Plugin<Project> {
    override fun apply(target: Project) = with(target) {
        applyPlugin("dailyquest-android-library")

        extensions.configure<LibraryExtension> {
            configureCompose(this)
        }

        dependencies {
            add("debugImplementation", libs.library("compose-ui-test-manifest"))
        }
    }
}
