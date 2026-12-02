import Foundation
import SwiftData

nonisolated enum ObservationSource: String, Codable, Sendable {
    case seed
    case receipt
}

@Model
final class PriceObservation {
    var unitPrice: Decimal
    var quantity: Decimal
    var observedAt: Date
    var source: ObservationSource

    var store: Store?
    var product: Product?

    @Relationship(deleteRule: .nullify, inverse: \ReceiptLine.observation)
    var receiptLine: ReceiptLine?

    init(unitPrice: Decimal, quantity: Decimal, observedAt: Date, source: ObservationSource) {
        self.unitPrice = unitPrice
        self.quantity = quantity
        self.observedAt = observedAt
        self.source = source
    }
}
