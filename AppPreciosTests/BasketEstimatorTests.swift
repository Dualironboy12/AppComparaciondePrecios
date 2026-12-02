import Foundation
import Testing
@testable import AppPrecios

@Test func demoListPicksNearestStoreWithFullCoverage() throws {
    let catalog = try SeedCatalog.load()
    let origin = GeoPoint(latitude: catalog.reference.latitude, longitude: catalog.reference.longitude)
    #expect(origin == GeoPoint.reforma)

    let stores = catalog.stores.map {
        BasketStore(name: $0.name, location: GeoPoint(latitude: $0.latitude, longitude: $0.longitude))
    }
    let observations = catalog.prices.map {
        BasketObservation(
            storeName: $0.store,
            productName: $0.product,
            unitPrice: $0.unitPrice,
            observedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
    }
    let list = catalog.shoppingList.map {
        BasketLine(productName: $0.product, quantity: $0.quantity)
    }
    let result = BasketEstimator.estimate(
        list: list,
        stores: stores,
        observations: observations,
        origin: origin
    )

    let nearest = try #require(result.nearestComplete)
    #expect(nearest.storeName == "Super Norte")
    #expect(nearest.total == decimal("140.50"))
    #expect(result.cheaperFarther?.storeName == "Abarrotes Sur")
    #expect(result.cheaperFarther?.total == decimal("117.00"))
    #expect(result.bestPartial == nil)

    let express = try #require(stores.first { $0.name == "Tienda Express" })
    let norte = try #require(stores.first { $0.name == "Super Norte" })
    let sur = try #require(stores.first { $0.name == "Abarrotes Sur" })
    #expect(origin.distance(to: express.location) < origin.distance(to: norte.location))
    #expect(origin.distance(to: norte.location) < origin.distance(to: sur.location))
}

@Test func missingPricesUseTheStoreThatCoversTheMost() {
    let origin = GeoPoint.reforma
    let stores = [
        BasketStore(name: "Cerca", location: GeoPoint(latitude: 19.428, longitude: -99.182)),
        BasketStore(name: "Lejos", location: GeoPoint(latitude: 19.35, longitude: -99.162)),
    ]
    let observedAt = Date(timeIntervalSince1970: 1_700_000_000)
    let observations = [
        BasketObservation(storeName: "Cerca", productName: "Leche", unitPrice: 10, observedAt: observedAt),
        BasketObservation(storeName: "Lejos", productName: "Leche", unitPrice: 8, observedAt: observedAt),
    ]
    let result = BasketEstimator.estimate(
        list: [
            BasketLine(productName: "Leche", quantity: 1),
            BasketLine(productName: "Huevo", quantity: 1),
        ],
        stores: stores,
        observations: observations,
        origin: origin
    )
    #expect(result.nearestComplete == nil)
    #expect(result.bestPartial?.storeName == "Cerca")
    #expect(result.bestPartial?.missingProductNames == ["Huevo"])
}

@Test func newerObservationReplacesThePrice() throws {
    let older = Date(timeIntervalSince1970: 1_700_000_000)
    let newer = Date(timeIntervalSince1970: 1_800_000_000)
    let result = BasketEstimator.estimate(
        list: [BasketLine(productName: "Leche entera 1 L", quantity: 2)],
        stores: [BasketStore(name: "Super Norte", location: GeoPoint.reforma)],
        observations: [
            BasketObservation(storeName: "Super Norte", productName: "Leche entera 1 L", unitPrice: decimal("28.50"), observedAt: older),
            BasketObservation(storeName: "SUPER NORTE", productName: "leche entera 1 l", unitPrice: decimal("30.00"), observedAt: newer),
        ],
        origin: GeoPoint.reforma
    )
    let quote = try #require(result.nearestComplete)
    #expect(quote.lines.first?.unitPrice == decimal("30.00"))
    #expect(quote.total == decimal("60.00"))
}

private func decimal(_ raw: String) -> Decimal {
    Decimal(string: raw, locale: Locale(identifier: "en_US_POSIX")) ?? .zero
}
