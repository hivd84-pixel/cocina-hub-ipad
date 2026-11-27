import SwiftUI
#if os(iOS)
import UIKit
#endif

/// SuperOpti Visual Edition (iPad Kitchen) — follows getsense.ai light, tactile aesthetic.
/// Compact mode = Hoy dashboard widget. Full mode = 2-column Visual Catalog (by Argentine household rubros + search) & Live Cart.
struct ShoppingListView: View {
    @EnvironmentObject var appState: AppState
    var compactMode: Bool = true

    @State private var searchText: String = ""
    @State private var selectedRubroId: String = "frecuentes" // "frecuentes" or rubro.id
    @State private var selectedItemTerm: String? = nil

    private static let syncTimeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        return df
    }()

    var body: some View {
        if compactMode {
            compactWidgetView
        } else {
            fullVisualCatalogView
        }
    }

    // MARK: - 1. Compact Widget (inside "Hoy" Dashboard)
    private var compactWidgetView: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("Compras")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(SenseTheme.ink)

                        Text("SuperOpti")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundColor(SenseTheme.positive)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(SenseTheme.positiveBg)
                            .cornerRadius(999)
                    }
                    Text(syncSubtitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(appState.shoppingSyncError == nil ? SenseTheme.inkSoft : SenseTheme.danger)
                }

                Spacer()

                Button {
                    appState.selectedSection = .shopping
                } label: {
                    Label("Catálogo", systemImage: "magnifyingglass")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .background(SenseTheme.inkDeep)
                        .cornerRadius(999)
                }
                .buttonStyle(.plain)
            }

            // Quick Frequent Chips (real SuperOpti frequent items)
            if !appState.frequentItems.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(appState.frequentItems.prefix(6)) { freq in
                            Button {
                                appState.addFrequentProduct(freq)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 13))
                                        .foregroundColor(SenseTheme.positive)
                                    Text(shortName(freq.product.name))
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(SenseTheme.ink)
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, 10)
                                .frame(height: 36)
                                .background(SenseTheme.positiveBg)
                                .cornerRadius(999)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            cartItemsList(compact: true)
        }
        .padding(14)
        .senseCard(background: SenseTheme.white, cornerRadius: 20)
    }

    // MARK: - 2. Full Visual Catalog ("Compras" Section — 60% Visual Catalog / 40% Live Cart)
    private var fullVisualCatalogView: some View {
        GeometryReader { geo in
            let totalWidth = geo.size.width - 14
            HStack(spacing: 14) {
                // LEFT (~60%): Search + Argentine Rubros + Habitual Items + Scrollable Photo Catalog
                VStack(spacing: 12) {
                    // Header + Search Bar
                    HStack(spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(SenseTheme.inkMuted)

                            TextField("Buscar producto (ej. yerba, leche, detergente)...", text: $searchText)
                                .textFieldStyle(.plain)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(SenseTheme.ink)
                                .onSubmit {
                                    triggerTextSearch()
                                }

                            if !searchText.isEmpty {
                                Button {
                                    searchText = ""
                                    selectedItemTerm = nil
                                    appState.searchCatalog(query: "")
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(SenseTheme.inkMuted)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 48)
                        .background(SenseTheme.paper)
                        .cornerRadius(14)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(SenseTheme.hairline, lineWidth: 1))

                        Button {
                            triggerTextSearch()
                        } label: {
                            Text("Buscar")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .frame(height: 48)
                                .background(SenseTheme.inkDeep)
                                .cornerRadius(14)
                        }
                        .buttonStyle(.plain)
                    }

                    // Horizontal Rubros Bar (big tactile buttons with icons)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            rubroPill(id: "frecuentes", icon: "⭐", title: "Frecuentes", bgHex: "FDF0C9")
                            ForEach(HouseholdRubro.argentineRubros) { rubro in
                                rubroPill(id: rubro.id, icon: rubro.icon, title: rubro.name, bgHex: rubro.bgHex)
                            }
                        }
                    }

                    // Sub-items strip for selected Rubro (no typing needed!)
                    if let rubro = HouseholdRubro.argentineRubros.first(where: { $0.id == selectedRubroId }) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(rubro.items, id: \.self) { term in
                                    let isSel = selectedItemTerm == term
                                    Button {
                                        selectedItemTerm = term
                                        searchText = term
                                        appState.searchCatalog(query: term)
                                        dismissKeyboard()
                                    } label: {
                                        Text(term)
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(isSel ? .white : SenseTheme.ink)
                                            .padding(.horizontal, 14)
                                            .frame(height: 42)
                                            .background(isSel ? SenseTheme.inkDeep : SenseTheme.paper)
                                            .cornerRadius(12)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .stroke(isSel ? SenseTheme.inkDeep : SenseTheme.hairline, lineWidth: 1)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Scrollable Visual Photo Catalog Area
                    catalogGridArea
                }
                .padding(16)
                .frame(width: totalWidth * 0.60)
                .senseCard(background: SenseTheme.white, cornerRadius: 22)

                // RIGHT (~40%): Live Auto-Synced Household Cart
                VStack(spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text("Tu Carrito")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(SenseTheme.ink)
                                Text("SuperOpti")
                                    .font(.system(size: 10, weight: .heavy))
                                    .foregroundColor(SenseTheme.positive)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(SenseTheme.positiveBg)
                                    .cornerRadius(999)
                            }
                            Text(syncSubtitle)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(appState.shoppingSyncError == nil ? SenseTheme.inkSoft : SenseTheme.danger)
                        }
                        Spacer()
                        if !appState.checkedItemIds.isEmpty {
                            Button {
                                appState.clearCheckedItems()
                            } label: {
                                Text("Limpiar (\(appState.checkedItemIds.count))")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(SenseTheme.kpiAmberFg)
                                    .padding(.horizontal, 12)
                                    .frame(height: 36)
                                    .background(SenseTheme.kpiAmberBg)
                                    .cornerRadius(999)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    cartItemsList(compact: false)
                }
                .padding(16)
                .frame(maxWidth: .infinity)
                .senseCard(background: SenseTheme.white, cornerRadius: 22)
            }
        }
    }

    @ViewBuilder
    private var catalogGridArea: some View {
        if selectedRubroId == "frecuentes" && appState.activeCatalogQuery.isEmpty {
            // Show real SuperOpti frequent products as visual photo cards
            if appState.frequentItems.isEmpty {
                VStack(spacing: 10) {
                    Spacer()
                    Text("⭐")
                        .font(.system(size: 38))
                    Text("Elegí un rubro arriba o buscá un producto")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(SenseTheme.ink)
                    Text("Tus productos frecuentes de SuperOpti aparecerán acá automáticamente.")
                        .font(.system(size: 13))
                        .foregroundColor(SenseTheme.inkSoft)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 10)], spacing: 10) {
                        ForEach(appState.frequentItems) { freq in
                            CatalogProductCard(
                                product: freq.product,
                                qtyInCart: appState.quantityInCart(for: freq.product.id),
                                onAdd: { appState.addFrequentProduct(freq) }
                            )
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        } else if appState.isSearchingCatalog {
            VStack(spacing: 12) {
                Spacer()
                ProgressView()
                    .scaleEffect(1.2)
                Text("Buscando \"\(appState.activeCatalogQuery)\" en catálogo...")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(SenseTheme.inkSoft)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else if let err = appState.catalogSearchError {
            VStack(spacing: 10) {
                Spacer()
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 34))
                    .foregroundColor(SenseTheme.danger)
                Text(err)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(SenseTheme.ink)
                Button {
                    appState.searchCatalog(query: appState.activeCatalogQuery)
                } label: {
                    Text("Reintentar")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .frame(height: 42)
                        .background(SenseTheme.inkDeep)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else if appState.activeCatalogQuery.isEmpty {
            VStack(spacing: 10) {
                Spacer()
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 36))
                    .foregroundColor(SenseTheme.owlIndigo)
                Text("Tocá un producto arriba para ver el catálogo con fotos")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(SenseTheme.ink)
                Text("También podés escribir cualquier nombre en el buscador")
                    .font(.system(size: 13))
                    .foregroundColor(SenseTheme.inkSoft)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else if appState.catalogResults.isEmpty {
            VStack(spacing: 12) {
                Spacer()
                Text("No encontramos \"\(appState.activeCatalogQuery)\" en el catálogo")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(SenseTheme.ink)
                Button {
                    appState.addQuickShoppingItem(name: appState.activeCatalogQuery)
                } label: {
                    Label("Anotar \"\(appState.activeCatalogQuery)\" igual", systemImage: "plus.circle.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .frame(height: 44)
                        .background(SenseTheme.inkDeep)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 10)], spacing: 10) {
                    ForEach(appState.catalogResults) { product in
                        CatalogProductCard(
                            product: product,
                            qtyInCart: appState.quantityInCart(for: product.id),
                            onAdd: { appState.addCatalogProduct(product) }
                        )
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - Cart Items List (shared between compact & full)
    private func cartItemsList(compact: Bool) -> some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                if appState.cart.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "cart")
                            .font(.system(size: 30))
                            .foregroundColor(SenseTheme.inkMuted)
                        Text("Carrito vacío")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(SenseTheme.inkSoft)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
                } else {
                    let sortedCart = appState.cart.sorted { lhs, rhs in
                        let lC = appState.checkedItemIds.contains(lhs.product.id)
                        let rC = appState.checkedItemIds.contains(rhs.product.id)
                        return lC != rC ? !lC : false
                    }
                    ForEach(sortedCart) { item in
                        SenseShoppingRow(
                            item: item,
                            isChecked: appState.checkedItemIds.contains(item.product.id),
                            showThumbnail: !compact,
                            onToggle: { appState.toggleShoppingItem(item.product.id) },
                            onMinus: { appState.updateQuantity(for: item.product.id, delta: -1) },
                            onPlus: { appState.updateQuantity(for: item.product.id, delta: 1) }
                        )
                    }
                }
            }
        }
    }

    private func rubroPill(id: String, icon: String, title: String, bgHex: String) -> some View {
        let isSel = selectedRubroId == id
        return Button {
            selectedRubroId = id
            selectedItemTerm = nil
            searchText = ""
            appState.searchCatalog(query: "")
            dismissKeyboard()
        } label: {
            HStack(spacing: 6) {
                Text(icon)
                    .font(.system(size: 16))
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(isSel ? .white : SenseTheme.ink)
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(isSel ? SenseTheme.inkDeep : Color(hex: bgHex))
            .cornerRadius(14)
        }
        .buttonStyle(.plain)
    }

    private func triggerTextSearch() {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        selectedItemTerm = nil
        appState.searchCatalog(query: trimmed)
        dismissKeyboard()
    }

    private func dismissKeyboard() {
        #if os(iOS)
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        #endif
    }

    private var syncSubtitle: String {
        if let err = appState.shoppingSyncError { return err }
        if let last = appState.shoppingLastSynced {
            return "\(appState.pendingShoppingCount) pendientes · auto \(Self.syncTimeFormatter.string(from: last))"
        }
        return "Sincronizando con SuperOpti..."
    }

    private func shortName(_ full: String) -> String {
        let words = full.split(separator: " ")
        return words.count <= 3 ? full : words.prefix(3).joined(separator: " ")
    }
}

/// Visual Product Card for the scrollable SuperOpti Catalog (Image + Description + 1-Tap Add, zero price clutter)
struct CatalogProductCard: View {
    let product: UnifiedProduct
    let qtyInCart: Int
    let onAdd: () -> Void

    var body: some View {
        Button(action: onAdd) {
            VStack(spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    Group {
                        if let url = URL(string: product.imageUrl), !product.imageUrl.isEmpty {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFit()
                                case .failure:
                                    Image(systemName: "basket.fill")
                                        .font(.system(size: 30))
                                        .foregroundColor(SenseTheme.inkMuted)
                                default:
                                    ProgressView()
                                }
                            }
                        } else {
                            Image(systemName: "basket.fill")
                                .font(.system(size: 30))
                                .foregroundColor(SenseTheme.inkMuted)
                        }
                    }
                    .frame(height: 82)
                    .frame(maxWidth: .infinity)
                    .padding(6)
                    .background(Color.white)
                    .cornerRadius(12)

                    if qtyInCart > 0 {
                        Text("✓ \(qtyInCart)")
                            .font(.system(size: 12, weight: .black))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(SenseTheme.positive)
                            .cornerRadius(999)
                            .padding(4)
                    }
                }

                Text(product.name)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(SenseTheme.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(minHeight: 34, alignment: .top)

                HStack(spacing: 4) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 14))
                    Text(qtyInCart > 0 ? "Sumar +1" : "Agregar")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(qtyInCart > 0 ? SenseTheme.positive : .white)
                .frame(maxWidth: .infinity, minHeight: 38)
                .background(qtyInCart > 0 ? SenseTheme.positiveBg : SenseTheme.inkDeep)
                .cornerRadius(10)
            }
            .padding(10)
            .background(SenseTheme.paper)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(qtyInCart > 0 ? SenseTheme.positive.opacity(0.6) : SenseTheme.hairline, lineWidth: qtyInCart > 0 ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct SenseShoppingRow: View {
    let item: ShoppingCartItem
    let isChecked: Bool
    var showThumbnail: Bool = false
    let onToggle: () -> Void
    let onMinus: () -> Void
    let onPlus: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onToggle) {
                HStack(spacing: 10) {
                    Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(isChecked ? SenseTheme.positive : SenseTheme.inkMuted)

                    if showThumbnail, let url = URL(string: item.product.imageUrl), !item.product.imageUrl.isEmpty {
                        AsyncImage(url: url) { phase in
                            if case .success(let img) = phase {
                                img.resizable().scaledToFit()
                            } else {
                                Color.white
                            }
                        }
                        .frame(width: 38, height: 38)
                        .background(Color.white)
                        .cornerRadius(8)
                    }

                    Text(item.product.name)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(isChecked ? SenseTheme.inkMuted : SenseTheme.ink)
                        .strikethrough(isChecked)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 4) {
                Button(action: onMinus) {
                    Image(systemName: item.quantity <= 1 ? "trash" : "minus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(item.quantity <= 1 ? SenseTheme.danger : SenseTheme.ink)
                        .frame(width: 38, height: 38)
                        .background(SenseTheme.white)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)

                Text("\(item.quantity)")
                    .font(.system(size: 15, weight: .heavy, design: .monospaced))
                    .foregroundColor(SenseTheme.ink)
                    .frame(minWidth: 24)

                Button(action: onPlus) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(SenseTheme.ink)
                        .frame(width: 38, height: 38)
                        .background(SenseTheme.white)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(minHeight: 54)
        .background(isChecked ? SenseTheme.paper.opacity(0.6) : SenseTheme.paper)
        .cornerRadius(13)
    }
}
