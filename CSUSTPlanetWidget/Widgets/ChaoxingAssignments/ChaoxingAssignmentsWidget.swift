//
//  ChaoxingAssignmentsWidget.swift
//  CSUSTPlanetWidgetExtension
//
//  Created by Zachary Liu on 2026/11/29.
//

import SwiftUI
import WidgetKit

struct ChaoxingAssignmentsWidget: Widget {
    let kind: String = "ChaoxingAssignmentsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ChaoxingAssignmentsProvider()) { entry in
            ChaoxingAssignmentsEntryView(entry: entry)
        }
        .configurationDisplayName("学习通作业")
        .description("查看学习通待处理作业的截止时间")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

#Preview("Small - 空数据", as: .systemSmall, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .emptyData)
}

#Preview("Small - 无未截止作业", as: .systemSmall, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .emptyAssignments)
}

#Preview("Small - 1个作业", as: .systemSmall, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .assignments(1))
}

#Preview("Small - 4个作业", as: .systemSmall, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .assignments(4))
}

#Preview("Small - 5个作业", as: .systemSmall, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .assignments(5))
}

#Preview("Medium - 空数据", as: .systemMedium, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .emptyData)
}

#Preview("Medium - 无未截止作业", as: .systemMedium, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .emptyAssignments)
}

#Preview("Medium - 1个作业", as: .systemMedium, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .assignments(1))
}

#Preview("Medium - 5个作业", as: .systemMedium, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .assignments(5))
}

#Preview("Medium - 6个作业", as: .systemMedium, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .assignments(6))
}

#Preview("Large - 空数据", as: .systemLarge, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .emptyData)
}

#Preview("Large - 无未截止作业", as: .systemLarge, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .emptyAssignments)
}

#Preview("Large - 1个作业", as: .systemLarge, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .assignments(1))
}

#Preview("Large - 3个作业", as: .systemLarge, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .assignments(3))
}

#Preview("Large - 6个作业", as: .systemLarge, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .assignments(6))
}

#Preview("Large - 7个作业", as: .systemLarge, widget: { ChaoxingAssignmentsWidget() }) {
    ChaoxingAssignmentsEntry.mockEntry(scenario: .assignments(7))
}
