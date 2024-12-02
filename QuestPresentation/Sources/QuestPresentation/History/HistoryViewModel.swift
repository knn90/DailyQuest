//
//  HistoryViewModel.swift
//
//
//  Created by Khoi Nguyen on 2/12/24.
//

import Foundation

@Observable
final class HistoryViewModel {
    var tasks: [PresentationTask] = []
    var date = Date()
}
