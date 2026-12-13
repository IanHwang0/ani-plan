import AppKit
import CoreLocation
import MapKit
import StreakCore
import SwiftUI

/// The weather behind the list: the real weather where the user is (from MET Norway, asked at
/// most every three hours), or rain or snow picked by hand, or none.
@MainActor
final class WeatherController: NSObject, ObservableObject {
    struct Place: Equatable {
        var name: String
        var latitude: Double
        var longitude: Double
    }

    static let modeKey = "weatherMode"
    private static let nameKey = "weatherPlaceName"
    private static let latitudeKey = "weatherLatitude"
    private static let longitudeKey = "weatherLongitude"
    /// Set once the first-run tour has asked about the weather, so it does not ask again.
    static let askedKey = "weatherAsked"

    @Published var mode: WeatherMode {
        didSet {
            guard mode != oldValue else { return }
            if forcedMode == nil { UserDefaults.standard.set(mode.rawValue, forKey: Self.modeKey) }
            refreshIfNeeded()
        }
    }
    @Published private(set) var place: Place?
    @Published private(set) var forecast: WeatherForecast?
    /// Ticks every few minutes so the hour shown follows the clock.
    @Published private(set) var now = Date()
    /// A short line for the settings: looking up, or what went wrong.
    @Published private(set) var status: String?
    @Published private(set) var busy = false

    private let cacheURL: URL
    private let forcedMode: WeatherMode?
    private var timer: Timer?
    private var retryAfter: Date?
    private var location: CLLocationManager?

    /// `forcedMode` (from `--weather`) is for checking the effect and is not saved.
    init(stateDirectory: URL, forcedMode: WeatherMode? = nil) {
        cacheURL = stateDirectory.appendingPathComponent("weather-cache.json")
        self.forcedMode = forcedMode
        let defaults = UserDefaults.standard
        mode = forcedMode ?? WeatherMode(rawValue: defaults.string(forKey: Self.modeKey) ?? "") ?? .off
        if let name = defaults.string(forKey: Self.nameKey),
           defaults.object(forKey: Self.latitudeKey) != nil {
            place = Place(name: name, latitude: defaults.double(forKey: Self.latitudeKey),
                          longitude: defaults.double(forKey: Self.longitudeKey))
        }
        if let data = try? Data(contentsOf: cacheURL) {
            forecast = try? JSONDecoder().decode(WeatherForecast.self, from: data)
        }
        super.init()
    }

    /// What to draw now.
    var kind: WeatherKind? {
        switch mode {
        case .off: nil
        case .rain: .rain
        case .snow: .snow
        case .auto: currentHour?.kind
        }
    }

    /// °C for the hour, real weather only.
    var temperature: Double? { mode == .auto ? currentHour?.temperature : nil }

    private var currentHour: WeatherHour? {
        guard let forecast, let place,
              MetNorway.rounded(place.latitude) == forecast.latitude,
              MetNorway.rounded(place.longitude) == forecast.longitude,
              forecast.hours.last.map({ $0.time.addingTimeInterval(3600) > now }) ?? false
        else { return nil }
        return forecast.hour(at: now)
    }

