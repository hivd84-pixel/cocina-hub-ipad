import Foundation

struct ResolvedLocation: Codable, Equatable {
    let city: String
    let latitude: Double
    let longitude: Double
}

final class WeatherService {
    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 12
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: config)
    }

    /// Resolves location automatically by IP (free, no API key) or by manual city query via Open-Meteo Geocoding.
    func resolveLocation(manualCity: String?) async throws -> ResolvedLocation {
        if let city = manualCity?.trimmingCharacters(in: .whitespacesAndNewlines), !city.isEmpty {
            if let geocoded = try? await geocodeCity(city) {
                return geocoded
            }
        }

        // Primary IP geolocation: geojs.io (free, HTTPS, no key)
        if let geo = try? await fetchGeoJS() {
            return geo
        }

        // Secondary fallback: ipwho.is
        if let ipwho = try? await fetchIPWho() {
            return ipwho
        }

        // Last-resort fallback: Buenos Aires
        return ResolvedLocation(city: "Buenos Aires", latitude: -34.6037, longitude: -58.3816)
    }

    private func fetchGeoJS() async throws -> ResolvedLocation {
        struct GeoJSResponse: Decodable {
            let city: String?
            let region: String?
            let latitude: String?
            let longitude: String?
        }
        let url = URL(string: "https://get.geojs.io/v1/ip/geo.json")!
        let (data, _) = try await session.data(from: url)
        let decoded = try JSONDecoder().decode(GeoJSResponse.self, from: data)
        guard let latStr = decoded.latitude, let lonStr = decoded.longitude,
              let lat = Double(latStr), let lon = Double(lonStr) else {
            throw URLError(.cannotParseResponse)
        }
        let name = decoded.city?.isEmpty == false ? decoded.city! : (decoded.region ?? "Mi ubicación")
        return ResolvedLocation(city: name, latitude: lat, longitude: lon)
    }

    private func fetchIPWho() async throws -> ResolvedLocation {
        struct IPWhoResponse: Decodable {
            let success: Bool?
            let city: String?
            let latitude: Double?
            let longitude: Double?
        }
        let url = URL(string: "https://ipwho.is/")!
        let (data, _) = try await session.data(from: url)
        let decoded = try JSONDecoder().decode(IPWhoResponse.self, from: data)
        guard decoded.success != false, let lat = decoded.latitude, let lon = decoded.longitude else {
            throw URLError(.cannotParseResponse)
        }
        return ResolvedLocation(city: decoded.city ?? "Mi ubicación", latitude: lat, longitude: lon)
    }

    private func geocodeCity(_ query: String) async throws -> ResolvedLocation {
        struct GeoResult: Decodable {
            struct Item: Decodable {
                let name: String
                let latitude: Double
                let longitude: Double
            }
            let results: [Item]?
        }
        var comps = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        comps.queryItems = [
            URLQueryItem(name: "name", value: query),
            URLQueryItem(name: "count", value: "1"),
            URLQueryItem(name: "language", value: "es")
        ]
        let (data, _) = try await session.data(from: comps.url!)
        let decoded = try JSONDecoder().decode(GeoResult.self, from: data)
        guard let first = decoded.results?.first else {
            throw URLError(.cannotFindHost)
        }
        return ResolvedLocation(city: first.name, latitude: first.latitude, longitude: first.longitude)
    }

    /// Fetches current conditions + daily min/max + upcoming hourly forecast from Open-Meteo (100% free, no API key).
    func fetchWeather(for location: ResolvedLocation) async throws -> WeatherSnapshot {
        struct OpenMeteoResponse: Decodable {
            struct Current: Decodable {
                let temperature_2m: Double
                let apparent_temperature: Double
                let weather_code: Int
                let is_day: Int
            }
            struct Hourly: Decodable {
                let time: [String]
                let temperature_2m: [Double]
                let weather_code: [Int]
                let precipitation_probability: [Int]
            }
            struct Daily: Decodable {
                let temperature_2m_max: [Double]
                let temperature_2m_min: [Double]
                let precipitation_probability_max: [Int]
            }
            let current: Current
            let hourly: Hourly
            let daily: Daily
        }

        var comps = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        comps.queryItems = [
            URLQueryItem(name: "latitude", value: String(location.latitude)),
            URLQueryItem(name: "longitude", value: String(location.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,weather_code,is_day"),
            URLQueryItem(name: "hourly", value: "temperature_2m,weather_code,precipitation_probability"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min,precipitation_probability_max"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "2")
        ]

        let (data, _) = try await session.data(from: comps.url!)
        let decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)

        // Parse next 6 hourly slots from current hour
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        formatter.locale = Locale(identifier: "en_US_POSIX")

        let now = Date()
        var nextHours: [HourlyWeatherItem] = []
        let count = min(decoded.hourly.time.count, decoded.hourly.temperature_2m.count, decoded.hourly.weather_code.count)
        for i in 0..<count {
            if let dt = formatter.date(from: decoded.hourly.time[i]), dt >= now.addingTimeInterval(-1800) {
                let hourStr = String(decoded.hourly.time[i].suffix(5))
                let precip = i < decoded.hourly.precipitation_probability.count ? decoded.hourly.precipitation_probability[i] : 0
                nextHours.append(HourlyWeatherItem(
                    hourLabel: hourStr,
                    temperatureC: decoded.hourly.temperature_2m[i],
                    weatherCode: decoded.hourly.weather_code[i],
                    precipitationPct: precip
                ))
                if nextHours.count >= 6 { break }
            }
        }

        return WeatherSnapshot(
            cityName: location.city,
            temperatureC: decoded.current.temperature_2m,
            apparentTemperatureC: decoded.current.apparent_temperature,
            weatherCode: decoded.current.weather_code,
            isDay: decoded.current.is_day == 1,
            todayMinC: decoded.daily.temperature_2m_min.first ?? decoded.current.temperature_2m,
            todayMaxC: decoded.daily.temperature_2m_max.first ?? decoded.current.temperature_2m,
            precipitationChancePct: decoded.daily.precipitation_probability_max.first ?? 0,
            hourlyForecast: nextHours,
            updatedAt: Date()
        )
    }
}
