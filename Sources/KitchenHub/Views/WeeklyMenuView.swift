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
        VStack(spacing: 10) {
            // Weekday selector pills
            HStack(spacing: 4) {
                ForEach(WeekdayKey.allCases) { day in
                    let isSel = selectedDay == day
                    let isToday = WeekdayKey.today == day
                    Button {
                        selectedDay = day
                    } label: {
                        VStack(spacing: 2) {
                            Text(day.shortName)
                                .font(.system(size: 13, weight: .heavy))
                            if isToday {
                                Circle()
                                    .fill(isSel ? Color.black : HubTheme.accentWarm)
                                    .frame(width: 5, height: 5)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundColor(isSel ? .black : HubTheme.textSecondary)
                        .background(isSel ? HubTheme.accent : HubTheme.surfaceElevated)
                        .cornerRadius(11)
                    }
                    .buttonStyle(.plain)
                }
            }

            ScrollView {
                VStack(spacing: 12) {
                    MealCardView(
                        title: "Almuerzo",
                        icon: "sun.max.fill",
                        iconColor: HubTheme.accentWarm,
                        dishName: currentPlan.lunch,
                        ingredients: currentPlan.lunchIngredients,
                        onEdit: { editingSlot = .lunch },
                        onSendToShopping: {
                            appState.sendIngredientsToShopping(currentPlan.lunchIngredients)
                        }
                    )

                    MealCardView(
                        title: "Cena",
                        icon: "moon.stars.fill",
                        iconColor: HubTheme.accent,
                        dishName: currentPlan.dinner,
                        ingredients: currentPlan.dinnerIngredients,
                        onEdit: { editingSlot = .dinner },
                        onSendToShopping: {
                            appState.sendIngredientsToShopping(currentPlan.dinnerIngredients)
                        }
                    )
                }
            }
        }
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

struct MealCardView: View {
    let title: String
    let icon: String
    let iconColor: Color
    let dishName: String
    let ingredients: [String]
    let onEdit: () -> Void
    let onSendToShopping: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(title.uppercased(), systemImage: icon)
                    .font(.system(size: 13, weight: .black))
                    .foregroundColor(iconColor)
                Spacer()
                Button(action: onEdit) {
                    Label("Editar", systemImage: "pencil")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(HubTheme.textPrimary)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 38)
                        .background(HubTheme.background)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)
            }

            Text(dishName.isEmpty ? "Sin definir (tocá Editar)" : dishName)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(dishName.isEmpty ? HubTheme.textSecondary : HubTheme.textPrimary)

            if !ingredients.isEmpty {
                Text("Ingredientes: " + ingredients.joined(separator: ", "))
                    .font(.system(size: 14))
                    .foregroundColor(HubTheme.textSecondary)

                Button(action: onSendToShopping) {
                    Label("Mandar ingredientes a Compras", systemImage: "cart.badge.plus")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(HubTheme.success)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(HubTheme.surfaceElevated)
        .cornerRadius(16)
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
                .foregroundColor(HubTheme.textPrimary)

            VStack(alignment: .leading, spacing: 6) {
                Text("Plato")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(HubTheme.textSecondary)
                TextField("Ej: Milanesas con ensalada", text: $dishText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 18))
                    .padding(14)
                    .background(HubTheme.surfaceElevated)
                    .foregroundColor(HubTheme.textPrimary)
                    .cornerRadius(12)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Ingredientes (separados por coma)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(HubTheme.textSecondary)
                TextField("Ej: Milanesas, Lechuga, Tomate", text: $ingredientsText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 18))
                    .padding(14)
                    .background(HubTheme.surfaceElevated)
                    .foregroundColor(HubTheme.textPrimary)
                    .cornerRadius(12)
            }

            Spacer()

            HStack(spacing: 12) {
                Button("Cancelar") { dismiss() }
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(HubTheme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(HubTheme.surfaceElevated)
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
                .font(.system(size: 17, weight: .black))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(HubTheme.accent)
                .cornerRadius(14)
                .buttonStyle(.plain)
            }
        }
        .padding(24)
        .frame(minWidth: 500, minHeight: 340)
        .background(HubTheme.background)
    }
}
