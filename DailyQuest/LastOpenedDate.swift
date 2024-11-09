//
//  LastOpenedDate.swift
//  DailyQuest
//
//  Created by Khoi Nguyen on 7/11/24.
//

import Foundation
final class LastOpenedDate {
    private static let key = "LastOpened"
    static func get() -> Date {
        guard let date = UserDefaults.standard.value(forKey: key) as? Date else {
            print("Unable to get LastOpened date, use \(Date().startOfDay) instead")
            return Date().startOfDay
        }
        
        return date
    }
    
    static func set(_ date: Date) {
        print("Set LastOpened date: \(date)")
        UserDefaults.standard.set(date, forKey: key)
    }
}
