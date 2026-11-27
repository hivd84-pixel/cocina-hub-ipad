import SwiftUI

struct WeeklyMenuView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedDay: WeekdayKey = WeekdayKey.today
    @State private var editingSlot: MealSlot? = nil

    enum MealSlot: Identifiable {
        case lunch, dinner
        var id: String { self == .lunch ? "lunch" : "dinner" }
        var title: String { self == .lunch ? "Almuerzo" : "Cena" }
    }

    var currentPlan: DayMealPlan {
        appState.weeklyMenu[selectedDay] ?? DayMealPlan()
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Planificador de Menú Semanal")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(SenseTheme.ink)
                    Text("Organizá almuerzo y cena y mandá los ingredientes directo a tu DOC SUPER")
                        .font(.system(size: 14))
                        .foregroundColor(SenseTheme.inkSoft)
                }
                Spacer()
            }

            // Weekday pills
            HStack(spacing: 8) {
                ForEach(WeekdayKey.allCases) { day in
                    let isSel = selectedDay == day
                    let isToday = WeekdayKey.today == day
                    Button {
                        selectedDay = day
                    } label: {
                        VStack(spacing: 3) {
                            Text(day.rawValue)
                                .font(.system(size: 14, weight: .bold))
                            if isToday {
                                Circle()
                                    .fill(isSel ? Color.white : SenseTheme.starGold)
                                    .frame(width: 6, height: 6)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .foregroundColor(isSel ? .white : SenseTheme.inkSoft)
                        .background(isSel ? SenseTheme.inkDeep : SenseTheme.paper)
                        .cornerRadius(14)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 16) {
                SenseMealCardView(
                    title: "Almuerzo",
                    icon: "sun.max.fill",
                    badgeBg: SenseTheme.kpiAmberBg,
                    badgeFg: SenseTheme.kpiAmberFg,
                    dishName: currentPlan.lunch,
                    ingredients: currentPlan.lunchIngredients,
                    onEdit: { editingSlot = .lunch },
                    onSendToShopping: { appState.sendIngredientsToShopping(currentPlan.lunchIngredients) }
                )

                SenseMealCardView(
                    title: "Cena",
                    icon: "moon.stars.fill",
                    badgeBg: SenseTheme.kpiPurpleBg,
                    badgeFg: SenseTheme.kpiPurpleFg,
                    dishName: currentPlan.dinner,
                    ingredients: currentPlan.dinnerIngredients,
                    onEdit: { editingSlot = .dinner },
                    onSendToShopping: { appState.sendIngredientsToShopping(currentPlan.dinnerIngredients) }
                )
            }

            Spacer()
        }
        .padding(20)
        .senseCard(background: SenseTheme.white, cornerRadius: 22)
        .sheet(item: $editingSlot) { slot in
            EditMealSheet(
                day: selectedDay,
                slotTitle: slot.title,
                initialDish: slot == .lunch ? currentPlan.lunch : currentPlan.dinner,
                initialIngredients: slot == .lunch ? currentPlan.lunchIngredients : currentPlan.dinnerIngredients
            ) { newDish, newIngredients in
                var updated = appState.weeklyMenu[selectedDay] ?? DayMealPlan()
                if slot == .lunch {
                    updated.lunch = newDish
                    updated.lunchIngredients = newIngredients
                } else {
                    updated.dinner = newDish
                    updated.dinnerIngredients = newIngredients
                }
                appState.weeklyMenu[selectedDay] = updated
            }
        }
    }
}

struct SenseMealCardView: View {
    let title: String
    let icon: String
    let badgeBg: Color
    let badgeFg: Color
    let dishName: String
    let ingredients: [String]
    let onEdit: () -> Void
    let onSendToShopping: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(title.uppercased(), systemImage: icon)
                    .font(.system(size: 12, weight: .black))
                    .foregroundColor(badgeFg)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(badgeBg)
                    .cornerRadius(999)
                Spacer()
                Button(action: onEdit) {
                    Label("Editar", systemImage: "pencil")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SenseTheme.ink)
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                        .background(SenseTheme.white)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(SenseTheme.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            Text(dishName.isEmpty ? "Sin definir (tocá Editar)" : dishName)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(dishName.isEmpty ? SenseTheme.inkMuted : SenseTheme.ink)

            if !ingredients.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("INGREDIENTES")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(SenseTheme.inkMuted)
                    Text(ingredients.joined(separator: " · "))
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(SenseTheme.inkSoft)
                }

                Spacer()

                Button(action: onSendToShopping) {
                    Label("Mandar a Compras (DOC SUPER)", systemImage: "cart.badge.plus")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(SenseTheme.positive)
                        .cornerRadius(14)
                }
                .buttonStyle(.plain)
            } else {
                Spacer()
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 260, alignment: .topLeading)
        .background(SenseTheme.paper)
        .cornerRadius(18)
    }
}

struct EditMealSheet: View {
    let day: WeekdayKey
    let slotTitle: String
    @State var dishText: String
    @State var ingredientsText: String
    let onSave: (String, [String]) -> Void
    @Environment(\.dismiss) var dismiss

    init(day: WeekdayKey, slotTitle: String, initialDish: String, initialIngredients: [String], onSave: @escaping (String, [String]) -> Void) {
        self.day = day
        self.slotTitle = slotTitle
        _dishText = State(initialValue: initialDish)
        _ingredientsText = State(initialValue: initialIngredients.joined(separator: ", "))
        self.onSave = onSave
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("\(day.rawValue) · \(slotTitle)")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(SenseTheme.ink)

            VStack(alignment: .leading, spacing: 6) {
                Text("Plato")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(SenseTheme.inkSoft)
                TextField("Ej: Milanesas con ensalada", text: $dishText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 17))
                    .padding(14)
                    .background(SenseTheme.white)
                    .foregroundColor(SenseTheme.ink)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(SenseTheme.hairline, lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Ingredientes (separados por coma)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(SenseTheme.inkSoft)
                TextField("Ej: Milanesas, Lechuga, Tomate", text: $ingredientsText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 17))
                    .padding(14)
                    .background(SenseTheme.white)
                    .foregroundColor(SenseTheme.ink)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(SenseTheme.hairline, lineWidth: 1))
            }

            Spacer()

            HStack(spacing: 12) {
                Button("Cancelar") { dismiss() }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(SenseTheme.inkSoft)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(SenseTheme.surfaceMuted)
                    .cornerRadius(14)
                    .buttonStyle(.plain)

                Button("Guardar") {
                    let parsed = ingredientsText
                        .split(separator: ",")
                        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                        .filter { !$0.isEmpty }
                    onSave(dishText.trimmingCharacters(in: .whitespacesAndNewlines), parsed)
                    dismiss()
                }
                .font(.system(size: 16, weight: .black))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(SenseTheme.inkDeep)
                .cornerRadius(14)
                .buttonStyle(.plain)
            }
        }
        .padding(24)
        .frame(minWidth: 500, minHeight: 340)
        .background(SenseTheme.canvas)
    }
}
