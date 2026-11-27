import SwiftUI

struct CalendarPanelView: View {
    @EnvironmentObject var appState: AppState
    var compactMode: Bool = true
    @State private var selectedPersonName: String? = nil

    private var filteredEvents: [FamilyCalendarEvent] {
        guard let person = selectedPersonName else { return appState.events }
        return appState.events.filter { $0.personName == person }
    }

    private var filteredNextEvent: FamilyCalendarEvent? {
        let current = appState.now
        if let ongoing = filteredEvents.first(where: { !$0.isAllDay && $0.startDate <= current && $0.endDate > current }) {
            return ongoing
        }
        return filteredEvents.first(where: { $0.startDate > current })
    }

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    private static let weekTitleFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "es_AR")
        df.dateFormat = "d 'de' MMM"
        return df
    }()

    private static let dayHeaderFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "es_AR")
        df.dateFormat = "EEEE d MMM"
        return df
    }()

    private static let shortWeekdayFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "es_AR")
        df.dateFormat = "EEE"
        return df
    }()

    var body: some View {
        VStack(spacing: 10) {
            // Header row (exact Sense iPad calendar card header)
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(headerTitle)
                        .font(.system(size: compactMode ? 18 : 22, weight: .bold))
                        .foregroundColor(SenseTheme.ink)

                    if !appState.calendarAccounts.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                // "Todos" pill
                                Button {
                                    selectedPersonName = nil
                                } label: {
                                    Text("Todos")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(selectedPersonName == nil ? .white : SenseTheme.inkSoft)
                                        .padding(.horizontal, 10)
                                        .frame(height: 26)
                                        .background(selectedPersonName == nil ? SenseTheme.inkDeep : SenseTheme.surfaceMuted)
                                        .cornerRadius(999)
                                }
                                .buttonStyle(.plain)

                                ForEach(appState.calendarAccounts.filter { $0.isEnabled }) { acc in
                                    let isSel = selectedPersonName == acc.name
                                    Button {
                                        selectedPersonName = isSel ? nil : acc.name
                                    } label: {
                                        HStack(spacing: 5) {
                                            Circle()
                                                .fill(isSel ? Color.white : acc.color)
                                                .frame(width: 8, height: 8)
                                            Text(acc.name)
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundColor(isSel ? .white : SenseTheme.ink)
                                        }
                                        .padding(.horizontal, 10)
                                        .frame(height: 26)
                                        .background(isSel ? acc.color : SenseTheme.pastelTint(for: acc.colorHex))
                                        .cornerRadius(999)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    } else {
                        Text("Conectá tus calendarios de Google en Ajustes")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(SenseTheme.inkMuted)
                    }
                }

                Spacer()

                // Segmented Hoy / 3 días / Semana pills
                HStack(spacing: 4) {
                    ForEach(CalendarViewMode.allCases) { mode in
                        let selected = appState.calendarViewMode == mode
                        Button {
                            appState.calendarViewMode = mode
                        } label: {
                            Text(mode.rawValue)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(selected ? .white : SenseTheme.inkSoft)
                                .padding(.horizontal, 10)
                                .frame(height: 32)
                                .background(selected ? SenseTheme.inkDeep : SenseTheme.surfaceMuted)
                                .cornerRadius(999)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button {
                    Task { await appState.refreshCalendar() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SenseTheme.inkDeep)
                        .frame(width: 32, height: 32)
                        .background(SenseTheme.surfaceMuted)
                        .cornerRadius(999)
                }
                .buttonStyle(.plain)
            }

            // Highlighted "Próximo evento" strip
            if let next = filteredNextEvent {
                SenseNextEventStrip(event: next, now: appState.now)
            }

            // Main Calendar Content
            if appState.calendarAccounts.isEmpty {
                VStack(spacing: 14) {
                    Spacer()
                    Image(systemName: "calendar.badge.plus")
                        .font(.system(size: 42))
                        .foregroundColor(SenseTheme.owlIndigo)
                    Text("Sin calendarios conectados todavía")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(SenseTheme.ink)
                    Text("Agregá los enlaces .ics de Google Calendar de tu familia en Ajustes para verlos todos juntos acá.")
                        .font(.system(size: 14))
                        .foregroundColor(SenseTheme.inkSoft)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 360)
                    Button {
                        appState.showSettingsSheet = true
                    } label: {
                        Label("Conectar Google Calendar", systemImage: "plus.circle.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .frame(height: 48)
                            .background(SenseTheme.inkDeep)
                            .cornerRadius(999)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else if appState.calendarViewMode == .week {
                SenseWeeklyGridView(events: filteredEvents, now: appState.now, compactMode: compactMode)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        let grouped = groupedDays()
                        ForEach(grouped, id: \.day) { section in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(dayLabel(section.day))
                                        .font(.system(size: 13, weight: .heavy))
                                        .foregroundColor(Calendar.current.isDateInToday(section.day) ? SenseTheme.owlIndigo : SenseTheme.inkSoft)
                                        .textCase(.uppercase)
                                    Spacer()
                                    if Calendar.current.isDateInToday(section.day) {
                                        HStack(spacing: 5) {
                                            Circle().fill(SenseTheme.danger).frame(width: 7, height: 7)
                                            Text("Ahora · \(Self.timeFormatter.string(from: appState.now))")
                                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                                .foregroundColor(SenseTheme.danger)
                                        }
                                    }
                                }
                                .padding(.top, 2)

                                if section.events.isEmpty {
                                    Text("Sin eventos programados")
                                        .font(.system(size: 13))
                                        .foregroundColor(SenseTheme.inkMuted)
                                        .padding(.vertical, 6)
                                } else {
                                    ForEach(section.events) { ev in
                                        SenseAgendaEventRow(event: ev, now: appState.now)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(14)
        .senseCard(background: SenseTheme.white, cornerRadius: 20)
    }

    private var headerTitle: String {
        let cal = Calendar.current
        let today = cal.startOfDay(for: appState.now)
        if appState.calendarViewMode == .week {
            let startOfWeek = Self.mondayOfWeek(for: today)
            return "Semana del \(Self.weekTitleFormatter.string(from: startOfWeek))"
        }
        return appState.calendarViewMode == .today ? "Agenda de Hoy" : "Próximos 3 días"
    }

    static func mondayOfWeek(for date: Date) -> Date {
        let cal = Calendar.current
        let wd = cal.component(.weekday, from: date) // 1=Sun, 2=Mon...
        let offsetToMonday = (wd == 1) ? -6 : (2 - wd)
        return cal.date(byAdding: .day, value: offsetToMonday, to: cal.startOfDay(for: date)) ?? date
    }

    private func dayLabel(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Hoy · " + Self.dayHeaderFormatter.string(from: date) }
        if cal.isDateInTomorrow(date) { return "Mañana · " + Self.dayHeaderFormatter.string(from: date) }
        return Self.dayHeaderFormatter.string(from: date)
    }

    private func groupedDays() -> [(day: Date, events: [FamilyCalendarEvent])] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: appState.now)
        let numDays = appState.calendarViewMode == .today ? 1 : 3
        var result: [(day: Date, events: [FamilyCalendarEvent])] = []
        for offset in 0..<numDays {
            guard let day = cal.date(byAdding: .day, value: offset, to: today),
                  let nextDay = cal.date(byAdding: .day, value: 1, to: day) else { continue }
            let dayEvents = filteredEvents.filter { $0.startDate < nextDay && $0.endDate > day }
            result.append((day: day, events: dayEvents))
        }
        return result
    }
}

/// Exact 7-column Mon–Sun grid inspired by getsense.ai iPad Hub & Skylight Calendar
struct SenseWeeklyGridView: View {
    let events: [FamilyCalendarEvent]
    let now: Date
    let compactMode: Bool

    private static let dayNumFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "d"
        return df
    }()

    private static let shortDayFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "es_AR")
        df.dateFormat = "EEE"
        return df
    }()

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    var body: some View {
        let cal = Calendar.current
        let monday = CalendarPanelView.mondayOfWeek(for: now)
        let days: [Date] = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: monday) }

        VStack(spacing: 6) {
            // Day Headers Row (MON 21 ... SUN 27, Today in solid #23264A circle!)
            HStack(spacing: 4) {
                ForEach(days, id: \.self) { day in
                    let isToday = cal.isDateInToday(day)
                    VStack(spacing: 3) {
                        Text(Self.shortDayFormatter.string(from: day).uppercased().replacingOccurrences(of: ".", with: ""))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(isToday ? SenseTheme.ink : SenseTheme.inkMuted)
                        Text(Self.dayNumFormatter.string(from: day))
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(isToday ? .white : SenseTheme.ink)
                            .frame(width: 28, height: 28)
                            .background(isToday ? SenseTheme.ink : Color.clear)
                            .clipShape(Circle())
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.bottom, 2)
            .overlay(
                Rectangle().fill(SenseTheme.hairline).frame(height: 1),
                alignment: .bottom
            )

            // 7-Column Event Lanes
            ScrollView {
                HStack(alignment: .top, spacing: 5) {
                    ForEach(days, id: \.self) { day in
                        let nextDay = cal.date(byAdding: .day, value: 1, to: day) ?? day
                        let dayEvents = events.filter { $0.startDate < nextDay && $0.endDate > day }
                        let isToday = cal.isDateInToday(day)

                        VStack(spacing: 5) {
                            if dayEvents.isEmpty {
                                Text("—")
                                    .font(.system(size: 12))
                                    .foregroundColor(SenseTheme.inkMuted.opacity(0.4))
                                    .padding(.top, 16)
                            } else {
                                ForEach(dayEvents) { ev in
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(ev.title)
                                            .font(.system(size: compactMode ? 11 : 13, weight: .bold))
                                            .foregroundColor(SenseTheme.ink)
                                            .lineLimit(compactMode ? 2 : 3)
                                            .fixedSize(horizontal: false, vertical: true)

                                        Text(ev.isAllDay ? "Todo el día" : Self.timeFormatter.string(from: ev.startDate))
                                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                            .foregroundColor(SenseTheme.inkSoft)

                                        HStack(spacing: 3) {
                                            Circle().fill(ev.color).frame(width: 6, height: 6)
                                            Text(ev.personName)
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundColor(SenseTheme.inkSoft)
                                                .lineLimit(1)
                                        }
                                    }
                                    .padding(6)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(SenseTheme.pastelTint(for: ev.colorHex))
                                    .cornerRadius(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(ev.color.opacity(0.45), lineWidth: 1)
                                    )
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 4)
                        .padding(.horizontal, 2)
                        .frame(maxWidth: .infinity, minHeight: compactMode ? 240 : 420)
                        .background(isToday ? SenseTheme.kpiBlueBg.opacity(0.22) : Color.clear)
                        .cornerRadius(10)
                    }
                }
            }
        }
    }
}

struct SenseNextEventStrip: View {
    let event: FamilyCalendarEvent
    let now: Date

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 3)
                .fill(event.color)
                .frame(width: 4, height: 28)

            Text(event.isHappeningNow ? "AHORA" : "PRÓXIMO")
                .font(.system(size: 10, weight: .black))
                .foregroundColor(event.isHappeningNow ? SenseTheme.positive : SenseTheme.owlIndigo)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(event.isHappeningNow ? SenseTheme.positiveBg : SenseTheme.kpiPurpleBg)
                .cornerRadius(6)

            Text(event.title)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(SenseTheme.ink)
                .lineLimit(1)

            Spacer()

            Text(event.isAllDay ? "Todo el día" : Self.timeFormatter.string(from: event.startDate))
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundColor(SenseTheme.inkSoft)

            Text(event.personInitials)
                .font(.system(size: 11, weight: .black))
                .foregroundColor(.white)
                .frame(width: 24, height: 24)
                .background(event.color)
                .clipShape(Circle())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(SenseTheme.paper)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(SenseTheme.hairline, lineWidth: 1)
        )
    }
}

struct SenseAgendaEventRow: View {
    let event: FamilyCalendarEvent
    let now: Date

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    var isPast: Bool { !event.isAllDay && event.endDate < now }

    var body: some View {
        HStack(spacing: 12) {
            Text(event.personInitials)
                .font(.system(size: 13, weight: .black))
                .foregroundColor(.white)
                .frame(width: 38, height: 38)
                .background(event.color)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(isPast ? SenseTheme.inkMuted : SenseTheme.ink)
                    .strikethrough(isPast)
                HStack(spacing: 8) {
                    Text(event.isAllDay ? "Todo el día" : "\(Self.timeFormatter.string(from: event.startDate)) – \(Self.timeFormatter.string(from: event.endDate))")
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundColor(SenseTheme.inkSoft)
                    Text("· \(event.personName)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(SenseTheme.owlIndigo)
                    if let loc = event.location, !loc.isEmpty {
                        Text("· \(loc)")
                            .font(.system(size: 13))
                            .foregroundColor(SenseTheme.inkMuted)
                            .lineLimit(1)
                    }
                }
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(SenseTheme.pastelTint(for: event.colorHex))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(event.color.opacity(0.35), lineWidth: 1)
        )
    }
}
