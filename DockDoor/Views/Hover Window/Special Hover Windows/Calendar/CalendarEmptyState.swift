
import SwiftUI

struct CalendarEmptyState: View {
    let isEmbedded: Bool
    let range: CalendarEventRange

    var body: some View {
        if isEmbedded {
            embeddedEmptyState()
        } else {
            fullEmptyState()
        }
    }

    @ViewBuilder
    private func embeddedEmptyState() -> some View {
        VStack(spacing: 6) {
            Image(systemName: "calendar.badge.checkmark")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text(range == .today ? "No events today" : "No upcoming events")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    @ViewBuilder
    private func fullEmptyState() -> some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar.badge.checkmark")
                .font(.largeTitle)
                .fontWeight(.light)
                .imageScale(.medium)

            Text(range == .today ? "No events scheduled for today!" : "No upcoming events")
                .font(.headline)

            if range == .today {
                Text("Enjoy your free day or add some events to your calendar.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .shadow(radius: 2)
    }
}
