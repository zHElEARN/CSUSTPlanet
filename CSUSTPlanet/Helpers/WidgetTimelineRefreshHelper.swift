//
//  WidgetTimelineRefreshHelper.swift
//  CSUSTPlanet
//
//  Created by Codex on 2026/4/11.
//

#if canImport(WidgetKit)
import WidgetKit
#endif

enum WidgetTimelineRefreshHelper {
    private static let assignmentsWidgetKind = "TodoAssignmentsWidget"
    private static let chaoxingAssignmentsWidgetKind = "ChaoxingAssignmentsWidget"
    private static let gradeAnalysisWidgetKind = "GradeAnalysisWidget"
    private static let todayCoursesWidgetKind = "TodayCoursesWidget"
    private static let weeklyCoursesWidgetKind = "WeeklyCoursesWidget"
    private static let dormElectricityWidgetKind = "DormElectricityWidget"

    static func reloadAssignments() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: assignmentsWidgetKind)
        #endif
    }

    static func reloadChaoxingAssignments() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: chaoxingAssignmentsWidgetKind)
        #endif
    }

    static func reloadGradeAnalysis() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: gradeAnalysisWidgetKind)
        #endif
    }

    static func reloadCourseScheduleWidgets() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: todayCoursesWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: weeklyCoursesWidgetKind)
        #endif
    }

    static func reloadDormElectricity() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: dormElectricityWidgetKind)
        #endif
    }
}
