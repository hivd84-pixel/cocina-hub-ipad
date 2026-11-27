import Foundation

struct WeatherSnapshot: Equatable {
    let cityName: String
    let temperatureC: Double
    let apparentTemperatureC: Double
    let weatherCode: Int
    let isDay: Bool
    let todayMinC: Double
    let todayMaxC: Double
    let precipitationChancePct: Int
    let hourlyForecast: [HourlyWeatherItem]
    let updatedAt: Date

    var conditionText: String {
        WeatherCodeHelper.description(for: weatherCode)
    }

    var sfSymbol: String {
        WeatherCodeHelper.symbol(for: weatherCode, isDay: isDay)
    }
}

struct HourlyWeatherItem: Identifiable, Equatable {
    let id = UUID()
    let hourLabel: String
    let temperatureC: Double
    let weatherCode: Int
    let precipitationPct: Int
}

enum WeatherCodeHelper {
    static func description(for code: Int) -> String {
        switch code {
        case 0: return "Despejado"
        case 1: return "Mayormente despejado"
        case 2: return "Parcialmente nublado"
        case 3: return "Nublado"
        case 45, 48: return "Niebla"
        case 51, 53, 55: return "Llovizna"
        case 61, 63, 65: return "Lluvia"
        case 66, 67: return "Lluvia helada"
        case 71, 73, 75, 77: return "Nieve"
        case 80, 81, 82: return "Chaparrones"
        case 95, 96, 99: return "Tormenta"
        default: return "Variable"
        }
    }

    static func symbol(for code: Int, isDay: Bool) -> String {
        switch code {
        case 0: return isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51, 53, 55: return "cloud.drizzle.fill"
        case 61, 63, 65, 80, 81, 82: return "cloud.rain.fill"
        case 66, 67: return "cloud.sleet.fill"
        case 71, 73, 75, 77: return "snowflake"
        case 95, 96, 99: return "cloud.bolt.rain.fill"
        default: return "cloud.sun.fill"
        }
    }
}
