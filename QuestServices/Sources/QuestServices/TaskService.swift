//
//  TaskService.swift
//
//
//  Created by Khoi Nguyen on 2/7/24.
//

import Foundation

public protocol TaskService {
    func deleteTask(_ task: DailyTask) async throws
}
