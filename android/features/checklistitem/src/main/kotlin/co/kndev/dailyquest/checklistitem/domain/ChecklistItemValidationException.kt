package co.kndev.dailyquest.checklistitem.domain

/** Thrown when a draft that fails validation reaches the service, carrying the first [error]. */
class ChecklistItemValidationException(val error: ChecklistItemValidationError) : Exception(error.name)
