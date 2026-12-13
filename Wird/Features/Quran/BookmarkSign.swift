import SwiftUI

/// An āyah kept with a bookmark, beside its ⋯.
struct BookmarkSign: View {
    var body: some View {
        Image(systemName: "bookmark.fill")
            .font(.footnote)
            .foregroundStyle(.readingTextSmall)
            .accessibilityLabel("Bookmarked")
    }
}
