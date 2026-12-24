import Defaults
import SwiftUI

struct CalendarEmbeddedView: View {
    @ObservedObject var calendarInfo: DailyCalendarInfo
    let uniformCardRadius: Bool
    let idealWidth: CGFloat?
    let backgroundAppearance: BackgroundAppearance

    @Environment(\.openURL) private var openURL

    var body: some View {
        let currentEventAuth = calendarInfo.eventAuthStatus
        let isLoadingCalendar = currentEventAuth == .notDetermined
        let cardRadius = CardRadius.Resolved.current().card
        let events = calendarInfo.days.flatMap(\.events)

        VStack(alignment: .leading, spacing: 8) {
            if isLoadingCalendar {
                CalendarSkeleton(isEmbedded: true, uniformCardRadius: uniformCardRadius)
            } else if currentEventAuth == .denied || currentEventAuth == .restricted {
                CalendarPermissionView(isEmbedded: true)
            } else if currentEventAuth == .authorized {
                if !events.isEmpty {
                    VStack(alignment: .leading, spacing: CalendarLayout.embeddedEventRowSpacing) {
                        Text(calendarInfo.range.localizedName)
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)

                        VStack(alignment: .leading, spacing: CalendarLayout.embeddedEventRowSpacing) {
                            ForEach(events.prefix(3)) { event in
                                CalendarEventRow(event: event, isEmbedded: true, range: calendarInfo.range)
                            }

                            if events.count > 3 {
                                Text("+\(events.count - 3) more")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                    .padding(.leading, 8)
                            }
                        }
                    }
                } else {
                    CalendarEmptyState(isEmbedded: true, range: calendarInfo.range)
                }
            }
        }
        .padding(CardRadius.widgetContentPadding(12, cardRadius: cardRadius))
        .frame(minWidth: idealWidth ?? 200, alignment: .center)
        .dockStyle(backgroundAppearance: backgroundAppearance, cornerRadius: cardRadius, outerPadding: 0)
    }
}
