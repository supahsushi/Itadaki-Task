import Foundation

enum TaskRecurrence: String, CaseIterable, Identifiable {
    case none = "Never"
    case daily = "Daily"
    case weekdays = "Weekdays"
    case weekends = "Weekends"
    case weekly = "Weekly"
    case custom = "Custom"

    var id: String { rawValue }
}

extension TaskRecurrence: Codable {
    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        switch value {
        case "One time", "Never":
            self = .none
        case "Daily":
            self = .daily
        case "Weekdays":
            self = .weekdays
        case "Weekends":
            self = .weekends
        case "Weekly":
            self = .weekly
        case "Every 3 days", "Custom":
            self = .custom
        default:
            self = .none
        }
    }
}

/// The groups on the to-do board, in the order they're shown.
enum TodoSection: Int, CaseIterable, Identifiable {
    case overdue
    case today
    case upcoming
    case done

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .overdue: "Overdue"
        case .today: "Today"
        case .upcoming: "Upcoming"
        case .done: "Done"
        }
    }
}

/// Works out when an open to-do is due and how to describe it.
enum TodoSchedule {
    /// When an unfinished to-do is next due. A repeating to-do keeps the date it was
    /// created with, so its current occurrence is worked out from today.
    static func nextDue(
        dueDate: Date,
        recurrence: TaskRecurrence,
        now: Date,
        calendar: Calendar = .current
    ) -> Date {
        let today = calendar.startOfDay(for: now)
        let matches: (Int) -> Bool
        switch recurrence {
        case .none:
            return dueDate
        case .daily, .weekly, .custom:
            matches = { _ in true }
        case .weekdays:
            matches = { (2...6).contains($0) }
        case .weekends:
            matches = { $0 == 1 || $0 == 7 }
        }

        // Starts on its own date when that's still ahead.
        let firstDay = max(today, calendar.startOfDay(for: dueDate))
        let time = calendar.dateComponents([.hour, .minute], from: dueDate)
        for offset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: firstDay),
                  matches(calendar.component(.weekday, from: day)) else { continue }
            return calendar.date(bySettingHour: time.hour ?? 0, minute: time.minute ?? 0, second: 0, of: day) ?? day
        }
        return dueDate
    }

    /// Where an unfinished to-do belongs. Without a time it has until the end of its day.
    static func section(due: Date, hasTime: Bool, now: Date, calendar: Calendar = .current) -> TodoSection {
        if calendar.isDate(due, inSameDayAs: now) {
            return hasTime && due < now ? .overdue : .today
        }
        return due < now ? .overdue : .upcoming
    }

    /// "8:00 AM", "Yesterday", "Tomorrow", or "Dec 24". Nil for something due today with no time.
    /// The short form leaves the time off other days so it fits a phone-sized row.
    static func label(due: Date, hasTime: Bool, now: Date, short: Bool, calendar: Calendar = .current) -> String? {
        let time = hasTime ? due.formatted(date: .omitted, time: .shortened) : nil
        if calendar.isDate(due, inSameDayAs: now) { return time }

        let today = calendar.startOfDay(for: now)
        let days = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: due)).day ?? 0
        let day = switch days {
        case -1: "Yesterday"
        case 1: "Tomorrow"
        default: due.formatted(.dateTime.month(.abbreviated).day())
        }
        guard !short, let time else { return day }
        return "\(day), \(time)"
    }

    /// The next full hour, so a new to-do never starts out overdue.
    static func defaultDueDate(now: Date = .now, calendar: Calendar = .current) -> Date {
        calendar.nextDate(after: now, matching: DateComponents(minute: 0), matchingPolicy: .nextTime)
            ?? now.addingTimeInterval(60 * 60)
    }
}
