//
//  ChaoxingAssignmentsEntryView.swift
//  CSUSTPlanetWidgetExtension
//
//  Created by Zachary Liu on 2026/11/29.
//

import Foundation
import SwiftUI

struct ChaoxingAssignmentsEntryView: View {
    let entry: ChaoxingAssignmentsEntry

    var body: some View {
        let items = entry.data?.enumerated().compactMap { index, assignment -> AssignmentWidgetItem? in
            guard assignment.needsAction, let deadline = assignment.deadline else { return nil }
            return AssignmentWidgetItem(id: index, title: assignment.title, courseName: assignment.courseName, deadline: deadline)
        }

        AssignmentsWidgetContent(
            title: "学习通作业",
            items: items,
            lastUpdated: entry.lastUpdated,
            destination: URL(string: "csustplanet://app/features/chaoxing-assignments"),
            refreshIntent: RefreshChaoxingAssignmentsTimelineIntent()
        )
    }
}
