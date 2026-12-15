//
//  CourseScheduleDisplaySettingsView.swift
//  CSUSTPlanet
//
//  Created by Zachary Liu on 2026/12/14.
//

import CSUSTKit
import SwiftUI

struct CourseScheduleDisplaySettingsView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var layoutConfig = MMKVHelper.CourseScheduleLayout.config
    @State private var preview = CourseScheduleDisplayPreview.PreviewData.load()
    @State private var isResetAlertPresented = false

    private var isWideSize: Bool {
        sizeClass == .regular
    }

    private var resolvedConfig: CourseScheduleLayoutConfig {
        layoutConfig.resolved(isWideSize: isWideSize)
    }

    var body: some View {
        VStack(spacing: 0) {
            CourseScheduleDisplayPreview(layoutConfig: resolvedConfig, preview: preview)

            Form {
                Section {
                    sliderRow(
                        title: "单节高度",
                        offset: $layoutConfig.sectionHeightOffset,
                        baseValue: resolvedConfig.baseSectionHeight,
                        offsetRange: CourseScheduleLayoutConfig.sectionHeightOffsetRange,
                        step: 2
                    )
                } header: {
                    Text("网格布局")
                } footer: {
                    Text("自定义设置仅作用于应用内课表，不影响桌面小组件。")
                }

                Section("课程名称") {
                    textStyleControls(
                        style: $layoutConfig.courseName,
                        baseFontSize: resolvedConfig.baseCourseNameFontSize,
                        offsetRange: CourseScheduleLayoutConfig.courseNameFontSizeOffsetRange
                    )
                }

                Section("教室") {
                    Toggle("显示教室", isOn: $layoutConfig.isClassroomVisible.withAnimation())

                    if layoutConfig.isClassroomVisible {
                        textStyleControls(
                            style: $layoutConfig.classroom,
                            baseFontSize: resolvedConfig.baseDetailFontSize,
                            offsetRange: CourseScheduleLayoutConfig.detailFontSizeOffsetRange
                        )
                    }
                }

                Section("教师") {
                    Toggle("显示教师", isOn: $layoutConfig.isTeacherVisible.withAnimation())

                    if layoutConfig.isTeacherVisible {
                        textStyleControls(
                            style: $layoutConfig.teacher,
                            baseFontSize: resolvedConfig.baseDetailFontSize,
                            offsetRange: CourseScheduleLayoutConfig.detailFontSizeOffsetRange
                        )
                    }
                }

                Section {
                    Button("恢复默认设置", role: .destructive) {
                        isResetAlertPresented = true
                    }
                    .disabled(layoutConfig == .default)
                }
            }
            .formStyle(.grouped)
        }
        .navigationTitle("显示设置")
        .inlineToolbarTitle()
        .onChange(of: layoutConfig) { _, newConfig in
            MMKVHelper.CourseScheduleLayout.config = newConfig
        }
        .alert("恢复默认设置", isPresented: $isResetAlertPresented) {
            Button("取消", role: .cancel) {}
            Button("恢复", role: .destructive) {
                withAnimation {
                    layoutConfig = .default
                }
            }
        } message: {
            Text("将课表的单节高度、字号、字重、最大行数与字段显示状态恢复为默认设置。")
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func textStyleControls(
        style: Binding<CourseScheduleLayoutConfig.TextStyle>,
        baseFontSize: CGFloat,
        offsetRange: ClosedRange<CGFloat>
    ) -> some View {
        sliderRow(
            title: "字号",
            offset: style.fontSizeOffset,
            baseValue: baseFontSize,
            offsetRange: offsetRange,
            step: 1
        )

        Picker("字重", selection: style.weight) {
            ForEach(CourseScheduleLayoutConfig.FontWeight.allCases) { item in
                Text(item.title).tag(item)
            }
        }

        Picker("最大行数", selection: style.maxLines) {
            ForEach(CourseScheduleLayoutConfig.lineLimitOptions, id: \.self) { count in
                Text(count > 0 ? "\(count) 行" : "不限").tag(count)
            }
        }
    }

    @ViewBuilder
    private func sliderRow(
        title: String,
        offset: Binding<CGFloat>,
        baseValue: CGFloat,
        offsetRange: ClosedRange<CGFloat>,
        step: CGFloat
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int((baseValue + offset.wrappedValue).rounded())) pt")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            Slider(value: offset, in: offsetRange, step: step)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Preview

private struct CourseScheduleDisplayPreview: View {
    struct PreviewCard {
        let course: EduHelper.Course
        let session: EduHelper.ScheduleSession
        let color: Color
    }

    enum DayColumn {
        case double(PreviewCard)
        case split(first: PreviewCard?, second: PreviewCard?)
    }

    struct PreviewData {
        let firstSection: Int
        let columns: [DayOfWeek: DayColumn]

        var sections: [Int] {
            [firstSection, firstSection + 1]
        }

        static func load() -> Self {
            if let data = MMKVHelper.CourseSchedule.activeCourseSchedule?.value.data,
                let real = makeFromSchedule(data)
            {
                return real
            }
            return fallback
        }

        private static func makeFromSchedule(_ data: CourseScheduleData) -> Self? {
            let weeklyCourses = ScheduleUtils.weeklyCourses(data.courses)
            let occurrences: [CourseOccurrence]
            if case .inSemester(let week) = data.semesterStatus(at: .now),
                let currentWeekCourses = weeklyCourses[week],
                !currentWeekCourses.isEmpty
            {
                occurrences = currentWeekCourses
            } else if let busiest = weeklyCourses.max(by: { lhs, rhs in
                lhs.value.count != rhs.value.count ? lhs.value.count < rhs.value.count : lhs.key > rhs.key
            })?.value, !busiest.isEmpty {
                occurrences = busiest
            } else {
                return nil
            }

            let colors = ColorUtil.getCourseColors(data.courses)
            let maxSection = ScheduleUtils.sectionTimeStrings.count
            func makeCard(_ occurrence: CourseOccurrence) -> PreviewCard {
                PreviewCard(
                    course: occurrence.course,
                    session: occurrence.session,
                    color: colors[occurrence.course.courseName] ?? .gray
                )
            }

            var best: (data: Self, count: Int)?
            for first in stride(from: 1, through: maxSection - 1, by: 2) {
                let second = first + 1
                var columns: [DayOfWeek: DayColumn] = [:]
                var cardCount = 0

                for day in DayOfWeek.allCases {
                    let dayItems = occurrences.filter {
                        $0.session.dayOfWeek == day && $0.session.startSection >= first && $0.session.endSection <= second
                    }
                    if let spanTwo = dayItems.first(where: { $0.session.startSection == first && $0.session.endSection == second }) {
                        columns[day] = .double(makeCard(spanTwo))
                        cardCount += 1
                    } else {
                        let firstCard = dayItems.first(where: { $0.session.startSection == first }).map(makeCard)
                        let secondCard = dayItems.first(where: { $0.session.startSection == second }).map(makeCard)
                        if firstCard != nil || secondCard != nil {
                            columns[day] = .split(first: firstCard, second: secondCard)
                            cardCount += (firstCard != nil ? 1 : 0) + (secondCard != nil ? 1 : 0)
                        }
                    }
                }

                if cardCount > (best?.count ?? 0) {
                    best = (Self(firstSection: first, columns: columns), cardCount)
                }
            }

            return best?.data
        }

        private static var fallback: Self {
            func card(
                _ name: String,
                classroom: String,
                teacher: String,
                color: Color
            ) -> PreviewCard {
                let session = EduHelper.ScheduleSession(weeks: [1], startSection: 1, endSection: 1, dayOfWeek: .monday, classroom: classroom)
                let course = EduHelper.Course(courseName: name, groupName: nil, teacher: teacher, sessions: [session])
                return PreviewCard(course: course, session: session, color: color)
            }

            return Self(
                firstSection: 1,
                columns: [
                    .monday: .double(card("数据结构与算法", classroom: "云综A-204", teacher: "张伟教授", color: ColorUtil.courseColors[6])),
                    .tuesday: .double(card("Java EE框架技术", classroom: "金12-205", teacher: "徐聪讲师", color: ColorUtil.courseColors[0])),
                    .wednesday: .double(card("高等数学(上)", classroom: "理B-301", teacher: "王芳副教授", color: ColorUtil.courseColors[4])),
                    .thursday: .double(card("计算机组成原理", classroom: "金6-409", teacher: "李明讲师", color: ColorUtil.courseColors[2])),
                    .friday: .split(
                        first: card("形势与政策", classroom: "云综B-102", teacher: "赵敏讲师", color: ColorUtil.courseColors[1]),
                        second: nil
                    ),
                ]
            )
        }
    }

    let layoutConfig: CourseScheduleLayoutConfig
    let preview: PreviewData

    var body: some View {
        let previewHeight: CGFloat = layoutConfig.isWideSize ? 240 : 185

        VStack(spacing: 0) {
            HStack(spacing: layoutConfig.colSpacing) {
                Color.clear
                    .frame(width: layoutConfig.timeColWidth, height: 1)

                ForEach(DayOfWeek.allCases, id: \.self) { day in
                    Text(day.chineseShortString)
                        .font(.system(size: layoutConfig.isWideSize ? 13 : 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, layoutConfig.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 4)

            ScrollView(.vertical, showsIndicators: false) {
                HStack(alignment: .top, spacing: layoutConfig.colSpacing) {
                    timeColumn

                    ForEach(DayOfWeek.allCases, id: \.self) { day in
                        dayColumnView(preview.columns[day] ?? .split(first: nil, second: nil))
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, layoutConfig.horizontalPadding)
                .padding(.top, 4)
                .padding(.bottom, 12)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: previewHeight)
        }
        #if os(iOS)
        .background(Color(PlatformColor.systemBackground))
        #endif
        .overlay(alignment: .bottom) {
            Divider()
        }
        .environment(\.courseScheduleLayoutConfig, layoutConfig)
    }

    private var timeColumn: some View {
        VStack(spacing: layoutConfig.rowSpacing) {
            ForEach(preview.sections, id: \.self) { section in
                VStack(spacing: 1) {
                    Text("\(section)")
                        .font(.system(size: layoutConfig.isWideSize ? 18 : 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary)

                    VStack(spacing: 0) {
                        Text(ScheduleUtils.sectionTimeStrings[section - 1].start)
                        Text(ScheduleUtils.sectionTimeStrings[section - 1].end)
                    }
                    .font(.system(size: layoutConfig.isWideSize ? 12 : 9))
                    .foregroundColor(.secondary)
                }
                .frame(width: layoutConfig.timeColWidth, height: layoutConfig.sectionHeight)
            }
        }
    }

    @ViewBuilder
    private func dayColumnView(_ column: DayColumn) -> some View {
        switch column {
        case .double(let card):
            previewCardView(card)
                .frame(height: layoutConfig.cardHeight(sectionSpan: 2))
        case .split(let first, let second):
            VStack(spacing: layoutConfig.rowSpacing) {
                slotView(first)
                slotView(second)
            }
        }
    }

    @ViewBuilder
    private func slotView(_ card: PreviewCard?) -> some View {
        if let card {
            previewCardView(card)
                .frame(height: layoutConfig.sectionHeight)
        } else {
            RoundedRectangle(cornerRadius: layoutConfig.isWideSize ? 8 : 4)
                .fill(Color.primary.opacity(0.04))
                .frame(maxWidth: .infinity)
                .frame(height: layoutConfig.sectionHeight)
        }
    }

    private func previewCardView(_ card: PreviewCard) -> some View {
        CourseScheduleCard(
            course: card.course,
            session: card.session,
            color: card.color,
            onTap: {}
        )
        .allowsHitTesting(false)
    }
}
