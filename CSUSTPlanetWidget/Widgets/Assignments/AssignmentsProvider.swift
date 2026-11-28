//
//  AssignmentsProvider.swift
//  CSUSTPlanet
//
//  Created by Zachary Liu on 2026/3/27.
//

import CSUSTKit
import Foundation
import OSLog
import WidgetKit

struct AssignmentsProvider: TimelineProvider {
    private let timelineReloadInterval: TimeInterval = 3600

    func placeholder(in context: Context) -> AssignmentsEntry {
        .mockEntry()
    }

    func getSnapshot(in context: Context, completion: @escaping (AssignmentsEntry) -> Void) {
        if context.isPreview {
            completion(.mockEntry())
        } else if let cache = MMKVHelper.Assignments.cache {
            completion(.init(date: .now, data: cache.value, lastUpdated: cache.cachedAt))
        } else {
            completion(.init(date: .now, data: nil, lastUpdated: nil))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AssignmentsEntry>) -> Void) {
        Task {
            TrackHelper.shared.views(path: ["Widget", "TodoAssignmentsWidget", "Timeline"])

            if MMKVHelper.WidgetSettings.Assignments.isAutoRefresh {
                let networkRefreshInterval = TimeInterval(MMKVHelper.WidgetSettings.Assignments.refreshFrequency) * 3600
                let needsNetworkRefresh =
                    MMKVHelper.Assignments.cache.map { cache in
                        Date.now.timeIntervalSince(cache.cachedAt) >= networkRefreshInterval
                    } ?? true

                if needsNetworkRefresh {
                    await RefreshAssignmentsTimelineIntent.update()
                }
            }

            let cache = MMKVHelper.Assignments.cache
            let now = Date.now
            let entry = AssignmentsEntry(date: now, data: cache?.value, lastUpdated: cache?.cachedAt)
            completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(timelineReloadInterval))))
        }
    }
}
