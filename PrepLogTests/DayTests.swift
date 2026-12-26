import Foundation
import Testing

@testable import PrepLog

@MainActor struct DayTests {
    /// 14 January 2027, 21:30 in Amsterdam. In Tokyo it's already the 15th.
    private let evening = Date(timeIntervalSince1970: 1_799_958_600)

    @Test func isTheCalendarDateWhereYouAre() throws {
        let amsterdam = try #require(TimeZone(identifier: "Europe/Amsterdam"))
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        #expect(Day(evening, in: amsterdam).number == 20_270_114)
        #expect(Day(evening, in: tokyo).number == 20_270_115)
    }

    @Test(arguments: [(20_270_114, Weekday.thursday), (20_270_117, .sunday), (20_270_118, .monday)])
    func knowsItsWeekday(number: Int, weekday: Weekday) {
        #expect(Day(number: number).weekday == weekday)
    }

    @Test(arguments: [(20_261_231, 1, 20_270_101), (20_280_228, 1, 20_280_229), (20_270_301, -1, 20_270_228)])
    func countsAcrossMonthsAndYears(start: Int, days: Int, end: Int) {
        #expect(Day(number: start).adding(days: days).number == end)
    }

    @Test func readsAsADate() {
        #expect(Day(number: 20_270_114).title == "Thursday 14 January")
    }
}
