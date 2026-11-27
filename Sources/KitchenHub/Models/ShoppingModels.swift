import Foundation

/// Exact wire-compatible models for DOC SUPER (/api/household)
struct HouseholdAPIResponse: Codable {
    let state: HouseholdSharedState
    let storageMode: String?
}

struct HouseholdPostResponse: Codable {
    let ok: Bool
    let state: HouseholdSharedState?
    let error: String?
}

struct ProductSearchAPIResponse: Codable {
    let products: [UnifiedProduct]
}

struct HouseholdRubro: Identifiable, Equatable {
    let id: String
    let name: String
    let icon: String
    let bgHex: String
    let items: [String]

    static let argentineRubros: [HouseholdRubro] = [
        HouseholdRubro(
            id: "desayuno",
            name: "Desayuno y Mate",
            icon: "🧉",
            bgHex: "FDE68A",
            items: ["Yerba", "Café", "Té", "Mate cocido", "Azúcar", "Edulcorante", "Pan lactal", "Galletitas", "Tostadas", "Galletas de arroz", "Mermelada", "Dulce de leche", "Cacao", "Avena", "Cereales"]
        ),
        HouseholdRubro(
            id: "lacteos",
            name: "Lácteos y Pastas",
            icon: "🧀",
            bgHex: "CFE3FA",
            items: ["Leche", "Yogur", "Queso cremoso", "Queso untable", "Queso rallado", "Muzzarella", "Manteca", "Crema de leche", "Tapas empanadas", "Tapas tarta", "Ravioles", "Ñoquis", "Postrecito"]
        ),
        HouseholdRubro(
            id: "almacen",
            name: "Almacén",
            icon: "🥫",
            bgHex: "FDF0C9",
            items: ["Aceite", "Fideos", "Arroz", "Puré de tomate", "Harina", "Pan rallado", "Polenta", "Huevos", "Atún", "Arvejas", "Choclo", "Lentejas", "Sal", "Vinagre", "Mayonesa", "Mostaza", "Ketchup", "Caldos", "Salsa de soja"]
        ),
        HouseholdRubro(
            id: "bebidas",
            name: "Bebidas",
            icon: "🥤",
            bgHex: "E6EFFC",
            items: ["Agua mineral", "Soda", "Coca Cola", "Gaseosa", "Agua saborizada", "Jugo", "Cerveza", "Vino"]
        ),
        HouseholdRubro(
            id: "frescos",
            name: "Verduras y Frutas",
            icon: "🥬",
            bgHex: "EAF6E7",
            items: ["Papa", "Batata", "Cebolla", "Tomate", "Morrón", "Lechuga", "Zanahoria", "Zapallito", "Calabaza", "Ajo", "Espinaca", "Rúcula", "Banana", "Manzana", "Naranja", "Limón", "Palta"]
        ),
        HouseholdRubro(
            id: "carnes",
            name: "Carnes y Fiambres",
            icon: "🥩",
            bgHex: "FCE7F3",
            items: ["Carne picada", "Milanesas", "Pollo", "Pechuga pollo", "Churrasco", "Bondiola", "Merluza", "Jamón cocido", "Queso de máquina", "Salchichas", "Chorizo"]
        ),
        HouseholdRubro(
            id: "congelados",
            name: "Congelados",
            icon: "🧊",
            bgHex: "E7DEFA",
            items: ["Brócoli congelado", "Espinaca congelada", "Hamburguesas", "Patitas", "Papas congeladas", "Helado"]
        ),
        HouseholdRubro(
            id: "limpieza",
            name: "Limpieza",
            icon: "🧼",
            bgHex: "DCFCE7",
            items: ["Papel higiénico", "Rollo de cocina", "Servilletas", "Detergente", "Lavandina", "Jabón ropa", "Suavizante", "Quitamanchas", "Limpiador pisos", "Cif", "Limpia vidrios", "Desinfectante", "Bolsas residuo", "Esponja", "Papel aluminio", "Film", "Insecticida"]
        ),
        HouseholdRubro(
            id: "perfumeria",
            name: "Perfumería",
            icon: "🧴",
            bgHex: "F3EEFC",
            items: ["Shampoo", "Acondicionador", "Jabón tocador", "Pasta dental", "Cepillo dental", "Desodorante", "Alcohol", "Algodón", "Hisopos", "Pañuelos", "Crema corporal", "Repelente", "Protector solar"]
        )
    ]
}

struct HouseholdSharedState: Codable, Equatable {
    var cart: [ShoppingCartItem]
    var checkedItemIds: [String]
    var frequentItems: [ShoppingFrequentItem]?
    var enabledWallets: [String]?
    var preferredDay: String?
    var minSavingsToSplitArs: Double?
    var extraTripCostArs: Double?
    var updatedAt: String
}

struct ShoppingCartItem: Codable, Identifiable, Equatable {
    var product: UnifiedProduct
    var quantity: Int

    var id: String { product.id }
}

struct ShoppingFrequentItem: Codable, Identifiable, Equatable {
    var product: UnifiedProduct
    var purchaseCount: Int
    var lastPurchasedAt: String
    var defaultQuantity: Int

    var id: String { product.id }
}

struct UnifiedProduct: Codable, Identifiable, Equatable {
    var id: String
    var ean: String
    var name: String
    var brand: String
    var category: String
    var imageUrl: String
    var unitSize: String?
    var offers: [String: JSONValue]
    var lastUpdated: String
    var source: String

    static func manual(name: String, category: String = "Cocina") -> UnifiedProduct {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let slug = trimmed.lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .filter { $0.isLetter || $0.isNumber || $0 == "-" }
        let ts = Int(Date().timeIntervalSince1970)
        let iso = ISO8601DateFormatter().string(from: Date())
        return UnifiedProduct(
            id: "manual-\(slug.isEmpty ? "item" : slug)-\(ts)",
            ean: "",
            name: trimmed,
            brand: "Cocina",
            category: category,
            imageUrl: "",
            unitSize: nil,
            offers: [:],
            lastUpdated: iso,
            source: "hybrid"
        )
    }

    var lowestPriceArs: Double? {
        var best: Double?
        for (_, val) in offers {
            if case .object(let dict) = val,
               case .number(let price) = dict["price"],
               price > 0 {
                if case .bool(let inStock) = dict["inStock"], !inStock {
                    continue
                }
                if let current = best {
                    best = min(current, price)
                } else {
                    best = price
                }
            }
        }
        return best
    }
}
