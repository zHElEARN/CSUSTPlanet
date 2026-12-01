//
//  PhysicsExperimentLoginView.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2025/11/3.
//

import SwiftUI

struct PhysicsExperimentLoginView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel = PhysicsExperimentLoginViewModel()
    @Bindable var physicsExperimentManager = PhysicsExperimentManager.shared

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("用户名", text: $viewModel.username)
                        .textContentType(.username)
                        #if os(iOS)
                    .textInputAutocapitalization(.never)
                        #endif
                        .autocorrectionDisabled(true)

                    HStack {
                        Group {
                            if viewModel.isPasswordVisible {
                                TextField("密码", text: $viewModel.password)
                            } else {
                                SecureField("密码", text: $viewModel.password)
                                    .autocorrectionDisabled(true)
                            }
                        }
                        .textContentType(.password)

                        Button(action: { viewModel.isPasswordVisible.toggle() }) {
                            Image(systemName: viewModel.isPasswordVisible ? "eye.slash.fill" : "eye.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text("登录信息")
                } footer: {
                    Text("请连接校园网后登录。若不在校园网内，请在「我的 → 网络设置」中开启 WebVPN 模式并重启应用后再重试。")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("登录大物实验")
            .inlineToolbarTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: { dismiss() }) {
                        Text("关闭")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(asyncAction: {
                        await viewModel.login {
                            dismiss()
                        }
                    }) {
                        if physicsExperimentManager.isLoggingIn {
                            ProgressView()
                                .smallControlSizeOnMac()
                        } else {
                            Text("登录")
                        }
                    }
                    .disabled(viewModel.isLoginDisabled)
                }
            }
            .errorToast($viewModel.errorToast)
        }
    }
}
