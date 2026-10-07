package co.kndev.dailyquest.today.presentation

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import co.kndev.dailyquest.today.domain.TodayService
import dagger.hilt.android.lifecycle.HiltViewModel
import javax.inject.Inject
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn

/** Observes the database through [TodayService]: every change arrives on its own, so there is no reload. */
@HiltViewModel
class TodayViewModel @Inject constructor(service: TodayService) : ViewModel() {
    val uiState: StateFlow<TodayUiState> = service.todaysSnapshot()
        .map { TodayUiState(dueToday = it.dueToday, notScheduledToday = it.notScheduledToday) }
        .stateIn(viewModelScope, SharingStarted.Eagerly, TodayUiState())
}
