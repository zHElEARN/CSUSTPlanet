//
//  ScheduleNotificationRule.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2026/12/2.
//

import Foundation

struct ScheduleNotificationRule: Codable, Equatable {
    static let maxLeadTime: ReminderLeadTime = .days(7)
    static let leadTimePresets: [ReminderLeadTime] = [
        .atTime,
        .minutes(5),
        .minutes(10),
        .minutes(15),
        .minutes(20),
        .minutes(30),
        .hours(1),
        .hours(2),
        .hours(6),
        .hours(12),
        .days(1),
        .days(2),
    ]

    var isEnabled = true
    var leadTime: ReminderLeadTime

    static func defaults(for kind: ScheduleEventKind) -> Self {
        let leadTime: ReminderLeadTime =
            switch kind {
            case .course: .minutes(20)
            case .custom: .minutes(15)
            case .physicsExperiment: .minutes(30)
            case .exam, .assignment, .chaoxingAssignment: .hours(1)
            case .electricity: .days(1)
            }
        return Self(leadTime: leadTime)
    }
}

extension MMKVHelper {
    enum ScheduleNotifications {
        @MMKVStorage(key: "ScheduleNotifications.isEnabled", defaultValue: false)
        static var isEnabled: Bool

        @MMKVStorage(key: "ScheduleNotifications.rules", defaultValue: [:])
        static var rules: [ScheduleEventKind: ScheduleNotificationRule]
    }
}
