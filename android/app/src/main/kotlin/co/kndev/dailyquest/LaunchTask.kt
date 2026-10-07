package co.kndev.dailyquest

/** Work the app runs once at launch. The main build has none; the debug build adds its seed. */
fun interface LaunchTask {
    suspend fun run()
}
