import Core
import Foundation

struct RemindedItem {
    let checklistItem: ChecklistItem
    let cueTime: DateComponents
    let next: Date

    func repeatingRequest(_ trigger: ReminderRequest.Trigger) -> ReminderRequest {
        request(trigger, hour: cueTime.hour ?? 0, minute: cueTime.minute ?? 0)
    }

    func oneOffRequest(at date: Date, calendar: Calendar) -> ReminderRequest {
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return request(
            .once(CalendarDay(year: components.year ?? 0, month: components.month ?? 0, day: components.day ?? 0)),
            hour: components.hour ?? 0,
            minute: components.minute ?? 0
        )
    }

    private func request(_ trigger: ReminderRequest.Trigger, hour: Int, minute: Int) -> ReminderRequest {
        ReminderRequest(
            checklistItemId: checklistItem.id,
            title: checklistItem.title,
            body: checklistItem.details,
            trigger: trigger,
            hour: hour,
            minute: minute
        )
    }
}
