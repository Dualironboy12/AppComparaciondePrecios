import Foundation

nonisolated struct BasketLine: Equatable, Sendable {
    var productName: String
    var quantity: Decimal
}

nonisolated struct BasketStore: Equatable, Sendable {
    var name: String
    var location: GeoPoint
}

nonisolated struct BasketObservation: Equatable, Sendable {
    var storeName: String
    var productName: String
    var unitPrice: Decimal
    var observedAt: Date
}

nonisolated struct BasketQuote: Equatable, Sendable {
    var storeName: String
    var distanceMeters: Double
    var total: Decimal
    var lines: [Line]
    var missingProductNames: [String]

    struct Line: Equatable, Sendable {
        var productName: String
        var quantity: Decimal
        var unitPrice: Decimal
        var lineTotal: Decimal
    }

    var isComplete: Bool { missingProductNames.isEmpty }
}

nonisolated struct BasketEstimate: Equatable, Sendable {
    var nearestComplete: BasketQuote?
    var cheaperFarther: BasketQuote?
    var bestPartial: BasketQuote?
}

/// Elige la tienda más cercana que tiene precio vigente para cada producto de la lista.
nonisolated enum BasketEstimator {
    static func estimate(
        list: [BasketLine],
        stores: [BasketStore],
        observations: [BasketObservation],
        origin: GeoPoint
    ) -> BasketEstimate {
        let items = merged(list)
        guard !items.isEmpty else {
            return BasketEstimate(nearestComplete: nil, cheaperFarther: nil, bestPartial: nil)
        }

        let latest = latestPrices(observations)
        let quotes = stores.map { quote(for: $0, items: items, prices: latest, origin: origin) }
        let complete = quotes
            .filter(\.isComplete)
            .sorted { $0.distanceMeters < $1.distanceMeters }

        if let nearest = complete.first {
            let cheaper = complete
                .dropFirst()
                .filter { $0.total < nearest.total && $0.distanceMeters > nearest.distanceMeters }
                .min { $0.total < $1.total }
            return BasketEstimate(nearestComplete: nearest, cheaperFarther: cheaper, bestPartial: nil)
        }

        let partial = quotes
            .filter { !$0.isComplete && $0.lines.count > 0 }
            .sorted { lhs, rhs in
                if lhs.lines.count != rhs.lines.count {
                    return lhs.lines.count > rhs.lines.count
                }
                return lhs.distanceMeters < rhs.distanceMeters
            }
            .first
        return BasketEstimate(nearestComplete: nil, cheaperFarther: nil, bestPartial: partial)
    }

    private static func merged(_ list: [BasketLine]) -> [(name: String, key: String, quantity: Decimal)] {
        var order: [String] = []
        var quantities: [String: Decimal] = [:]
        var names: [String: String] = [:]
        for line in list where line.quantity > 0 {
            let key = ProductName.normalized(line.productName)
            guard !key.isEmpty else { continue }
            if quantities[key] == nil {
                order.append(key)
                names[key] = line.productName
                quantities[key] = line.quantity
            } else {
                quantities[key, default: 0] += line.quantity
            }
        }
        return order.map { key in
            (name: names[key] ?? key, key: key, quantity: quantities[key] ?? 0)
        }
    }

    private static func latestPrices(_ observations: [BasketObservation]) -> [String: BasketObservation] {
        var latest: [String: BasketObservation] = [:]
        for observation in observations where observation.unitPrice >= 0 {
            let key = priceKey(store: observation.storeName, product: observation.productName)
            if let existing = latest[key], existing.observedAt > observation.observedAt {
                continue
            }
            latest[key] = observation
        }
        return latest
    }

    private static func quote(
        for store: BasketStore,
        items: [(name: String, key: String, quantity: Decimal)],
        prices: [String: BasketObservation],
        origin: GeoPoint
    ) -> BasketQuote {
        var lines: [BasketQuote.Line] = []
        var missing: [String] = []
        var total: Decimal = 0
        for item in items {
            let key = priceKey(store: store.name, product: item.name)
            guard let price = prices[key] else {
                missing.append(item.name)
                continue
            }
            let lineTotal = item.quantity * price.unitPrice
            total += lineTotal
            lines.append(
                BasketQuote.Line(
                    productName: item.name,
                    quantity: item.quantity,
                    unitPrice: price.unitPrice,
                    lineTotal: lineTotal
                )
            )
        }
        return BasketQuote(
            storeName: store.name,
            distanceMeters: origin.distance(to: store.location),
            total: total,
            lines: lines,
            missingProductNames: missing
        )
    }

    private static func priceKey(store: String, product: String) -> String {
        ProductName.normalized(store) + "\u{1F}" + ProductName.normalized(product)
    }
}
