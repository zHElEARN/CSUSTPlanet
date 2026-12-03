//
//  CourseScheduleContent.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2026/6/18.
//

import CSUSTKit
import SwiftUI

struct CourseScheduleContent: View {
    private struct QuickAddRequest: Identifiable {
        let id = UUID()
        let scheduleID: String
        let dayOfWeek: DayOfWeek
        let startSection: Int
        let endSection: Int
        let week: Int
        let weekCount: Int
    }

    @State private var isSemestersSheetPresented: Bool = false
    @State private var isCalendarSettingsSheetPresented = false
    // 仅控制宽屏课程详情 inspector
    @State private var isCourseDetailInspectorPresented = false
    @State private var selectedCourseInfo: CourseOccurrence?
    @State private var selectedEmptySlot: CourseScheduleEmptySlot?
    @State private var quickAddRequest: QuickAddRequest?

    let weeklyCourses: [Int: [CourseOccurrence]]?
    let courseColors: [String: Color]
    let semesterStartDate: Date?
    let remarks: [String]

    let selectedSemester: String?
    let isCustomSchedule: Bool
    let customScheduleID: String?
    let scheduleName: String?

    let isCourseScheduleLoading: Bool

    @Binding var currentWeek: Int
    let realCurrentWeek: Int?
    let weekCount: Int

    @Binding var errorToast: ToastState
    @Binding var warningToast: ToastState
    @Binding var successToast: ToastState

    var onRefreshCourses: () async -> Void
    var onSelectSemester: (String?) async -> Void
    var onAddCalendar: (String, [TimeInterval]) async throws -> Void
    var onEditCourse: (CourseOccurrence) -> Void

    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let layoutConfig = CourseScheduleLayoutConfig(
            isWideSize: isWideSize,
            colSpacing: isWideSize ? 4 : 2,
            rowSpacing: isWideSize ? 4 : 2,
            horizontalPadding: 5,
            timeColWidth: isWideSize ? 50 : 30,
            sectionHeight: isWideSize ? 90 : 60
        )

