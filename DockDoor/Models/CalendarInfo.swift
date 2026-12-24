import Defaults
import EventKit
import Foundation

class DailyCalendarInfo: ObservableObject {
    struct Event: Identifiable {
        let id: String
        let title: String
        let startDate: Date
        let endDate: Date
        let isAllDay: Bool
        let location: String?
        let calendarColor: CGColor?
    }

    struct Day: Identifiable {
        let date: Date
        let events: [Event]
        var id: Date { date }
    }

    let range = Defaults[.calendarEventRange]
    private let eventStore = EKEventStore()

    @Published private(set) var days: [Day] = []
    @Published private(set) var eventAuthStatus: EKAuthorizationStatus = .notDetermined

    init() {
        eventAuthStatus = EKEventStore.authorizationStatus(for: .event)
        if range == .upcoming, eventAuthStatus == .authorized {
            fetchEvents()
        } else {
            requestAccessIfNeededAndFetch()
        }
    }

    private func requestAccessIfNeededAndFetch() {
        if eventAuthStatus == .notDetermined {
            eventStore.requestAccess(to: .event) { [weak self] granted, error in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.eventAuthStatus = EKEventStore.authorizationStatus(for: .event)
                    self.fetchDataBasedOnCurrentPermissions()
                }
            }
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.fetchDataBasedOnCurrentPermissions()
            }
        }
    }

    private func fetchDataBasedOnCurrentPermissions() {
        if eventAuthStatus == .authorized {
            fetchEvents()
        } else {
            if !days.isEmpty { days = [] }
        }
    }

    func reloadData() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            eventAuthStatus = EKEventStore.authorizationStatus(for: .event)
            fetchDataBasedOnCurrentPermissions()
        }
    }

    private func fetchEvents() {
        guard eventAuthStatus == .authorized else {
            if !days.isEmpty {
                DispatchQueue.main.async { [weak self] in self?.days = [] }
            }
            return
        }

        let filteredIdentifiers = Defaults[.filteredCalendarIdentifiers]
        let calendars = eventStore.calendars(for: .event).filter { cal in
            !filteredIdentifiers.contains(cal.calendarIdentifier)
        }

        let range = range
        let now = Date()
        let startOfDay = Calendar.current.startOfDay(for: now)
        guard let end = Calendar.current.date(byAdding: .day, value: range == .today ? 1 : 14, to: startOfDay) else {
            if !days.isEmpty {
                DispatchQueue.main.async { [weak self] in self?.days = [] }
            }
            return
        }

        let predicate = eventStore.predicateForEvents(withStart: range == .today ? startOfDay : now, end: end, calendars: calendars)
        let ekEvents = eventStore.events(matching: predicate)

        let publish = { [weak self] in
            let newEvents = ekEvents.map {
                Event(
                    id: "\($0.calendarItemIdentifier)-\($0.startDate.timeIntervalSince1970)",
                    title: $0.title,
                    startDate: $0.startDate,
                    endDate: $0.endDate,
                    isAllDay: $0.isAllDay,
                    location: $0.location,
                    calendarColor: $0.calendar.cgColor
                )
            }.sorted(by: { $0.startDate < $1.startDate })

            switch range {
            case .today:
                self?.days = newEvents.isEmpty ? [] : [Day(date: startOfDay, events: newEvents)]
            case .upcoming:
                self?.days = Self.upcomingDays(from: newEvents, now: now, calendar: .current)
            }
        }
        if Thread.isMainThread {
            publish()
        } else {
            DispatchQueue.main.async(execute: publish)
        }
    }

    static func upcomingDays(from events: [Event], now: Date, calendar: Calendar, limit: Int = 10) -> [Day] {
        let today = calendar.startOfDay(for: now)
        let upcoming = events
            .filter { $0.endDate > now }
            .map { (day: max(today, calendar.startOfDay(for: $0.startDate)), event: $0) }
            .sorted {
                ($0.day, $0.event.isAllDay ? 1 : 0, $0.event.startDate) < ($1.day, $1.event.isAllDay ? 1 : 0, $1.event.startDate)
            }
            .prefix(limit)

        return Dictionary(grouping: upcoming, by: \.day)
            .map { Day(date: $0.key, events: $0.value.map(\.event)) }
            .sorted { $0.date < $1.date }
    }

    static func dayTitle(for date: Date, abbreviated: Bool = false) -> String {
        let formatter = DateFormatter()
        formatter.formattingContext = .beginningOfSentence
        if Calendar.current.isDateInToday(date) || Calendar.current.isDateInTomorrow(date) {
            formatter.dateStyle = .medium
            formatter.doesRelativeDateFormatting = true
        } else {
            formatter.setLocalizedDateFormatFromTemplate(abbreviated ? "EEEMMMd" : "EEEEMMMMd")
        }
        return formatter.string(from: date)
    }
}
