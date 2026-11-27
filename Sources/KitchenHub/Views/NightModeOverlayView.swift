import SwiftUI

/// Ultra-dim Night Mode Overlay (automatic overnight clock)
struct NightModeOverlayView: View {
    @EnvironmentObject var appState: AppState

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "es_AR")
        df.dateFormat = "EEEE d 'de' MMMM"
        return df
    }()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 16) {
                Spacer()

                Text(Self.timeFormatter.string(from: appState.now))
                    .font(.system(size: 132, weight: .thin, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(Color.white.opacity(0.28))

                Text(Self.dateFormatter.string(from: appState.now).capitalized)
                    .font(.system(size: 26, weight: .light))
                    .foregroundColor(Color.white.opacity(0.20))

                if let next = appState.nextUpcomingEvent {
                    Text("Próximo: \(next.title)")
                        .font(.system(size: 18))
                        .foregroundColor(Color.white.opacity(0.18))
                        .padding(.top, 10)
                }

                Spacer()

                Text("Tocá la pantalla para despertar")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.16))
                    .padding(.bottom, 24)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            appState.wakeFromNightMode()
        }
    }
}

/// Ambient / Cuadro Display Mode inspired by Sense Hub & DAKboard (deep indigo Sense gradient + giant clock + weather + next event)
struct AmbientDisplayOverlayView: View {
    @EnvironmentObject var appState: AppState

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df
    }()

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "es_AR")
        df.dateFormat = "EEEE, d 'de' MMMM"
        return df
    }()

    var body: some View {
        ZStack {
            // Exact getsense.ai deep indigo brand gradient
            LinearGradient(
                colors: [Color(hex: "343B7D"), Color(hex: "20265D")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 20) {
                HStack {
                    Text(appState.familyName)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.75))
                    Spacer()
                    if let w = appState.weather {
                        HStack(spacing: 10) {
                            Image(systemName: w.sfSymbol)
                                .font(.system(size: 28))
                                .foregroundColor(Color(hex: "FCE08B"))
                            Text("\(Int(round(w.temperatureC)))° · \(w.cityName)")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(.white)
                        }
                    }
                }
                .padding(.horizontal, 36)
                .padding(.top, 28)

                Spacer()

                Text(Self.timeFormatter.string(from: appState.now))
                    .font(.system(size: 150, weight: .light, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.white)

                Text(Self.dateFormatter.string(from: appState.now).capitalized)
                    .font(.system(size: 28, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.82))

                if let next = appState.nextUpcomingEvent {
                    HStack(spacing: 10) {
                        Circle().fill(next.color).frame(width: 10, height: 10)
                        Text("Próximo: \(next.title) (\(next.personName))")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.12))
                    .cornerRadius(999)
                    .padding(.top, 14)
                }

                Spacer()

                Text("Tocá en cualquier lugar para volver al tablero")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.5))
                    .padding(.bottom, 24)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            appState.registerUserInteraction()
            appState.isAmbientModeActive = false
        }
    }
}
