import Foundation

/// What the panel draws for the weather.
public enum WeatherKind: String, Codable, CaseIterable, Sendable {
    case clear, rain, snow
}

/// One hour of the forecast.
public struct WeatherHour: Codable, Equatable, Sendable {
    public var time: Date
    public var kind: WeatherKind
    /// Air temperature in °C at the start of the hour, when the forecast gives one.
    public var temperature: Double?

    public init(time: Date, kind: WeatherKind, temperature: Double?) {
        self.time = time
        self.kind = kind
        self.temperature = temperature
    }
}

/// A saved forecast: the next hours for one place, kept so the app asks again only every few hours.
public struct WeatherForecast: Codable, Equatable, Sendable {
    public var latitude: Double
    public var longitude: Double
    public var fetchedAt: Date
    /// The server's Last-Modified, sent back as If-Modified-Since so an unchanged forecast costs nothing.
    public var lastModified: String?
    public var hours: [WeatherHour]

    public init(latitude: Double, longitude: Double, fetchedAt: Date, lastModified: String? = nil,
                hours: [WeatherHour]) {
        self.latitude = latitude
        self.longitude = longitude
        self.fetchedAt = fetchedAt
        self.lastModified = lastModified
        self.hours = hours
    }

    /// The hour `now` falls in: the last hour that has started, else the first one.
    public func hour(at now: Date) -> WeatherHour? {
        hours.last { $0.time <= now } ?? hours.first
    }

    /// True while the saved forecast is for this place, recent enough, and still covers `now`.
    public func isFresh(at now: Date, latitude: Double, longitude: Double,
                        maxAge: TimeInterval = MetNorway.refreshInterval) -> Bool {
        MetNorway.rounded(latitude) == MetNorway.rounded(self.latitude)
            && MetNorway.rounded(longitude) == MetNorway.rounded(self.longitude)
            && now.timeIntervalSince(fetchedAt) < maxAge
            && now >= fetchedAt.addingTimeInterval(-60)
            && (hours.last.map { $0.time.addingTimeInterval(3600) > now } ?? false)
    }
}

/// The free MET Norway Locationforecast API (no key; it asks for an identifying User-Agent,
/// at most 4 decimals in coordinates, and caching).
public enum MetNorway {
    public static let userAgent = "ani-plan/0.4 (+https://github.com/IanHwang0/ani-plan)"
    public static let attribution = "Weather data: MET Norway"
    /// Ask again at most this often; the saved forecast covers the hours in between.
    public static let refreshInterval: TimeInterval = 3 * 3600
    /// Colder than this (°C) and the pet wears a knit hat.
    public static let coldBelow = 5.0

    /// Coordinates go out with 2 decimals (about 1 km): enough for rain or snow, and kinder to
    /// privacy and to the server's cache than the exact spot.
    public static func rounded(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }

    public static func url(latitude: Double, longitude: Double) -> URL {
        var parts = URLComponents(string: "https://api.met.no/weatherapi/locationforecast/2.0/compact")!
        parts.queryItems = [
            URLQueryItem(name: "lat", value: String(format: "%.2f", rounded(latitude))),
            URLQueryItem(name: "lon", value: String(format: "%.2f", rounded(longitude))),
        ]
        return parts.url!
    }

    /// Rain, snow or neither, from a symbol code such as "lightrainshowers_day" or "heavysnow".
    /// Sleet counts as rain: it is wet. Thunder comes with rain or snow in its name.
    public static func kind(symbol: String) -> WeatherKind {
        let s = symbol.lowercased()
        if s.contains("snow") { return .snow }
        if s.contains("rain") || s.contains("sleet") || s.contains("drizzle") { return .rain }
        return .clear
    }

    private struct Response: Decodable {
        struct Properties: Decodable { let timeseries: [Entry] }
        struct Entry: Decodable {
            let time: String
            let data: Payload
        }
        struct Payload: Decodable {
            struct Instant: Decodable {
                struct Details: Decodable { let air_temperature: Double? }
                let details: Details?
            }
            struct Period: Decodable {
                struct Summary: Decodable { let symbol_code: String }
                let summary: Summary?
            }
            let instant: Instant?
            let next_1_hours: Period?
            let next_6_hours: Period?
        }
        let properties: Properties
    }

    /// The next `limit` hours of a compact forecast.
    public static func parse(_ data: Data, latitude: Double, longitude: Double, fetchedAt: Date,
                             lastModified: String? = nil, limit: Int = 24) throws -> WeatherForecast {
        let response = try JSONDecoder().decode(Response.self, from: data)
        let iso = ISO8601DateFormatter()
        let hours: [WeatherHour] = response.properties.timeseries.compactMap { entry in
            guard let time = iso.date(from: entry.time) else { return nil }
            let symbol = entry.data.next_1_hours?.summary?.symbol_code
                ?? entry.data.next_6_hours?.summary?.symbol_code
            guard let symbol else { return nil }
            return WeatherHour(time: time, kind: kind(symbol: symbol),
                               temperature: entry.data.instant?.details?.air_temperature)
        }
        // Keep from the hour before the fetch onward, so the current hour is always there.
        let start = fetchedAt.addingTimeInterval(-3600)
        let kept = Array(hours.filter { $0.time >= start }.prefix(limit))
        return WeatherForecast(latitude: rounded(latitude), longitude: rounded(longitude),
                               fetchedAt: fetchedAt, lastModified: lastModified,
                               hours: kept.isEmpty ? Array(hours.prefix(limit)) : kept)
    }
}

/// What the user chose to see.
public enum WeatherMode: String, CaseIterable, Sendable {
    /// The real weather where the user is.
    case auto
    case rain, snow
    case off
}

/// Which prop the pet wears: a holiday's first, else the weather's (umbrella in rain, knit hat
/// in snow or cold).
public enum PetDress {
    public static func prop(holiday: Holiday?, weather: WeatherKind?, temperature: Double?) -> PetProp? {
        if let prop = holiday?.prop { return prop }
        switch weather {
        case .rain: return .umbrella
        case .snow: return .knitHat
        case .clear, nil:
            if let t = temperature, t < MetNorway.coldBelow { return .knitHat }
            return nil
        }
    }
}
