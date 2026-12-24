@testable import DockDoor
import Foundation
import Testing

struct CalendarUpcomingDaysTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return calendar
    }()

    private func date(_ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: day, hour: hour, minute: minute))!
    }

    private func event(_ id: String, _ start: Date, _ end: Date, allDay: Bool = false) -> DailyCalendarInfo.Event {
        .init(id: id, title: id, startDate: start, endDate: end, isAllDay: allDay, location: nil, calendarColor: nil)
    }

    private func allDay(_ id: String, from first: Int, through last: Int) -> DailyCalendarInfo.Event {
        event(id, date(first), date(last, 23, 59), allDay: true)
    }

    private func upcoming(_ events: [DailyCalendarInfo.Event], now: Date) -> [(Date, [String])] {
        DailyCalendarInfo.upcomingDays(from: events, now: now, calendar: calendar).map { ($0.date, $0.events.map(\.id)) }
    }

    @Test func skipsEndedEventsAndKeepsTheOneInProgress() {
        let days = upcoming([
            event("later", date(4, 15), date(4, 16)),
            event("ended", date(4, 8), date(4, 9)),
            event("endingNow", date(4, 9), date(4, 10)),
            event("inProgress", date(4, 9, 30), date(4, 11)),
        ], now: date(4, 10))
        #expect(days.count == 1)
        #expect(days[0] == (date(4), ["inProgress", "later"]))
    }

    @Test func groupsByDayAcrossMidnightAndTheClockChange() {
        let days = upcoming([
            event("nextDay", date(9, 0, 15), date(9, 1)),
            event("sunday", date(8, 9), date(8, 10)),
            event("lateNight", date(7, 23, 30), date(8, 1)),
        ], now: date(7, 23))
        #expect(days.map(\.0) == [date(7), date(8), date(9)])
        #expect(days.map(\.1) == [["lateNight"], ["sunday"], ["nextDay"]])
    }

    @Test func multiDayEventsInProgressBelongToToday() {
        let days = upcoming([
            event("trip", date(2, 18), date(6, 9)),
            allDay("vacation", from: 1, through: 10),
            event("tomorrow", date(5, 9), date(5, 10)),
        ], now: date(4, 10))
        #expect(days.map(\.0) == [date(4), date(5)])
        #expect(days.map(\.1) == [["trip", "vacation"], ["tomorrow"]])
    }

    @Test func allDayEventsDoNotPushOutTimedEventsOfTheSameDay() {
        let holidays = (0 ..< 12).map { allDay("allDay\($0)", from: 4, through: 4) }
        let days = upcoming(holidays + [event("evening", date(4, 20), date(4, 21))], now: date(4, 10))
        #expect(days.count == 1)
        #expect(days[0].1.count == 10)
        #expect(days[0].1.first == "evening")
    }

    @Test func keepsTheSoonestTen() {
        let events = (0 ..< 13).map { event("\($0)", date(4 + $0, 9), date(4 + $0, 10)) }
        let days = upcoming(events.reversed(), now: date(4, 8))
        #expect(days.flatMap(\.1) == (0 ..< 10).map(String.init))
    }

    @Test func isEmptyWhenEverythingHasEnded() {
        #expect(upcoming([event("ended", date(4, 8), date(4, 9))], now: date(4, 10)).isEmpty)
    }
}
