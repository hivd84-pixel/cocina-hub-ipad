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
