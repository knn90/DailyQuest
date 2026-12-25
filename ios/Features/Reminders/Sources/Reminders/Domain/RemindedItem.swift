import Core
import Foundation

struct RemindedItem {
    let checklistItem: ChecklistItem
    let cueTime: DateComponents
    let next: Date

    func request(_ trigger: ReminderRequest.Trigger) -> ReminderRequest {
        ReminderRequest(checklistItemId: checklistItem.id, title: checklistItem.title, body: checklistItem.details, trigger: trigger)
    }
}
