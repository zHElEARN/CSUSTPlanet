//
//  CourseScheduleView.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2025/7/9.
//

import AlertToast
import CSUSTKit
import Foundation
import SwiftUI

struct CourseScheduleView: View {
    private struct ScheduleIdentity: Equatable {
        let isCustomSchedule: Bool
        let scheduleID: String?
        let semesterStartDate: Date
        let semester: String?
    }

    @Environment(Router.self) private var router

    @State private var courses: [EduHelper.Course]? = nil
    @State private var weeklyCourses: [Int: [CourseOccurrence]]? = nil
    @State private var courseColors: [String: Color] = [:]
    @State private var semesterStartDate: Date? = nil
    @State private var remarks: [String] = []

    @State private var selectedSemester: String? = nil

    @State private var isCourseScheduleLoading: Bool = false

    @State private var currentWeek: Int = 1
    @State private var realCurrentWeek: Int? = nil
    @State private var weekCount: Int = ScheduleUtils.defaultWeekCount

    @State private var isCustomSchedule: Bool = false
    @State private var customScheduleID: String? = nil
    @State private var customCourseIDs: [String] = []
    @State private var scheduleName: String?
    @State private var lastAppliedScheduleKey: ScheduleIdentity? = nil

    @State private var errorToast: ToastState = .errorTitle
    @State private var warningToast: ToastState = .warningTitle
    @State private var successToast: ToastState = .successTitle

    @State private var isInitial: Bool = true
    @State private var layoutConfig = MMKVHelper.CourseScheduleLayout.config

    var body: some View {
        CourseScheduleContent(
            weeklyCourses: weeklyCourses,
            courseColors: courseColors,
            layoutConfig: layoutConfig,
            semesterStartDate: semesterStartDate,
            remarks: remarks,
            selectedSemester: selectedSemester,
            isCustomSchedule: isCustomSchedule,
            customScheduleID: customScheduleID,
            scheduleName: scheduleName,
            isCourseScheduleLoading: isCourseScheduleLoading,
            currentWeek: $currentWeek,
            realCurrentWeek: realCurrentWeek,
            weekCount: weekCount,
            errorToast: $errorToast,
            warningToast: $warningToast,
            successToast: $successToast,
            onRefreshCourses: {
                await loadCourses(selectedSemester: selectedSemester)
            },
            onSelectSemester: { selectedSemester in
                await loadCourses(selectedSemester: selectedSemester)
            },
            onAddCalendar: addToCalendar,
            onEditCourse: editCustomCourse
        )
        .hideTabBarOnCompact()
        .onReceive(MMKVHelper.CourseSchedule.$activeCourseSchedule.dropFirst().receive(on: RunLoop.main)) { cached in
            applyActiveSchedule(cached?.value)
        }
        .onReceive(MMKVHelper.CourseScheduleLayout.$config.dropFirst().receive(on: RunLoop.main)) { newConfig in
            layoutConfig = newConfig
        }
        .task {
            guard isInitial else {
                return
            }
            isInitial = false
            if MMKVHelper.CourseSchedule.currentScheduleID != nil,
                MMKVHelper.CourseSchedule.activeCourseSchedule?.value.customCourseIDs == nil
            {
                CustomCourseScheduleHelper.syncActiveCourseSchedule()
            }
            applyActiveSchedule(MMKVHelper.CourseSchedule.activeCourseSchedule?.value)
            if MMKVHelper.CourseSchedule.currentScheduleID == nil {
                await loadCourses(selectedSemester: selectedSemester)
            }
        }
    }

    // MARK: - Methods

    private func loadCourses(selectedSemester: String?) async {
        guard !isCourseScheduleLoading else { return }
        isCourseScheduleLoading = true
        defer { isCourseScheduleLoading = false }

        do {
            let (courses, remarks) = try await AuthManager.shared.withAuthRetry(system: .edu) {
                try await AuthManager.shared.eduHelper.getCourseSchedule(academicYearSemester: selectedSemester)
            }
            let rawSemesterStartDate = try await AuthManager.shared.withAuthRetry(system: .edu) {
                try await AuthManager.shared.eduHelper.getSemesterStartDate(academicYearSemester: selectedSemester)
            }
            let semesterStartDate = ScheduleUtils.normalizeSemesterStartDate(rawSemesterStartDate)

            let data = Cached<CourseScheduleData>(
                cachedAt: .now,
                value: CourseScheduleData(
                    semester: selectedSemester,
                    semesterStartDate: semesterStartDate,
                    courses: courses,
                    remarks: remarks
                )
            )
            MMKVHelper.CourseSchedule.cache = data
            CustomCourseScheduleHelper.syncActiveCourseSchedule()

            self.selectedSemester = selectedSemester
        } catch {
            errorToast.show(message: error.localizedDescription)
        }
    }

