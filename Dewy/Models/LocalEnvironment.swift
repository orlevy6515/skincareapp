import Foundation
import CoreLocation
import Observation

enum PollutionLevel: Int, Comparable, Codable {
    case low, moderate, high

    var title: String {
        switch self {
        case .low: "נמוך"
        case .moderate: "בינוני"
        case .high: "גבוה"
        }
    }

    static func < (a: PollutionLevel, b: PollutionLevel) -> Bool { a.rawValue < b.rawValue }

    /// European AQI bands: up to 40 good/fair, 40–60 moderate, above 60 poor. PM2.5 above 25 µg/m³ counts as high.
    static func from(aqi: Double?, pm25: Double?) -> PollutionLevel {
        if (aqi ?? 0) > 60 || (pm25 ?? 0) > 25 { return .high }
        if (aqi ?? 0) >= 40 || (pm25 ?? 0) > 15 { return .moderate }
        return .low
    }
}

/// Weather and air quality where the person lives, measured today.
struct LocalEnvironment: Equatable, Codable {
    let city: String
    let uvMax: Double
    let humidity: Int
    let temperature: Double
    let pm25: Double?
    let aqi: Int?
    let pollution: PollutionLevel
}

/// Climate as the recommender sees it: live data when the person shared their location, otherwise a typical value for the city.
struct Climate {
    let uv: Int
    let humidity: Int
    let pollution: PollutionLevel
    var temperature: Int? = nil
    var aqi: Int? = nil
    var isLive = false

    var note: String {
        var parts: [String] = []
        if humidity >= 60 { parts.append("לחות גבוהה: מרקמים קלילים, ג׳ל וקרם הגנה שלא משמין") }
        else if humidity < 40 { parts.append("אוויר יבש: לחות עשירה יותר וחיזוק מחסום העור") }
        if uv >= 8 { parts.append("קרינה חזקה: SPF50 וחידוש כל שעתיים") }
        else if uv >= 3 { parts.append("קרם הגנה יומי, גם בחורף") }
        if pollution == .high { parts.append("זיהום אוויר גבוה: ניקוי כפול בערב ונוגדי חמצון בבוקר") }
        else if pollution == .moderate { parts.append("זיהום אוויר בינוני: ניקוי יסודי בערב") }
        return parts.isEmpty ? "תנאים נוחים לעור" : parts.joined(separator: ". ")
    }
}

/// Finds the person's location once, with their permission, and loads weather and air quality for it.
/// Only a rounded position (about 1 km) is sent to the weather service, and nothing is stored on a server.
@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {
    enum State: Equatable {
        case idle, locating, loading, done, denied
        case failed(String)
    }

    var state: State = .idle

    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private var continuation: CheckedContinuation<CLLocation?, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func fetch() async -> LocalEnvironment? {
        let status = manager.authorizationStatus
        if status == .denied || status == .restricted {
            state = .denied
            return nil
        }
        state = .locating
        guard let location = await requestLocation() else {
            if state == .locating { state = .failed("לא הצלחנו למצוא את המיקום. אפשר לבחור עיר למטה.") }
            return nil
        }
        state = .loading
        do {
            let environment = try await EnvironmentAPI.load(for: location)
            state = .done
            return environment
        } catch {
            state = .failed("לא הצלחנו לטעון את מזג האוויר. נסי שוב או בחרי עיר.")
            return nil
        }
    }

    private func requestLocation() async -> CLLocation? {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            if manager.authorizationStatus == .notDetermined {
                manager.requestWhenInUseAuthorization()
            } else {
                manager.requestLocation()
            }
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard continuation != nil else { return }
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            state = .denied
            finish(nil)
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        finish(locations.last)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(nil)
    }

    private func finish(_ location: CLLocation?) {
        continuation?.resume(returning: location)
        continuation = nil
    }
}

/// Open-Meteo: free weather and air-quality data without an API key.
/// (For commercial launch this needs their paid plan, or another provider behind our own server.)
enum EnvironmentAPI {
    private struct WeatherResponse: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let relative_humidity_2m: Double
        }
        struct Daily: Decodable {
            let uv_index_max: [Double?]
        }
        let current: Current
        let daily: Daily
    }

    private struct AirResponse: Decodable {
        struct Current: Decodable {
            let pm2_5: Double?
            let european_aqi: Double?
        }
        let current: Current
    }

    static func load(for location: CLLocation) async throws -> LocalEnvironment {
        // Round to about 1 km before anything leaves the phone.
        let lat = (location.coordinate.latitude * 100).rounded() / 100
        let lon = (location.coordinate.longitude * 100).rounded() / 100

        guard let weatherURL = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m,relative_humidity_2m&daily=uv_index_max&timezone=auto&forecast_days=1"),
              let airURL = URL(string: "https://air-quality-api.open-meteo.com/v1/air-quality?latitude=\(lat)&longitude=\(lon)&current=pm2_5,european_aqi")
        else { throw URLError(.badURL) }

        async let weatherData = URLSession.shared.data(from: weatherURL)
        async let airData = URLSession.shared.data(from: airURL)
        async let city = cityName(for: CLLocation(latitude: lat, longitude: lon))

        let (weatherBytes, _) = try await weatherData
        let weather = try JSONDecoder().decode(WeatherResponse.self, from: weatherBytes)
        let airResult = try? await airData
        let air = airResult.flatMap { try? JSONDecoder().decode(AirResponse.self, from: $0.0) }
        let aqi = air?.current.european_aqi
        let pm25 = air?.current.pm2_5

        return LocalEnvironment(
            city: await city,
            uvMax: weather.daily.uv_index_max.first.flatMap { $0 } ?? 0,
            humidity: Int(weather.current.relative_humidity_2m.rounded()),
            temperature: weather.current.temperature_2m,
            pm25: pm25,
            aqi: aqi.map { Int($0.rounded()) },
            pollution: PollutionLevel.from(aqi: aqi, pm25: pm25)
        )
    }

    private static func cityName(for location: CLLocation) async -> String {
        let placemarks = try? await CLGeocoder().reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "he_IL"))
        return placemarks?.first?.locality ?? "ישראל"
    }
}
