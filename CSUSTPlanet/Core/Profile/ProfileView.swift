//
//  ProfileView.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2025/7/8.
//

import ActivityKit
import Kingfisher
import SwiftUI

struct ProfileView: View {
    @Bindable var authManager = AuthManager.shared
    @Bindable var globalManager = GlobalManager.shared

    @State var isLoginSheetPresented = false
    @State var isLogoutAlertPresented = false
    @State private var successToast: ToastState = .successTitle

    var body: some View {
        Form {
            Section {
                if let ssoProfile = authManager.ssoProfile {
                    NavigationLink(value: AppRoutes.profileDetail.entry()) {
                        HStack {
                            if let avatarUrl = URL(string: ssoProfile.avatar) {
                                let resource = KF.ImageResource(
                                    downloadURL: avatarUrl,
                                    cacheKey: avatarUrl.absoluteString.components(separatedBy: "?").first ?? ssoProfile.avatar
                                )
                                KFImage(source: .network(resource))
                                    .placeholder {
                                        ProgressView().smallControlSizeOnMac()
                                    }
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 40, height: 40)
                                    .clipShape(Circle())
                                VStack(alignment: .leading) {
                                    Text("\(ssoProfile.userName) \(ssoProfile.userAccount)")
                                        .font(.headline)
                                    Text(ssoProfile.deptName)
                                        .font(.caption)
                                }
                            } else {
                                ProgressView().smallControlSizeOnMac()
                            }
                        }
                    }

                    Button(action: { isLogoutAlertPresented = true }) {
                        Label("退出登录", systemImage: "arrow.right.circle").foregroundColor(.red)
                    }
                    .disabled(authManager.isSSOLoggingOut)
                } else if authManager.isSSOLoggingIn {
                    HStack {
                        ProgressView().smallControlSizeOnMac()
                        Text("正在登录统一身份认证...")
                    }
                } else {
                    Button(action: { isLoginSheetPresented = true }) {
                        Label("登录统一认证账号", systemImage: "person.crop.circle.badge.plus")
                    }
                }
            } header: {
                Text("账号管理")
            }

            Section {
                Picker("外观主题", selection: $globalManager.appearance) {
                    Text("浅色模式").tag("light")
                    Text("深色模式").tag("dark")
                    Text("跟随系统").tag("system")
                }

                NavigationLink(value: AppRoutes.networkSettings.entry()) {
                    Label("网络设置", systemImage: "network")
                }

                #if os(iOS)
                NavigationLink(value: AppRoutes.backgroundTaskSettings.entry()) {
                    Label("后台任务设置", systemImage: "gearshape.2")
                }
                #endif

                NavigationLink(value: AppRoutes.notificationSettings.entry()) {
                    Label("通知设置", systemImage: "bell.badge")
                }

                NavigationLink(value: AppRoutes.widgetSettings.entry()) {
                    Label("小组件设置", systemImage: "widget.small")
                }

                #if DEBUG
                NavigationLink(destination: DebugToolsView()) {
                    Label("调试工具", systemImage: "ladybug")
                }
                #endif
            } header: {
                Text("设置")
            }

            Section {
                NavigationLink(value: AppRoutes.about.entry()) {
                    Text("关于 云岭星球")
                }

                Button(asyncAction: checkForUpdates) {
                    HStack {
                        Text("检查更新")
                            .foregroundColor(.primary)
                        Spacer()
                        if globalManager.isCheckingAppVersion {
                            ProgressView().smallControlSizeOnMac()
                        } else if let latestVersion = globalManager.latestAppVersion {
                            Text("新版本 \(latestVersion.versionName)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        } else if let currentVersion = AppVersionUtil.currentVersionName {
                            Text(currentVersion)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    .contentShape(.rect)
                }
                #if os(macOS)
                .buttonStyle(.plain)
                #endif
                .disabled(globalManager.isCheckingAppVersion)

                Link(destination: URL(string: "https://apps.apple.com/cn/app/id6748840801?action=write-review")!) {
                    Text("去 App Store 评分")
                        .foregroundColor(.primary)
                }

                Link(destination: URL(string: "https://testflight.apple.com/join/xMbzN8aU")!) {
                    Text("加入 TestFlight")
                        .foregroundColor(EnvironmentUtil.environment == .testFlight ? .secondary : .primary)
                }
                .disabled(EnvironmentUtil.environment == .testFlight)

                NavigationLink(value: AppRoutes.feedback.entry()) {
                    Text("意见反馈")
                }

                NavigationLink(value: AppRoutes.userAgreement.entry()) {
                    Text("云岭星球 用户协议")
                }
            } header: {
                Text("帮助与支持")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("我的")
        .sheet(isPresented: $isLoginSheetPresented) {
            SSOLoginView()
        }
        .alert("退出登录", isPresented: $isLogoutAlertPresented) {
            Button("取消", role: .cancel) {}
            Button("退出", role: .destructive, action: { AuthManager.shared.ssoLogout() })
        } message: {
            Text("确定要退出登录吗？")
        }
        .successToast($successToast)
    }

    private func checkForUpdates() async {
        if await globalManager.checkAppVersion(isManual: true) == false {
            let versionText = AppVersionUtil.currentVersionName.map { "当前版本 \($0)" } ?? "当前已是最新版本"
            successToast.show(title: "已是最新版本", message: versionText)
        }
    }
}
