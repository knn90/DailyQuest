package co.kndev.dailyquest.today.presentation

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import co.kndev.dailyquest.today.domain.DayChanges
import co.kndev.dailyquest.today.domain.TodayService
import dagger.hilt.android.lifecycle.HiltViewModel
import java.time.Clock
import java.time.LocalDate
import java.time.ZoneId
import java.util.UUID
import javax.inject.Inject
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.merge
import kotlinx.coroutines.flow.onStart
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

/**
 * Observes the database through [TodayService]: every change arrives on its own, so there is no reload, and a
 * toggle shows only once it is stored, with no optimistic update.
 *
 * The one thing the database can't push is a new day, so Today reads the service again whenever the date has moved:
 * on a [DayChanges] signal while open, or on [onReturnToForeground].
 */
@OptIn(ExperimentalCoroutinesApi::class)
@HiltViewModel
class TodayViewModel @Inject constructor(
    private val service: TodayService,
    dayChanges: DayChanges,
    private val clock: Clock,
    private val zone: ZoneId,
) : ViewModel() {
    private val returns = MutableSharedFlow<Unit>(extraBufferCapacity = 1)

    val uiState: StateFlow<TodayUiState> = merge(dayChanges.stream(), returns)
        .map { today() }
        .onStart { emit(today()) }
        .distinctUntilChanged()
        .flatMapLatest { service.todaysSnapshot() }
        .map { TodayUiState(dueToday = it.dueToday, notScheduledToday = it.notScheduledToday) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, TodayUiState())

    /** The date may have moved while the app was away, with no [DayChanges] signal reaching it. */
    fun onReturnToForeground() {
        returns.tryEmit(Unit)
    }

    fun toggle(checklistItemId: UUID) {
        // Only Due tasks are completable: a Not scheduled today id, which has no check control, never writes one.
        if (uiState.value.dueToday.none { it.id == checklistItemId }) return
        viewModelScope.launch { service.toggleCompletion(checklistItemId = checklistItemId) }
    }

    private fun today(): LocalDate = LocalDate.now(clock.withZone(zone))
}
