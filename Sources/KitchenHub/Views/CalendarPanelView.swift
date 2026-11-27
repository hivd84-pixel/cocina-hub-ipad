import SwiftUI

struct CalendarPanelView: View {
    @EnvironmentObject var appState: AppState

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    private static let dayHeaderFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "es_AR")
        df.dateFormat = "EEEE d MMM"
        return df
    }()

    var body: some View {
        VStack(spacing: 12) {
            // Header + View Mode Switcher
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Calendario Familiar")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(HubTheme.textPrimary)

                    // Active people badges
                    if !appState.calendarAccounts.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(appState.calendarAccounts.filter { $0.isEnabled }) { acc in
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(acc.color)
                                        .frame(width: 9, height: 9)
                                    Text(acc.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(HubTheme.textSecondary)
                                }
                            }
                        }
                    } else if appState.showDemoCalendarEvents {
                        Text("Modo ejemplo · Agregá tus Google Calendar en Ajustes")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(HubTheme.accentWarm)
                    }
                }

                Spacer()

                // Hoy / 3 días / Semana buttons (>= 50pt touch height)
                HStack(spacing: 6) {
                    ForEach(CalendarViewMode.allCases) { mode in
                        let selected = appState.calendarViewMode == mode
                        Button {
                            appState.calendarViewMode = mode
                        } label: {
                            Text(mode.rawValue)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(selected ? .black : HubTheme.textSecondary)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 48)
                                .background(selected ? HubTheme.accent : HubTheme.surfaceElevated)
                                .cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button {
                    Task { await appState.refreshCalendar() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(HubTheme.textPrimary)
                        .frame(width: 48, height: 48)
                        .background(HubTheme.surfaceElevated)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }

            // Highlighted "Próximo evento" Card
            if let next = appState.nextUpcomingEvent {
                NextEventHighlightCard(event: next, now: appState.now)
            }

            // Events List
            ScrollView {
                LazyVStack(spacing: 10) {
                    let grouped = groupedDays()
                    if grouped.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "calendar.badge.plus")
                                .font(.system(size: 42))
                                .foregroundColor(HubTheme.textSecondary)
                            Text("No hay eventos en este período")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(HubTheme.textPrimary)
                            Button {
                                appState.showSettingsSheet = true
                            } label: {
                                Text("Configurar calendarios de Google")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 20)
                                    .frame(minHeight: 52)
                                    .background(HubTheme.accent)
                                    .cornerRadius(14)
                            }
                            .buttonStyle(.plain)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 48)
                    } else {
                        ForEach(grouped, id: \.day) { section in
                            VStack(alignment: .leading, spacing: 8) {
                                // Day Header
                                HStack {
                                    Text(dayLabel(section.day))
                                        .font(.system(size: 16, weight: .heavy))
                                        .foregroundColor(Calendar.current.isDateInToday(section.day) ? HubTheme.accent : HubTheme.textSecondary)
                                        .textCase(.uppercase)
                                    Spacer()
                                    if Calendar.current.isDateInToday(section.day) {
                                        HStack(spacing: 6) {
                                            Circle().fill(HubTheme.danger).frame(width: 8, height: 8)
                                            Text("Ahora \(Self.timeFormatter.string(from: appState.now))")
                                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                                .foregroundColor(HubTheme.danger)
                                        }
                                    }
                                }
                                .padding(.top, 4)

                                if section.events.isEmpty {
                                    Text("Sin eventos programados")
                                        .font(.system(size: 15))
                                        .foregroundColor(HubTheme.textSecondary.opacity(0.7))
                                        .padding(.vertical, 6)
                                } else {
                                    let isToday = Calendar.current.isDateInToday(section.day)
                                    var insertedNowLine = false
                                    ForEach(section.events) { ev in
                                        let showNowBefore = isToday && !insertedNowLine && !ev.isAllDay && ev.startDate > appState.now
                                        if showNowBefore {
                                            let _ = { insertedNowLine = true }()
                                            CurrentTimeDivider(now: appState.now)
                                        }
                                        CalendarEventRow(event: ev, now: appState.now)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .padding(14)
        .kitchenCard()
    }

    private func dayLabel(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) {
            return "Hoy · " + Self.dayHeaderFormatter.string(from: date)
        } else if cal.isDateInTomorrow(date) {
            return "Mañana · " + Self.dayHeaderFormatter.string(from: date)
        }
        return Self.dayHeaderFormatter.string(from: date)
    }

    private func groupedDays() -> [(day: Date, events: [FamilyCalendarEvent])] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: appState.now)
        let numDays: Int
        switch appState.calendarViewMode {
        case .today: numDays = 1
        case .threeDays: numDays = 3
        case .week: numDays = 7
        }

        var result: [(day: Date, events: [FamilyCalendarEvent])] = []
        for offset in 0..<numDays {
            guard let day = cal.date(byAdding: .day, value: offset, to: today),
                  let nextDay = cal.date(byAdding: .day, value: 1, to: day) else { continue }
            let dayEvents = appState.events.filter { ev in
                ev.startDate < nextDay && ev.endDate > day
            }
            if numDays == 1 || !dayEvents.isEmpty || offset < 3 {
                result.append((day: day, events: dayEvents))
            }
        }
        return result
    }
}

struct NextEventHighlightCard: View {
    let event: FamilyCalendarEvent
    let now: Date

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 4)
                .fill(event.color)
                .frame(width: 7)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(event.isHappeningNow ? "EN CURSO AHORA" : "PRÓXIMO EVENTO")
                        .font(.system(size: 12, weight: .black))
                        .foregroundColor(event.isHappeningNow ? HubTheme.success : HubTheme.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background((event.isHappeningNow ? HubTheme.success : HubTheme.accent).opacity(0.18))
                        .cornerRadius(6)

                    Text(relativeTimeText())
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(HubTheme.accentWarm)

                    Spacer()

                    Text("\(event.personInitials) · \(event.personName)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(event.color)
                        .cornerRadius(8)
                }

                Text(event.title)
                    .font(.system(size: 21, weight: .heavy))
                    .foregroundColor(HubTheme.textPrimary)
                    .lineLimit(1)

                HStack(spacing: 12) {
                    Label(
                        event.isAllDay ? "Todo el día" : "\(Self.timeFormatter.string(from: event.startDate)) – \(Self.timeFormatter.string(from: event.endDate))",
                        systemImage: "clock.fill"
                    )
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(HubTheme.textSecondary)

                    if let loc = event.location, !loc.isEmpty {
                        Label(loc, systemImage: "mappin.and.ellipse")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(HubTheme.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
        }
        .padding(14)
        .background(HubTheme.surfaceElevated)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(event.color.opacity(0.55), lineWidth: 1.5)
        )
    }

    private func relativeTimeText() -> String {
        if event.isHappeningNow {
            let minsLeft = max(1, Int(event.endDate.timeIntervalSince(now) / 60))
            return "Termina en \(minsLeft) min"
        }
        let mins = Int(event.startDate.timeIntervalSince(now) / 60)
        if mins < 60 {
            return "En \(max(1, mins)) min"
        }
        let hrs = mins / 60
        if hrs < 24 {
            return "En \(hrs) h \(mins % 60) m"
        }
        let days = hrs / 24
        return "En \(days) día\(days == 1 ? "" : "s")"
    }
}

struct CalendarEventRow: View {
    let event: FamilyCalendarEvent
    let now: Date

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    var isPast: Bool {
        !event.isAllDay && event.endDate < now
    }

    var body: some View {
        HStack(spacing: 12) {
            // Person initials badge
            Text(event.personInitials)
                .font(.system(size: 15, weight: .black))
                .foregroundColor(.black)
                .frame(width: 44, height: 44)
                .background(event.color)
                .cornerRadius(12)

            VStack(alignment: .leading, spacing: 3) {
                Text(event.title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(isPast ? HubTheme.textSecondary : HubTheme.textPrimary)
                    .strikethrough(isPast)
                    .lineLimit(2)

                HStack(spacing: 10) {
                    Text(event.isAllDay ? "Todo el día" : "\(Self.timeFormatter.string(from: event.startDate)) – \(Self.timeFormatter.string(from: event.endDate))")
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .foregroundColor(event.isHappeningNow ? HubTheme.success : HubTheme.textSecondary)

                    Text("· \(event.personName)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(event.color)

                    if let loc = event.location, !loc.isEmpty {
                        Text("· \(loc)")
                            .font(.system(size: 14))
                            .foregroundColor(HubTheme.textSecondary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(minHeight: 62)
        .background(event.isHappeningNow ? event.color.opacity(0.14) : HubTheme.surfaceElevated.opacity(isPast ? 0.45 : 0.85))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(event.isHappeningNow ? event.color : Color.clear, lineWidth: 1.5)
        )
    }
}

struct CurrentTimeDivider: View {
    let now: Date

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(HubTheme.danger)
                .frame(width: 10, height: 10)
            Text(Self.timeFormatter.string(from: now))
                .font(.system(size: 13, weight: .black, design: .monospaced))
                .foregroundColor(HubTheme.danger)
            Rectangle()
                .fill(HubTheme.danger.opacity(0.7))
                .frame(height: 2)
        }
        .padding(.vertical, 2)
    }
}
