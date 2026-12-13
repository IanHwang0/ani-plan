import Foundation
import Testing
@testable import StreakCore

/// A trimmed compact forecast in the shape api.met.no returns.
private let compact = """
{"type":"Feature","geometry":{"type":"Point","coordinates":[126.98,37.57,38]},
 "properties":{"meta":{"updated_at":"2026-12-14T09:30:00Z","units":{"air_temperature":"celsius"}},
  "timeseries":[
   {"time":"2026-12-14T08:00:00Z","data":{"instant":{"details":{"air_temperature":3.1}},
     "next_1_hours":{"summary":{"symbol_code":"cloudy"}}}},
   {"time":"2026-12-14T09:00:00Z","data":{"instant":{"details":{"air_temperature":2.4}},
     "next_1_hours":{"summary":{"symbol_code":"lightrainshowers_day"}}}},
   {"time":"2026-12-14T10:00:00Z","data":{"instant":{"details":{"air_temperature":0.2}},
     "next_1_hours":{"summary":{"symbol_code":"heavysnow"}}}},
   {"time":"2026-12-14T11:00:00Z","data":{"instant":{"details":{"air_temperature":-1.0}},
     "next_6_hours":{"summary":{"symbol_code":"fair_day"}}}},
   {"time":"2026-12-14T12:00:00Z","data":{"instant":{"details":{"air_temperature":-1.5}}}}
  ]}}
"""

private func at(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

@Suite struct WeatherTests {
    @Test func symbolCodesMapToRainSnowOrClear() {
        #expect(MetNorway.kind(symbol: "lightrain") == .rain)
        #expect(MetNorway.kind(symbol: "rainshowers_night") == .rain)
        #expect(MetNorway.kind(symbol: "heavysleetshowersandthunder_day") == .rain)
        #expect(MetNorway.kind(symbol: "lightsnowshowers_polartwilight") == .snow)
        #expect(MetNorway.kind(symbol: "snowandthunder") == .snow)
        #expect(MetNorway.kind(symbol: "clearsky_day") == .clear)
        #expect(MetNorway.kind(symbol: "fog") == .clear)
        #expect(MetNorway.kind(symbol: "partlycloudy_night") == .clear)
    }

    @Test func parsesHoursAndPicksTheCurrentOne() throws {
        let f = try MetNorway.parse(Data(compact.utf8), latitude: 37.5665, longitude: 126.978,
                                    fetchedAt: at("2026-12-14T09:40:00Z"), lastModified: "Mon, 14 Dec 2026 09:30:00 GMT")
        // 08:00 is dropped (more than an hour before the fetch); 12:00 has no symbol.
        #expect(f.hours.map(\.kind) == [.rain, .snow, .clear])
        #expect(f.latitude == 37.57 && f.longitude == 126.98)
        #expect(f.lastModified == "Mon, 14 Dec 2026 09:30:00 GMT")
        #expect(f.hour(at: at("2026-12-14T09:59:00Z"))?.kind == .rain)
        #expect(f.hour(at: at("2026-12-14T10:05:00Z"))?.kind == .snow)
        #expect(f.hour(at: at("2026-12-14T10:05:00Z"))?.temperature == 0.2)
        // Before the first kept hour, the first one stands in.
        #expect(f.hour(at: at("2026-12-14T07:00:00Z"))?.kind == .rain)
    }

    @Test func savedForecastIsReusedForThreeHoursAtTheSamePlace() throws {
        let f = try MetNorway.parse(Data(compact.utf8), latitude: 37.5665, longitude: 126.978,
                                    fetchedAt: at("2026-12-14T09:40:00Z"))
        #expect(f.isFresh(at: at("2026-12-14T10:30:00Z"), latitude: 37.5701, longitude: 126.9751))
        // A different place, a stale fetch, or a forecast that has run out all ask again.
        #expect(!f.isFresh(at: at("2026-12-14T10:30:00Z"), latitude: 35.18, longitude: 129.08))
        #expect(!f.isFresh(at: at("2026-12-14T12:41:00Z"), latitude: 37.57, longitude: 126.98))
        let short = WeatherForecast(latitude: 37.57, longitude: 126.98, fetchedAt: at("2026-12-14T09:40:00Z"),
                                    hours: [WeatherHour(time: at("2026-12-14T09:00:00Z"), kind: .rain, temperature: 4)])
        #expect(!short.isFresh(at: at("2026-12-14T10:10:00Z"), latitude: 37.57, longitude: 126.98))
    }

    @Test func requestSendsTwoDecimalsOnly() {
        let url = MetNorway.url(latitude: 37.566535, longitude: 126.9779692)
        #expect(url.absoluteString == "https://api.met.no/weatherapi/locationforecast/2.0/compact?lat=37.57&lon=126.98")
        #expect(MetNorway.userAgent.hasPrefix("ani-plan/"))
    }

    @Test func savedForecastRoundTrips() throws {
        let f = try MetNorway.parse(Data(compact.utf8), latitude: 37.57, longitude: 126.98,
                                    fetchedAt: at("2026-12-14T09:40:00Z"))
        let data = try JSONEncoder().encode(f)
        #expect(try JSONDecoder().decode(WeatherForecast.self, from: data) == f)
    }

    @Test func holidayPropComesFirstThenWeatherThenCold() {
        let christmas = Holidays.holiday(on: Day(year: 2026, month: 12, day: 25))
        #expect(PetDress.prop(holiday: christmas, weather: .rain, temperature: 2) == .santaHat)
        #expect(PetDress.prop(holiday: nil, weather: .rain, temperature: 2) == .umbrella)
        #expect(PetDress.prop(holiday: nil, weather: .snow, temperature: nil) == .knitHat)
        #expect(PetDress.prop(holiday: nil, weather: .clear, temperature: 1) == .knitHat)
        #expect(PetDress.prop(holiday: nil, weather: .clear, temperature: 12) == nil)
        #expect(PetDress.prop(holiday: nil, weather: nil, temperature: nil) == nil)
    }
}
