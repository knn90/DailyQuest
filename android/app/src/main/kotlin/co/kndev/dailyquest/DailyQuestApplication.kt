package co.kndev.dailyquest

import android.app.Application
import dagger.hilt.android.HiltAndroidApp
import javax.inject.Inject
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.launch

@HiltAndroidApp
class DailyQuestApplication : Application() {
    @Inject
    internal lateinit var launchTasks: Set<@JvmSuppressWildcards LaunchTask>

    private val scope = MainScope()

    override fun onCreate() {
        super.onCreate()
        scope.launch { launchTasks.forEach { it.run() } }
    }
}
