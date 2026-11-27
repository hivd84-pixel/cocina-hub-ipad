import SwiftUI

struct UnitConverterView: View {
    @Environment(\.dismiss) var dismiss

    enum ConverterTab: String, CaseIterable, Identifiable {
        case cupsGrams = "Tazas ↔ Gramos"
        case ovenTemp = "Horno °F ↔ °C"
        case scaleRecipe = "Escalar Receta"
        var id: String { rawValue }
    }

    struct IngredientDensity: Identifiable, Hashable {
        let id = UUID()
        let name: String
        let gramsPerCup: Double
        let unitLabel: String
    }

    private let ingredients: [IngredientDensity] = [
        IngredientDensity(name: "Harina común", gramsPerCup: 120, unitLabel: "g"),
        IngredientDensity(name: "Azúcar común", gramsPerCup: 200, unitLabel: "g"),
        IngredientDensity(name: "Manteca", gramsPerCup: 225, unitLabel: "g"),
        IngredientDensity(name: "Arroz crudo", gramsPerCup: 185, unitLabel: "g"),
        IngredientDensity(name: "Agua / Leche", gramsPerCup: 240, unitLabel: "ml"),
        IngredientDensity(name: "Avena", gramsPerCup: 90, unitLabel: "g"),
        IngredientDensity(name: "Cacao en polvo", gramsPerCup: 100, unitLabel: "g")
    ]

    @State private var tab: ConverterTab = .cupsGrams
    @State private var selectedIngredientIndex: Int = 0
    @State private var cupsAmount: Double = 1.0
    @State private var tempFahrenheit: Double = 350
    @State private var originalServings: Int = 4
    @State private var targetServings: Int = 6
    @State private var baseQuantityText: String = "250"

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Label("Conversor de Cocina", systemImage: "scalemass.fill")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(HubTheme.textPrimary)
                Spacer()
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

            HStack(spacing: 8) {
                ForEach(ConverterTab.allCases) { item in
                    let sel = (tab == item)
                    Button { tab = item } label: {
                        Text(item.rawValue)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(sel ? .black : HubTheme.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(sel ? HubTheme.accent : HubTheme.surfaceElevated)
                            .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }
            }

            switch tab {
            case .cupsGrams:
                cupsGramsSection
            case .ovenTemp:
                ovenTempSection
            case .scaleRecipe:
                scaleRecipeSection
            }

            Spacer()
        }
        .padding(24)
        .frame(minWidth: 680, minHeight: 460)
        .background(HubTheme.background)
    }

