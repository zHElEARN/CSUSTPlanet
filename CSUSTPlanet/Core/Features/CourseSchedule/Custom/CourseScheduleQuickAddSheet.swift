//
//  CourseScheduleQuickAddSheet.swift
//  CSUSTPlanet
//
//  Created by Zachary Liu on 2026/12/3.
//

import CSUSTKit
import Foundation
import SwiftUI

// MARK: - Content

private struct CourseScheduleQuickAddContent: View {
    let weekCount: Int
    let onSubmit: (String, String?, String?, Int, Int, Int, String?, [Int]) -> Bool

    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var classroom: String = ""
    @State private var teacher: String = ""
    @State private var groupName: String = ""

    @State private var dayOfWeek: Int
    @State private var startSection: Int
    @State private var endSection: Int
    @State private var weeks: [Int]

    @State private var isWeeksSheetPresented: Bool = false

    init(
        initialDayOfWeek: DayOfWeek,
        initialStartSection: Int,
        initialEndSection: Int,
        initialWeek: Int,
        weekCount: Int,
        onSubmit: @escaping (String, String?, String?, Int, Int, Int, String?, [Int]) -> Bool
    ) {
        let maxSection = max(ScheduleUtils.sectionTimeStrings.count, 1)
        let safeStart = min(max(initialStartSection, 1), maxSection)
        let safeEnd = min(max(initialEndSection, safeStart), maxSection)
        let safeWeek = min(max(initialWeek, 1), max(weekCount, 1))

        self.weekCount = weekCount
        self.onSubmit = onSubmit
        _dayOfWeek = State(initialValue: initialDayOfWeek.rawValue)
        _startSection = State(initialValue: safeStart)
        _endSection = State(initialValue: safeEnd)
        _weeks = State(initialValue: [safeWeek])
    }

    var body: some View {
        Form {
            Section("课程信息") {
                LabeledContent("名称") {
                    TextField("必填", text: $name)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("教室") {
                    TextField("未设置", text: $classroom)
                        .multilineTextAlignment(.trailing)
                }
            }

            Section("时间安排") {
                Picker("星期", selection: $dayOfWeek) {
                    ForEach(0..<7, id: \.self) { day in
                        Text(weekdayText(day)).tag(day)
                    }
                }
                .pickerStyle(.menu)

                Picker("开始节次", selection: $startSection) {
                    ForEach(1...ScheduleUtils.sectionTimeStrings.count, id: \.self) { section in
                        Text("第 \(section) 节").tag(section)
                    }
                }
                .pickerStyle(.menu)

                Picker("结束节次", selection: $endSection) {
                    ForEach(1...ScheduleUtils.sectionTimeStrings.count, id: \.self) { section in
                        Text("第 \(section) 节").tag(section)
                    }
                }
                .pickerStyle(.menu)

                VStack(alignment: .leading, spacing: 4) {
                    LabeledContent("周次") {
                        Text(weeksSummary)
                            .foregroundStyle(.tint)
                    }
                    if sortedWeeks.count > 1 {
                        Text("第 \(sortedWeeks.map(String.init).joined(separator: ", ")) 周")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .contentShape(.rect)
                .onTapGesture {
                    isWeeksSheetPresented = true
                }
            }

            Section("更多信息（选填）") {
                LabeledContent("教师") {
                    TextField("未设置", text: $teacher)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("组名") {
                    TextField("未设置", text: $groupName)
                        .multilineTextAlignment(.trailing)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("添加课程")
        .inlineToolbarTitle()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("取消") {
                    dismiss()
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button("添加") {
                    submit()
                }
            }
        }
        .sheet(isPresented: $isWeeksSheetPresented) {
            CourseScheduleWeeksSelectionSheet(selectedWeeks: $weeks, weekCount: weekCount)
                .presentationDetents([.medium, .large])
        }
    }

    // MARK: - Helpers

    private var sortedWeeks: [Int] {
        Array(Set(weeks)).sorted()
    }

    private var weeksSummary: String {
        switch sortedWeeks.count {
        case 0:
            return "未设置"
        case 1:
            return "第 \(sortedWeeks[0]) 周"
        default:
            return "已选 \(sortedWeeks.count) 周"
        }
    }

    private func submit() {
        if onSubmit(name, teacher, groupName, dayOfWeek, startSection, endSection, classroom, sortedWeeks) {
            dismiss()
        }
    }

    private func weekdayText(_ dayOfWeek: Int) -> String {
        guard let day = DayOfWeek(rawValue: dayOfWeek) else {
            return "未知"
        }
        return "周\(day.chineseShortString)"
    }
}

// MARK: - 业务容器

struct CourseScheduleQuickAddSheet: View {
    let scheduleID: String
    let initialDayOfWeek: DayOfWeek
    let initialStartSection: Int
    let initialEndSection: Int
    let initialWeek: Int
    let weekCount: Int

    @State private var errorToast: ToastState = .errorTitle

    var body: some View {
        NavigationStack {
            CourseScheduleQuickAddContent(
                initialDayOfWeek: initialDayOfWeek,
                initialStartSection: initialStartSection,
                initialEndSection: initialEndSection,
                initialWeek: initialWeek,
                weekCount: weekCount,
                onSubmit: submit
            )
        }
        .errorToast($errorToast)
    }

    // MARK: - 快速添加课程

    private func submit(
        name: String,
        teacher: String?,
        groupName: String?,
        dayOfWeek: Int,
        startSection: Int,
        endSection: Int,
        classroom: String?,
        weeks: [Int]
    ) -> Bool {
        do {
            try CustomCourseScheduleHelper.insertCourseWithSession(
                scheduleId: scheduleID,
                name: name,
                teacher: teacher,
                groupName: groupName,
                dayOfWeek: dayOfWeek,
                startSection: startSection,
                endSection: endSection,
                classroom: classroom,
                weeks: weeks
            )
            return true
        } catch {
            errorToast.show(message: "添加失败：\(error.localizedDescription)")
            return false
        }
    }
}
