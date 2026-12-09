//
//  ReminderLeadTimePicker.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2026/12/2.
//

import SwiftUI

struct ReminderLeadTimePicker: View {
    let title: String
    @Binding var selection: ReminderLeadTime
    let presets: [ReminderLeadTime]
    let maxLeadTime: ReminderLeadTime
    let zeroTitle: String

    @State private var isCustomSheetPresented = false

    init(
        _ title: String,
        selection: Binding<ReminderLeadTime>,
        presets: [ReminderLeadTime],
        maxLeadTime: ReminderLeadTime = .days(7),
        zeroTitle: String = "到点提醒"
    ) {
        self.title = title
        self._selection = selection
        self.presets = presets
        self.maxLeadTime = maxLeadTime
        self.zeroTitle = zeroTitle
    }

    var body: some View {
        LabeledContent(title) {
            Menu {
                ForEach(presets, id: \.self) { preset in
                    Button {
                        selection = preset
                    } label: {
                        menuItemLabel(for: preset)
                    }
                }

                if !presets.contains(selection) {
                    Divider()
                    Button {
                        isCustomSheetPresented = true
                    } label: {
                        menuItemLabel(for: selection)
                    }
                }

                Divider()

                Button {
                    isCustomSheetPresented = true
                } label: {
                    Label("自定义…", systemImage: "slider.horizontal.3")
                }
            } label: {
                HStack(spacing: 4) {
                    Text(selection.formatted(zeroTitle: zeroTitle))
                    #if !os(macOS)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2)
                        .fontWeight(.semibold)
                    #endif
                }
                #if !os(macOS)
                .foregroundStyle(Color.secondary)
                #endif
            }
            #if !os(macOS)
            .tint(Color.secondary)
            #endif
        }
        .sheet(isPresented: $isCustomSheetPresented) {
            ReminderLeadTimeCustomSheet(
                title: title,
                initialValue: selection.clamped(to: maxLeadTime),
                maxLeadTime: maxLeadTime,
                zeroTitle: zeroTitle
            ) { customLeadTime in
                selection = customLeadTime
            }
        }
    }

    @ViewBuilder
    private func menuItemLabel(for leadTime: ReminderLeadTime) -> some View {
        let text = leadTime.formatted(zeroTitle: zeroTitle)
        if selection == leadTime {
            Label(text, systemImage: "checkmark")
        } else {
            Text(text)
        }
    }
}

private struct ReminderLeadTimeCustomSheet: View {
    @Environment(\.dismiss) private var dismiss

    let title: String
    let maxLeadTime: ReminderLeadTime
    let zeroTitle: String
    let onConfirm: (ReminderLeadTime) -> Void

    @State private var days: Int
    @State private var hours: Int
    @State private var minutes: Int

