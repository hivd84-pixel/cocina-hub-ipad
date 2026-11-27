import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        GeometryReader { geo in
            ZStack {
                HubTheme.background.ignoresSafeArea()

                VStack(spacing: 14) {
                    TopBarView()
                        .frame(height: 86)

                    // Fixed 60% left (Calendar) / 40% right (Shopping, Menu, Notes, Routines)
                    HStack(spacing: 14) {
                        CalendarPanelView()
                            .frame(width: (geo.size.width - 42) * 0.59)

                        RightPanelContainerView()
                            .frame(maxWidth: .infinity)
                    }
                    .frame(maxHeight: .infinity)
                }
                .padding(14)

                // Toast notification banner
                if let toast = appState.statusToast {
                    VStack {
                        Spacer()
                        Text(toast)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 12)
                            .background(Color.black.opacity(0.85))
                            .cornerRadius(14)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(HubTheme.accent.opacity(0.6), lineWidth: 1)
                            )
                            .padding(.bottom, 22)
                    }
                    .transition(.opacity)
                    .zIndex(20)
                }

                // Loud ringing timer full-banner alert
                if appState.hasRingingTimer {
                    RingingTimerBannerView()
                        .zIndex(30)
                }

                // Automatic Night Mode overlay
                if appState.isNightModeActive {
                    NightModeOverlayView()
                        .transition(.opacity)
                        .zIndex(40)
                }
            }
        }
        .sheet(isPresented: $appState.showTimersSheet) {
            TimersSheetView().environmentObject(appState)
        }
        .sheet(isPresented: $appState.showConverterSheet) {
            UnitConverterView().environmentObject(appState)
        }
        .sheet(isPresented: $appState.showSettingsSheet) {
            SettingsView().environmentObject(appState)
        }
        .sheet(isPresented: $appState.showWeatherSheet) {
            WeatherDetailSheetView().environmentObject(appState)
        }
    }
}

struct RightPanelContainerView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 10) {
            // Large touch-friendly tab switcher (>= 56pt height)
            HStack(spacing: 6) {
                ForEach(RightPanelTab.allCases) { tab in
                    let selected = appState.selectedRightTab == tab
                    Button {
                        appState.selectedRightTab = tab
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 16, weight: .bold))
                            Text(tab.rawValue)
                                .font(.system(size: 15, weight: .bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .foregroundColor(selected ? Color.black : HubTheme.textSecondary)
                        .background(selected ? HubTheme.accent : HubTheme.surfaceElevated)
                        .cornerRadius(14)
                    }
                    .buttonStyle(.plain)
                }
            }

            Group {
                switch appState.selectedRightTab {
                case .shopping:
                    ShoppingListView()
                case .menu:
                    WeeklyMenuView()
                case .notes:
                    StickyNotesView()
                case .routines:
                    RoutinesView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(12)
        .kitchenCard()
    }
}

struct RingingTimerBannerView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        let ringingNames = appState.timers.filter { $0.isRinging }.map { $0.label }.joined(separator: ", ")
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 24) {
                Image(systemName: "alarm.waves.left.and.right.fill")
                    .font(.system(size: 72))
                    .foregroundColor(HubTheme.accentWarm)

                Text("¡TIEMPO CUMPLIDO!")
                    .font(.system(size: 36, weight: .black))
                    .foregroundColor(.white)

                Text(ringingNames)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(HubTheme.accentWarm)

                Button {
                    appState.stopAllRingingTimers()
                } label: {
                    Text("DETENER ALARMA")
                        .font(.system(size: 24, weight: .black))
                        .foregroundColor(.black)
                        .frame(minWidth: 300, minHeight: 72)
                        .background(HubTheme.accentWarm)
                        .cornerRadius(18)
                }
                .buttonStyle(.plain)
            }
            .padding(40)
            .kitchenCard(background: HubTheme.surfaceElevated, cornerRadius: 26)
        }
    }
}
