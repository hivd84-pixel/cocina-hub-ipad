import SwiftUI

struct RoutinesView: View {
    @EnvironmentObject var appState: AppState
    @State private var newRoutineTitle: String = ""
    @State private var newFrequency: RoutineFrequency = .daily

    var body: some View {
        VStack(spacing: 10) {
            // Quick Add Routine
            HStack(spacing: 8) {
                TextField("Nueva rutina...", text: $newRoutineTitle)
                    .textFieldStyle(.plain)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(HubTheme.textPrimary)
                    .padding(.horizontal, 12)
                    .frame(height: 50)
                    .background(HubTheme.surfaceElevated)
                    .cornerRadius(12)
                    .onSubmit { addRoutine() }

                Button {
                    newFrequency = (newFrequency == .daily) ? .weekly : .daily
                } label: {
                    Text(newFrequency.rawValue)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(HubTheme.accent)
                        .padding(.horizontal, 10)
                        .frame(height: 50)
                        .background(HubTheme.surfaceElevated)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)

                Button { addRoutine() } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .black))
                        .foregroundColor(.black)
                        .frame(width: 50, height: 50)
                        .background(HubTheme.success)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    routineSection(title: "DIARIAS (se reinician cada mañana)", freq: .daily)
                    routineSection(title: "SEMANALES (se reinician cada semana)", freq: .weekly)
                }
            }
        }
    }

    @ViewBuilder
    private func routineSection(title: String, freq: RoutineFrequency) -> some View {
        let items = appState.routines.filter { $0.frequency == freq }
        if !items.isEmpty {
            Text(title)
                .font(.system(size: 11, weight: .heavy))
                .foregroundColor(HubTheme.textSecondary)
                .padding(.top, 4)

            ForEach(items) { routine in
                HStack(spacing: 12) {
                    Button {
                        appState.toggleRoutine(routine.id)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: routine.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(routine.isCompleted ? HubTheme.success : HubTheme.textSecondary)
                            Text(routine.title)
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(routine.isCompleted ? HubTheme.textSecondary : HubTheme.textPrimary)
                                .strikethrough(routine.isCompleted)
                                .multilineTextAlignment(.leading)
                            Spacer()
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        appState.routines.removeAll { $0.id == routine.id }
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 14))
                            .foregroundColor(HubTheme.textSecondary.opacity(0.6))
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(minHeight: 56)
                .background(HubTheme.surfaceElevated.opacity(routine.isCompleted ? 0.45 : 0.95))
                .cornerRadius(14)
            }
        }
    }

    private func addRoutine() {
        let clean = newRoutineTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        appState.routines.append(HouseholdRoutine(title: clean, frequency: newFrequency))
        newRoutineTitle = ""
    }
}
