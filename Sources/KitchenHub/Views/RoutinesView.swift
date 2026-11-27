import SwiftUI

/// Hearth Display & Sense inspired Routines & Rewards view with progress bar, star points, and automatic resets
struct RoutinesView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedFilter: RoutineFrequency? = nil
    @State private var newRoutineTitle: String = ""
    @State private var newAssignee: String = "Familia"
    @State private var newFrequency: RoutineFrequency = .morning
    @State private var newStars: Int = 1

    var filteredRoutines: [HouseholdRoutine] {
        guard let f = selectedFilter else { return appState.routines }
        return appState.routines.filter { $0.frequency == f }
    }

    var body: some View {
        VStack(spacing: 14) {
            // Header + Star Counter (Hearth / Sense rewards feel)
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Rutinas del Hogar")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(SenseTheme.ink)
                    Text("Se reinician automáticamente cada mañana / semana")
                        .font(.system(size: 13))
                        .foregroundColor(SenseTheme.inkSoft)
                }

                Spacer()

                HStack(spacing: 8) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 20))
                        .foregroundColor(SenseTheme.starGold)
                    Text("\(appState.completedStarsCount) estrellas hoy")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundColor(SenseTheme.kpiAmberFg)
                }
                .padding(.horizontal, 16)
                .frame(height: 44)
                .background(SenseTheme.kpiAmberBg)
                .cornerRadius(999)
            }

            // Filter Pills (Todas / Mañana / Noche / Diaria / Semanal)
            HStack(spacing: 8) {
                filterPill(title: "Todas", freq: nil)
                ForEach(RoutineFrequency.allCases) { freq in
                    filterPill(title: freq.rawValue, freq: freq)
                }
                Spacer()
            }

            // Quick Add Routine
            HStack(spacing: 8) {
                TextField("Nueva rutina (ej. Ordenar juguetes)...", text: $newRoutineTitle)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .foregroundColor(SenseTheme.ink)
                    .padding(.horizontal, 12)
                    .frame(height: 46)
                    .background(SenseTheme.paper)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(SenseTheme.hairline, lineWidth: 1))
                    .onSubmit { addRoutine() }

                TextField("Quién", text: $newAssignee)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(SenseTheme.ink)
                    .padding(.horizontal, 10)
                    .frame(width: 110, height: 46)
                    .background(SenseTheme.paper)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(SenseTheme.hairline, lineWidth: 1))

                Button {
                    let all = RoutineFrequency.allCases
                    if let idx = all.firstIndex(of: newFrequency) {
                        newFrequency = all[(idx + 1) % all.count]
                    }
                } label: {
                    Text(newFrequency.rawValue)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SenseTheme.owlIndigo)
                        .padding(.horizontal, 12)
                        .frame(height: 46)
                        .background(SenseTheme.kpiPurpleBg)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)

                Button { addRoutine() } label: {
                    Text("+ Agregar")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 46)
                        .background(SenseTheme.inkDeep)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }

            // Routines Grid
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 340), spacing: 12)], spacing: 12) {
                    ForEach(filteredRoutines) { routine in
                        HStack(spacing: 12) {
                            Button {
                                appState.toggleRoutine(routine.id)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: routine.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 28, weight: .bold))
                                        .foregroundColor(routine.isCompleted ? SenseTheme.positive : SenseTheme.inkMuted)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(routine.title)
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundColor(routine.isCompleted ? SenseTheme.inkMuted : SenseTheme.ink)
                                            .strikethrough(routine.isCompleted)
                                        HStack(spacing: 6) {
                                            Text(routine.assignee)
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundColor(SenseTheme.kpiBlueFg)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 2)
                                                .background(SenseTheme.kpiBlueBg)
                                                .cornerRadius(999)

                                            Text(routine.frequency.rawValue)
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundColor(SenseTheme.inkSoft)

                                            Text("★ \(routine.stars)")
                                                .font(.system(size: 11, weight: .heavy))
                                                .foregroundColor(SenseTheme.starGold)
                                        }
                                    }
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
                                    .foregroundColor(SenseTheme.inkMuted)
                                    .frame(width: 34, height: 34)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(14)
                        .frame(minHeight: 68)
                        .background(routine.isCompleted ? SenseTheme.positiveBg.opacity(0.6) : SenseTheme.paper)
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(SenseTheme.hairline, lineWidth: 1))
                    }
                }
            }
        }
        .padding(20)
        .senseCard(background: SenseTheme.white, cornerRadius: 22)
    }

    private func filterPill(title: String, freq: RoutineFrequency?) -> some View {
        let sel = selectedFilter == freq
        return Button {
            selectedFilter = freq
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(sel ? .white : SenseTheme.inkSoft)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(sel ? SenseTheme.inkDeep : SenseTheme.paper)
                .cornerRadius(999)
        }
        .buttonStyle(.plain)
    }

    private func addRoutine() {
        let clean = newRoutineTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        appState.routines.append(HouseholdRoutine(
            title: clean,
            assignee: newAssignee.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Familia" : newAssignee,
            stars: newStars,
            frequency: newFrequency
        ))
        newRoutineTitle = ""
    }
}
