import Foundation
import SwiftData

enum CatalogSeeder {
    /// Fecha anterior a cualquier ticket de demostración para que un escaneo nuevo gane.
    static let seedObservedAt = Date(timeIntervalSince1970: 1_700_000_000)

    static func seedIfNeeded(in context: ModelContext) throws {
        if try !context.fetch(FetchDescriptor<Store>()).isEmpty {
            return
        }
        try seed(in: context)
    }

    static func resetAndSeed(in context: ModelContext) throws {
        for receipt in try context.fetch(FetchDescriptor<Receipt>()) {
            context.delete(receipt)
        }
        for item in try context.fetch(FetchDescriptor<ShoppingListItem>()) {
            context.delete(item)
        }
        for observation in try context.fetch(FetchDescriptor<PriceObservation>()) {
            context.delete(observation)
        }
        for product in try context.fetch(FetchDescriptor<Product>()) {
            context.delete(product)
        }
        for store in try context.fetch(FetchDescriptor<Store>()) {
            context.delete(store)
        }
        try context.save()
        try seed(in: context)
    }

    private static func seed(in context: ModelContext) throws {
        let catalog = try SeedCatalog.load()
        var storesByName: [String: Store] = [:]
        for seed in catalog.stores {
            let store = Store(
                name: seed.name,
                address: seed.address,
                latitude: seed.latitude,
                longitude: seed.longitude
            )
            context.insert(store)
            storesByName[seed.name] = store
        }

        var productsByKey: [String: Product] = [:]
        func product(named name: String) -> Product {
            let key = ProductName.normalized(name)
            if let existing = productsByKey[key] {
                return existing
            }
            let created = Product(name: name)
            context.insert(created)
            productsByKey[key] = created
            return created
        }

        for price in catalog.prices {
            guard let store = storesByName[price.store] else { continue }
            let item = product(named: price.product)
            let observation = PriceObservation(
                unitPrice: price.unitPrice,
                quantity: 1,
                observedAt: seedObservedAt,
                source: .seed
            )
            context.insert(observation)
            observation.store = store
            observation.product = item
        }

        for line in catalog.shoppingList {
            let item = product(named: line.product)
            let listItem = ShoppingListItem(quantity: line.quantity)
            context.insert(listItem)
            listItem.product = item
        }

        try context.save()
    }
}
