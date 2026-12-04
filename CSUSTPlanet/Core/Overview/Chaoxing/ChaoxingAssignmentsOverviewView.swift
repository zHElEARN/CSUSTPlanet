//
//  ChaoxingAssignmentsOverviewView.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2026/9/28.
//

import CSUSTKit
import Foundation
import SwiftUI

struct ChaoxingAssignmentsOverviewView: View {
    @State private var cache: Cached<[ChaoxingHelper.Assignment]>?
    @State private var isFirstObservation = true
    @State private var isLoading = false

    @Environment(Router.self) private var router

    var body: some View {
        Button(action: { router.openFromOverview(AppRoutes.chaoxingAssignments.entry()) }) {
            CustomGroupBox {
                cardContent
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onReceive(MMKVHelper.ChaoxingAssignments.$cache.receive(on: DispatchQueue.main)) { data in
            if isFirstObservation {
                cache = data
                isFirstObservation = false
            } else {
                withAnimation {
                    cache = data
                }
            }
        }
    }

    @ViewBuilder
    private var cardContent: some View {
        let actionableAssignments = (cache?.value ?? []).actionableAssignmentsSortedByDeadline()

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("学习通作业")
                    .font(.title3)
                    .fontWeight(.bold)
                    .fontDesign(.rounded)

                Spacer()

                if let lastUpdated = cache?.cachedAt {
                    LastUpdatedDateView(
                        lastUpdated: lastUpdated,
                        font: .footnote,
                        foregroundStyle: .secondary
                    )
                    .contentTransition(.numericText())
                }

                Button(asyncAction: loadAssignments) {
                    Image(systemName: "arrow.clockwise.circle")
                }
                .disabled(isLoading)
            }

            if actionableAssignments.isEmpty {
                Text("暂无待处理作业")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .redacted(reason: isLoading ? .placeholder : [])
            } else {
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(actionableAssignments, id: \.self) { assignment in
                            ChaoxingAssignmentOverviewRow(assignment: assignment, now: context.date)
                        }
                    }
                }
                .redacted(reason: isLoading ? .placeholder : [])
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func loadAssignments() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            let fetchedAssignments = try await AuthManager.shared.withAuthRetry(system: .chaoxing) {
                try await AuthManager.shared.chaoxingHelper.getAssignments()
            }
            MMKVHelper.ChaoxingAssignments.cache = Cached(cachedAt: .now, value: fetchedAssignments)
            WidgetTimelineRefreshHelper.reloadChaoxingAssignments()
        } catch {
            // [INFO] 暂时不处理错误
        }
    }
}

private struct ChaoxingAssignmentOverviewRow: View {
    let assignment: ChaoxingHelper.Assignment
    let now: Date

    private var deadlineStyle: RelativeDateStyle {
        assignment.deadline.map { RelativeDateStyle.assignment(deadline: $0, now: now) } ?? .secondary
    }

    var body: some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2)
                .fill(deadlineStyle.accentColor)
                .frame(width: 4)

            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(assignment.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(assignment.courseName)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 2)

                VStack(alignment: .trailing, spacing: 4) {
                    if let deadline = assignment.deadline {
                        RelativeDateBadge(
                            text: deadline.formatted(.relative(presentation: .named, unitsStyle: .abbreviated)),
                            style: deadlineStyle
                        )
                        .lineLimit(1)

                        Text(deadline, format: .dateTime.month().day().hour().minute())
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                    } else {
                        Text("无截止时间")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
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
