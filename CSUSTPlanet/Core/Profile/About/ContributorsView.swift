//
//  ContributorsView.swift
//  CSUSTPlanet
//
//  Created by Zhe_Learn on 2026/12/17.
//

import Kingfisher
import SwiftUI

struct ContributorsView: View {
    private static let contributors: [Contributor] = {
        guard let url = Bundle.main.url(forResource: "Contributors", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let items = try? JSONDecoder().decode([Contributor].self, from: data)
        else {
            return []
        }
        return items
    }()

    var body: some View {
        Form {
            Section("说明") {
                Text("感谢以下同学为云岭星球的设计、开发与维护做出的贡献。")
                    .foregroundStyle(.secondary)
            }

            Section("贡献者列表") {
                ForEach(Self.contributors) { contributor in
                    Link(destination: contributor.url) {
                        HStack(spacing: 12) {
                            ContributorAvatarView(contributor: contributor)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(contributor.title)
                                    .foregroundStyle(.primary)

                                Text(contributor.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "arrow.up.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 2)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("贡献者")
    }
}

private struct Contributor: Identifiable, Decodable {
    let url: URL
    let username: String
    let displayName: String?

    var id: String { username }

    var title: String {
        if let displayName, !displayName.isEmpty {
            return displayName
        }
        return username
    }

    var subtitle: String {
        "@\(username)"
    }

    var avatarURL: URL? {
        URL(string: "https://github.com/\(username).png?size=96")
    }

    var initial: String {
        title.first.map { String($0).uppercased() } ?? "?"
    }
}

private struct ContributorAvatarView: View {
    let contributor: Contributor

    var body: some View {
        Group {
            if let avatarURL = contributor.avatarURL {
                KFImage(avatarURL)
                    .placeholder {
                        initialView
                    }
                    .fade(duration: 0.2)
                    .resizable()
                    .scaledToFill()
            } else {
                initialView
            }
        }
        .frame(width: 40, height: 40)
        .clipShape(Circle())
    }

    private var initialView: some View {
        ZStack {
            Circle()
                .fill(Color.accentColor.opacity(0.15))
            Text(contributor.initial)
                .font(.headline)
                .foregroundStyle(Color.accentColor)
        }
    }
}
