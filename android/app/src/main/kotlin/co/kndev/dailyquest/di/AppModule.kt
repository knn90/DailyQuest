package co.kndev.dailyquest.di

import android.content.Context
import androidx.lifecycle.ProcessLifecycleOwner
import co.kndev.dailyquest.LaunchTask
import co.kndev.dailyquest.checklistitem.data.LocalChecklistItemDetailService
import co.kndev.dailyquest.checklistitem.data.LocalChecklistItemEditorService
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemDetailService
import co.kndev.dailyquest.checklistitem.domain.ChecklistItemEditorService
import co.kndev.dailyquest.core.persistence.ChecklistItemCompletionToggler
import co.kndev.dailyquest.core.persistence.RoomChecklistItemStore
import co.kndev.dailyquest.today.data.LocalTodayService
import co.kndev.dailyquest.today.data.SystemDayChanges
import co.kndev.dailyquest.today.domain.DayChanges
import co.kndev.dailyquest.today.domain.TodayChecklistItemActions
import co.kndev.dailyquest.today.domain.TodayService
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import dagger.multibindings.Multibinds
import java.time.Clock
import java.time.ZoneId
import java.util.Locale
import java.util.UUID
import javax.inject.Singleton
import kotlinx.coroutines.Dispatchers

/** The single composition root: the one place that picks the clock, the time zone, the locale and the database. */
@Module
@InstallIn(SingletonComponent::class)
internal object AppModule {
    @Provides
    fun clock(): Clock = Clock.systemDefaultZone()

    @Provides
    fun zone(): ZoneId = ZoneId.systemDefault()

    @Provides
    fun locale(): Locale = Locale.getDefault()

    @Provides
    @Singleton
    fun checklistItemStore(@ApplicationContext context: Context): RoomChecklistItemStore =
        RoomChecklistItemStore.onDisk(context, queryContext = Dispatchers.IO)

    @Provides
    fun todayService(
        store: RoomChecklistItemStore,
        dayChanges: DayChanges,
        toggler: ChecklistItemCompletionToggler,
        locale: Locale,
    ): TodayService = LocalTodayService(store = store, dayChanges = dayChanges, toggler = toggler, locale = locale)

    @Provides
    fun checklistItemEditorService(store: RoomChecklistItemStore, clock: Clock): ChecklistItemEditorService =
        LocalChecklistItemEditorService(store = store, clock = clock)

    @Provides
    fun todayChecklistItemActions(editor: ChecklistItemEditorService): TodayChecklistItemActions =
        object : TodayChecklistItemActions {
            override suspend fun archive(checklistItemId: UUID) = editor.archive(id = checklistItemId)

            override suspend fun delete(checklistItemId: UUID) = editor.delete(id = checklistItemId)
        }

    @Provides
    fun checklistItemDetailService(store: RoomChecklistItemStore): ChecklistItemDetailService =
        LocalChecklistItemDetailService(store = store)

    @Provides
    fun completionToggler(store: RoomChecklistItemStore): ChecklistItemCompletionToggler =
        ChecklistItemCompletionToggler(store = store)

    @Provides
    fun dayChanges(clock: Clock): DayChanges =
        SystemDayChanges(lifecycle = ProcessLifecycleOwner.get().lifecycle, clock = clock, zone = ZoneId::systemDefault)
}

@Module
@InstallIn(SingletonComponent::class)
internal interface LaunchTaskModule {
    /** Empty in release builds; the debug source set adds its seed. */
    @Multibinds
    fun launchTasks(): Set<LaunchTask>
}
