//
//  AssignmentsOverviewView.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2025/12/12.
//

import CSUSTKit
import Foundation
import SwiftUI

struct AssignmentsOverviewView: View {
    @State private var viewModel = AssignmentsOverviewViewModel()
    @Environment(Router.self) private var router

    var body: some View {
        Button(action: { router.openFromOverview(AppRoutes.assignments.entry()) }) {
            CustomGroupBox {
                cardContent(assignments: viewModel.submittableAssignments)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func cardContent(assignments: [(courseName: String, assignment: MoocHelper.Assignment)]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("作业")
                    .font(.title3)
                    .fontWeight(.bold)
                    .fontDesign(.rounded)

                Spacer()

                if let lastUpdated = viewModel.cachedAt {
                    LastUpdatedDateView(
                        lastUpdated: lastUpdated,
                        font: .footnote,
                        foregroundStyle: .secondary
                    )
                    .contentTransition(.numericText())
                }

                Button(asyncAction: viewModel.loadAssignments) {
                    Image(systemName: "arrow.clockwise.circle")
                }
                .disabled(viewModel.isLoadingAssignments)
            }

            if assignments.isEmpty {
                EmptyAssignmentContentView()
                    .redacted(reason: viewModel.isLoadingAssignments ? .placeholder : [])
            } else {
                AssignmentListView(assignments: assignments)
                    .redacted(reason: viewModel.isLoadingAssignments ? .placeholder : [])
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

}

private struct AssignmentListView: View {
    let assignments: [(courseName: String, assignment: MoocHelper.Assignment)]

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            VStack(alignment: .leading, spacing: 8) {
                ForEach(assignments.indices, id: \.self) { index in
                    AssignmentRowView(item: assignments[index], now: context.date)
                }
            }
        }
    }
}

private struct AssignmentRowView: View {
    let item: (courseName: String, assignment: MoocHelper.Assignment)
    let now: Date

    private var deadlineStyle: RelativeDateStyle {
        RelativeDateStyle.assignment(deadline: item.assignment.deadline, now: now)
    }

    var body: some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2)
                .fill(deadlineStyle.accentColor)
                .frame(width: 4)

            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.assignment.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(item.courseName)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 2)

                VStack(alignment: .trailing, spacing: 4) {
                    RelativeDateBadge(
                        text: item.assignment.deadline.formatted(.relative(presentation: .named, unitsStyle: .abbreviated)),
                        style: deadlineStyle
                    )
                    .lineLimit(1)

                    Text(item.assignment.deadline, format: .dateTime.month().day().hour().minute())
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
                .padding(.trailing, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(deadlineStyle.cardBackgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

private struct EmptyAssignmentContentView: View {
    var body: some View {
        Text("暂无作业")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
    }
}
