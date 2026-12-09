//
//  ChaoxingAssignmentsEntry.swift
//  CSUSTPlanet
//
//  Created by Zachary Liu on 2026/11/29.
//

import CSUSTKit
import Foundation
import WidgetKit

struct ChaoxingAssignmentsEntry: TimelineEntry {
    let date: Date
    let data: [ChaoxingHelper.Assignment]?
    let lastUpdated: Date?

    static func mockEntry(
        scenario: MockScenario = .assignments(7),
        lastUpdated: Date = .now.addingTimeInterval(-1800)
    ) -> ChaoxingAssignmentsEntry {
        let now = Date.now
        return ChaoxingAssignmentsEntry(
            date: now,
            data: mockData(for: scenario, at: now),
            lastUpdated: scenario == .emptyData ? nil : lastUpdated
        )
    }
}

extension ChaoxingAssignmentsEntry {
    enum MockScenario: Equatable {
        case emptyData
        case emptyAssignments
        case assignments(Int)
    }

    private static func mockData(for scenario: MockScenario, at now: Date) -> [ChaoxingHelper.Assignment]? {
        switch scenario {
        case .emptyData:
            return nil
        case .emptyAssignments:
            return [
                mockAssignment(title: "第一章课后习题", courseName: "大学物理B（下）", deadline: now.addingTimeInterval(-2 * 3600)),
                mockAssignment(title: "实验预习报告", courseName: "大学物理实验B", status: .pendingReview, deadline: now.addingTimeInterval(4 * 3600)),
                mockAssignment(title: "课堂讨论记录", courseName: "马克思主义基本原理", deadline: nil),
            ]
        case .assignments(let count):
            return Array(activeAssignments(at: now).prefix(max(0, count)))
        }
    }

    private static func activeAssignments(at now: Date) -> [ChaoxingHelper.Assignment] {
        [
            mockAssignment(title: "第六章课后习题", courseName: "大学物理B（下）", deadline: now.addingTimeInterval(2 * 3600)),
            mockAssignment(title: "专题讨论报告", courseName: "马克思主义基本原理", status: .pendingPeerReview, deadline: now.addingTimeInterval(8 * 3600)),
            mockAssignment(title: "实验五：图算法实现", courseName: "程序设计、算法与数据结构（三）", deadline: now.addingTimeInterval(18 * 3600)),
            mockAssignment(title: "双缝干涉实验报告", courseName: "大学物理实验B", deadline: now.addingTimeInterval(30 * 3600)),
            mockAssignment(title: "第七单元阅读与写作练习", courseName: "大学英语（四）", deadline: now.addingTimeInterval(46 * 3600)),
            mockAssignment(title: "概率分布与参数估计练习", courseName: "概率论与数理统计", deadline: now.addingTimeInterval(58 * 3600)),
            mockAssignment(title: "项目设计文档互评", courseName: "软件工程导论", status: .pendingPeerReview, deadline: now.addingTimeInterval(76 * 3600)),
            mockAssignment(title: "数据库查询与索引实验", courseName: "数据库系统原理", deadline: now.addingTimeInterval(96 * 3600)),
        ]
    }

    private static func mockAssignment(
        title: String,
        courseName: String,
        status: ChaoxingHelper.AssignmentStatus = .unsubmitted,
        deadline: Date?
    ) -> ChaoxingHelper.Assignment {
        ChaoxingHelper.Assignment(title: title, status: status, courseName: courseName, deadline: deadline, iconURL: "", detailURL: "")
    }
}
