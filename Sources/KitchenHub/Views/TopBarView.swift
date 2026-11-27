import SwiftUI

/// Exact slim top status bar from getsense.ai iPad Hub
struct TopBarView: View {
    @EnvironmentObject var appState: AppState

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    private static let shortDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "es_AR")
        df.dateFormat = "EEE, d MMM"
        return df
    }()

    var body: some View {
        HStack(spacing: 12) {
            // Left: Time + Family Name
            HStack(spacing: 12) {
                Text(Self.timeFormatter.string(from: appState.now))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(SenseTheme.ink)

                Text(appState.familyName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(SenseTheme.ink)
            }

            Spacer()

            // Center: Compact Date + Wi-Fi indicator
            HStack(spacing: 8) {
                Text(Self.shortDateFormatter.string(from: appState.now).capitalized)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(SenseTheme.ink)

                Circle()
                    .fill(appState.isOnline ? SenseTheme.positive : SenseTheme.danger)
                    .frame(width: 7, height: 7)
                if !appState.isOnline {
                    Text("Sin Wi-Fi")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(SenseTheme.danger)
                }
            }

            Spacer()

            // Right: Utility Icons (Night Mode, Ambient Photo Mode, Converter, Settings)
            HStack(spacing: 10) {
                if let activeTimer = appState.timers.first(where: { $0.isRunning || $0.isRinging }) {
                    Button {
                        appState.selectedSection = .timers
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "timer")
                                .font(.system(size: 12, weight: .bold))
                            Text(activeTimer.formattedRemaining)
                                .font(.system(size: 12, weight: .heavy, design: .monospaced))
                        }
                        .foregroundColor(SenseTheme.kpiAmberFg)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(SenseTheme.kpiAmberBg)
                        .cornerRadius(999)
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    appState.forceNightModePreview = true
                } label: {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 17))
                        .foregroundColor(SenseTheme.inkSoft)
                        .frame(width: 40, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Modo Noche")

                Button {
                    appState.isAmbientModeActive = true
                } label: {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 17))
                        .foregroundColor(SenseTheme.inkSoft)
                        .frame(width: 40, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Modo Cuadro Ambiental")

                Button {
                    appState.showConverterSheet = true
                } label: {
                    Image(systemName: "scalemass.fill")
                        .font(.system(size: 17))
                        .foregroundColor(SenseTheme.inkSoft)
                        .frame(width: 40, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Conversor de cocina")

                Button {
                    appState.showSettingsSheet = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 17))
                        .foregroundColor(SenseTheme.inkDeep)
                        .frame(width: 40, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Ajustes")
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 42)
        .background(Color.white.opacity(0.88))
        .overlay(
            Rectangle()
                .fill(SenseTheme.hairline)
                .frame(height: 1),
            alignment: .bottom
        )
    }
}

/// Weather Detail Sheet in Sense Light Theme
struct WeatherDetailSheetView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("Pronóstico del día")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(SenseTheme.ink)
                Spacer()
                Button {
                    Task { await appState.refreshWeather() }
                } label: {
                    Label("Actualizar", systemImage: "arrow.clockwise")
                        .font(.system(size: 15, weight: .bold))
                        .padding(.horizontal, 16)
                        .frame(height: 44)
                        .background(SenseTheme.kpiBlueBg)
                        .foregroundColor(SenseTheme.kpiBlueFg)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)

                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .bold))
                        .frame(width: 44, height: 44)
                        .background(SenseTheme.surfaceMuted)
                        .foregroundColor(SenseTheme.ink)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }

            if let w = appState.weather {
                HStack(spacing: 20) {
                    Image(systemName: w.sfSymbol)
                        .font(.system(size: 56))
                        .foregroundColor(SenseTheme.starGold)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(w.cityName)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(SenseTheme.ink)
                        Text("\(Int(round(w.temperatureC)))°C · \(w.conditionText)")
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundColor(SenseTheme.owlIndigo)
                        Text("Sensación \(Int(round(w.apparentTemperatureC)))° · Mín \(Int(round(w.todayMinC)))° / Máx \(Int(round(w.todayMaxC)))° · Lluvia \(w.precipitationChancePct)%")
                            .font(.system(size: 14))
                            .foregroundColor(SenseTheme.inkSoft)
                    }
                    Spacer()
                }
                .padding(18)
                .senseCard(background: SenseTheme.paper)

                HStack(spacing: 10) {
                    ForEach(w.hourlyForecast) { slot in
                        VStack(spacing: 8) {
                            Text(slot.hourLabel)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(SenseTheme.inkSoft)
                            Image(systemName: WeatherCodeHelper.symbol(for: slot.weatherCode, isDay: true))
                                .font(.system(size: 24))
                                .foregroundColor(SenseTheme.starGold)
                            Text("\(Int(round(slot.temperatureC)))°")
                                .font(.system(size: 22, weight: .heavy, design: .rounded))
                                .foregroundColor(SenseTheme.ink)
                            Text("💧 \(slot.precipitationPct)%")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(SenseTheme.kpiBlueFg)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .senseCard(background: SenseTheme.white, cornerRadius: 16)
                    }
                }
            } else {
                Text("No se pudo cargar el clima. Revisá tu conexión a Wi-Fi.")
                    .foregroundColor(SenseTheme.inkSoft)
                    .padding(40)
            }

            Spacer()
        }
        .padding(22)
        #if os(macOS)
        .frame(width: 680, height: 420)
        #else
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #endif
        .background(SenseTheme.canvas)
    }
}
