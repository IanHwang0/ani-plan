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
    /// The server's Expires: the service asks not to be asked again for this place before then.
    public var expires: Date?
    public var hours: [WeatherHour]

    public init(latitude: Double, longitude: Double, fetchedAt: Date, lastModified: String? = nil,
                expires: Date? = nil, hours: [WeatherHour]) {
        self.latitude = latitude
        self.longitude = longitude
        self.fetchedAt = fetchedAt
        self.lastModified = lastModified
        self.expires = expires
        self.hours = hours
    }

    /// The hour `now` falls in: the last hour that has started, else the first one.
    public func hour(at now: Date) -> WeatherHour? {
        hours.last { $0.time <= now } ?? hours.first
    }

    /// True while the saved forecast is for this place, still covers `now`, and is recent enough:
    /// younger than `maxAge`, or before the server's Expires, whichever is later.
    public func isFresh(at now: Date, latitude: Double, longitude: Double,
                        maxAge: TimeInterval = MetNorway.refreshInterval) -> Bool {
        guard MetNorway.rounded(latitude) == MetNorway.rounded(self.latitude),
              MetNorway.rounded(longitude) == MetNorway.rounded(self.longitude),
              now >= fetchedAt.addingTimeInterval(-60),
              hours.last.map({ $0.time.addingTimeInterval(3600) > now }) ?? false
        else { return false }
        if let expires, now < expires { return true }
        return now.timeIntervalSince(fetchedAt) < maxAge
    }
}

/// The free MET Norway Locationforecast API: forecasts for any place on Earth, free for commercial
/// use under CC BY 4.0. No key; it asks for an identifying User-Agent, at most 4 decimals in
/// coordinates, no repeat before Expires, and outside the Nordic countries no repeat more often
/// than every 3 hours.
public enum MetNorway {
    public static let userAgent = "ani-plan/0.4 (+https://github.com/IanHwang0/ani-plan)"
    public static let attribution = "Weather data from MET Norway"
    public static let license = URL(string: "https://creativecommons.org/licenses/by/4.0/")!
    /// Ask again at most this often; the saved forecast covers the hours in between.
    public static let refreshInterval: TimeInterval = 3 * 3600
    /// Colder than this (°C) and the pet wears a knit hat.
    public static let coldBelow = 5.0

    /// Coordinates go out with 2 decimals (about 1 km): enough for rain or snow, and kinder to
    /// privacy and to the server's cache than the exact spot.
    public static func rounded(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }

    /// A spot the service can answer for: a real latitude and longitude.
    public static func accepts(latitude: Double, longitude: Double) -> Bool {
        latitude.isFinite && longitude.isFinite && (-90...90).contains(latitude) && (-180...180).contains(longitude)
    }

    /// What a reply means for the app.
    public enum Outcome: Equatable, Sendable {
        case forecast
        case unchanged
        /// Throttled (429) or refused (403): wait hours before asking again.
        case backOff
        /// The service does not answer for this spot (400, 404, 422).
        case placeNotSupported
        case tryLater
    }

    public static func outcome(status: Int) -> Outcome {
        switch status {
        case 200, 203: .forecast
        case 304: .unchanged
        case 403, 429: .backOff
        case 400, 404, 422: .placeNotSupported
        default: .tryLater
        }
    }

    /// An HTTP date such as "Sun, 13 Dec 2026 18:51:08 GMT".
    public static func httpDate(_ text: String?) -> Date? {
        guard let text else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "GMT")
        f.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return f.date(from: text)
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
                             lastModified: String? = nil, expires: Date? = nil,
                             limit: Int = 24) throws -> WeatherForecast {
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
                               fetchedAt: fetchedAt, lastModified: lastModified, expires: expires,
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

/// What the pet wears: a holiday's prop first, else the weather's (knit hat in snow or cold).
/// In rain it wears a yellow raincoat with the hood up instead (`coat`).
public enum PetDress {
    /// True in rain: the pet is drawn from its raincoat strips (`<action>-coat.png`).
    public static func coat(weather: WeatherKind?) -> Bool { weather == .rain }

    public static func prop(holiday: Holiday?, weather: WeatherKind?, temperature: Double?) -> PetProp? {
        if let prop = holiday?.prop { return prop }
        switch weather {
        case .rain: return nil
        case .snow: return .knitHat
        case .clear, nil:
            if let t = temperature, t < MetNorway.coldBelow { return .knitHat }
            return nil
        }
    }
}
