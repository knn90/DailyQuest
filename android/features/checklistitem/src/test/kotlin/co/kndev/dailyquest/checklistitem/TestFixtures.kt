package co.kndev.dailyquest.checklistitem

import java.time.LocalDate

internal fun day(n: Long): LocalDate = LocalDate.of(2024, 1, 1).plusDays(n)
