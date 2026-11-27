import SwiftUI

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
                    .font(.system(size: 130, weight: .thin, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(Color.white.opacity(0.28))

                Text(Self.dateFormatter.string(from: appState.now).capitalized)
                    .font(.system(size: 26, weight: .light))
                    .foregroundColor(Color.white.opacity(0.20))

                if let next = appState.nextUpcomingEvent {
                    Text("Próximo: \(next.title)")
                        .font(.system(size: 18, weight: .regular))
                        .foregroundColor(Color.white.opacity(0.18))
                        .padding(.top, 12)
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
