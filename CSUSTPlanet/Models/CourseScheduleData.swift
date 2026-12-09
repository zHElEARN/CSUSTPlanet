//
//  CourseSchedule.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2025/7/23.
//

import CSUSTKit
import Foundation

struct CourseScheduleData: Codable, Equatable {
    var semester: String?
    var semesterStartDate: Date
    var courses: [EduHelper.Course]
    var remarks: [String]
    /// 课表总周数，nil 表示默认 20 周（学校课表）
    var weekCount: Int?

    var resolvedWeekCount: Int { weekCount ?? ScheduleUtils.defaultWeekCount }

    func semesterStatus(at date: Date) -> SemesterStatus {
        ScheduleUtils.semesterStatus(semesterStartDate: semesterStartDate, at: date, weekCount: resolvedWeekCount)
    }

    init(
        semester: String?,
        semesterStartDate: Date,
        courses: [EduHelper.Course],
        remarks: [String],
        weekCount: Int? = nil
    ) {
        self.semester = semester
        self.semesterStartDate = semesterStartDate
        self.courses = courses
        self.remarks = remarks
        self.weekCount = weekCount
    }
}

/// 当前生效课表：数据、模式与名称的聚合
struct ActiveCourseSchedule: Codable, Equatable {
    /// 当前生效的课表数据（默认课表取学校缓存，自定义课表读 GRDB）
    var data: CourseScheduleData?
    /// 是否为自定义课表模式
    var isCustomSchedule: Bool = false
    /// 课表名称：自定义课表为课表名，默认课表为学期名
    var scheduleName: String?
    /// 当前自定义课表 ID（默认课表为 nil）
    var scheduleID: String?
    /// 自定义课表下与 data.courses 按顺序一一对应的课程 ID
    var customCourseIDs: [String]?
}
