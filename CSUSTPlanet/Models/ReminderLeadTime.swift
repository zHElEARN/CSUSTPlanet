//
//  ReminderLeadTime.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2026/12/2.
//

import Foundation

struct ReminderLeadTime: Codable, Hashable, Comparable, Sendable {
    static let minutesPerHour = 60
    static let minutesPerDay = 1440

    let totalMinutes: Int

    static let atTime = Self(minutes: 0)

    init(totalMinutes: Int) {
        self.totalMinutes = max(0, totalMinutes)
    }

    init(days: Int = 0, hours: Int = 0, minutes: Int = 0) {
        self.init(totalMinutes: days * Self.minutesPerDay + hours * Self.minutesPerHour + minutes)
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let minutes = try container.decode(Int.self)
        self.init(totalMinutes: minutes)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(totalMinutes)
    }

    static func minutes(_ value: Int) -> Self {
        Self(minutes: value)
    }

    static func hours(_ value: Int) -> Self {
        Self(hours: value)
    }

    static func days(_ value: Int) -> Self {
        Self(days: value)
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.totalMinutes < rhs.totalMinutes
    }

    var days: Int {
        totalMinutes / Self.minutesPerDay
    }

    var hours: Int {
        (totalMinutes % Self.minutesPerDay) / Self.minutesPerHour
    }

    var minutes: Int {
        totalMinutes % Self.minutesPerHour
    }

    var seconds: TimeInterval {
        TimeInterval(totalMinutes * 60)
    }

    func clamped(to maxLeadTime: Self) -> Self {
        Self(totalMinutes: min(totalMinutes, maxLeadTime.totalMinutes))
    }

    func formatted(zeroTitle: String = "到点提醒") -> String {
        guard totalMinutes > 0 else { return zeroTitle }
        return "提前 \(durationText)"
    }

    var durationText: String {
        guard totalMinutes > 0 else { return "0 分钟" }

        var parts: [String] = []
        if days > 0 {
            parts.append("\(days) 天")
        }
        if hours > 0 {
            parts.append("\(hours) 小时")
        }
        if minutes > 0 {
            parts.append("\(minutes) 分钟")
        }
        return parts.joined(separator: " ")
    }
}
