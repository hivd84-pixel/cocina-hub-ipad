import Foundation
import SwiftUI

struct CalendarAccount: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var initials: String
    var colorHex: String
    var icsURL: String
    var isEnabled: Bool = true

    var color: Color {
        Color(hex: colorHex)
    }
}

struct FamilyCalendarEvent: Identifiable, Equatable {
    let id: String
    let title: String
    let startDate: Date
    let endDate: Date
    let isAllDay: Bool
    let location: String?
    let notes: String?
    let personName: String
    let personInitials: String
    let colorHex: String

    var color: Color {
        Color(hex: colorHex)
    }

    var isHappeningNow: Bool {
        let now = Date()
        return startDate <= now && endDate >= now
    }

    var isUpcoming: Bool {
        startDate > Date()
    }
}

enum CalendarViewMode: String, CaseIterable, Identifiable {
    case today = "Hoy"
    case threeDays = "3 días"
    case week = "Semana"

    var id: String { rawValue }
}
