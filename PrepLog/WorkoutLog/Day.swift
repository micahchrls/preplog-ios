import Foundation

nonisolated enum Weekday: Int, CaseIterable, Comparable {
    case monday = 1
    case tuesday, wednesday, thursday, friday, saturday, sunday

    var name: String {
        switch self {
        case .monday: "Monday"
        case .tuesday: "Tuesday"
        case .wednesday: "Wednesday"
        case .thursday: "Thursday"
        case .friday: "Friday"
        case .saturday: "Saturday"
        case .sunday: "Sunday"
        }
    }

    static func < (a: Weekday, b: Weekday) -> Bool { a.rawValue < b.rawValue }
}

/// A calendar date such as 20270114, not a moment in time, so travelling never moves it.
nonisolated struct Day: Hashable, Comparable {
    let number: Int

    /// Always Gregorian, whatever calendar the iPhone shows. The time zone only matters when a moment becomes a day.
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    init(number: Int) {
        self.number = number
    }

    init(_ date: Date, in timeZone: TimeZone) {
        var calendar = Self.calendar
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        number = (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
    }

    var weekday: Weekday {
        // Calendar counts from Sunday = 1. This app counts from Monday = 1.
        let fromSunday = Self.calendar.component(.weekday, from: noon)
        return Weekday(rawValue: (fromSunday + 5) % 7 + 1) ?? .monday
    }

    /// "Thursday 14 January". The app is in English only, so this doesn't follow the region.
    var title: String {
        let month = Self.calendar.component(.month, from: noon)
        return "\(weekday.name) \(number % 100) \(Self.months[month - 1])"
    }

    func adding(days: Int) -> Day {
        Day(noon.addingTimeInterval(Double(days) * 86_400), in: .gmt)
    }

    static func < (a: Day, b: Day) -> Bool { a.number < b.number }

    private var noon: Date {
        let parts = DateComponents(year: number / 10_000, month: number / 100 % 100, day: number % 100, hour: 12)
        return Self.calendar.date(from: parts) ?? .distantPast
    }

    private static let months = [
        "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November",
        "December",
    ]
}
