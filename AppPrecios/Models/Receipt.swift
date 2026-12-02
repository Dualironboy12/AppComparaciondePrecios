import Foundation
import SwiftData

@Model
final class Receipt {
    var storeName: String
    var purchasedAt: Date
    var discountTotal: Decimal
    var ticketTotal: Decimal = 0
    var taxTotal: Decimal = 0
    var rawText: String
    var createdAt: Date

    @Attribute(.externalStorage) var imageData: Data?

    var store: Store?

    @Relationship(deleteRule: .cascade, inverse: \ReceiptLine.receipt)
    var lines: [ReceiptLine] = []

    init(
        storeName: String,
        purchasedAt: Date,
        discountTotal: Decimal,
        ticketTotal: Decimal = 0,
        taxTotal: Decimal = 0,
        rawText: String,
        imageData: Data?,
        createdAt: Date = .now
    ) {
        self.storeName = storeName
        self.purchasedAt = purchasedAt
        self.discountTotal = discountTotal
        self.ticketTotal = ticketTotal
        self.taxTotal = taxTotal
        self.rawText = rawText
        self.imageData = imageData
        self.createdAt = createdAt
    }
}

@Model
final class ReceiptLine {
    var productName: String
    var quantity: Decimal
    var unitPrice: Decimal
    var lineTotal: Decimal

    var receipt: Receipt?
    var product: Product?
    var observation: PriceObservation?

    init(productName: String, quantity: Decimal, unitPrice: Decimal, lineTotal: Decimal) {
        self.productName = productName
        self.quantity = quantity
        self.unitPrice = unitPrice
        self.lineTotal = lineTotal
    }
}
