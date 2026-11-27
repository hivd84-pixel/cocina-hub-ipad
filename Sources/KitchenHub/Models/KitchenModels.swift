import Foundation

// MARK: - Left Sidebar Navigation (Sense Hub style)
enum HubSection: String, CaseIterable, Identifiable {
    case today = "Hoy"
    case calendar = "Calendario"
    case shopping = "Compras"
    case menu = "Menú"
    case routines = "Rutinas"
    case timers = "Timers"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .today: return "sun.horizon.fill"
        case .calendar: return "calendar"
        case .shopping: return "cart.fill"
        case .menu: return "fork.knife"
        case .routines: return "checkmark.circle.fill"
        case .timers: return "timer"
        }
    }
}

// MARK: - Daytime Inactivity Behavior (iPad 24/7 screen care)
enum DaytimeIdleMode: String, Codable, CaseIterable, Identifiable {
    case dimDashboard = "Tablero + brillo suave"
    case ambientFrame = "Modo Cuadro Ambiental"
    case none = "Desactivado"

    var id: String { rawValue }
}

// MARK: - Kitchen Timers
struct KitchenTimer: Identifiable, Equatable {
    let id: UUID
    var label: String
    let totalSeconds: Int
    var remainingSeconds: Int
    var isRunning: Bool
    var isRinging: Bool = false

    init(id: UUID = UUID(), label: String, totalSeconds: Int, isRunning: Bool = true) {
        self.id = id
        self.label = label
        self.totalSeconds = totalSeconds
        self.remainingSeconds = totalSeconds
        self.isRunning = isRunning
    }

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return 1.0 - (Double(remainingSeconds) / Double(totalSeconds))
    }

    var formattedRemaining: String {
        let hrs = remainingSeconds / 3600
        let mins = (remainingSeconds % 3600) / 60
        let secs = remainingSeconds % 60
        if hrs > 0 {
            return String(format: "%d:%02d:%02d", hrs, mins, secs)
        }
        return String(format: "%02d:%02d", mins, secs)
    }
}

struct TimerPreset: Identifiable {
    let id = UUID()
    let label: String
    let icon: String
    let minutes: Int
}

// MARK: - Weekly Menu
enum WeekdayKey: String, CaseIterable, Codable, Identifiable {
    case lunes = "Lunes"
    case martes = "Martes"
    case miercoles = "Miércoles"
    case jueves = "Jueves"
    case viernes = "Viernes"
    case sabado = "Sábado"
    case domingo = "Domingo"

    var id: String { rawValue }
    var shortName: String { String(rawValue.prefix(3)) }

    static var today: WeekdayKey {
        let wd = Calendar.current.component(.weekday, from: Date())
        switch wd {
        case 2: return .lunes
        case 3: return .martes
        case 4: return .miercoles
        case 5: return .jueves
        case 6: return .viernes
        case 7: return .sabado
        default: return .domingo
        }
    }
}

struct DayMealPlan: Codable, Equatable {
    var lunch: String = ""
    var lunchIngredients: [String] = []
    var dinner: String = ""
    var dinnerIngredients: [String] = []
}

// MARK: - Sticky Notes (Family Notepad / Post-its)
struct StickyNote: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var text: String
    var author: String
    var colorHex: String
    var createdAt: Date = Date()
}

// MARK: - Household Routines (Hearth / Sense inspired with stars & assignee)
enum RoutineFrequency: String, Codable, CaseIterable, Identifiable {
    case morning = "Mañana"
    case evening = "Noche"
    case daily = "Diaria"
    case weekly = "Semanal"
    var id: String { rawValue }
}

struct HouseholdRoutine: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var assignee: String = "Familia"
    var stars: Int = 1
    var frequency: RoutineFrequency
    var isCompleted: Bool = false
    var lastCompletedAt: Date? = nil
}
