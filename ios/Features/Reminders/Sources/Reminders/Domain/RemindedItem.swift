import Core
import Foundation

struct RemindedItem {
    let checklistItem: ChecklistItem
    let cueTime: CueTime
    let next: Date

    func repeatingRequest(_ trigger: ReminderRequest.Trigger) -> ReminderRequest {
        request(trigger, cueTime: cueTime)
    }

    func oneOffRequest(at date: Date, calendar: Calendar) -> ReminderRequest {
        request(.once(CalendarDay(date, calendar: calendar)), cueTime: CueTime(date, calendar: calendar))
    }

    private func request(_ trigger: ReminderRequest.Trigger, cueTime: CueTime) -> ReminderRequest {
        ReminderRequest(
            checklistItemId: checklistItem.id,
            title: checklistItem.title,
            body: checklistItem.details,
            trigger: trigger,
            cueTime: cueTime
        )
    }
}
