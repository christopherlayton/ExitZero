import SwiftUI

/// The Campfire (spaced-repetition review). The scheduler is ported (`Models/Review.swift`);
/// the screen arrives in Step 12.
struct CampfireView: View {
    var body: some View {
        ZStack {
            SkyView(animated: false)
            ContentUnavailableView {
                Label("The fire isn't lit yet", systemImage: "flame")
            } description: {
                Text("Quick review cards for the skills you've cleared will gather here: fill in the command, "
                     + "concept questions, and \u{201C}which tool?\u{201D} (grep, sed, awk, cut, sort, find, xargs, tr).")
            }
            .padding(30)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
            .frame(maxWidth: 560)
        }
        .navigationTitle("Campfire")
    }
}
