//
//  AssignmentsEntryView.swift
//  CSUSTPlanetWidgetExtension
//
//  Created by Zachary Liu on 2026/3/27.
//

import Foundation
import SwiftUI

struct AssignmentsEntryView: View {
    let entry: AssignmentsEntry

    var body: some View {
        let items = entry.data?.flatMap { group in
            group.assignments
                .filter { $0.canSubmit && !$0.submitStatus }
                .map { assignment in
                    AssignmentWidgetItem(id: assignment.id, title: assignment.title, courseName: group.course.name, deadline: assignment.deadline)
                }
        }

        AssignmentsWidgetContent(
            title: "作业",
            items: items,
            lastUpdated: entry.lastUpdated,
            destination: URL(string: "csustplanet://app/features/assignments"),
            refreshIntent: RefreshAssignmentsTimelineIntent()
        )
    }
}
