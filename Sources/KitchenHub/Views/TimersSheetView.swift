import SwiftUI

struct TimersSheetView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var customLabel: String = ""
    @State private var customMinutes: Int = 10
    @State private var customSeconds: Int = 0

    var body: some View {
        VStack(spacing: 18) {
            // Header
            HStack {
                Label("Temporizadores de Cocina", systemImage: "timer")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(HubTheme.textPrimary)
                Spacer()
                if appState.hasRingingTimer {
                    Button {
                        appState.stopAllRingingTimers()
                    } label: {
                        Text("Silenciar Alarma")
                            .font(.system(size: 16, weight: .black))
                            .foregroundColor(.black)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 48)
                            .background(HubTheme.accentWarm)
                            .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }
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

            // 1-Tap Quick Presets
            VStack(alignment: .leading, spacing: 8) {
                Text("INICIO RÁPIDO EN 1 TOQUE")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundColor(HubTheme.textSecondary)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 10)], spacing: 10) {
                    ForEach(appState.timerPresets) { preset in
                        Button {
                            appState.startTimer(label: preset.label, totalSeconds: preset.minutes * 60)
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: preset.icon)
                                    .font(.system(size: 22))
                                    .foregroundColor(HubTheme.accentWarm)
                                Text(preset.label)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(HubTheme.textPrimary)
                                Text("\(preset.minutes) min")
                                    .font(.system(size: 14, weight: .heavy, design: .monospaced))
                                    .foregroundColor(HubTheme.accent)
                            }
                            .frame(maxWidth: .infinity, minHeight: 82)
                            .background(HubTheme.surfaceElevated)
                            .cornerRadius(14)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Custom Timer Creator
            HStack(spacing: 12) {
                TextField("Nombre (ej. Milanesas)", text: $customLabel)
                    .textFieldStyle(.plain)
                    .font(.system(size: 16))
                    .foregroundColor(HubTheme.textPrimary)
                    .padding(.horizontal, 12)
                    .frame(height: 52)
                    .background(HubTheme.surfaceElevated)
                    .cornerRadius(12)

                HStack(spacing: 6) {
                    Button { customMinutes = max(0, customMinutes - 1) } label: {
                        Image(systemName: "minus").frame(width: 40, height: 48).background(HubTheme.surfaceElevated).cornerRadius(10)
                    }.buttonStyle(.plain)
                    Text("\(customMinutes)m")
                        .font(.system(size: 18, weight: .heavy, design: .monospaced))
                        .frame(minWidth: 46)
                    Button { customMinutes = min(180, customMinutes + 1) } label: {
                        Image(systemName: "plus").frame(width: 40, height: 48).background(HubTheme.surfaceElevated).cornerRadius(10)
                    }.buttonStyle(.plain)
                }
                .foregroundColor(HubTheme.textPrimary)

                HStack(spacing: 6) {
                    Button { customSeconds = (customSeconds == 0) ? 45 : customSeconds - 15 } label: {
                        Image(systemName: "minus").frame(width: 40, height: 48).background(HubTheme.surfaceElevated).cornerRadius(10)
                    }.buttonStyle(.plain)
                    Text("\(customSeconds)s")
                        .font(.system(size: 18, weight: .heavy, design: .monospaced))
                        .frame(minWidth: 42)
                    Button { customSeconds = (customSeconds + 15) % 60 } label: {
                        Image(systemName: "plus").frame(width: 40, height: 48).background(HubTheme.surfaceElevated).cornerRadius(10)
                    }.buttonStyle(.plain)
                }
                .foregroundColor(HubTheme.textPrimary)

                Button {
                    let total = customMinutes * 60 + customSeconds
                    guard total > 0 else { return }
                    let label = customLabel.trimmingCharacters(in: .whitespacesAndNewlines)
                    appState.startTimer(label: label.isEmpty ? "Timer \(customMinutes)m" : label, totalSeconds: total)
                    customLabel = ""
                } label: {
                    Text("Iniciar")
                        .font(.system(size: 17, weight: .black))
                        .foregroundColor(.black)
                        .padding(.horizontal, 22)
                        .frame(height: 52)
                        .background(HubTheme.success)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }

            // Active Timers List
            ScrollView {
                LazyVStack(spacing: 10) {
                    if appState.timers.isEmpty {
                        Text("No hay temporizadores activos · Tocá un botón rápido arriba para empezar")
                            .font(.system(size: 16))
                            .foregroundColor(HubTheme.textSecondary)
                            .padding(.vertical, 32)
                    } else {
                        ForEach(appState.timers) { timer in
                            HStack(spacing: 14) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(timer.label)
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundColor(timer.isRinging ? HubTheme.accentWarm : HubTheme.textPrimary)
                                    ProgressView(value: timer.progress)
                                        .tint(timer.isRinging ? HubTheme.accentWarm : HubTheme.accent)
                                }

                                Text(timer.formattedRemaining)
                                    .font(.system(size: 34, weight: .heavy, design: .monospaced))
                                    .foregroundColor(timer.isRinging ? HubTheme.accentWarm : HubTheme.textPrimary)
                                    .frame(minWidth: 120, alignment: .trailing)

                                Button {
                                    appState.toggleTimer(timer.id)
                                } label: {
                                    Image(systemName: timer.isRinging ? "bell.slash.fill" : (timer.isRunning ? "pause.fill" : "play.fill"))
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundColor(.black)
                                        .frame(width: 52, height: 52)
                                        .background(timer.isRinging ? HubTheme.accentWarm : HubTheme.accent)
                                        .cornerRadius(12)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    appState.resetTimer(timer.id)
                                } label: {
                                    Image(systemName: "arrow.counterclockwise")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(HubTheme.textPrimary)
                                        .frame(width: 48, height: 52)
                                        .background(HubTheme.background)
                                        .cornerRadius(12)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    appState.dismissTimer(timer.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(HubTheme.danger)
                                        .frame(width: 48, height: 52)
                                        .background(HubTheme.background)
                                        .cornerRadius(12)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(14)
                            .background(HubTheme.surfaceElevated)
                            .cornerRadius(16)
                        }
                    }
                }
            }
        }
        .padding(24)
        .frame(minWidth: 740, minHeight: 540)
        .background(HubTheme.background)
    }
}
