import Core
import Foundation

struct RemindedItem {
    let checklistItem: ChecklistItem
    let cueTime: CueTime
    let next: Date

    func repeatingRequest(_ trigger: ReminderRequest.Trigger) -> ReminderRequest {
        request(trigger, time: cueTime)
    }

    func oneOffRequest(at date: Date, calendar: Calendar) -> ReminderRequest {
        request(.once(CalendarDay(date, calendar: calendar)), time: CueTime(of: date, in: calendar))
    }

    private func request(_ trigger: ReminderRequest.Trigger, time: CueTime) -> ReminderRequest {
        ReminderRequest(
            checklistItemId: checklistItem.id,
            title: checklistItem.title,
            body: checklistItem.details,
            trigger: trigger,
            time: time
        )
    }
}