    private func applyActiveSchedule(_ schedule: ActiveCourseSchedule?) {
        isCustomSchedule = schedule?.isCustomSchedule ?? false
        scheduleName = schedule?.scheduleName
        customScheduleID = isCustomSchedule ? (schedule?.scheduleID ?? MMKVHelper.CourseSchedule.currentScheduleID) : nil
        customCourseIDs = schedule?.customCourseIDs ?? []

        guard let data = schedule?.data else {
            courses = nil
            weeklyCourses = nil
            semesterStartDate = nil
            realCurrentWeek = nil
            weekCount = ScheduleUtils.defaultWeekCount
            courseColors = [:]
            remarks = []
            lastAppliedScheduleKey = nil
            return
        }

        let identity = ScheduleIdentity(
            isCustomSchedule: isCustomSchedule,
            scheduleID: customScheduleID,
            semesterStartDate: data.semesterStartDate,
            semester: data.semester
        )
        let isSameSchedule = (lastAppliedScheduleKey == identity)
        lastAppliedScheduleKey = identity

        courses = data.courses
        weeklyCourses = ScheduleUtils.weeklyCourses(data.courses)
        semesterStartDate = data.semesterStartDate
        weekCount = data.resolvedWeekCount
        if case .inSemester(let week) = data.semesterStatus(at: .now) {
            realCurrentWeek = week
        } else {
            realCurrentWeek = nil
        }
        courseColors = ColorUtil.getCourseColors(data.courses)
        remarks = data.remarks

        if isSameSchedule {
            currentWeek = min(max(currentWeek, 1), weekCount)
        } else if let week = realCurrentWeek {
            withAnimation {
                currentWeek = week
            }
        } else {
            // 切换到周数更少的课表时，钳制当前周数避免越界
            currentWeek = min(max(currentWeek, 1), weekCount)
        }
    }

    private func editCustomCourse(_ occurrence: CourseOccurrence) {
        guard isCustomSchedule, let scheduleID = customScheduleID else { return }
        let matchingIndices = courses?.indices.filter { courses?[$0] == occurrence.course } ?? []
        if matchingIndices.count == 1,
            let index = matchingIndices.first,
            customCourseIDs.indices.contains(index)
        {
            let params = CustomCourseDetailParams(courseID: customCourseIDs[index])
            router.push(AppRoutes.customCourseDetail.entry(params))
        } else {
            let params = CustomScheduleEditParams(scheduleID: scheduleID)
            router.push(AppRoutes.courseScheduleEdit.entry(params))
        }
    }

    private func addToCalendar(accountID: String, alarmRelativeOffsets: [TimeInterval]) async throws {
        guard let courses, let semesterStartDate else {
            throw CalendarUtilError.noEventsToExport
        }

        let dateRange = ScheduleUtils.semesterDateRange(semesterStartDate: semesterStartDate, weekCount: weekCount)
        let drafts = makeCalendarEventDrafts(
            courses: courses,
            semesterStartDate: semesterStartDate,
            alarmRelativeOffsets: alarmRelativeOffsets
        )
        try await CalendarUtil.shared.replaceEvents(
            drafts,
            suffix: "课表",
            accountID: accountID,
            from: dateRange.startDate,
            to: dateRange.endDate
        )

        successToast.show(message: "课表已成功添加到日历")
    }

    private func makeCalendarEventDrafts(
        courses: [EduHelper.Course],
        semesterStartDate: Date,
        alarmRelativeOffsets: [TimeInterval]
    ) -> [CalendarEventDraft] {
        var drafts: [CalendarEventDraft] = []
        for course in courses {
            for session in course.sessions {
                for week in session.weeks {
                    guard week > 0,
                        let dates = ScheduleUtils.timeRange(of: session, inWeek: week, semesterStartDate: semesterStartDate)
                    else { continue }

                    var notes = "教师: \(course.teacher ?? "未知")"
                    if let groupName = course.groupName { notes += "\n组名: \(groupName)" }
                    notes += "\n周次: 第\(week)周"

                    drafts.append(
                        CalendarEventDraft(
                            title: course.courseName,
                            startDate: dates.startDate,
                            endDate: dates.endDate,
                            notes: notes,
                            location: session.classroom,
                            timeZone: CourseSchedulePresentation.calendar.timeZone,
                            alarmRelativeOffsets: alarmRelativeOffsets
                        )
                    )
                }
            }
        }
        return drafts
    }
}