    private var cupsGramsSection: some View {
        let ing = ingredients[selectedIngredientIndex]
        let grams = cupsAmount * ing.gramsPerCup
        let tbsp = cupsAmount * 16.0

        return VStack(spacing: 16) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 8)], spacing: 8) {
                ForEach(ingredients.indices, id: \.self) { idx in
                    let sel = idx == selectedIngredientIndex
                    Button { selectedIngredientIndex = idx } label: {
                        Text(ingredients[idx].name)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(sel ? .black : HubTheme.textPrimary)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(sel ? HubTheme.accentWarm : HubTheme.surfaceElevated)
                            .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 10) {
                ForEach([0.25, 0.5, 0.75, 1.0, 1.5, 2.0, 3.0], id: \.self) { val in
                    let sel = abs(cupsAmount - val) < 0.01
                    Button { cupsAmount = val } label: {
                        Text(formatCups(val))
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundColor(sel ? .black : HubTheme.textPrimary)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(sel ? HubTheme.accent : HubTheme.surfaceElevated)
                            .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text("\(formatCups(cupsAmount)) taza(s)")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(HubTheme.textSecondary)
                    Text("\(Int(round(grams))) \(ing.unitLabel)")
                        .font(.system(size: 46, weight: .black, design: .rounded))
                        .foregroundColor(HubTheme.accent)
                    Text("≈ \(Int(round(tbsp))) cucharadas soperas")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(HubTheme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(20)
                .kitchenCard(background: HubTheme.surfaceElevated)
            }
        }
    }

    private var ovenTempSection: some View {
        let celsius = (tempFahrenheit - 32.0) * 5.0 / 9.0
        return VStack(spacing: 16) {
            HStack(spacing: 10) {
                ForEach([300.0, 325.0, 350.0, 375.0, 400.0, 425.0, 450.0], id: \.self) { f in
                    let sel = abs(tempFahrenheit - f) < 1
                    Button { tempFahrenheit = f } label: {
                        Text("\(Int(f))°F")
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundColor(sel ? .black : HubTheme.textPrimary)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(sel ? HubTheme.accentWarm : HubTheme.surfaceElevated)
                            .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }
            }

            Slider(value: $tempFahrenheit, in: 200...500, step: 5)
                .tint(HubTheme.accentWarm)

            HStack(spacing: 20) {
                VStack {
                    Text("Fahrenheit")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(HubTheme.textSecondary)
                    Text("\(Int(round(tempFahrenheit))) °F")
                        .font(.system(size: 46, weight: .black, design: .rounded))
                        .foregroundColor(HubTheme.accentWarm)
                }
                .frame(maxWidth: .infinity)
                .padding(20)
                .kitchenCard(background: HubTheme.surfaceElevated)

                VStack {
                    Text("Horno Argentina (°C)")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(HubTheme.textSecondary)
                    Text("\(Int(round(celsius))) °C")
                        .font(.system(size: 46, weight: .black, design: .rounded))
                        .foregroundColor(HubTheme.accent)
                }
                .frame(maxWidth: .infinity)
                .padding(20)
                .kitchenCard(background: HubTheme.surfaceElevated)
            }
        }
    }

    private var scaleRecipeSection: some View {
        let baseQty = Double(baseQuantityText.replacingOccurrences(of: ",", with: ".")) ?? 0
        let factor = Double(targetServings) / Double(max(1, originalServings))
        let scaled = baseQty * factor

        return VStack(spacing: 16) {
            HStack(spacing: 16) {
                VStack(spacing: 8) {
                    Text("Receta original (porciones)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(HubTheme.textSecondary)
                    HStack(spacing: 12) {
                        Button { originalServings = max(1, originalServings - 1) } label: {
                            Image(systemName: "minus").frame(width: 48, height: 48).background(HubTheme.background).cornerRadius(12)
                        }.buttonStyle(.plain)
                        Text("\(originalServings)")
                            .font(.system(size: 30, weight: .black, design: .rounded))
                            .frame(minWidth: 44)
                        Button { originalServings = min(24, originalServings + 1) } label: {
                            Image(systemName: "plus").frame(width: 48, height: 48).background(HubTheme.background).cornerRadius(12)
                        }.buttonStyle(.plain)
                    }
                    .foregroundColor(HubTheme.textPrimary)
                }
                .frame(maxWidth: .infinity)
                .padding(14)
                .kitchenCard(background: HubTheme.surfaceElevated)

                VStack(spacing: 8) {
                    Text("Quiero cocinar para")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(HubTheme.textSecondary)
                    HStack(spacing: 12) {
                        Button { targetServings = max(1, targetServings - 1) } label: {
                            Image(systemName: "minus").frame(width: 48, height: 48).background(HubTheme.background).cornerRadius(12)
                        }.buttonStyle(.plain)
                        Text("\(targetServings)")
                            .font(.system(size: 30, weight: .black, design: .rounded))
                            .foregroundColor(HubTheme.accent)
                            .frame(minWidth: 44)
                        Button { targetServings = min(24, targetServings + 1) } label: {
                            Image(systemName: "plus").frame(width: 48, height: 48).background(HubTheme.background).cornerRadius(12)
                        }.buttonStyle(.plain)
                    }
                    .foregroundColor(HubTheme.textPrimary)
                }
                .frame(maxWidth: .infinity)
                .padding(14)
                .kitchenCard(background: HubTheme.surfaceElevated)
            }

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Cantidad original del ingrediente (g / ml / u.)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(HubTheme.textSecondary)
                    TextField("Ej: 250", text: $baseQuantityText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 26, weight: .bold, design: .monospaced))
                        .foregroundColor(HubTheme.textPrimary)
                        .padding(14)
                        .background(HubTheme.surfaceElevated)
                        .cornerRadius(12)
                }

                VStack(spacing: 4) {
                    Text("Usar (x\(String(format: "%.2f", factor)))")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(HubTheme.textSecondary)
                    Text(scaled.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(scaled))" : String(format: "%.1f", scaled))
                        .font(.system(size: 44, weight: .black, design: .rounded))
                        .foregroundColor(HubTheme.success)
                }
                .frame(minWidth: 200)
                .padding(16)
                .kitchenCard(background: HubTheme.surfaceElevated)
            }
        }
    }

    private func formatCups(_ val: Double) -> String {
        switch val {
        case 0.25: return "¼"
        case 0.5: return "½"
        case 0.75: return "¾"
        case 1.5: return "1½"
        default: return "\(Int(val))"
        }
    }
}
