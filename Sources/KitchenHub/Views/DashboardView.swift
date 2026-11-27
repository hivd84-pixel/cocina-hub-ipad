import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        ZStack {
            SenseTheme.canvas.ignoresSafeArea()

            VStack(spacing: 0) {
                TopBarView()

                HStack(spacing: 0) {
                    // Slim Left Navigation Rail (exact Sense Hub style)
                    LeftNavigationRailView()

                    // Main Content Area
                    ZStack(alignment: .top) {
                        // Soft illustrated sky & clouds header backdrop on Hoy view
                        if appState.selectedSection == .today {
                            SkyHeaderBackdropView()
                                .frame(height: 230)
                        }

                        Group {
                            switch appState.selectedSection {
                            case .today:
                                SenseTodayDashboardView()
                            case .calendar:
                                CalendarPanelView(compactMode: false)
                                    .padding(16)
                            case .shopping:
                                ShoppingListView(compactMode: false)
                                    .padding(16)
                            case .menu:
                                WeeklyMenuView()
                                    .padding(16)
                            case .routines:
                                RoutinesView()
                                    .padding(16)
                            case .timers:
                                TimersInlineView()
                                    .padding(16)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }

            // Soft visual dim indicator when daytime screen-care dim is active
            if appState.isDaytimeDimmed && !appState.isNightModeActive && !appState.isAmbientModeActive {
                Color.black.opacity(0.22)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .transition(.opacity)
                    .zIndex(15)
            }

            // Toast confirmation pill (Sense sage-green pill style)
            if let toast = appState.statusToast {
                VStack {
                    Spacer()
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(SenseTheme.positive)
                        Text(toast)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(SenseTheme.ink)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(SenseTheme.positiveBg)
                    .cornerRadius(999)
                    .overlay(
                        Capsule().stroke(SenseTheme.positive.opacity(0.35), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.10), radius: 12, x: 0, y: 4)
                    .padding(.bottom, 22)
                }
                .transition(.opacity)
                .zIndex(20)
            }

            // Loud ringing timer alert overlay
            if appState.hasRingingTimer {
                RingingTimerBannerView()
                    .zIndex(30)
            }

            // Ambient Photo/Clock Display Mode
            if appState.isAmbientModeActive {
                AmbientDisplayOverlayView()
                    .transition(.opacity)
                    .zIndex(35)
            }

            // Automatic Night Mode overlay
            if appState.isNightModeActive {
                NightModeOverlayView()
                    .transition(.opacity)
                    .zIndex(40)
            }
        }
        .simultaneousGesture(
            TapGesture().onEnded {
                appState.registerUserInteraction()
            }
        )
        .sheet(isPresented: $appState.showConverterSheet) {
            UnitConverterView().environmentObject(appState)
        }
        .sheet(isPresented: $appState.showSettingsSheet) {
            SettingsView().environmentObject(appState)
        }
        .sheet(isPresented: $appState.showWeatherSheet) {
            WeatherDetailSheetView().environmentObject(appState)
        }
        .sheet(isPresented: $appState.showQuickNoteSheet) {
            StickyNotesSheetView().environmentObject(appState)
        }
    }
}

// MARK: - Left Vertical Navigation Rail (exact Sense Hub iPad rail)
struct LeftNavigationRailView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 6) {
            ForEach(HubSection.allCases) { section in
                let isSelected = appState.selectedSection == section
                Button {
                    appState.selectedSection = section
                } label: {
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: section.icon)
                                .font(.system(size: 20, weight: isSelected ? .bold : .medium))
                            if section == .timers && appState.activeTimersCount > 0 {
                                Circle()
                                    .fill(SenseTheme.starGold)
                                    .frame(width: 8, height: 8)
                                    .offset(x: 4, y: -2)
                            }
                            if section == .shopping && appState.pendingShoppingCount > 0 {
                                Circle()
                                    .fill(SenseTheme.owlIndigo)
                                    .frame(width: 7, height: 7)
                                    .offset(x: 4, y: -2)
                            }
                        }
                        Text(section.rawValue)
                            .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                            .lineLimit(1)
                    }
                    .foregroundColor(isSelected ? SenseTheme.inkDeep : SenseTheme.inkSoft)
                    .frame(width: 62, height: 58)
                    .background(isSelected ? SenseTheme.white : Color.clear)
                    .cornerRadius(16)
                    .shadow(color: isSelected ? Color(hex: "2D3265").opacity(0.10) : .clear, radius: 8, x: 0, y: 2)
                }
                .buttonStyle(.plain)
            }

            Spacer()

            Button {
                appState.showSettingsSheet = true
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 18, weight: .bold))
                    Text("Ajustes")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(SenseTheme.inkMuted)
                .frame(width: 62, height: 52)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 12)
        .frame(width: 76)
        .background(SenseTheme.sidebarBg)
        .overlay(
            Rectangle()
                .fill(SenseTheme.hairline)
                .frame(width: 1),
            alignment: .trailing
        )
    }
}

