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
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(SenseTheme.ink)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .bold))
                        .frame(width: 44, height: 44)
                        .background(SenseTheme.surfaceMuted)
                        .foregroundColor(SenseTheme.ink)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                ForEach(ConverterTab.allCases) { item in
                    let sel = (tab == item)
                    Button { tab = item } label: {
                        Text(item.rawValue)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(sel ? .white : SenseTheme.inkSoft)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(sel ? SenseTheme.inkDeep : SenseTheme.white)
                            .cornerRadius(12)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(SenseTheme.hairline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            switch tab {
            case .cupsGrams: cupsGramsSection
            case .ovenTemp: ovenTempSection
            case .scaleRecipe: scaleRecipeSection
            }

            Spacer()
        }
        .padding(22)
        #if os(macOS)
        .frame(width: 680, height: 480)
        #else
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #endif
        .background(SenseTheme.canvas)
    }

    private var cupsGramsSection: some View {
        let ing = ingredients[selectedIngredientIndex]
        let grams = cupsAmount * ing.gramsPerCup
        let tbsp = cupsAmount * 16.0

        return VStack(spacing: 16) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
                ForEach(ingredients.indices, id: \.self) { idx in
                    let sel = idx == selectedIngredientIndex
                    Button { selectedIngredientIndex = idx } label: {
                        Text(ingredients[idx].name)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(sel ? SenseTheme.kpiAmberFg : SenseTheme.ink)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(sel ? SenseTheme.kpiAmberBg : SenseTheme.white)
                            .cornerRadius(12)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(SenseTheme.hairline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 8) {
                ForEach([0.25, 0.5, 0.75, 1.0, 1.5, 2.0, 3.0], id: \.self) { val in
                    let sel = abs(cupsAmount - val) < 0.01
                    Button { cupsAmount = val } label: {
                        Text(formatCups(val))
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundColor(sel ? .white : SenseTheme.ink)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(sel ? SenseTheme.inkDeep : SenseTheme.white)
                            .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(spacing: 4) {
                Text("\(formatCups(cupsAmount)) taza(s) de \(ing.name)")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(SenseTheme.inkSoft)
                Text("\(Int(round(grams))) \(ing.unitLabel)")
                    .font(.system(size: 46, weight: .black, design: .rounded))
                    .foregroundColor(SenseTheme.owlIndigo)
                Text("≈ \(Int(round(tbsp))) cucharadas soperas")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(SenseTheme.inkMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(20)
            .senseCard(background: SenseTheme.white)
        }
    }

    private var ovenTempSection: some View {
        let celsius = (tempFahrenheit - 32.0) * 5.0 / 9.0
        return VStack(spacing: 16) {
            HStack(spacing: 8) {
                ForEach([300.0, 325.0, 350.0, 375.0, 400.0, 425.0, 450.0], id: \.self) { f in
                    let sel = abs(tempFahrenheit - f) < 1
                    Button { tempFahrenheit = f } label: {
                        Text("\(Int(f))°F")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundColor(sel ? SenseTheme.kpiAmberFg : SenseTheme.ink)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(sel ? SenseTheme.kpiAmberBg : SenseTheme.white)
                            .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }
            }

            Slider(value: $tempFahrenheit, in: 200...500, step: 5)
                .tint(SenseTheme.owlIndigo)

            HStack(spacing: 16) {
                VStack {
                    Text("Fahrenheit")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(SenseTheme.inkSoft)
                    Text("\(Int(round(tempFahrenheit))) °F")
                        .font(.system(size: 44, weight: .black, design: .rounded))
                        .foregroundColor(SenseTheme.kpiAmberFg)
                }
                .frame(maxWidth: .infinity)
                .padding(20)
                .senseCard(background: SenseTheme.kpiAmberBg.opacity(0.6))

                VStack {
                    Text("Horno Argentina (°C)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(SenseTheme.inkSoft)
                    Text("\(Int(round(celsius))) °C")
                        .font(.system(size: 44, weight: .black, design: .rounded))
                        .foregroundColor(SenseTheme.kpiBlueFg)
                }
                .frame(maxWidth: .infinity)
                .padding(20)
                .senseCard(background: SenseTheme.kpiBlueBg.opacity(0.6))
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
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SenseTheme.inkSoft)
                    HStack(spacing: 12) {
                        Button { originalServings = max(1, originalServings - 1) } label: {
                            Image(systemName: "minus").frame(width: 44, height: 44).background(SenseTheme.paper).cornerRadius(12)
                        }.buttonStyle(.plain)
                        Text("\(originalServings)")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .frame(minWidth: 40)
                        Button { originalServings = min(24, originalServings + 1) } label: {
                            Image(systemName: "plus").frame(width: 44, height: 44).background(SenseTheme.paper).cornerRadius(12)
                        }.buttonStyle(.plain)
                    }
                    .foregroundColor(SenseTheme.ink)
                }
                .frame(maxWidth: .infinity)
                .padding(14)
                .senseCard(background: SenseTheme.white)

                VStack(spacing: 8) {
                    Text("Quiero cocinar para")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SenseTheme.inkSoft)
                    HStack(spacing: 12) {
                        Button { targetServings = max(1, targetServings - 1) } label: {
                            Image(systemName: "minus").frame(width: 44, height: 44).background(SenseTheme.paper).cornerRadius(12)
                        }.buttonStyle(.plain)
                        Text("\(targetServings)")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundColor(SenseTheme.owlIndigo)
                            .frame(minWidth: 40)
                        Button { targetServings = min(24, targetServings + 1) } label: {
                            Image(systemName: "plus").frame(width: 44, height: 44).background(SenseTheme.paper).cornerRadius(12)
                        }.buttonStyle(.plain)
                    }
                    .foregroundColor(SenseTheme.ink)
                }
                .frame(maxWidth: .infinity)
                .padding(14)
                .senseCard(background: SenseTheme.white)
            }

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Cantidad original (g / ml / u.)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SenseTheme.inkSoft)
                    TextField("Ej: 250", text: $baseQuantityText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 26, weight: .bold, design: .monospaced))
                        .foregroundColor(SenseTheme.ink)
                        .padding(14)
                        .background(SenseTheme.white)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(SenseTheme.hairline, lineWidth: 1))
                }

                VStack(spacing: 4) {
                    Text("Usar (x\(String(format: "%.2f", factor)))")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SenseTheme.positive)
                    Text(scaled.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(scaled))" : String(format: "%.1f", scaled))
                        .font(.system(size: 42, weight: .black, design: .rounded))
                        .foregroundColor(SenseTheme.positive)
                }
                .frame(minWidth: 200)
                .padding(16)
                .senseCard(background: SenseTheme.positiveBg)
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
