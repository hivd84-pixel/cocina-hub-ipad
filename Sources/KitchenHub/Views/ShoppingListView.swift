import SwiftUI

struct ShoppingListView: View {
    @EnvironmentObject var appState: AppState
    @State private var newItemText: String = ""

    private let quickStaples = ["Leche", "Pan", "Huevos", "Café", "Agua", "Frutas"]

    var body: some View {
        VStack(spacing: 10) {
            // Sync status bar
            HStack(spacing: 8) {
                Circle()
                    .fill(appState.shoppingSyncError == nil ? HubTheme.success : HubTheme.danger)
                    .frame(width: 9, height: 9)
                Text(syncStatusText)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(appState.shoppingSyncError == nil ? HubTheme.textSecondary : HubTheme.danger)
                    .lineLimit(1)

                Spacer()

                if !appState.checkedItemIds.isEmpty {
                    Button {
                        appState.clearCheckedItems()
                    } label: {
                        Text("Limpiar (\(appState.checkedItemIds.count))")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(HubTheme.accentWarm)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(HubTheme.accentWarm.opacity(0.15))
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    Task { await appState.refreshShopping(silent: false) }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(HubTheme.accent)
                        .frame(width: 36, height: 36)
                        .background(HubTheme.surfaceElevated)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }

            // Quick add input (>= 56pt touch height)
            HStack(spacing: 8) {
                TextField("Agregar a compras...", text: $newItemText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(HubTheme.textPrimary)
                    .padding(.horizontal, 14)
                    .frame(height: 54)
                    .background(HubTheme.surfaceElevated)
                    .cornerRadius(14)
                    .onSubmit {
                        submitNewItem()
                    }

                Button {
                    submitNewItem()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .black))
                        .foregroundColor(.black)
                        .frame(width: 56, height: 54)
                        .background(HubTheme.accent)
                        .cornerRadius(14)
                }
                .buttonStyle(.plain)
            }

            // 1-Tap "Frecuentes" strip (DOC SUPER real frequent items + quick kitchen staples)
            VStack(alignment: .leading, spacing: 6) {
                Text("FRECUENTES EN 1 TOQUE")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(HubTheme.textSecondary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        // Top frequent items synced from DOC SUPER
                        ForEach(appState.frequentItems.prefix(6)) { freq in
                            Button {
                                appState.addFrequentProduct(freq)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(HubTheme.accent)
                                    Text(shortProductName(freq.product.name))
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(HubTheme.textPrimary)
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, 12)
                                .frame(minHeight: 44)
                                .background(HubTheme.surfaceElevated)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(HubTheme.accent.opacity(0.35), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }

                        // Quick universal staples
                        ForEach(quickStaples, id: \.self) { staple in
                            Button {
                                appState.addQuickShoppingItem(name: staple)
                            } label: {
                                Text("+ \(staple)")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(HubTheme.textPrimary)
                                    .padding(.horizontal, 12)
                                    .frame(minHeight: 44)
                                    .background(HubTheme.surfaceElevated)
                                    .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            // Shopping Cart List
            ScrollView {
                LazyVStack(spacing: 8) {
                    if appState.cart.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "cart")
                                .font(.system(size: 36))
                                .foregroundColor(HubTheme.textSecondary)
                            Text("Lista de compras vacía")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(HubTheme.textSecondary)
                            Text("Tocá un frecuente arriba o escribí un producto")
                                .font(.system(size: 13))
                                .foregroundColor(HubTheme.textSecondary.opacity(0.8))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 36)
                    } else {
                        // Unchecked first, checked at bottom
                        let sortedCart = appState.cart.sorted { lhs, rhs in
                            let lChecked = appState.checkedItemIds.contains(lhs.product.id)
                            let rChecked = appState.checkedItemIds.contains(rhs.product.id)
                            if lChecked != rChecked { return !lChecked }
                            return false
                        }
                        ForEach(sortedCart) { item in
                            ShoppingItemRow(
                                item: item,
                                isChecked: appState.checkedItemIds.contains(item.product.id),
                                onToggle: { appState.toggleShoppingItem(item.product.id) },
                                onMinus: { appState.updateQuantity(for: item.product.id, delta: -1) },
                                onPlus: { appState.updateQuantity(for: item.product.id, delta: 1) }
                            )
                        }
                    }
                }
            }
        }
    }

    private var syncStatusText: String {
        if let err = appState.shoppingSyncError {
            return err
        }
        if appState.shoppingSyncing {
            return "Sincronizando con DOC SUPER..."
        }
        if let last = appState.shoppingLastSynced {
            let df = DateFormatter()
            df.dateFormat = "HH:mm:ss"
            return "DOC SUPER · \(appState.cart.count) ítems · \(df.string(from: last))"
        }
        return "Conectando con DOC SUPER..."
    }

    private func submitNewItem() {
        let trimmed = newItemText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        appState.addQuickShoppingItem(name: trimmed)
        newItemText = ""
    }

    private func shortProductName(_ full: String) -> String {
        let words = full.split(separator: " ")
        if words.count <= 3 { return full }
        return words.prefix(3).joined(separator: " ")
    }
}

struct ShoppingItemRow: View {
    let item: ShoppingCartItem
    let isChecked: Bool
    let onToggle: () -> Void
    let onMinus: () -> Void
    let onPlus: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onToggle) {
                HStack(spacing: 10) {
                    Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(isChecked ? HubTheme.success : HubTheme.textSecondary)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.product.name)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(isChecked ? HubTheme.textSecondary : HubTheme.textPrimary)
                            .strikethrough(isChecked)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        if let bestPrice = item.product.lowestPriceArs {
                            Text("Desde $\(Int(round(bestPrice)))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(HubTheme.success)
                        }
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Quantity stepper (large touch targets)
            HStack(spacing: 4) {
                Button(action: onMinus) {
                    Image(systemName: item.quantity <= 1 ? "trash" : "minus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(item.quantity <= 1 ? HubTheme.danger : HubTheme.textPrimary)
                        .frame(width: 38, height: 42)
                        .background(HubTheme.background)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)

                Text("\(item.quantity)")
                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                    .foregroundColor(HubTheme.textPrimary)
                    .frame(minWidth: 26)

                Button(action: onPlus) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(HubTheme.textPrimary)
                        .frame(width: 38, height: 42)
                        .background(HubTheme.background)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(minHeight: 58)
        .background(HubTheme.surfaceElevated.opacity(isChecked ? 0.45 : 0.95))
        .cornerRadius(14)
    }
}
