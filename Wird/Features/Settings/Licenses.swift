import os
import SwiftUI

/// The licenses of the libraries and the font the app is built with, as each published it.
struct Licenses: View {
    private static let names = ["Adhan", "GRDB", "KFGQPC HAFS Uthmanic Script"]

    var body: some View {
        List {
            ForEach(Self.names, id: \.self) { name in
                Section {
                    Text(verbatim: Self.notice(of: name))
                        .font(.footnote)
                        .environment(\.layoutDirection, .leftToRight)
                } header: {
                    Text(verbatim: name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color(.secondaryLabel))
                }
            }
            .listRowBackground(Color(.secondarySystemBackground))
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color(.systemBackground))
        .navigationTitle("Licenses")
        .navigationBarTitleDisplayMode(.inline)
    }

    private static func notice(of name: String) -> String {
        guard let file = Bundle.main.url(forResource: name, withExtension: "txt"),
              let text = try? String(contentsOf: file, encoding: .utf8)
        else {
            Logger.app.fault("The license of \(name, privacy: .public) could not be read")
            return ""
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: "\n\n")
            .map { $0.replacing("\n", with: " ") }
            .joined(separator: "\n\n")
    }
}
