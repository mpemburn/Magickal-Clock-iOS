import MarkdownUI
import SwiftUI

enum GuideLoader {
    static func loadMarkdown(named fileName: String = "Guide") -> String {
        guard let url = Bundle.main.url(forResource: fileName, withExtension: "md"),
              let content = try? String(contentsOf: url, encoding: .utf8) else {
            return "Guide could not be loaded."
        }
        return content
    }
}

struct GuideView: View {
    private let markdownText = GuideLoader.loadMarkdown()

    var body: some View {
        NavigationStack {
            ScrollView {
                Markdown(markdownText)
                    .markdownTheme(.gitHub)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
        }
    }
}
