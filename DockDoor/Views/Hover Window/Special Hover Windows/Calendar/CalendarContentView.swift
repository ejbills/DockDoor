
import SwiftUI

struct CalendarContentView: View {
    @ObservedObject var calendarInfo: DailyCalendarInfo

    var body: some View {
        let currentEventAuth = calendarInfo.eventAuthStatus
        let isLoadingCalendar = currentEventAuth == .notDetermined

        ScrollView(.vertical, showsIndicators: false) {
            if isLoadingCalendar {
                VStack {
                    CalendarSkeleton(isEmbedded: false, uniformCardRadius: false)
                }
                .frame(maxWidth: .infinity)
            } else if currentEventAuth == .denied || currentEventAuth == .restricted {
                VStack {
                    CalendarPermissionView(isEmbedded: false)
                }
                .frame(maxWidth: .infinity)
            } else if currentEventAuth == .authorized {
                VStack(alignment: .leading, spacing: CalendarLayout.sectionSpacing) {
                    if !calendarInfo.days.isEmpty {
                        ForEach(calendarInfo.days) { day in
                            Text(calendarInfo.range == .today ? String(localized: "Today") : DailyCalendarInfo.dayTitle(for: day.date))
                                .font(.title3)
                                .fontWeight(.semibold)

                            VStack(alignment: .leading, spacing: CalendarLayout.eventRowSpacing) {
                                ForEach(day.events) { event in
                                    CalendarEventRow(event: event, isEmbedded: false, range: calendarInfo.range)
                                }
                            }
                        }
                    } else {
                        CalendarEmptyState(isEmbedded: false, range: calendarInfo.range)
                    }
                }
                .frame(minHeight: 175, alignment: calendarInfo.days.isEmpty ? .center : .topLeading)
            }
        }
        .frame(width: calendarInfo.range == .upcoming ? CalendarLayout.upcomingWidth : nil)
        .frame(maxHeight: calendarInfo.range == .upcoming ? CalendarLayout.upcomingMaxHeight : nil)
        .fadeOnEdges(axis: .vertical, fadeLength: 6)
        .globalPadding(20)
    }
}
