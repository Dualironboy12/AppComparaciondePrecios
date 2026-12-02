import Foundation
import SwiftData

enum ReceiptSaveError: LocalizedError {
    case missingStore
    case missingLines

    var errorDescription: String? {
        switch self {
        case .missingStore:
            String(localized: "Escribe el nombre de la tienda.")
        case .missingLines:
            String(localized: "Agrega al menos un producto con cantidad.")
        }
    }
}

enum ReceiptSaver {
    static func save(
        _ draft: ReceiptDraft,
        gps: GeoPoint?,
        reference: GeoPoint,
        in context: ModelContext
    ) throws {
        let storeName = draft.storeName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !storeName.isEmpty else { throw ReceiptSaveError.missingStore }

        let validLines = draft.lines.filter { line in
            !line.productName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && line.quantity > 0
                && line.unitPrice >= 0
        }
        guard !validLines.isEmpty else { throw ReceiptSaveError.missingLines }

        let stores = try context.fetch(FetchDescriptor<Store>())
        let storeKey = ProductName.normalized(storeName)
        let store: Store
        if let match = stores.first(where: { ProductName.normalized($0.name) == storeKey }) {
            store = match
        } else {
            let point = gps ?? reference
            store = Store(name: storeName, address: "", latitude: point.latitude, longitude: point.longitude)
            context.insert(store)
        }

        var productsByKey: [String: Product] = [:]
        for product in try context.fetch(FetchDescriptor<Product>()) {
            productsByKey[product.normalizedName] = product
        }

        let receipt = Receipt(
            storeName: store.name,
            purchasedAt: draft.purchasedAt,
            discountTotal: draft.discountTotal,
            ticketTotal: draft.ticketTotal,
            taxTotal: draft.taxTotal,
            rawText: draft.rawText,
            imageData: draft.imageData
        )
        context.insert(receipt)
        receipt.store = store

        for line in validLines {
            let displayName = line.productName.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = ProductName.normalized(displayName)
            let product: Product
            if let existing = productsByKey[key] {
                product = existing
            } else {
                product = Product(name: displayName)
                context.insert(product)
                productsByKey[key] = product
            }

            let receiptLine = ReceiptLine(
                productName: displayName,
                quantity: line.quantity,
                unitPrice: line.unitPrice,
                lineTotal: line.lineTotal
            )
            context.insert(receiptLine)
            receiptLine.receipt = receipt
            receiptLine.product = product

            let observation = PriceObservation(
                unitPrice: line.unitPrice,
                quantity: line.quantity,
                observedAt: draft.purchasedAt,
                source: .receipt
            )
            context.insert(observation)
            observation.store = store
            observation.product = product
            observation.receiptLine = receiptLine
        }

        try context.save()
    }
}
