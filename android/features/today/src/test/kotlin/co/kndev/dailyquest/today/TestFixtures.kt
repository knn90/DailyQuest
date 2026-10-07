package co.kndev.dailyquest.today

import java.time.LocalDate

internal fun day(n: Long): LocalDate = LocalDate.of(2024, 1, 1).plusDays(n)