// MARK: - Illustrated Sky & Clouds Header Backdrop (exact Sense Hub top banner)
struct SkyHeaderBackdropView: View {
    var body: some View {
        ZStack(alignment: .topTrailing) {
            LinearGradient(
                colors: [
                    Color(hex: "BDDDF8"),
                    Color(hex: "DCEEFF"),
                    SenseTheme.canvas
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Soft clouds scattered across the sky
            ZStack {
                cloudCluster(scale: 1.15).offset(x: -320, y: 24)
                cloudCluster(scale: 0.9).offset(x: -80, y: 12)
                cloudCluster(scale: 1.25).offset(x: 140, y: 26)
                cloudCluster(scale: 0.85).offset(x: 340, y: 40)
            }
            .frame(maxWidth: .infinity, alignment: .center)

            // Friendly pastel smiling sun on top right (signature Sense Hub touch!)
            ZStack {
                Circle()
                    .fill(Color(hex: "FDE68A").opacity(0.45))
                    .frame(width: 96, height: 96)
                Circle()
                    .fill(Color(hex: "FCE08B"))
                    .frame(width: 72, height: 72)
                // Gentle smiling face
                VStack(spacing: 4) {
                    HStack(spacing: 14) {
                        Circle().fill(Color(hex: "8A6424")).frame(width: 4.5, height: 4.5)
                        Circle().fill(Color(hex: "8A6424")).frame(width: 4.5, height: 4.5)
                    }
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: 0))
                        p.addQuadCurve(to: CGPoint(x: 14, y: 0), control: CGPoint(x: 7, y: 7))
                    }
                    .stroke(Color(hex: "8A6424"), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 14, height: 7)
                }
            }
            .padding(.top, 8)
            .padding(.trailing, 18)
        }
        .clipped()
    }

    private func cloudCluster(scale: CGFloat) -> some View {
        ZStack {
            Capsule()
                .fill(Color.white.opacity(0.75))
                .frame(width: 110 * scale, height: 34 * scale)
                .offset(y: 10 * scale)
            Circle()
                .fill(Color.white.opacity(0.82))
                .frame(width: 46 * scale, height: 46 * scale)
                .offset(x: -22 * scale, y: -4 * scale)
            Circle()
                .fill(Color.white.opacity(0.88))
                .frame(width: 58 * scale, height: 58 * scale)
                .offset(x: 10 * scale, y: -10 * scale)
        }
    }
}

// MARK: - Main "Hoy" Sense Hub Dashboard (exact iPad mockup composition)
struct SenseTodayDashboardView: View {
    @EnvironmentObject var appState: AppState

