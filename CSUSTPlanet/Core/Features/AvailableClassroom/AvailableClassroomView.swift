//
//  AvailableClassroomView.swift
//  CSUSTPlanet
//
//  Created by Zachary Liu on 2026/1/8.
//

import CSUSTKit
import SwiftUI

struct AvailableClassroomView: View {
    @State private var schedule: ClassroomScheduleSnapshot?
    @State private var cachedAt: Date?
    @State private var isLoading = false
    @State private var errorToast: ToastState = .errorTitle

    private let semesterStartDate: Date?

    init() {
        if let cached = MMKVHelper.AvailableClassroom.cache {
            _schedule = State(initialValue: ClassroomScheduleSnapshot(sessions: cached.value))
            _cachedAt = State(initialValue: cached.cachedAt)
        }
        semesterStartDate = MMKVHelper.CourseSchedule.activeCourseSchedule?.value.data?.semesterStartDate
    }

    var body: some View {
        AvailableClassroomContent(
            schedule: schedule,
            semesterStartDate: semesterStartDate,
            cachedAt: cachedAt,
            isLoading: isLoading,
            onQuery: queryClassrooms
        )
        .errorToast($errorToast)
    }

    private func queryClassrooms(campus: Campus) async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            // 获取整学期排课，所有时间和教室条件均在本地筛选。
            let result = try await AuthManager.shared.withAuthRetry(system: .edu) {
                try await AuthManager.shared.eduHelper.getClassroomSchedule(campus: campus)
            }
            let cached = Cached(cachedAt: .now, value: result)
            MMKVHelper.AvailableClassroom.cache = cached
            schedule = ClassroomScheduleSnapshot(sessions: result)
            cachedAt = cached.cachedAt
        } catch {
            errorToast.show(message: error.localizedDescription)
        }
    }
}

extension MMKVHelper {
    enum AvailableClassroom {
        @MMKVOptionalStorage(key: "Cached.availableClassroomSchedule")
        static var cache: Cached<[EduHelper.ClassroomScheduleSession]>?
    }
}
