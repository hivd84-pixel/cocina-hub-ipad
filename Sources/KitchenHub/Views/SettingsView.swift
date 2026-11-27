import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var newName: String = ""
    @State private var newInitials: String = ""
    @State private var newICS: String = ""
    @State private var newColorHex: String = SenseTheme.personPalette[0]

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Label("Ajustes de Cocina Hub", systemImage: "gearshape.fill")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(SenseTheme.ink)
                Spacer()
                Button { dismiss() } label: {
                    Text("Listo")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 22)
                        .frame(height: 44)
                        .background(SenseTheme.inkDeep)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // 0. Family Name
                    VStack(alignment: .leading, spacing: 8) {
                        Text("NOMBRE EN EL SALUDO")
                            .font(.system(size: 12, weight: .black))
                            .foregroundColor(SenseTheme.owlIndigo)
                        TextField("Ej: Familia Díaz", text: $appState.familyName)
                            .textFieldStyle(.plain)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(SenseTheme.ink)
                            .padding(12)
                            .background(SenseTheme.paper)
                            .cornerRadius(10)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(SenseTheme.hairline, lineWidth: 1))
                    }
                    .padding(16)
                    .senseCard(background: SenseTheme.white)

                    // 1. Google Calendar Accounts
                    VStack(alignment: .leading, spacing: 12) {
                        Text("1. CALENDARIOS DE GOOGLE (.ICS)")
                            .font(.system(size: 12, weight: .black))
                            .foregroundColor(SenseTheme.owlIndigo)

                        Text("En Google Calendar web (PC): Configuración → elegí el calendario → \"Dirección secreta en formato iCal\" → pegá el link acá.")
                            .font(.system(size: 13))
                            .foregroundColor(SenseTheme.inkSoft)

                        ForEach(appState.calendarAccounts) { acc in
                            HStack(spacing: 12) {
                                Text(acc.initials)
                                    .font(.system(size: 13, weight: .black))
                                    .foregroundColor(.white)
                                    .frame(width: 36, height: 36)
                                    .background(acc.color)
                                    .clipShape(Circle())

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 8) {
                                        Text(acc.name)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(SenseTheme.ink)
                                        if let status = appState.calendarStatuses[acc.id] {
                                            Text(status)
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundColor(status.hasPrefix("✓") ? SenseTheme.positive : SenseTheme.danger)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 2)
                                                .background(status.hasPrefix("✓") ? SenseTheme.positiveBg : SenseTheme.danger.opacity(0.12))
                                                .cornerRadius(999)
                                        }
                                    }
                                    Text(acc.icsURL)
                                        .font(.system(size: 11))
                                        .foregroundColor(SenseTheme.inkMuted)
                                        .lineLimit(1)
                                }

                                Spacer()

                                Button {
                                    appState.calendarAccounts.removeAll { $0.id == acc.id }
                                    Task { await appState.refreshCalendar() }
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundColor(SenseTheme.danger)
                                        .frame(width: 36, height: 36)
                                        .background(SenseTheme.white)
                                        .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(10)
                            .background(SenseTheme.paper)
                            .cornerRadius(12)
                        }

                        VStack(spacing: 10) {
                            HStack(spacing: 8) {
                                TextField("Persona (ej. Mamá)", text: $newName)
                                    .textFieldStyle(.plain)
                                    .padding(10)
                                    .background(SenseTheme.white)
                                    .foregroundColor(SenseTheme.ink)
                                    .cornerRadius(10)

                                TextField("Iniciales", text: $newInitials)
                                    .textFieldStyle(.plain)
                                    .padding(10)
                                    .frame(width: 110)
                                    .background(SenseTheme.white)
                                    .foregroundColor(SenseTheme.ink)
                                    .cornerRadius(10)

                                HStack(spacing: 6) {
                                    ForEach(SenseTheme.personPalette, id: \.self) { hex in
                                        Button { newColorHex = hex } label: {
                                            Circle()
                                                .fill(Color(hex: hex))
                                                .frame(width: 26, height: 26)
                                                .overlay(Circle().stroke(SenseTheme.inkDeep, lineWidth: newColorHex == hex ? 2.5 : 0))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            HStack(spacing: 8) {
                                TextField("Pegá el link https://calendar.google.com/calendar/ical/...", text: $newICS)
                                    .textFieldStyle(.plain)
                                    .padding(10)
                                    .background(SenseTheme.white)
                                    .foregroundColor(SenseTheme.ink)
                                    .cornerRadius(10)

                                Button { addCalendarAccount() } label: {
                                    Text("Agregar")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 16)
                                        .frame(height: 40)
                                        .background(SenseTheme.inkDeep)
                                        .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(12)
                        .background(SenseTheme.paper)
                        .cornerRadius(14)
                    }
                    .padding(16)
                    .senseCard(background: SenseTheme.white)

                    // 2. DOC SUPER Sync
                    VStack(alignment: .leading, spacing: 10) {
                        Text("2. LISTA DE COMPRAS (DOC SUPER)")
                            .font(.system(size: 12, weight: .black))
                            .foregroundColor(SenseTheme.owlIndigo)

                        HStack(spacing: 8) {
                            TextField("URL de DOC SUPER", text: $appState.shoppingApiUrl)
                                .textFieldStyle(.plain)
                                .padding(10)
                                .background(SenseTheme.paper)
                                .foregroundColor(SenseTheme.ink)
                                .cornerRadius(10)

                            Button {
                                Task {
                                    await appState.refreshShopping(silent: false)
                                    appState.showToast("Sincronizado con DOC SUPER")
                                }
                            } label: {
                                Text("Probar")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 16)
                                    .frame(height: 40)
                                    .background(SenseTheme.positive)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                    .senseCard(background: SenseTheme.white)

                    // 3. Weather
                    VStack(alignment: .leading, spacing: 10) {
                        Text("3. CLIMA (OPEN-METEO)")
                            .font(.system(size: 12, weight: .black))
                            .foregroundColor(SenseTheme.owlIndigo)

                        Text("Dejá vacío para detectar tu ciudad automáticamente por IP.")
                            .font(.system(size: 13))
                            .foregroundColor(SenseTheme.inkSoft)

                        HStack(spacing: 8) {
                            TextField("Ciudad manual (opcional)", text: $appState.manualCity)
                                .textFieldStyle(.plain)
                                .padding(10)
                                .background(SenseTheme.paper)
                                .foregroundColor(SenseTheme.ink)
                                .cornerRadius(10)

                            Button {
                                Task {
                                    await appState.refreshWeather()
                                    appState.showToast("Clima actualizado")
                                }
                            } label: {
                                Text("Actualizar")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 16)
                                    .frame(height: 40)
                                    .background(SenseTheme.inkDeep)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                    .senseCard(background: SenseTheme.white)

                    // 4. Inactivity & Screen Care (3-level system)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("4. INACTIVIDAD Y CUIDADO DE PANTALLA (24/7)")
                            .font(.system(size: 12, weight: .black))
                            .foregroundColor(SenseTheme.owlIndigo)

                        Toggle("Volver solo a \"Hoy\" tras inactividad", isOn: $appState.autoReturnHomeEnabled)
                            .foregroundColor(SenseTheme.ink)

                        if appState.autoReturnHomeEnabled {
                            Stepper("Volver a Hoy luego de: \(appState.autoReturnMinutes) min", value: $appState.autoReturnMinutes, in: 1...15)
                                .foregroundColor(SenseTheme.inkSoft)
                        }

                        Divider()

                        Text("Reposo diurno (cuidado de pantalla LCD):")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(SenseTheme.ink)

                        HStack(spacing: 8) {
                            ForEach(DaytimeIdleMode.allCases) { mode in
                                let sel = appState.daytimeIdleMode == mode
                                Button {
                                    appState.daytimeIdleMode = mode
                                } label: {
                                    Text(mode.rawValue)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(sel ? .white : SenseTheme.inkSoft)
                                        .padding(.horizontal, 10)
                                        .frame(maxWidth: .infinity, minHeight: 38)
                                        .background(sel ? SenseTheme.inkDeep : SenseTheme.paper)
                                        .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if appState.daytimeIdleMode != .none {
                            Stepper("Activar reposo diurno luego de: \(appState.daytimeIdleMinutes) min", value: $appState.daytimeIdleMinutes, in: 5...60, step: 5)
                                .foregroundColor(SenseTheme.inkSoft)
                        }
                    }
                    .padding(16)
                    .senseCard(background: SenseTheme.white)

                    // 5. Night Mode
                    VStack(alignment: .leading, spacing: 10) {
                        Text("5. MODO NOCHE AUTOMÁTICO")
                            .font(.system(size: 12, weight: .black))
                            .foregroundColor(SenseTheme.owlIndigo)

                        Toggle("Activar reloj tenue oscuro en horario nocturno", isOn: $appState.nightModeEnabled)
                            .foregroundColor(SenseTheme.ink)

                        HStack(spacing: 20) {
                            Stepper("Inicio: \(appState.nightStartHour):00 hs", value: $appState.nightStartHour, in: 18...23)
                                .foregroundColor(SenseTheme.ink)
                            Stepper("Fin: \(appState.nightEndHour):00 hs", value: $appState.nightEndHour, in: 4...11)
                                .foregroundColor(SenseTheme.ink)
                        }

                        Button {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                appState.forceNightModePreview = true
                            }
                        } label: {
                            Label("Probar Modo Noche ahora", systemImage: "moon.zzz.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(SenseTheme.inkDeep)
                                .padding(.horizontal, 16)
                                .frame(height: 42)
                                .background(SenseTheme.kpiPurpleBg)
                                .cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(16)
                    .senseCard(background: SenseTheme.white)
                }
            }
        }
        .padding(22)
        #if os(macOS)
        .frame(width: 740, height: 600)
        #else
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #endif
        .background(SenseTheme.canvas)
    }

    private func addCalendarAccount() {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        let url = newICS.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !url.isEmpty else { return }

        let initialsRaw = newInitials.trimmingCharacters(in: .whitespacesAndNewlines)
        let initials = initialsRaw.isEmpty ? String(name.prefix(2)).uppercased() : String(initialsRaw.prefix(2)).uppercased()

        let acc = CalendarAccount(name: name, initials: initials, colorHex: newColorHex, icsURL: url, isEnabled: true)
        appState.calendarAccounts.append(acc)
        newName = ""
        newInitials = ""
        newICS = ""
        Task { await appState.refreshCalendar() }
        appState.showToast("Calendario agregado: \(name)")
    }
}
