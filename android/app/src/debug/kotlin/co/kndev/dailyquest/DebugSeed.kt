package co.kndev.dailyquest

import co.kndev.dailyquest.core.domain.ChecklistItem
import co.kndev.dailyquest.core.domain.ChecklistItemCompletion
import co.kndev.dailyquest.core.domain.Schedule
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import dagger.Binds
import dagger.Module
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent
import dagger.multibindings.IntoSet
import java.time.Clock
import java.time.LocalDate
import java.time.ZoneId
import java.util.UUID
import javax.inject.Inject
import kotlinx.coroutines.flow.first

/**
 * Seeds a demo Task with its Completion history so Today shows realistic data during development. Debug builds only.
 *
 * Keyed on a fixed id, so it inserts once and never duplicates or disturbs real Tasks on later launches.
 */
internal class DebugSeed @Inject constructor(
    private val store: RoomChecklistItemStore,
    private val clock: Clock,
    private val zone: ZoneId,
) : LaunchTask {
    override suspend fun run() {
        if (store.fetchChecklistItem(demoChecklistItemId).first() != null) return

        val today = LocalDate.now(clock.withZone(zone))
        store.insert(
            ChecklistItem(
                id = demoChecklistItemId,
                title = "Meditate",
                details = "Ten quiet minutes before the day starts",
                schedule = Schedule.Daily,
                createdAt = today.minusDays(120).atStartOfDay(zone).toInstant(),
            ),
        )

        // Complete most of the last 100 days: the recent stretch unbroken for a healthy current Streak, an
        // occasional older day dropped for texture.
        for (offset in 0L..100L) {
            if (offset > 11 && offset % 9 == 0L) continue
            store.insertCompletion(ChecklistItemCompletion(checklistItemId = demoChecklistItemId, day = today.minusDays(offset)))
        }
    }

    private companion object {
        val demoChecklistItemId: UUID = UUID.fromString("DEADBEEF-0000-0000-0000-000000000001")
    }
}

@Module
@InstallIn(SingletonComponent::class)
internal interface DebugSeedModule {
    @Binds
    @IntoSet
    fun debugSeed(seed: DebugSeed): LaunchTask
}
