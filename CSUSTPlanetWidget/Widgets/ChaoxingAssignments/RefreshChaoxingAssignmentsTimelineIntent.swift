//
//  RefreshChaoxingAssignmentsTimelineIntent.swift
//  CSUSTPlanetWidgetExtension
//
//  Created by Zachary Liu on 2026/11/29.
//

import AppIntents
import CSUSTKit
import Foundation

struct RefreshChaoxingAssignmentsTimelineIntent: AppIntent {
    static var title: LocalizedStringResource = "刷新学习通作业时间线"
    static var isDiscoverable: Bool = false

    func perform() async throws -> some IntentResult {
        TrackHelper.shared.event(category: "Widget", action: "Refresh", name: "ChaoxingAssignmentsWidget")
        await Self.update()
        return .result()
    }

    static func update() async {
        do {
            let mode: ConnectionMode = MMKVHelper.GlobalManager.isWebVPNModeEnabled ? .webVPN : .direct
            let session = CookieHelper.shared.session
            let chaoxingHelper = ChaoxingHelper(mode: mode, session: session)

            if await !chaoxingHelper.isLoggedIn() {
                let ssoHelper = SSOHelper(mode: mode, session: session)
                if await !ssoHelper.isLoggedIn() {
                    guard let username = KeychainUtil.ssoUsername, let password = KeychainUtil.ssoPassword else {
                        return
                    }
                    let loginForm = try await ssoHelper.getLoginForm()
                    try await ssoHelper.login(loginForm: loginForm, username: username, password: password, captcha: nil)
                }

                try await ssoHelper.loginToChaoxing()
                CookieHelper.shared.save()
            }

            let assignments = try await chaoxingHelper.getAssignments()
            MMKVHelper.ChaoxingAssignments.cache = Cached(cachedAt: .now, value: assignments)
        } catch {
            return
        }
    }
}
