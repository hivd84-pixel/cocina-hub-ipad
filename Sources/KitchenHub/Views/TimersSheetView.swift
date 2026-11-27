import SwiftUI

struct TimersInlineView: View {
    @EnvironmentObject var appState: AppState
    @State private var customLabel: String = ""
    @State private var customMinutes: Int = 10
    @State private var customSeconds: Int = 0

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Temporizadores de Cocina")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(SenseTheme.ink)
                    Text("Tocá un preset para iniciar al instante · Podés correr varios a la vez")
                        .font(.system(size: 13))
                        .foregroundColor(SenseTheme.inkSoft)
                }
                Spacer()
                if appState.hasRingingTimer {
                    Button { appState.stopAllRingingTimers() } label: {
                        Text("Silenciar Alarma")
                            .font(.system(size: 15, weight: .black))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                            .frame(height: 44)
                            .background(SenseTheme.danger)
                            .cornerRadius(999)
                    }
                    .buttonStyle(.plain)
                }
            }

            // 1-Tap Quick Presets
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 10)], spacing: 10) {
                ForEach(appState.timerPresets) { preset in
                    Button {
                        appState.startTimer(label: preset.label, totalSeconds: preset.minutes * 60)
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: preset.icon)
                                .font(.system(size: 22))
                                .foregroundColor(SenseTheme.kpiAmberFg)
                            Text(preset.label)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(SenseTheme.ink)
                            Text("\(preset.minutes) min")
                                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                                .foregroundColor(SenseTheme.owlIndigo)
                        }
                        .frame(maxWidth: .infinity, minHeight: 84)
                        .background(SenseTheme.kpiAmberBg.opacity(0.65))
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(SenseTheme.hairline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            // Custom Timer Bar
            HStack(spacing: 10) {
                TextField("Nombre (ej. Milanesas)", text: $customLabel)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .foregroundColor(SenseTheme.ink)
                    .padding(.horizontal, 12)
                    .frame(height: 48)
                    .background(SenseTheme.paper)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(SenseTheme.hairline, lineWidth: 1))

                HStack(spacing: 6) {
                    Button { customMinutes = max(0, customMinutes - 1) } label: {
                        Image(systemName: "minus").frame(width: 38, height: 44).background(SenseTheme.paper).cornerRadius(10)
                    }.buttonStyle(.plain)
                    Text("\(customMinutes)m")
                        .font(.system(size: 17, weight: .heavy, design: .monospaced))
                        .frame(minWidth: 44)
                    Button { customMinutes = min(180, customMinutes + 1) } label: {
                        Image(systemName: "plus").frame(width: 38, height: 44).background(SenseTheme.paper).cornerRadius(10)
                    }.buttonStyle(.plain)
                }
                .foregroundColor(SenseTheme.ink)

                HStack(spacing: 6) {
                    Button { customSeconds = (customSeconds == 0) ? 45 : customSeconds - 15 } label: {
                        Image(systemName: "minus").frame(width: 38, height: 44).background(SenseTheme.paper).cornerRadius(10)
                    }.buttonStyle(.plain)
                    Text("\(customSeconds)s")
                        .font(.system(size: 17, weight: .heavy, design: .monospaced))
                        .frame(minWidth: 40)
                    Button { customSeconds = (customSeconds + 15) % 60 } label: {
                        Image(systemName: "plus").frame(width: 38, height: 44).background(SenseTheme.paper).cornerRadius(10)
                    }.buttonStyle(.plain)
                }
                .foregroundColor(SenseTheme.ink)

                Button {
                    let total = customMinutes * 60 + customSeconds
                    guard total > 0 else { return }
                    let label = customLabel.trimmingCharacters(in: .whitespacesAndNewlines)
                    appState.startTimer(label: label.isEmpty ? "Timer \(customMinutes)m" : label, totalSeconds: total)
                    customLabel = ""
                } label: {
                    Text("Iniciar")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 22)
                        .frame(height: 48)
                        .background(SenseTheme.inkDeep)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }

            // Active Timers
            ScrollView {
                LazyVStack(spacing: 10) {
                    if appState.timers.isEmpty {
                        Text("No hay temporizadores activos · Tocá un botón rápido arriba para empezar")
                            .font(.system(size: 15))
                            .foregroundColor(SenseTheme.inkMuted)
                            .padding(.vertical, 36)
                    } else {
                        ForEach(appState.timers) { timer in
                            HStack(spacing: 14) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(timer.label)
                                        .font(.system(size: 19, weight: .bold))
                                        .foregroundColor(SenseTheme.ink)
                                    ProgressView(value: timer.progress)
                                        .tint(timer.isRinging ? SenseTheme.danger : SenseTheme.owlIndigo)
                                }

                                Text(timer.formattedRemaining)
                                    .font(.system(size: 32, weight: .heavy, design: .monospaced))
                                    .foregroundColor(timer.isRinging ? SenseTheme.danger : SenseTheme.ink)
                                    .frame(minWidth: 110, alignment: .trailing)

                                Button { appState.toggleTimer(timer.id) } label: {
                                    Image(systemName: timer.isRinging ? "bell.slash.fill" : (timer.isRunning ? "pause.fill" : "play.fill"))
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(.white)
                                        .frame(width: 48, height: 48)
                                        .background(timer.isRinging ? SenseTheme.danger : SenseTheme.inkDeep)
                                        .cornerRadius(12)
                                }
                                .buttonStyle(.plain)

                                Button { appState.resetTimer(timer.id) } label: {
                                    Image(systemName: "arrow.counterclockwise")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(SenseTheme.ink)
                                        .frame(width: 44, height: 48)
                                        .background(SenseTheme.white)
                                        .cornerRadius(12)
                                }
                                .buttonStyle(.plain)

                                Button { appState.dismissTimer(timer.id) } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(SenseTheme.danger)
                                        .frame(width: 44, height: 48)
                                        .background(SenseTheme.white)
                                        .cornerRadius(12)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(14)
                            .background(SenseTheme.paper)
                            .cornerRadius(16)
                        }
                    }
                }
            }
        }
        .padding(20)
        .senseCard(background: SenseTheme.white, cornerRadius: 22)
    }
}