    init(
        title: String,
        initialValue: ReminderLeadTime,
        maxLeadTime: ReminderLeadTime,
        zeroTitle: String,
        onConfirm: @escaping (ReminderLeadTime) -> Void
    ) {
        self.title = title
        self.maxLeadTime = maxLeadTime
        self.zeroTitle = zeroTitle
        self.onConfirm = onConfirm

        let clamped = initialValue.clamped(to: maxLeadTime)
        if maxLeadTime.totalMinutes >= ReminderLeadTime.minutesPerDay {
            _days = State(initialValue: clamped.days)
            _hours = State(initialValue: clamped.hours)
            _minutes = State(initialValue: clamped.minutes)
        } else if maxLeadTime.totalMinutes >= ReminderLeadTime.minutesPerHour {
            _days = State(initialValue: 0)
            _hours = State(initialValue: clamped.totalMinutes / ReminderLeadTime.minutesPerHour)
            _minutes = State(initialValue: clamped.totalMinutes % ReminderLeadTime.minutesPerHour)
        } else {
            _days = State(initialValue: 0)
            _hours = State(initialValue: 0)
            _minutes = State(initialValue: clamped.totalMinutes)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    #if os(iOS)
                    HStack(spacing: 0) {
                        if showsDays {
                            wheelColumn(title: "天", selection: daysBinding, maxValue: maxDays, unit: "天")
                        }
                        if showsHours {
                            wheelColumn(title: "小时", selection: hoursBinding, maxValue: maxHours, unit: "小时")
                        }
                        wheelColumn(title: "分钟", selection: minutesBinding, maxValue: maxMinutes, unit: "分钟")
                    }
                    .frame(height: 160)
                    #else
                    if showsDays {
                        stepperRow(title: "天", value: daysBinding, maxValue: maxDays)
                    }
                    if showsHours {
                        stepperRow(title: "小时", value: hoursBinding, maxValue: maxHours)
                    }
                    stepperRow(title: "分钟", value: minutesBinding, maxValue: maxMinutes)
                    #endif
                } header: {
                    Text("提前时长")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("当前设置：\(draftLeadTime.formatted(zeroTitle: zeroTitle))")
                        Text("最长可设置提前 \(maxLeadTime.durationText)。")
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("自定义\(title)")
            .inlineToolbarTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("确定") {
                        onConfirm(draftLeadTime)
                        dismiss()
                    }
                }
            }
        }
        #if os(iOS)
        .presentationDetents([.medium])
        #elseif os(macOS)
        .frame(minWidth: 360, minHeight: 260)
        #endif
    }

    private var showsDays: Bool {
        maxLeadTime.totalMinutes >= ReminderLeadTime.minutesPerDay
    }

    private var showsHours: Bool {
        maxLeadTime.totalMinutes >= ReminderLeadTime.minutesPerHour
    }

    private var maxDays: Int {
        showsDays ? maxLeadTime.days : 0
    }

    private var maxHours: Int {
        guard showsHours else { return 0 }
        let remaining = max(0, maxLeadTime.totalMinutes - days * ReminderLeadTime.minutesPerDay)
        let remainingHours = remaining / ReminderLeadTime.minutesPerHour
        return showsDays ? min(23, remainingHours) : remainingHours
    }

    private var maxMinutes: Int {
        let remaining = max(
            0,
            maxLeadTime.totalMinutes
                - days * ReminderLeadTime.minutesPerDay
                - hours * ReminderLeadTime.minutesPerHour
        )
        return showsHours ? min(59, remaining) : remaining
    }

    private var draftLeadTime: ReminderLeadTime {
        ReminderLeadTime(days: days, hours: hours, minutes: minutes).clamped(to: maxLeadTime)
    }

    private var daysBinding: Binding<Int> {
        Binding(
            get: { days },
            set: { newValue in
                days = min(max(0, newValue), maxDays)
                hours = min(hours, maxHours)
                minutes = min(minutes, maxMinutes)
            }
        )
    }

    private var hoursBinding: Binding<Int> {
        Binding(
            get: { hours },
            set: { newValue in
                hours = min(max(0, newValue), maxHours)
                minutes = min(minutes, maxMinutes)
            }
        )
    }

    private var minutesBinding: Binding<Int> {
        Binding(
            get: { minutes },
            set: { newValue in
                minutes = min(max(0, newValue), maxMinutes)
            }
        )
    }

    #if os(iOS)
    private func wheelColumn(title: String, selection: Binding<Int>, maxValue: Int, unit: String) -> some View {
        Picker(title, selection: selection) {
            ForEach(0...maxValue, id: \.self) { value in
                Text("\(value) \(unit)")
                    .monospacedDigit()
                    .tag(value)
            }
        }
        .labelsHidden()
        .pickerStyle(.wheel)
        .frame(maxWidth: .infinity)
        .clipped()
    }
    #else
    private func stepperRow(title: String, value: Binding<Int>, maxValue: Int) -> some View {
        Stepper(value: value, in: 0...maxValue) {
            HStack {
                Text(title)
                Spacer()
                Text("\(value.wrappedValue)")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
    }
    #endif
}
