//
//  CourseScheduleCard.swift
//  CSUSTPlanet
//
//  Created by Zachary Liu on 2026/6/18.
//

import CSUSTKit
import SwiftUI

struct CourseScheduleCard: View {
    let course: EduHelper.Course
    let session: EduHelper.ScheduleSession
    let color: Color

    let onTap: () -> Void

    @Environment(\.courseScheduleLayoutConfig) private var layoutConfig

    var body: some View {
        let classroomText = layoutConfig.isClassroomVisible ? session.classroom.flatMap { $0.isEmpty ? nil : $0 } : nil
        let teacherText = layoutConfig.isTeacherVisible ? course.teacher.flatMap { $0.isEmpty ? nil : $0 } : nil
        let hasMetadata = classroomText != nil || teacherText != nil
        let cornerRadius: CGFloat = layoutConfig.isWideSize ? 10 : 6

        VStack(alignment: .leading, spacing: layoutConfig.isWideSize ? 4 : 1) {
            Text(course.courseName)
                .font(.system(size: layoutConfig.courseNameFontSize, weight: layoutConfig.courseName.weight.fontWeight))
                .foregroundColor(.white)
                .lineLimit(layoutConfig.courseName.lineLimit)
                .padding(.bottom, hasMetadata ? (layoutConfig.isWideSize ? 2 : 1) : 0)
                .layoutPriority(1)

            // 教室
            if let classroomText {
                Text("@" + classroomText)
                    .font(.system(size: layoutConfig.classroomFontSize, weight: layoutConfig.classroom.weight.fontWeight))
                    .foregroundColor(.white.opacity(0.95))
                    .lineLimit(layoutConfig.classroom.lineLimit)
                    .minimumScaleFactor(0.85)
                    .layoutPriority(2)
            }

            // 老师
            if let teacherText {
                Text(teacherText)
                    .font(.system(size: layoutConfig.teacherFontSize, weight: layoutConfig.teacher.weight.fontWeight))
                    .foregroundColor(.white.opacity(0.9))
                    .lineLimit(layoutConfig.teacher.lineLimit)
                    .minimumScaleFactor(0.85)
                    .layoutPriority(0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .clipped()
        .padding(.horizontal, layoutConfig.isWideSize ? 6 : 2)
        .padding(.vertical, layoutConfig.isWideSize ? 8 : 4)
        .background(
            color
                .cornerRadius(cornerRadius)
                .shadow(color: color.opacity(0.3), radius: 2, x: 0, y: 1)
        )
        .onTapGesture(perform: onTap)
    }
}
