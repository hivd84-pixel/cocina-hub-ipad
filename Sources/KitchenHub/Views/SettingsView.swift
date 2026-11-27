import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var newName: String = ""
    @State private var newInitials: String = ""
    @State private var newICS: String = ""
    @State private var newColorHex: String = HubTheme.personPalette[0]

    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Label("Ajustes de Cocina Hub", systemImage: "gearshape.fill")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(HubTheme.textPrimary)
                Spacer()
                Button { dismiss() } label: {
                    Text("Listo")
                        .font(.system(size: 17, weight: .black))
                        .foregroundColor(.black)
                        .padding(.horizontal, 22)
                        .frame(height: 48)
                        .background(HubTheme.accent)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // 1. Google Calendar Accounts
                    VStack(alignment: .leading, spacing: 12) {
                        Text("1. CALENDARIOS DE GOOGLE (.ICS)")
                            .font(.system(size: 13, weight: .black))
                            .foregroundColor(HubTheme.accent)

                        Text("En Google Calendar web (PC): Configuración → seleccioná el calendario → \"Dirección secreta en formato iCal\" → copiá y pegá el link acá.")
                            .font(.system(size: 14))
                            .foregroundColor(HubTheme.textSecondary)

                        // Existing accounts
                        ForEach(appState.calendarAccounts) { acc in
                            HStack(spacing: 12) {
                                Text(acc.initials)
                                    .font(.system(size: 14, weight: .black))
                                    .foregroundColor(.black)
                                    .frame(width: 38, height: 38)
                                    .background(acc.color)
                                    .cornerRadius(10)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(acc.name)
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(HubTheme.textPrimary)
                                    Text(acc.icsURL)
                                        .font(.system(size: 12))
                                        .foregroundColor(HubTheme.textSecondary)
                                        .lineLimit(1)
                                }

                                Spacer()

                                Button {
                                    appState.calendarAccounts.removeAll { $0.id == acc.id }
                                    Task { await appState.refreshCalendar() }
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundColor(HubTheme.danger)
                                        .frame(width: 40, height: 40)
                                        .background(HubTheme.background)
                                        .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(10)
                            .background(HubTheme.surfaceElevated)
                            .cornerRadius(12)
                        }

                        // Add new account form
                        VStack(spacing: 10) {
                            HStack(spacing: 8) {
                                TextField("Persona (ej. Mamá)", text: $newName)
                                    .textFieldStyle(.plain)
                                    .padding(12)
                                    .background(HubTheme.background)
                                    .foregroundColor(HubTheme.textPrimary)
                                    .cornerRadius(10)

                                TextField("Iniciales (ej. MA)", text: $newInitials)
                                    .textFieldStyle(.plain)
                                    .padding(12)
                                    .frame(width: 140)
                                    .background(HubTheme.background)
                                    .foregroundColor(HubTheme.textPrimary)
                                    .cornerRadius(10)

                                HStack(spacing: 6) {
                                    ForEach(HubTheme.personPalette, id: \.self) { hex in
                                        Button { newColorHex = hex } label: {
                                            Circle()
                                                .fill(Color(hex: hex))
                                                .frame(width: 28, height: 28)
                                                .overlay(Circle().stroke(Color.white, lineWidth: newColorHex == hex ? 3 : 0))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            HStack(spacing: 8) {
                                TextField("Pegá el link https://calendar.google.com/calendar/ical/...", text: $newICS)
                                    .textFieldStyle(.plain)
                                    .padding(12)
                                    .background(HubTheme.background)
                                    .foregroundColor(HubTheme.textPrimary)
                                    .cornerRadius(10)

                                Button {
                                    addCalendarAccount()
                                } label: {
                                    Text("Agregar")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(.black)
                                        .padding(.horizontal, 18)
                                        .frame(height: 44)
                                        .background(HubTheme.success)
                                        .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(12)
                        .background(HubTheme.surfaceElevated)
                        .cornerRadius(14)

                        Toggle("Mostrar eventos de ejemplo si no hay calendarios cargados", isOn: $appState.showDemoCalendarEvents)
                            .foregroundColor(HubTheme.textPrimary)
                    }
                    .padding(16)
                    .kitchenCard()

                    // 2. DOC SUPER Shopping List Sync
                    VStack(alignment: .leading, spacing: 10) {
                        Text("2. LISTA DE COMPRAS (DOC SUPER)")
                            .font(.system(size: 13, weight: .black))
                            .foregroundColor(HubTheme.accent)

                        HStack(spacing: 8) {
                            TextField("URL de DOC SUPER", text: $appState.shoppingApiUrl)
                                .textFieldStyle(.plain)
                                .padding(12)
                                .background(HubTheme.surfaceElevated)
                                .foregroundColor(HubTheme.textPrimary)
                                .cornerRadius(10)

                            Button {
                                Task {
                                    await appState.refreshShopping(silent: false)
                                    appState.showToast("Lista sincronizada con DOC SUPER")
                                }
                            } label: {
                                Text("Probar")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 16)
                                    .frame(height: 44)
                                    .background(HubTheme.accent)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                    .kitchenCard()

                    // 3. Weather Location
                    VStack(alignment: .leading, spacing: 10) {
                        Text("3. CLIMA (OPEN-METEO)")
                            .font(.system(size: 13, weight: .black))
                            .foregroundColor(HubTheme.accent)

                        Text("Dejá el campo vacío para detectar tu ciudad automáticamente por IP.")
                            .font(.system(size: 14))
                            .foregroundColor(HubTheme.textSecondary)

                        HStack(spacing: 8) {
                            TextField("Ciudad manual (opcional, ej. Buenos Aires)", text: $appState.manualCity)
                                .textFieldStyle(.plain)
                                .padding(12)
                                .background(HubTheme.surfaceElevated)
                                .foregroundColor(HubTheme.textPrimary)
                                .cornerRadius(10)

                            Button {
                                Task {
                                    await appState.refreshWeather()
                                    appState.showToast("Clima actualizado")
                                }
                            } label: {
                                Text("Actualizar")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 16)
                                    .frame(height: 44)
                                    .background(HubTheme.accent)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                    .kitchenCard()

                    // 4. Night Mode
                    VStack(alignment: .leading, spacing: 10) {
                        Text("4. MODO NOCHE AUTOMÁTICO")
                            .font(.system(size: 13, weight: .black))
                            .foregroundColor(HubTheme.accent)

                        Toggle("Activar reloj tenue oscuro en horario nocturno", isOn: $appState.nightModeEnabled)
                            .foregroundColor(HubTheme.textPrimary)

                        HStack(spacing: 20) {
                            Stepper("Inicio: \(appState.nightStartHour):00 hs", value: $appState.nightStartHour, in: 18...23)
                                .foregroundColor(HubTheme.textPrimary)
                            Stepper("Fin: \(appState.nightEndHour):00 hs", value: $appState.nightEndHour, in: 4...11)
                                .foregroundColor(HubTheme.textPrimary)
                        }

                        Button {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                appState.forceNightModePreview = true
                            }
                        } label: {
                            Label("Probar Modo Noche ahora", systemImage: "moon.zzz.fill")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(HubTheme.textPrimary)
                                .padding(.horizontal, 16)
                                .frame(height: 46)
                                .background(HubTheme.surfaceElevated)
                                .cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(16)
                    .kitchenCard()
                }
            }
        }
        .padding(24)
        .frame(minWidth: 740, minHeight: 580)
        .background(HubTheme.background)
    }

    private func addCalendarAccount() {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        let url = newICS.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !url.isEmpty else { return }

        let initialsRaw = newInitials.trimmingCharacters(in: .whitespacesAndNewlines)
        let initials = initialsRaw.isEmpty ? String(name.prefix(2)).uppercased() : String(initialsRaw.prefix(2)).uppercased()

        let acc = CalendarAccount(
            name: name,
            initials: initials,
            colorHex: newColorHex,
            icsURL: url,
            isEnabled: true
        )
        appState.calendarAccounts.append(acc)
        newName = ""
        newInitials = ""
        newICS = ""
        Task { await appState.refreshCalendar() }
        appState.showToast("Calendario agregado: \(name)")
    }
}
