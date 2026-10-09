package co.kndev.dailyquest.today.domain

import java.time.LocalDate
import java.time.ZoneId

/** The day it is, with the time zone that makes it that day. */
data class CurrentDay(val day: LocalDate, val zone: ZoneId)
