import Foundation

/// Bidirectional real-time sync with DOC SUPER (/api/household).
final class ShoppingSyncService {
    private let session: URLSession
    private var searchCache: [String: [UnifiedProduct]] = [:]

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 18
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: config)
    }

    func searchProducts(baseURL: String, query: String) async throws -> [UnifiedProduct] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let cacheKey = trimmed.lowercased()
        if let cached = searchCache[cacheKey] {
            return cached
        }

        let root = normalizeRoot(baseURL)
        guard var comps = URLComponents(string: "\(root)/api/search") else {
            throw URLError(.badURL)
        }
        comps.queryItems = [URLQueryItem(name: "q", value: trimmed)]
        guard let url = comps.url else { throw URLError(.badURL) }

        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(ProductSearchAPIResponse.self, from: data)
        if searchCache.count > 25 {
            searchCache.removeAll()
        }
        searchCache[cacheKey] = decoded.products
        return decoded.products
    }

    func fetchState(baseURL: String) async throws -> HouseholdSharedState {
        let endpoint = normalizeEndpoint(baseURL)
        guard let url = URL(string: endpoint) else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(HouseholdAPIResponse.self, from: data)
        return decoded.state
    }

    func pushState(baseURL: String, cart: [ShoppingCartItem], checkedItemIds: [String], frequentItems: [ShoppingFrequentItem]?) async throws -> HouseholdSharedState {
        let endpoint = normalizeEndpoint(baseURL)
        guard let url = URL(string: endpoint) else {
            throw URLError(.badURL)
        }

        struct PushPayload: Encodable {
            let cart: [ShoppingCartItem]
            let checkedItemIds: [String]
            let frequentItems: [ShoppingFrequentItem]?
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(PushPayload(
            cart: cart,
            checkedItemIds: checkedItemIds,
            frequentItems: frequentItems
        ))

        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(HouseholdPostResponse.self, from: data)
        guard decoded.ok, let state = decoded.state else {
            throw URLError(.cannotParseResponse)
        }
        return state
    }

    private func normalizeRoot(_ baseURL: String) -> String {
        var clean = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while clean.hasSuffix("/") { clean.removeLast() }
        if clean.hasSuffix("/api/household") {
            clean = String(clean.dropLast("/api/household".count))
        }
        return clean
    }

    private func normalizeEndpoint(_ baseURL: String) -> String {
        return "\(normalizeRoot(baseURL))/api/household"
    }
}