    private static let bigTimeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    private static let fullDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "es_AR")
        df.dateFormat = "EEEE, d 'de' MMMM"
        return df
    }()

    var body: some View {
        GeometryReader { geo in
            let usableWidth = geo.size.width - 32
            VStack(spacing: 14) {
                // TOP ROW: Greeting + 3 Pastel KPIs | Family Notepad | Sky-Blue Digital Clock
                HStack(alignment: .bottom, spacing: 14) {
                    // Left: Greeting + 3 Pastel KPI Tiles
                    VStack(alignment: .leading, spacing: 10) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(appState.greetingText)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(SenseTheme.ink)
                            Text(appState.familyName)
                                .font(.system(size: 24, weight: .heavy))
                                .foregroundColor(SenseTheme.ink)
                        }

                        HStack(spacing: 10) {
                            SenseKPITile(
                                bg: SenseTheme.kpiPurpleBg,
                                fg: SenseTheme.kpiPurpleFg,
                                icon: "calendar",
                                value: "\(appState.todayEventsCount)",
                                label: "Eventos\nhoy"
                            ) {
                                appState.selectedSection = .calendar
                            }

                            SenseKPITile(
                                bg: SenseTheme.kpiAmberBg,
                                fg: SenseTheme.kpiAmberFg,
                                icon: "cart.fill",
                                value: "\(appState.pendingShoppingCount)",
                                label: "Compras\npendientes"
                            ) {
                                appState.selectedSection = .shopping
                            }

                            SenseKPITile(
                                bg: SenseTheme.kpiBlueBg,
                                fg: SenseTheme.kpiBlueFg,
                                icon: appState.weather?.sfSymbol ?? "cloud.sun.fill",
                                value: appState.weather.map { "\(Int(round($0.temperatureC)))°" } ?? "--°",
                                label: appState.weather?.cityName ?? "Clima\nhoy"
                            ) {
                                appState.showWeatherSheet = true
                            }
                        }
                    }
                    .frame(width: usableWidth * 0.36)

                    // Center: Family Notepad Card (exact Sense white notepad card)
                    Button {
                        appState.showQuickNoteSheet = true
                    } label: {
                        VStack(spacing: 6) {
                            HStack {
                                Image(systemName: "pin.fill")
                                    .font(.system(size: 12))
                                    .foregroundColor(SenseTheme.inkMuted)
                                Spacer()
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.system(size: 12))
                                    .foregroundColor(SenseTheme.inkMuted)
                            }
                            if let firstNote = appState.stickyNotes.first {
                                Text("📝")
                                    .font(.system(size: 24))
                                Text(firstNote.text)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(SenseTheme.ink)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                                Text(firstNote.author.isEmpty ? "Pizarrón Familiar" : "— \(firstNote.author)")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(SenseTheme.inkMuted)
                            } else {
                                Text("📝")
                                    .font(.system(size: 26))
                                Text("Pizarrón Familiar")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(SenseTheme.ink)
                                Text("Tocá para dejar un recado")
                                    .font(.system(size: 11))
                                    .foregroundColor(SenseTheme.inkSoft)
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity)
                        .frame(height: 118)
                        .senseCard(background: SenseTheme.white, cornerRadius: 18)
                    }
                    .buttonStyle(.plain)

                    // Right: Signature Sky-Blue Digital Clock Widget
                    VStack(spacing: 4) {
                        Text(Self.bigTimeFormatter.string(from: appState.now))
                            .font(.system(size: 46, weight: .light, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(.white)
                        Text(Self.fullDateFormatter.string(from: appState.now).capitalized)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.90))
                            .lineLimit(1)
                    }
                    .frame(width: usableWidth * 0.30, height: 118)
                    .background(
                        LinearGradient(
                            colors: [SenseTheme.clockBlueTop, SenseTheme.clockBlueBottom],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .cornerRadius(18)
                    .shadow(color: SenseTheme.clockBlueBottom.opacity(0.28), radius: 10, x: 0, y: 4)
                }

                // BOTTOM 2-COLUMN SPLIT: Left (~61%) Weekly Calendar Grid | Right (~39%) 3-Shortcut Dock + Live Shopping Card
                HStack(spacing: 14) {
                    CalendarPanelView(compactMode: true)
                        .frame(width: usableWidth * 0.61)

                    VStack(spacing: 12) {
                        // Top 3-Shortcut Icon Dock (exact Sense right-top card)
                        HStack(spacing: 10) {
                            SenseShortcutTile(
                                title: appState.activeTimersCount > 0 ? (appState.timers.first(where: { $0.isRunning || $0.isRinging })?.formattedRemaining ?? "Timers") : "Timers",
                                icon: "timer",
                                bg: SenseTheme.kpiAmberBg,
                                fg: SenseTheme.kpiAmberFg
                            ) {
                                appState.selectedSection = .timers
                            }

                            SenseShortcutTile(
                                title: appState.todayMealSummary,
                                icon: "fork.knife",
                                bg: SenseTheme.positiveBg,
                                fg: SenseTheme.positive
                            ) {
                                appState.selectedSection = .menu
                            }

                            SenseShortcutTile(
                                title: "Rutinas",
                                icon: "star.fill",
                                bg: SenseTheme.kpiPurpleBg,
                                fg: SenseTheme.kpiPurpleFg
                            ) {
                                appState.selectedSection = .routines
                            }
                        }
                        .padding(10)
                        .senseCard(background: SenseTheme.white, cornerRadius: 18)

                        // Bottom Card: Live DOC SUPER Shopping List
                        ShoppingListView(compactMode: true)
                            .frame(maxHeight: .infinity)
                    }
                    .frame(maxWidth: .infinity)
                }
                .frame(maxHeight: .infinity)
            }
            .padding(16)
        }
    }
}

struct SenseKPITile: View {
    let bg: Color
    let fg: Color
    let icon: String
    let value: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(fg)
                    Text(value)
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundColor(SenseTheme.ink)
                }
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(SenseTheme.inkSoft)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
            .background(bg)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.6), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct SenseShortcutTile: View {
    let title: String
    let icon: String
    let bg: Color
    let fg: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(fg)
                    .frame(width: 44, height: 40)
                    .background(bg)
                    .cornerRadius(12)
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(SenseTheme.ink)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 66)
        }
        .buttonStyle(.plain)
    }
}

struct RingingTimerBannerView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        let ringingNames = appState.timers.filter { $0.isRinging }.map { $0.label }.joined(separator: ", ")
        ZStack {
            Color(hex: "23264A").opacity(0.65).ignoresSafeArea()
            VStack(spacing: 22) {
                Image(systemName: "alarm.waves.left.and.right.fill")
                    .font(.system(size: 68))
                    .foregroundColor(SenseTheme.starGold)

                Text("¡TIEMPO CUMPLIDO!")
                    .font(.system(size: 32, weight: .black))
                    .foregroundColor(SenseTheme.ink)

                Text(ringingNames)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(SenseTheme.owlIndigo)

                Button {
                    appState.stopAllRingingTimers()
                } label: {
                    Text("DETENER ALARMA")
                        .font(.system(size: 20, weight: .black))
                        .foregroundColor(.white)
                        .frame(minWidth: 280, minHeight: 64)
                        .background(SenseTheme.inkDeep)
                        .cornerRadius(16)
                }
                .buttonStyle(.plain)
            }
            .padding(36)
            .senseCard(background: SenseTheme.white, cornerRadius: 28, shadowOpacity: 0.22)
        }
    }
}
