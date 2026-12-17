//
//  SSOLoginHelpView.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2026/12/17.
//

import MarkdownUI
import SwiftUI

struct SSOLoginHelpView: View {
    private let helpMarkdown = AssetUtil.loadMarkdownFile(named: "LoginHelp") ?? ""

    var body: some View {
        Form {
            Markdown(helpMarkdown)
        }
        .formStyle(.grouped)
        .navigationTitle("账号与密码说明")
        .inlineToolbarTitle()
    }
}
