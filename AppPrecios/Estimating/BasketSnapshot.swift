import Foundation
import SwiftData

enum BasketSnapshot {
    static func estimate(
        items: [ShoppingListItem],
        stores: [Store],
        observations: [PriceObservation],
        origin: GeoPoint
    ) -> BasketEstimate {
        BasketEstimator.estimate(
            list: items.compactMap { item in
                guard let product = item.product else { return nil }
                return BasketLine(productName: product.name, quantity: item.quantity)
            },
            stores: stores.map { store in
                BasketStore(
                    name: store.name,
                    location: GeoPoint(latitude: store.latitude, longitude: store.longitude)
                )
            },
            observations: observations.compactMap { observation in
                guard let store = observation.store, let product = observation.product else { return nil }
                return BasketObservation(
                    storeName: store.name,
                    productName: product.name,
                    unitPrice: observation.unitPrice,
                    observedAt: observation.observedAt
                )
            },
            origin: origin
        )
    }
}
