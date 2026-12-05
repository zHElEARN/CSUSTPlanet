//
//  CourseScheduleCalendarSettings.swift
//  CSUSTPlanet
//
//  Created by Zachary Liu on 2026/6/18.
//

import SwiftUI

struct CourseScheduleCalendarSettings: View {
    private static let maxReminderLeadTime: ReminderLeadTime = .days(1)
    private static let reminderPresets: [ReminderLeadTime] = [
        .atTime,
        .minutes(5),
        .minutes(10),
        .minutes(15),
        .minutes(30),
        .hours(1),
    ]

    @Environment(\.dismiss) private var dismiss

    @State private var isFirstReminderEnabled: Bool = true
    @State private var firstReminderLeadTime: ReminderLeadTime = .minutes(10)
    @State private var isSecondReminderEnabled: Bool = false
    @State private var secondReminderLeadTime: ReminderLeadTime = .atTime
    @State private var isChoosingAccount = false
    @State private var didExport = false

    let onAdd: (String, [TimeInterval]) async throws -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("开启提醒", isOn: $isFirstReminderEnabled.withAnimation())
                    if isFirstReminderEnabled {
                        reminderPicker(title: "提醒时间", selection: $firstReminderLeadTime)
                    }
                } header: {
                    Text("提醒")
                } footer: {
                    Text("作为你的主要上课提醒。可以设置为你需要出门通勤或做课前准备的时间。")
                }

                Section {
                    Toggle("开启额外提醒", isOn: $isSecondReminderEnabled.withAnimation())
                    if isSecondReminderEnabled {
                        reminderPicker(title: "额外提醒时间", selection: $secondReminderLeadTime)
                    }
                } header: {
                    Text("额外提醒")
                } footer: {
                    Text("你也可以设置两个不同的提醒时间，一个用于预留充足的准备时间，另一个用于临近上课时的最终提醒。")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("添加课表到系统日历")
            .inlineToolbarTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") { isChoosingAccount = true }
                        .disabled(hasDuplicateReminders)
                }
            }
        }
        .sheet(
            isPresented: $isChoosingAccount,
            onDismiss: {
                if didExport { dismiss() }
            },
            content: {
                CalendarExportSheet { accountID in
                    try await onAdd(accountID, alarmRelativeOffsets)
                    didExport = true
                }
            }
        )
    }

    private var hasDuplicateReminders: Bool {
        isFirstReminderEnabled && isSecondReminderEnabled && firstReminderLeadTime == secondReminderLeadTime
    }

    private var alarmRelativeOffsets: [TimeInterval] {
        var offsets: [TimeInterval] = []
        if isFirstReminderEnabled {
            offsets.append(-firstReminderLeadTime.seconds)
        }
        if isSecondReminderEnabled {
            offsets.append(-secondReminderLeadTime.seconds)
        }
        return offsets
    }

    @ViewBuilder
    private func reminderPicker(title: String, selection: Binding<ReminderLeadTime>) -> some View {
        ReminderLeadTimePicker(
            title,
            selection: selection,
            presets: Self.reminderPresets,
            maxLeadTime: Self.maxReminderLeadTime,
            zeroTitle: "事件发生时"
        )
    }
}
