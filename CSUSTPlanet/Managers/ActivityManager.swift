//
//  ActivityManager.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2025/10/15.
//

#if os(iOS)

import ActivityKit
import CSUSTKit
import Combine
import Foundation
import OSLog

@MainActor
@Observable
final class ActivityManager {
    static let shared = ActivityManager()

    /// 课前提前拉起实时活动的时间（20 分钟），与 ScheduleUtils.upcomingThreshold 保持一致
    private static let scheduleLeadTime: TimeInterval = 1200

    private var cancellables = Set<AnyCancellable>()
    private var isSyncingActivities = false
    private var needsResyncActivities = false

    var activity: Activity<CourseStatusWidgetAttributes>? = nil

    var isEnabled: Bool {
        didSet {
            MMKVHelper.ActivityManager.isEnabled = isEnabled
            autoUpdateActivity()
        }
    }

    private init() {
        isEnabled = MMKVHelper.ActivityManager.isEnabled
        startObservingLifecycle()
        startObservingCourseSchedule()

        if #available(iOS 26.0, *) {
            if let existingLive = Activity<CourseStatusWidgetAttributes>.activities.first(where: {
                $0.activityState == .active || $0.activityState == .stale
            }) {
                self.activity = existingLive
                Logger.activityManager.info("已恢复现有的实时活动")
            }
            enqueueActivitySync()
        } else {
            guard activity == nil, let existingActivity = Activity<CourseStatusWidgetAttributes>.activities.first else { return }
            self.activity = existingActivity

            Logger.activityManager.info("已恢复现有的实时活动")
            autoUpdateActivity()
        }
    }

    private func startObservingLifecycle() {
        LifecycleManager.shared.events
            .sink { [weak self] event in
                guard let self else { return }
                switch event {
                case .didBecomeActive, .didBecomeInactive:
                    self.autoUpdateActivity()
                case .didEnterBackground:
                    break
                }
            }
            .store(in: &cancellables)
    }

    private func startObservingCourseSchedule() {
        MMKVHelper.CourseSchedule.$activeCourseSchedule
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.autoUpdateActivity()
            }
            .store(in: &cancellables)
    }

    func autoUpdateActivity() {
        if #available(iOS 26.0, *) {
            enqueueActivitySync()
        } else {
            updateCurrentActivity()
        }
    }

    // MARK: - Current Activity

    private func updateCurrentActivity() {
        guard isEnabled else {
            Logger.activityManager.info("实时活动已禁用。正在停止所有活跃活动")
            stopActivity()
            return
        }

        let currentDate = Date()
        guard let data = MMKVHelper.CourseSchedule.activeCourseSchedule?.value.data else {
            stopActivity()
            return
        }

        if let attributes = currentRelevantCourseAttributes(from: data, at: currentDate) {
            if let existingActivity = self.activity,
                existingActivity.activityState == .active || existingActivity.activityState == .stale
            {
                if existingActivity.attributes == attributes {
                    Logger.activityManager.info("实时活动状态正确。正在强制刷新 UI")
                    let content = makeActivityContent(for: attributes, at: currentDate)
                    Task {
                        await existingActivity.update(content)
                    }
                } else {
                    Logger.activityManager.info("发现过期的活动。正在替换为新活动")
                    try? startActivity(attributes, at: currentDate)
                }
            } else {
                Logger.activityManager.info("未找到活跃活动。正在启动新活动")
                try? startActivity(attributes, at: currentDate)
            }
        } else {
            Logger.activityManager.info("未找到相关课程。正在停止所有活跃活动")
            stopActivity()
        }
    }

    // MARK: - Scheduled Activities

    @available(iOS 26.0, *)
    private func enqueueActivitySync() {
        if isSyncingActivities {
            needsResyncActivities = true
            return
        }

        isSyncingActivities = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            while true {
                self.needsResyncActivities = false
                await self.syncActivities()
                if !self.needsResyncActivities {
                    break
                }
            }
            self.isSyncingActivities = false
        }
    }

    @available(iOS 26.0, *)
    private func syncActivities() async {
        let existingActivities = Activity<CourseStatusWidgetAttributes>.activities

        guard isEnabled else {
            if !existingActivities.isEmpty {
                Logger.activityManager.info("实时活动已禁用，正在停止全部 \(existingActivities.count) 个活动")
                for act in existingActivities {
                    await act.end(nil, dismissalPolicy: .immediate)
                }
            }
            self.activity = nil
            return
        }

        let currentDate = Date()
        guard let data = MMKVHelper.CourseSchedule.activeCourseSchedule?.value.data else {
            for act in existingActivities {
                await act.end(nil, dismissalPolicy: .immediate)
            }
            self.activity = nil
            return
        }

        let currentAttributes = currentRelevantCourseAttributes(from: data, at: currentDate)
        let upcomingCourses = collectUpcomingCourses(
            from: data,
            after: currentDate,
            excluding: currentAttributes
        )

        // 1. 清理已过期、不匹配或重复的活动
        let liveActivities = existingActivities.filter { $0.activityState == .active || $0.activityState == .stale }
        let pendingActivities = existingActivities.filter { $0.activityState == .pending }

        var matchedLiveActivity: Activity<CourseStatusWidgetAttributes>? = nil
        var activitiesToEnd: [Activity<CourseStatusWidgetAttributes>] = []

        for act in liveActivities {
            if let currentAttributes, act.attributes == currentAttributes, matchedLiveActivity == nil {
                matchedLiveActivity = act
            } else {
                activitiesToEnd.append(act)
            }
        }

        var keptPendingActivities: [Activity<CourseStatusWidgetAttributes>] = []
        for act in pendingActivities {
            let isStillDesired = upcomingCourses.contains { $0.attributes == act.attributes }
            let isDuplicate = keptPendingActivities.contains { $0.attributes == act.attributes }
            if isStillDesired && !isDuplicate {
                keptPendingActivities.append(act)
            } else {
                activitiesToEnd.append(act)
            }
        }

        for act in activitiesToEnd {
            await act.end(nil, dismissalPolicy: .immediate)
        }

        // 2. 更新或即时启动当前相关课程（若遇数量上限则淘汰最晚的一条预约腾位）
        if let currentAttributes {
            let content = makeActivityContent(for: currentAttributes, at: currentDate)
            if let matchedLiveActivity {
                self.activity = matchedLiveActivity
                await matchedLiveActivity.update(content)
            } else {
                while true {
                    do {
                        let newActivity = try Activity.request(
                            attributes: currentAttributes,
                            content: content
                        )
                        self.activity = newActivity
                        Logger.activityManager.info("已为当前课程启动实时活动：\(currentAttributes.courseName)")
                        break
                    } catch ActivityAuthorizationError.targetMaximumExceeded, ActivityAuthorizationError.globalMaximumExceeded {
                        guard
                            let latestIndex = keptPendingActivities.indices.max(by: {
                                keptPendingActivities[$0].attributes.startDate < keptPendingActivities[$1].attributes.startDate
                            })
                        else {
                            self.activity = nil
                            Logger.activityManager.warning("启动当前课程实时活动失败：已达活动数量上限")
                            break
                        }
                        let evicted = keptPendingActivities.remove(at: latestIndex)
                        await evicted.end(nil, dismissalPolicy: .immediate)
                    } catch {
                        self.activity = nil
                        Logger.activityManager.error("启动当前课程实时活动失败：\(error.localizedDescription)")
                        break
                    }
                }
            }
        } else {
            self.activity = nil
        }

        // 3. 按时间从近到远补建未来课程预约（若遇上限且存在更晚的已预约课程，则淘汰最晚一条腾位）
        var scheduledCount = 0
        var reachedLimit = false

        for candidate in upcomingCourses {
            if keptPendingActivities.contains(where: { $0.attributes == candidate.attributes }) {
                continue
            }

            let content = makeActivityContent(for: candidate.attributes, at: candidate.triggerDate)
            let bodyText =
                if let classroom = candidate.attributes.classroom, !classroom.isEmpty {
                    "\(candidate.attributes.courseName) · \(classroom)"
                } else {
                    candidate.attributes.courseName
                }
            let alertConfiguration = AlertConfiguration(
                title: "即将上课",
                body: LocalizedStringResource(stringLiteral: bodyText),
                sound: .default
            )

            while true {
                do {
                    let scheduledActivity = try Activity.request(
                        attributes: candidate.attributes,
                        content: content,
                        pushType: nil,
                        style: .standard,
                        alertConfiguration: alertConfiguration,
                        start: candidate.triggerDate
                    )
                    keptPendingActivities.append(scheduledActivity)
                    scheduledCount += 1
                    break
                } catch ActivityAuthorizationError.targetMaximumExceeded, ActivityAuthorizationError.globalMaximumExceeded {
                    guard
                        let latestIndex = keptPendingActivities.indices.max(by: {
                            keptPendingActivities[$0].attributes.startDate < keptPendingActivities[$1].attributes.startDate
                        }),
                        keptPendingActivities[latestIndex].attributes.startDate > candidate.attributes.startDate
                    else {
                        reachedLimit = true
                        break
                    }
                    let evicted = keptPendingActivities.remove(at: latestIndex)
                    await evicted.end(nil, dismissalPolicy: .immediate)
                } catch {
                    reachedLimit = true
                    Logger.activityManager.error("预约未来课程实时活动失败：\(error.localizedDescription)")
                    break
                }
            }

            if reachedLimit {
                break
            }
        }

        if !activitiesToEnd.isEmpty || scheduledCount > 0 {
            Logger.activityManager.info(
                "实时活动同步完成：清理 \(activitiesToEnd.count) 个，新预约 \(scheduledCount) 个，当前待触发 \(keptPendingActivities.count) 个"
            )
        }
    }

    // MARK: - Helpers

    private func currentRelevantCourseAttributes(
        from data: CourseScheduleData,
        at currentDate: Date
    ) -> CourseStatusWidgetAttributes? {
        guard
            let occurrence = ScheduleUtils.relevantCourse(
                at: currentDate,
                semesterStartDate: data.semesterStartDate,
                courses: data.courses,
                weekCount: data.resolvedWeekCount
            ),
            let weekStart = ScheduleDateUtil.calendar.dateInterval(of: .weekOfYear, for: currentDate)?.start,
            let courseDates = ScheduleUtils.timeRange(of: occurrence.session, inWeek: 1, semesterStartDate: weekStart)
        else {
            return nil
        }

        return CourseStatusWidgetAttributes(
            courseName: occurrence.course.courseName,
            teacher: occurrence.course.teacher,
            classroom: occurrence.session.classroom,
            startDate: courseDates.startDate,
            endDate: courseDates.endDate
        )
    }

    private func collectUpcomingCourses(
        from data: CourseScheduleData,
        after currentDate: Date,
        excluding currentAttributes: CourseStatusWidgetAttributes?
    ) -> [(attributes: CourseStatusWidgetAttributes, triggerDate: Date)] {
        let weekCount = data.resolvedWeekCount
        let startWeek: Int
        switch data.semesterStatus(at: currentDate) {
        case .beforeSemester:
            startWeek = 1
        case .inSemester(let week):
            startWeek = max(1, week)
        case .afterSemester:
            return []
        }

        var results: [(attributes: CourseStatusWidgetAttributes, triggerDate: Date)] = []

        for course in data.courses {
            for session in course.sessions {
                for week in session.weeks where week >= startWeek && week <= weekCount {
                    guard
                        let range = ScheduleUtils.timeRange(
                            of: session,
                            inWeek: week,
                            semesterStartDate: data.semesterStartDate
                        )
                    else { continue }

                    let triggerDate = range.startDate.addingTimeInterval(-Self.scheduleLeadTime)
                    guard triggerDate > currentDate else { continue }

                    let attributes = CourseStatusWidgetAttributes(
                        courseName: course.courseName,
                        teacher: course.teacher,
                        classroom: session.classroom,
                        startDate: range.startDate,
                        endDate: range.endDate
                    )

                    if attributes == currentAttributes {
                        continue
                    }

                    results.append((attributes: attributes, triggerDate: triggerDate))
                }
            }
        }

        results.sort {
            if $0.triggerDate != $1.triggerDate {
                return $0.triggerDate < $1.triggerDate
            }
            if $0.attributes.endDate != $1.attributes.endDate {
                return $0.attributes.endDate < $1.attributes.endDate
            }
            return $0.attributes.courseName < $1.attributes.courseName
        }

        var deduplicated: [(attributes: CourseStatusWidgetAttributes, triggerDate: Date)] = []
        for item in results {
            if !deduplicated.contains(where: { $0.attributes == item.attributes }) {
                deduplicated.append(item)
            }
        }

        return deduplicated
    }

    private func makeActivityContent(
        for attributes: CourseStatusWidgetAttributes,
        at date: Date
    ) -> ActivityContent<CourseStatusWidgetAttributes.ContentState> {
        let staleDate: Date?
        if date < attributes.startDate {
            staleDate = attributes.startDate
        } else if date < attributes.endDate {
            staleDate = attributes.endDate
        } else {
            staleDate = nil
        }

        return ActivityContent(
            state: CourseStatusWidgetAttributes.ContentState(now: date),
            staleDate: staleDate
        )
    }

    private func startActivity(_ attributes: CourseStatusWidgetAttributes, at date: Date) throws {
        stopActivity()

        let content = makeActivityContent(for: attributes, at: date)

        do {
            let newActivity = try Activity.request(
                attributes: attributes,
                content: content
            )
            self.activity = newActivity
            Logger.activityManager.info("已为课程启动实时活动：\(attributes.courseName)")
        } catch {
            Logger.activityManager.error("启动实时活动失败: \(error.localizedDescription)")
            throw error
        }
    }

    private func stopActivity() {
        guard let activityToStop = activity else { return }

        Task {
            await activityToStop.end(nil, dismissalPolicy: .immediate)
            if self.activity?.id == activityToStop.id {
                self.activity = nil
                Logger.activityManager.info("实时活动已停止")
            }
        }
    }
}

extension Logger {
    static let activityManager = Logger(appCategory: "ActivityManager")
}

#endif

extension MMKVHelper {
    enum ActivityManager {
        @MMKVStorage(key: "GlobalVars.isLiveActivityEnabled", defaultValue: true)
        static var isEnabled: Bool
    }
}
