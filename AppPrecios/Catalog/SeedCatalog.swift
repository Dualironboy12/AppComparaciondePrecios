import Foundation

/// Catálogo de demostración embebido en la app.
nonisolated struct SeedCatalog: Decodable, Sendable {
    var reference: Place
    var stores: [StoreSeed]
    var prices: [PriceSeed]
    var shoppingList: [ListSeed]

    struct Place: Decodable, Sendable {
        var name: String
        var latitude: Double
        var longitude: Double
    }

    struct StoreSeed: Decodable, Sendable {
        var name: String
        var address: String
        var latitude: Double
        var longitude: Double
    }

    struct PriceSeed: Decodable, Sendable {
        var store: String
        var product: String
        var unitPrice: Decimal

        private enum CodingKeys: String, CodingKey {
            case store
            case product
            case unitPrice
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            store = try container.decode(String.self, forKey: .store)
            product = try container.decode(String.self, forKey: .product)
            let raw = try container.decode(String.self, forKey: .unitPrice)
            unitPrice = try SeedCatalog.posixDecimal(raw, codingPath: container.codingPath)
        }
    }

    struct ListSeed: Decodable, Sendable {
        var product: String
        var quantity: Decimal

        private enum CodingKeys: String, CodingKey {
            case product
            case quantity
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            product = try container.decode(String.self, forKey: .product)
            let raw = try container.decode(String.self, forKey: .quantity)
            quantity = try SeedCatalog.posixDecimal(raw, codingPath: container.codingPath)
        }
    }

    static func load(from bundle: Bundle = .main) throws -> SeedCatalog {
        guard let url = bundle.url(forResource: "SeedCatalog", withExtension: "json") else {
            throw SeedCatalogError.missingFile
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(SeedCatalog.self, from: data)
    }

    fileprivate static func posixDecimal(_ raw: String, codingPath: [any CodingKey]) throws -> Decimal {
        guard let value = Decimal(string: raw, locale: Locale(identifier: "en_US_POSIX")) else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: codingPath, debugDescription: "Precio o cantidad inválidos: \(raw)")
            )
        }
        return value
    }
}

nonisolated enum SeedCatalogError: Error {
    case missingFile
}