    func start() {
        refreshIfNeeded()
        timer = Timer.scheduledTimer(withTimeInterval: 10 * 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.now = Date()
                self?.refreshIfNeeded()
            }
        }
    }

    /// Asks MET Norway only when the real weather is on, a place is set, and the saved forecast is
    /// old, for another place, or used up.
    func refreshIfNeeded() {
        guard mode == .auto, let place, !busy else { return }
        guard MetNorway.accepts(latitude: place.latitude, longitude: place.longitude) else {
            status = Self.notSupported
            return
        }
        if let retryAfter, retryAfter > Date() { return }
        if let forecast, forecast.isFresh(at: Date(), latitude: place.latitude, longitude: place.longitude) { return }
        Task { await fetch(place) }
    }

    private func fetch(_ place: Place) async {
        busy = true
        defer { busy = false }
        var request = URLRequest(url: MetNorway.url(latitude: place.latitude, longitude: place.longitude))
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 20
        request.setValue(MetNorway.userAgent, forHTTPHeaderField: "User-Agent")
        let samePlace = forecast.map {
            $0.latitude == MetNorway.rounded(place.latitude) && $0.longitude == MetNorway.rounded(place.longitude)
        } ?? false
        if samePlace, let since = forecast?.lastModified {
            request.setValue(since, forHTTPHeaderField: "If-Modified-Since")
        }
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let http = response as? HTTPURLResponse
            let expires = MetNorway.httpDate(http?.value(forHTTPHeaderField: "Expires"))
            switch MetNorway.outcome(status: http?.statusCode ?? 0) {
            case .forecast:
                let updated = try MetNorway.parse(data, latitude: place.latitude, longitude: place.longitude,
                                                  fetchedAt: Date(),
                                                  lastModified: http?.value(forHTTPHeaderField: "Last-Modified"),
                                                  expires: expires)
                save(updated)
                status = nil
            case .unchanged:
                if var same = forecast {
                    same.fetchedAt = Date()
                    same.expires = expires
                    save(same)
                }
                status = nil
            case .backOff:
                // Too many requests, or refused: wait well before asking again.
                retryAfter = Date().addingTimeInterval(6 * 3600)
                status = "The weather service asked ani-plan to wait. It will try again later."
            case .placeNotSupported:
                // Not asked again for this spot; picking another place clears this.
                retryAfter = .distantFuture
                status = Self.notSupported
            case .tryLater:
                retryAfter = Date().addingTimeInterval(30 * 60)
                status = "The weather isn't available right now."
            }
        } catch {
            retryAfter = Date().addingTimeInterval(15 * 60)
            status = "No weather right now (offline?)."
        }
        now = Date()
    }

    static let notSupported = "Weather isn't available for this place yet. Try a nearby city."

    private func save(_ updated: WeatherForecast) {
        forecast = updated
        if let data = try? JSONEncoder().encode(updated) {
            try? data.write(to: cacheURL, options: .atomic)
        }
    }

    private func setPlace(_ new: Place) {
        place = new
        let defaults = UserDefaults.standard
        defaults.set(new.name, forKey: Self.nameKey)
        defaults.set(new.latitude, forKey: Self.latitudeKey)
        defaults.set(new.longitude, forKey: Self.longitudeKey)
        retryAfter = nil
        if mode == .off, forcedMode == nil { mode = .auto }
        refreshIfNeeded()
    }

    /// Finds a city by name with Apple Maps, anywhere in the world, and uses the first match.
    /// Korean names are romanized and looked up in Korea (see `CityQuery`).
    func setCity(_ query: String) async {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let plan = CityQuery.plan(for: text)
        busy = true
        status = "Looking up \(text)…"
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = plan.text
        request.resultTypes = .address
        if plan.nearKorea {
            request.region = MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 36.3, longitude: 127.8),
                                                span: MKCoordinateSpan(latitudeDelta: 6, longitudeDelta: 6))
        }
        do {
            let response = try await MKLocalSearch(request: request).start()
            busy = false
            let item = response.mapItems.first { plan.country == nil || Self.countryCode($0) == plan.country }
            guard let item else {
                status = plan.country == nil
                    ? "Couldn't find \"\(text)\". Try the city and country."
                    : "Couldn't find \"\(text)\" in Korea. For a place abroad, type its English name, like Paris."
                return
            }
            let coordinate: CLLocationCoordinate2D
            if #available(macOS 26, *) {
                coordinate = item.location.coordinate
            } else {
                coordinate = item.placemark.coordinate
            }
            status = nil
            setPlace(Place(name: Self.placeName(item) ?? text, latitude: coordinate.latitude,
                           longitude: coordinate.longitude))
        } catch {
            busy = false
            status = (error as? MKError)?.code == .placemarkNotFound
                ? "Couldn't find \"\(text)\". Try the city and country."
                : "Couldn't look up \"\(text)\" (offline?)."
        }
    }

    private static func countryCode(_ item: MKMapItem) -> String? {
        if #available(macOS 26, *) {
            return item.addressRepresentations?.region?.identifier
        } else {
            return item.placemark.countryCode
        }
    }

    /// "Seoul, South Korea". Apple Maps sometimes gives an empty city (Jakarta, Sydney), so empty
    /// names fall through to the next one.
    private static func placeName(_ item: MKMapItem) -> String? {
        func nonEmpty(_ s: String?) -> String? {
            guard let s = s?.trimmingCharacters(in: .whitespaces), !s.isEmpty else { return nil }
            return s
        }
        if #available(macOS 26, *) {
            if let city = nonEmpty(item.addressRepresentations?.cityWithContext) { return city }
        } else {
            let p = item.placemark
            if let city = nonEmpty(p.locality) { return [city, p.country].compactMap(nonEmpty).joined(separator: ", ") }
        }
        return nonEmpty(item.name)
    }

    /// Asks macOS for the Mac's rough location (city-level accuracy is enough).
    func useCurrentLocation() {
        let manager = location ?? CLLocationManager()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyReduced
        location = manager
        status = "Finding your location…"
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            status = "Location is off for ani-plan. Turn it on in System Settings > Privacy & Security > Location Services, or type a city."
        default:
            manager.requestLocation()
        }
    }

    private func located(latitude: Double, longitude: Double) {
        status = nil
        setPlace(Place(name: "Current location", latitude: latitude, longitude: longitude))
    }

    private func locationFailed(_ message: String) {
        status = message
    }

    private func authorizationChanged(_ status: CLAuthorizationStatus) {
        guard let location, self.status == "Finding your location…" else { return }
        switch status {
        case .authorizedAlways, .authorized:
            location.requestLocation()
        case .denied, .restricted:
            locationFailed("Location is off for ani-plan. Turn it on in System Settings > Privacy & Security > Location Services, or type a city.")
        default:
            break
        }
    }

    func clearPlace() {
        place = nil
        forecast = nil
        try? FileManager.default.removeItem(at: cacheURL)
        let defaults = UserDefaults.standard
        for key in [Self.nameKey, Self.latitudeKey, Self.longitudeKey] { defaults.removeObject(forKey: key) }
        if mode == .auto { mode = .off }
    }
}

