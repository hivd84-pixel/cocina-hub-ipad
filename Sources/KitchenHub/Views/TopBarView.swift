import SwiftUI

struct TopBarView: View {
    @EnvironmentObject var appState: AppState

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    private static let secondsFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = ":ss"
        return df
    }()

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "es_AR")
        df.dateFormat = "EEEE d 'de' MMMM"
        return df
    }()

    var body: some View {
        HStack(spacing: 14) {
            // Big Clock + Date (legible from 2 meters)
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(Self.timeFormatter.string(from: appState.now))
                        .font(.system(size: 52, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(HubTheme.textPrimary)
                    Text(Self.secondsFormatter.string(from: appState.now))
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(HubTheme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(Self.dateFormatter.string(from: appState.now).capitalized)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(HubTheme.textPrimary)
                        .lineLimit(1)

                    HStack(spacing: 8) {
                        Circle()
                            .fill(appState.isOnline ? HubTheme.success : HubTheme.danger)
                            .frame(width: 9, height: 9)
                        Text(appState.isOnline ? "Wi-Fi conectado" : "Sin Wi-Fi · Reintentando")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(appState.isOnline ? HubTheme.textSecondary : HubTheme.danger)
                    }
                }
            }

            Spacer()

            // Weather Pill (Open-Meteo, tap for hourly forecast)
            Button {
                appState.showWeatherSheet = true
            } label: {
                HStack(spacing: 10) {
                    if let w = appState.weather {
                        Image(systemName: w.sfSymbol)
                            .font(.system(size: 30))
                            .foregroundColor(HubTheme.accentWarm)
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text("\(Int(round(w.temperatureC)))°")
                                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                                    .foregroundColor(HubTheme.textPrimary)
                                Text("\(Int(round(w.todayMinC)))° / \(Int(round(w.todayMaxC)))°")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(HubTheme.textSecondary)
                            }
                            Text("\(w.cityName) · \(w.conditionText)")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(HubTheme.textSecondary)
                                .lineLimit(1)
                        }
                    } else {
                        ProgressView()
                            .scaleEffect(0.85)
                        Text("Cargando clima...")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(HubTheme.textSecondary)
                    }
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 62)
                .background(HubTheme.surfaceElevated)
                .cornerRadius(14)
            }
            .buttonStyle(.plain)

            // Timers Button (shows live countdown if active!)
            Button {
                appState.showTimersSheet = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "timer")
                        .font(.system(size: 22, weight: .bold))
                    if let firstActive = appState.timers.first(where: { $0.isRunning || $0.isRinging }) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(firstActive.formattedRemaining)
                                .font(.system(size: 18, weight: .heavy, design: .monospaced))
                            Text(appState.activeTimersCount > 1 ? "+\(appState.activeTimersCount - 1) más" : firstActive.label)
                                .font(.system(size: 11, weight: .semibold))
                                .lineLimit(1)
                        }
                    } else {
                        Text("Timers")
                            .font(.system(size: 16, weight: .bold))
                    }
                }
                .foregroundColor(appState.activeTimersCount > 0 ? .black : HubTheme.textPrimary)
                .padding(.horizontal, 14)
                .frame(minWidth: 96, minHeight: 62)
                .background(appState.activeTimersCount > 0 ? HubTheme.accentWarm : HubTheme.surfaceElevated)
                .cornerRadius(14)
            }
            .buttonStyle(.plain)

            // Kitchen Unit Converter Button
            Button {
                appState.showConverterSheet = true
            } label: {
                Image(systemName: "scalemass.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(HubTheme.textPrimary)
                    .frame(width: 60, height: 62)
                    .background(HubTheme.surfaceElevated)
                    .cornerRadius(14)
            }
            .buttonStyle(.plain)
            .help("Conversor de cocina")

            // Settings Button
            Button {
                appState.showSettingsSheet = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(HubTheme.textPrimary)
                    .frame(width: 60, height: 62)
                    .background(HubTheme.surfaceElevated)
                    .cornerRadius(14)
            }
            .buttonStyle(.plain)
            .help("Ajustes")
        }
        .padding(.horizontal, 16)
        .kitchenCard()
    }
}

struct WeatherDetailSheetView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("Pronóstico del día")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(HubTheme.textPrimary)
                Spacer()
                Button {
                    Task { await appState.refreshWeather() }
                } label: {
                    Label("Actualizar", systemImage: "arrow.clockwise")
                        .font(.system(size: 16, weight: .bold))
                        .padding(.horizontal, 16)
                        .frame(minHeight: 48)
                        .background(HubTheme.surfaceElevated)
                        .foregroundColor(HubTheme.accent)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)

                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .bold))
                        .frame(width: 48, height: 48)
                        .background(HubTheme.surfaceElevated)
                        .foregroundColor(HubTheme.textPrimary)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }

            if let w = appState.weather {
                HStack(spacing: 20) {
                    Image(systemName: w.sfSymbol)
                        .font(.system(size: 64))
                        .foregroundColor(HubTheme.accentWarm)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(w.cityName)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(HubTheme.textPrimary)
                        Text("\(Int(round(w.temperatureC)))°C · \(w.conditionText)")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(HubTheme.accent)
                        Text("Sensación \(Int(round(w.apparentTemperatureC)))° · Mín \(Int(round(w.todayMinC)))° / Máx \(Int(round(w.todayMaxC)))° · Lluvia \(w.precipitationChancePct)%")
                            .font(.system(size: 15))
                            .foregroundColor(HubTheme.textSecondary)
                    }
                    Spacer()
                }
                .padding(18)
                .kitchenCard(background: HubTheme.surfaceElevated)

                HStack(spacing: 12) {
                    ForEach(w.hourlyForecast) { slot in
                        VStack(spacing: 8) {
                            Text(slot.hourLabel)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(HubTheme.textSecondary)
                            Image(systemName: WeatherCodeHelper.symbol(for: slot.weatherCode, isDay: true))
                                .font(.system(size: 26))
                                .foregroundColor(HubTheme.accentWarm)
                            Text("\(Int(round(slot.temperatureC)))°")
                                .font(.system(size: 22, weight: .heavy, design: .rounded))
                                .foregroundColor(HubTheme.textPrimary)
                            Text("💧 \(slot.precipitationPct)%")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(HubTheme.accent)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .kitchenCard(background: HubTheme.surfaceElevated)
                    }
                }
            } else {
                Text("No se pudo cargar el clima. Revisá tu conexión a Wi-Fi.")
                    .foregroundColor(HubTheme.textSecondary)
                    .padding(40)
            }

            Spacer()
        }
        .padding(24)
        .frame(minWidth: 660, minHeight: 420)
        .background(HubTheme.background)
    }
}
