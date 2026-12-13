import StreakCore
import SwiftUI

extension WeatherMode {
    var label: String {
        switch self {
        case .auto: "Live"
        case .rain: "Rain"
        case .snow: "Snow"
        case .off: "Off"
        }
    }
}

extension WeatherKind {
    var label: String {
        switch self {
        case .clear: "no rain or snow"
        case .rain: "rain"
        case .snow: "snow"
        }
    }
}

/// Where the weather comes from: a city typed in, or the Mac's location. Used by the first-run
/// tour and by the Appearance window.
struct WeatherPlaceField: View {
    @ObservedObject var weather: WeatherController
    var large = false
    @State private var city = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: large ? .center : .leading, spacing: large ? 12 : 8) {
            HStack(spacing: 8) {
                HStack(spacing: 7) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Hum.ink3)
                    TextField("City, like Seoul or Lisbon", text: $city)
                        .textFieldStyle(.plain)
                        .focused($focused)
                        .onSubmit(find)
                }
                .font(.system(size: large ? 15 : 12.5))
                .padding(.horizontal, large ? 14 : 10)
                .frame(height: large ? 44 : 30)
                .stock(large ? 14 : 10)
                Button(action: find) {
                    Text("Find")
                        .font(.system(size: large ? 14 : 12, weight: .semibold))
                        .foregroundStyle(Hum.ink)
                        .padding(.horizontal, large ? 16 : 12)
                        .frame(height: large ? 44 : 30)
                        .stock(large ? 14 : 10)
                }
                .buttonStyle(PressDown())
                .disabled(city.trimmingCharacters(in: .whitespaces).isEmpty || weather.busy)
            }
            Button { weather.useCurrentLocation() } label: {
                Label("Use my location", systemImage: "location")
                    .font(.system(size: large ? 13.5 : 12, weight: .medium))
                    .foregroundStyle(Hum.ink2)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Asks macOS for this Mac's rough location, once. Nothing is kept but the rounded spot.")
            if let place = weather.place {
                HStack(spacing: 6) {
                    Image(systemName: "mappin.and.ellipse")
                    Text(place.name).fontWeight(.medium)
                    if let reading { Text(reading).foregroundStyle(Hum.ink3) }
                }
                .font(.system(size: large ? 13.5 : 12))
                .foregroundStyle(Hum.ink2)
                .accessibilityElement(children: .combine)
            }
            if let status = weather.status {
                Text(status)
                    .font(.system(size: large ? 12.5 : 11.5))
                    .foregroundStyle(Hum.ink3)
                    .multilineTextAlignment(large ? .center : .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// "now rain, 3°C" (or °F where the Mac uses it).
    private var reading: String? {
        guard weather.mode == .auto, let kind = weather.kind else { return nil }
        var text = "now \(kind.label)"
        if let t = weather.temperature {
            text += ", " + Measurement(value: t, unit: UnitTemperature.celsius)
                .formatted(.measurement(width: .narrow, usage: .weather, numberFormatStyle: .number.precision(.fractionLength(0))))
        }
        return text
    }

    private func find() {
        let text = city
        Task {
            await weather.setCity(text)
            if weather.status == nil { city = "" }
        }
    }
}

/// The Appearance window's weather part: live, rain, snow or off, the place, and where the data comes from.
struct WeatherSection: View {
    @ObservedObject var weather: WeatherController

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Weather")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Hum.ink)
            HStack(alignment: .top, spacing: 28) {
                VStack(alignment: .leading, spacing: 8) {
                    PillToggle(options: WeatherMode.allCases, label: \.label, selection: $weather.mode)
                        .accessibilityLabel("Weather on the planner")
                    Text(explanation)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Hum.ink3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(width: 360, alignment: .leading)
                if weather.mode == .auto {
                    VStack(alignment: .leading, spacing: 8) {
                        WeatherPlaceField(weather: weather)
                        HStack(spacing: 4) {
                            Text("Weather data from")
                            Link("MET Norway", destination: URL(string: "https://api.met.no/")!)
                            Text("under")
                            Link("CC BY 4.0", destination: MetNorway.license)
                        }
                        .accessibilityElement(children: .contain)
                        .accessibilityLabel(MetNorway.attribution + ", under CC BY 4.0")
                        .font(.system(size: 11))
                        .foregroundStyle(Hum.ink3)
                    }
                    .frame(width: 418, alignment: .leading)
                }
            }
        }
    }

    private var explanation: String {
        switch weather.mode {
        case .auto:
            "Rain and snow follow the weather where you are, anywhere in the world. Every few hours ani-plan sends a rounded location (about 1 km) to MET Norway's free forecast; a typed city is looked up with Apple Maps."
        case .rain, .snow:
            "Always \(weather.mode.label.lowercased()), whatever it's doing outside. Nothing is sent anywhere."
        case .off:
            "No weather on the planner. Nothing is sent anywhere."
        }
    }
}