extension WeatherController: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        let (lat, lon) = (c.latitude, c.longitude)
        Task { @MainActor in self.located(latitude: lat, longitude: lon) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.locationFailed("Couldn't find your location. Type a city instead.") }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in self.authorizationChanged(status) }
    }
}

// MARK: - Drawing

/// Pixel rain or snow on the planner's 1.5pt art grid, behind the list. About 12 frames a second,
/// and none at all while the panel is hidden, covered, in Low Power Mode or with Reduce Motion on
/// (then it holds one still frame).
struct WeatherEffectView: View {
    var kind: WeatherKind
    var paused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    static let grid: CGFloat = 1.5

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12, paused: paused || reduceMotion || lowPower)) { context in
            Canvas(rendersAsynchronously: true) { ctx, size in
                let t = context.date.timeIntervalSinceReferenceDate
                switch kind {
                case .rain: Self.drawRain(&ctx, size: size, t: t)
                case .snow: Self.drawSnow(&ctx, size: size, t: t)
                case .clear: break
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }

    private static let rainColor = Hum.dynamic(light: 0x6F92B4, dark: 0x8DB2D6)
    private static let snowColor = Hum.dynamic(light: 0x9DB4CB, dark: 0xF1F5FA)

    private static func snap(_ v: CGFloat) -> CGFloat { (v / grid).rounded(.down) * grid }

    /// A fixed pseudo-random number in 0..<1 for particle `i`, so every frame agrees.
    private static func random(_ i: Int, _ salt: UInt64) -> Double {
        var x = UInt64(truncatingIfNeeded: i) &* 0x9E37_79B9_7F4A_7C15 &+ salt
        x = (x ^ (x >> 30)) &* 0xBF58_476D_1CE4_E5B9
        x = (x ^ (x >> 27)) &* 0x94D0_49BB_1331_11EB
        x ^= x >> 31
        return Double(x >> 11) / Double(1 << 53)
    }

    private static func drawRain(_ ctx: inout GraphicsContext, size: CGSize, t: TimeInterval) {
        let count = max(12, Int(size.width * size.height / 1700))
        let span = size.height + 24
        var near = Path()
        var far = Path()
        for i in 0..<count {
            let depth = random(i, 3) < 0.4
            let speed = (depth ? 120 : 190) + random(i, 2) * 70
            let y = (random(i, 1) * span + t * speed).truncatingRemainder(dividingBy: span) - 12
            // A slight lean: the drop drifts left as it falls.
            let x = (random(i, 4) * (size.width + 20) - y * 0.12).truncatingRemainder(dividingBy: size.width + 20)
            let length: CGFloat = depth ? grid * 2 : grid * 3
            let rect = CGRect(x: snap(x < 0 ? x + size.width + 20 : x), y: snap(y), width: grid, height: length)
            if depth { far.addRect(rect) } else { near.addRect(rect) }
        }
        ctx.fill(far, with: .color(rainColor.opacity(0.28)))
        ctx.fill(near, with: .color(rainColor.opacity(0.5)))
    }

    private static func drawSnow(_ ctx: inout GraphicsContext, size: CGSize, t: TimeInterval) {
        let count = max(10, Int(size.width * size.height / 2600))
        let span = size.height + 12
        var small = Path()
        var big = Path()
        for i in 0..<count {
            let large = random(i, 3) < 0.35
            let speed = (large ? 26 : 16) + random(i, 2) * 14
            let y = (random(i, 1) * span + t * speed).truncatingRemainder(dividingBy: span) - 6
            let sway = sin(t * (0.6 + random(i, 5) * 0.6) + random(i, 6) * 6.28) * 5
            let x = random(i, 4) * size.width + sway
            let side: CGFloat = large ? grid * 2 : grid
            let rect = CGRect(x: snap(x), y: snap(y), width: side, height: side)
            if large { big.addRect(rect) } else { small.addRect(rect) }
        }
        ctx.fill(small, with: .color(snowColor.opacity(0.7)))
        ctx.fill(big, with: .color(snowColor.opacity(0.9)))
    }
}
