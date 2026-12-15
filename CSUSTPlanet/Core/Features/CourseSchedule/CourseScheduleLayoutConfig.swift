//
//  CourseScheduleLayoutConfig.swift
//  CSUSTPlanet
//
//  Created by Zachary Liu on 2026/6/18.
//

import Foundation
import SwiftUI

struct CourseScheduleLayoutConfig: Codable, Equatable, MMKVValueType {
    enum FontWeight: String, CaseIterable, Codable, Identifiable {
        case regular
        case medium
        case semibold
        case bold

        var id: String { rawValue }

        var title: String {
            switch self {
            case .regular:
                return "常规"
            case .medium:
                return "中等"
            case .semibold:
                return "半粗"
            case .bold:
                return "粗体"
            }
        }

        var fontWeight: Font.Weight {
            switch self {
            case .regular:
                return .regular
            case .medium:
                return .medium
            case .semibold:
                return .semibold
            case .bold:
                return .bold
            }
        }
    }

    struct TextStyle: Codable, Equatable {
        var fontSizeOffset: CGFloat
        var weight: FontWeight
        /// 0 表示不限制行数
        var maxLines: Int

        var lineLimit: Int? {
            maxLines > 0 ? maxLines : nil
        }
    }

    enum CodingKeys: String, CodingKey {
        case sectionHeightOffset
        case courseName
        case isClassroomVisible
        case classroom
        case isTeacherVisible
        case teacher
    }

    static let lineLimitOptions = [0, 1, 2, 3, 4]
    static let sectionHeightOffsetRange: ClosedRange<CGFloat> = -16...40
    static let courseNameFontSizeOffsetRange: ClosedRange<CGFloat> = -4...8
    static let detailFontSizeOffsetRange: ClosedRange<CGFloat> = -3...7

    static let `default` = Self()

    var isWideSize = false
    var sectionHeightOffset: CGFloat = 0
    var courseName = TextStyle(fontSizeOffset: 0, weight: .bold, maxLines: 0)
    var isClassroomVisible = true
    var classroom = TextStyle(fontSizeOffset: 0, weight: .medium, maxLines: 0)
    var isTeacherVisible = true
    var teacher = TextStyle(fontSizeOffset: 0, weight: .regular, maxLines: 0)

    var colSpacing: CGFloat {
        isWideSize ? 4 : 2
    }

    var rowSpacing: CGFloat {
        isWideSize ? 4 : 2
    }

    var horizontalPadding: CGFloat {
        5
    }

    var timeColWidth: CGFloat {
        isWideSize ? 50 : 30
    }

    var baseSectionHeight: CGFloat {
        isWideSize ? 90 : 60
    }

    var baseCourseNameFontSize: CGFloat {
        isWideSize ? 16 : 12
    }

    var baseDetailFontSize: CGFloat {
        isWideSize ? 14 : 11
    }

    var sectionHeight: CGFloat {
        baseSectionHeight + sectionHeightOffset
    }

    var courseNameFontSize: CGFloat {
        baseCourseNameFontSize + courseName.fontSizeOffset
    }

    var classroomFontSize: CGFloat {
        baseDetailFontSize + classroom.fontSizeOffset
    }

    var teacherFontSize: CGFloat {
        baseDetailFontSize + teacher.fontSizeOffset
    }

    func resolved(isWideSize: Bool) -> Self {
        var copy = self
        copy.isWideSize = isWideSize
        return copy
    }

    func cardHeight(sectionSpan: Int) -> CGFloat {
        let sections = CGFloat(sectionSpan)
        return sections * sectionHeight + (sections - 1) * rowSpacing
    }
}

struct CourseScheduleLayoutConfigKey: EnvironmentKey {
    static var defaultValue = CourseScheduleLayoutConfig.default
}

extension EnvironmentValues {
    var courseScheduleLayoutConfig: CourseScheduleLayoutConfig {
        get { self[CourseScheduleLayoutConfigKey.self] }
        set { self[CourseScheduleLayoutConfigKey.self] = newValue }
    }
}

extension MMKVHelper {
    enum CourseScheduleLayout {
        @MMKVStorage(key: "CourseScheduleLayout.config", defaultValue: .default)
        static var config: CourseScheduleLayoutConfig
    }
}
