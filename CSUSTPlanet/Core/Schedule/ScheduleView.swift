//
//  ScheduleView.swift
//  CSUSTPlanet
//
//  Created by Codex on 2026/9/3.
//

import SwiftUI

struct ScheduleView: View {
    @State private var events: [ScheduleEvent] = []
    @State private var selectedEventKinds = MMKVHelper.Schedule.selectedEventKinds
    @State private var showsEndedEvents = MMKVHelper.Schedule.showsEndedEvents
    @State private var referenceDate: Date = .now
    @State private var isInitialDataReady = false

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let filteredEvents = events.filter { event in
            guard selectedEventKinds.contains(event.kind) else {
                return false
            }

            return showsEndedEvents || !event.isEnded(at: referenceDate)
        }
        let timeline = ScheduleTimelineBuilder.makeData(events: filteredEvents, referenceDate: referenceDate)

        ScheduleContent(
            timeline: timeline,
            isInitialDataReady: isInitialDataReady,
            selectedEventKinds: $selectedEventKinds,
            showsEndedEvents: $showsEndedEvents
        )
        .onReceive(ScheduleEventStore.shared.eventsPublisher.receive(on: RunLoop.main)) { events in
            self.events = events
            isInitialDataReady = true
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await refreshReferenceDate()
        }
        .onChange(of: selectedEventKinds) { _, newValue in
            MMKVHelper.Schedule.selectedEventKinds = newValue
        }
        .onChange(of: showsEndedEvents) { _, newValue in
            MMKVHelper.Schedule.showsEndedEvents = newValue
        }
    }

    private func refreshReferenceDate() async {
        while !Task.isCancelled {
            let now = Date.now
            referenceDate = now

            guard
                let startOfMinute = ScheduleDateUtil.calendar.date(bySetting: .second, value: 0, of: now),
                let nextMinute = ScheduleDateUtil.calendar.date(byAdding: .minute, value: 1, to: startOfMinute)
            else {
                return
            }

            let delay = max(nextMinute.timeIntervalSince(now), 0.1)

            do {
                try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            } catch {
                return
            }
        }
    }
}

extension MMKVHelper {
    enum Schedule {
        @MMKVStorage(key: "Schedule.showsEndedEvents", defaultValue: true)
        static var showsEndedEvents: Bool

        @MMKVStorage(key: "Schedule.hiddenEventKinds", defaultValue: [])
        static var hiddenEventKindIDs: [String]

        static var selectedEventKinds: Set<ScheduleEventKind> {
            get {
                let hiddenKinds = Set(hiddenEventKindIDs.compactMap(ScheduleEventKind.init(rawValue:)))
                return Set(ScheduleEventKind.allCases).subtracting(hiddenKinds)
            }
            set {
                hiddenEventKindIDs = Set(ScheduleEventKind.allCases)
                    .subtracting(newValue)
                    .map(\.rawValue)
            }
        }
    }
}
