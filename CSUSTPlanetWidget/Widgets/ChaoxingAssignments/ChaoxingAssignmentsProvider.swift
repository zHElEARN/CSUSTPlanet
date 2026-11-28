//
//  ChaoxingAssignmentsProvider.swift
//  CSUSTPlanet
//
//  Created by Zachary Liu on 2026/11/29.
//

import Foundation
import WidgetKit

struct ChaoxingAssignmentsProvider: TimelineProvider {
    private let timelineReloadInterval: TimeInterval = 3600

    func placeholder(in context: Context) -> ChaoxingAssignmentsEntry {
        .mockEntry()
    }

    func getSnapshot(in context: Context, completion: @escaping (ChaoxingAssignmentsEntry) -> Void) {
        if context.isPreview {
            completion(.mockEntry())
        } else if let cache = MMKVHelper.ChaoxingAssignments.cache {
            completion(.init(date: .now, data: cache.value, lastUpdated: cache.cachedAt))
        } else {
            completion(.init(date: .now, data: nil, lastUpdated: nil))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ChaoxingAssignmentsEntry>) -> Void) {
        Task {
            TrackHelper.shared.views(path: ["Widget", "ChaoxingAssignmentsWidget", "Timeline"])

            if MMKVHelper.WidgetSettings.ChaoxingAssignments.isAutoRefresh {
                let networkRefreshInterval = TimeInterval(MMKVHelper.WidgetSettings.ChaoxingAssignments.refreshFrequency) * 3600
                let needsNetworkRefresh =
                    MMKVHelper.ChaoxingAssignments.cache.map { cache in
                        Date.now.timeIntervalSince(cache.cachedAt) >= networkRefreshInterval
                    } ?? true

                if needsNetworkRefresh {
                    await RefreshChaoxingAssignmentsTimelineIntent.update()
                }
            }

            let cache = MMKVHelper.ChaoxingAssignments.cache
            let now = Date.now
            let entry = ChaoxingAssignmentsEntry(date: now, data: cache?.value, lastUpdated: cache?.cachedAt)
            completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(timelineReloadInterval))))
        }
    }
}