        VStack(spacing: 0) {
            CourseScheduleControlBar(
                remarks: remarks,
                subtitle: isCustomSchedule ? scheduleName : selectedSemester,
                realCurrentWeek: realCurrentWeek,
                currentWeek: $currentWeek,
                weekCount: weekCount
            )

            if let weeklyCourses = weeklyCourses,
                let semesterStartDate = semesterStartDate
            {
                HStack {
                    #if os(macOS)
                    Button {
                        let newWeek = currentWeek - 1
                        if newWeek >= 1 && newWeek <= weekCount {
                            withAnimation {
                                currentWeek = newWeek
                            }
                        }
                    } label: {
                        GroupBox {
                            Image(systemName: "chevron.left")
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(maxHeight: .infinity)
                                .frame(width: 32)
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(currentWeek <= 1)
                    .keyboardShortcut(.leftArrow, modifiers: [])
                    #endif

                    CourseScheduleScrollTable(
                        semesterStartDate: semesterStartDate,
                        weeklyCourses: weeklyCourses,
                        courseColors: courseColors,
                        currentWeek: $currentWeek,
                        weekCount: weekCount,
                        isCourseDetailInspectorPresented: $isCourseDetailInspectorPresented,
                        selectedCourseInfo: $selectedCourseInfo,
                        selectedEmptySlot: $selectedEmptySlot,
                        onConfirmEmptySlot: handleConfirmEmptySlot
                    )

                    #if os(macOS)
                    Button {
                        let newWeek = currentWeek + 1
                        if newWeek >= 1 && newWeek <= weekCount {
                            withAnimation {
                                currentWeek = newWeek
                            }
                        }
                    } label: {
                        GroupBox {
                            Image(systemName: "chevron.right")
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(maxHeight: .infinity)
                                .frame(width: 32)
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(currentWeek >= weekCount)
                    .keyboardShortcut(.rightArrow, modifiers: [])
                    #endif
                }
            } else {
                ContentUnavailableView("暂无课表数据", systemImage: "doc.text.magnifyingglass", description: Text("当前筛选条件下没有找到课程"))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .environment(\.courseScheduleLayoutConfig, layoutConfig)
        .apply { view in
            if !isWideSize {
                view.sheet(isPresented: courseDetailSheetPresented) { [selectedCourseInfo] in
                    if let selectedCourseInfo {
                        NavigationStack {
                            CourseScheduleDetailView(
                                course: selectedCourseInfo.course,
                                session: selectedCourseInfo.session,
                                isToolbarPresented: true,
                                onEdit: editAction(for: selectedCourseInfo)
                            )
                        }
                    }
                }
            } else {
                view.inspector(isPresented: $isCourseDetailInspectorPresented) {
                    sheetContent
                        #if os(macOS)
                    .inspectorColumnWidth(min: 200, ideal: 250, max: 300)
                        #elseif os(iOS)
                    .inspectorColumnWidth(min: 300, ideal: 400, max: 500)
                        #endif
                }
            }
        }
        .onChange(of: isWideSize) { _, isWideSize in
            if isWideSize {
                Task { @MainActor in
                    isCourseDetailInspectorPresented = true
                }
            }
        }
        .navigationTitle("我的课表")
        .navigationSubtitleCompat(
            isCustomSchedule
                ? (scheduleName ?? "")
                : (selectedSemester.map { "学期\($0)" } ?? "默认学期")
        )
        .inlineToolbarTitle()
        .toolbar {
            ToolbarItem(placement: .secondaryAction) {
                NavigationLink(value: AppRoutes.courseScheduleSettings.entry()) {
                    Label("课表设置", systemImage: "gearshape")
                }
            }
            if !isCustomSchedule {
                ToolbarItemGroup(placement: .secondaryAction) {
                    Button(action: { isSemestersSheetPresented = true }) {
                        Label("学期选择", systemImage: "slider.horizontal.3")
                    }
                    .disabled(isCourseScheduleLoading)

                    Button(action: { isCalendarSettingsSheetPresented = true }) {
                        Label("添加课表到系统日历", systemImage: "calendar.badge.plus")
                    }
                    .disabled(isCourseScheduleLoading)
                }

                ToolbarItem(placement: .primaryAction) {
                    Button(asyncAction: onRefreshCourses) {
                        if isCourseScheduleLoading {
                            ProgressView().smallControlSizeOnMac()
                        } else {
                            Label("刷新", systemImage: "arrow.clockwise")
                        }
                    }
                    .disabled(isCourseScheduleLoading)
                }
            } else if let customScheduleID, weeklyCourses != nil {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        selectedEmptySlot = nil
                        let defaultEnd = min(2, max(ScheduleUtils.sectionTimeStrings.count, 1))
                        quickAddRequest = QuickAddRequest(
                            scheduleID: customScheduleID,
                            dayOfWeek: .monday,
                            startSection: 1,
                            endSection: defaultEnd,
                            week: currentWeek,
                            weekCount: weekCount
                        )
                    } label: {
                        Label("添加课程", systemImage: "plus")
                    }
                }
            }
        }
        .onAppear {
            if isWideSize {
                isCourseDetailInspectorPresented = true
            }
        }
        .onChange(of: currentWeek) { _, newWeek in
            if selectedEmptySlot?.week != newWeek {
                selectedEmptySlot = nil
            }
        }
        .onChange(of: customScheduleID) { _, _ in
            selectedEmptySlot = nil
            selectedCourseInfo = nil
        }
        .onChange(of: weeklyCourses) { _, newWeeklyCourses in
            selectedEmptySlot = nil
            if let current = selectedCourseInfo {
                let allOccurrences = newWeeklyCourses?.values.flatMap { $0 } ?? []
                if !allOccurrences.contains(current) {
                    selectedCourseInfo = nil
                }
            }
        }
        .errorToast($errorToast)
        .warningToast($warningToast)
        .successToast($successToast)
        .sheet(item: $quickAddRequest) { request in
            CourseScheduleQuickAddSheet(
                scheduleID: request.scheduleID,
                initialDayOfWeek: request.dayOfWeek,
                initialStartSection: request.startSection,
                initialEndSection: request.endSection,
                initialWeek: request.week,
                weekCount: request.weekCount
            )
        }
        .sheet(isPresented: $isCalendarSettingsSheetPresented) {
            CourseScheduleCalendarSettings(onAdd: onAddCalendar)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $isSemestersSheetPresented) {
            CourseScheduleSemesterSelect(onComplete: onSelectSemester)
                .presentationDetents([.medium, .large])
        }
    }

    private func handleConfirmEmptySlot(_ slot: CourseScheduleEmptySlot) {
        selectedEmptySlot = nil
        if isCustomSchedule, let customScheduleID {
            quickAddRequest = QuickAddRequest(
                scheduleID: customScheduleID,
                dayOfWeek: slot.dayOfWeek,
                startSection: slot.section,
                endSection: slot.section,
                week: slot.week,
                weekCount: weekCount
            )
        } else {
            warningToast.show(message: "当前为默认课表，请先在课表设置中创建并启用自定义课表")
        }
    }

    private func editAction(for occurrence: CourseOccurrence) -> (() -> Void)? {
        guard isCustomSchedule, customScheduleID != nil else { return nil }
        return {
            if !isWideSize {
                selectedCourseInfo = nil
            }
            onEditCourse(occurrence)
        }
    }

    private var isWideSize: Bool {
        sizeClass == .regular
    }

    private var courseDetailSheetPresented: Binding<Bool> {
        Binding(
            get: { selectedCourseInfo != nil },
            set: { if !$0 { selectedCourseInfo = nil } }
        )
    }

    @ViewBuilder
    var sheetContent: some View {
        if let courseInfo = selectedCourseInfo {
            CourseScheduleDetailView(
                course: courseInfo.course,
                session: courseInfo.session,
                isToolbarPresented: false,
                onEdit: editAction(for: courseInfo)
            )
        } else {
            ContentUnavailableView("请选择课程查看详情", systemImage: "doc.text.magnifyingglass")
        }
    }
}
