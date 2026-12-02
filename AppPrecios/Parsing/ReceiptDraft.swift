import Foundation

struct ReceiptDraft: Identifiable {
    var id = UUID()
    var storeName: String
    var purchasedAt: Date
    var discountTotal: Decimal
    var ticketTotal: Decimal
    var taxTotal: Decimal
    var lines: [Line]
    var rawText: String
    var imageData: Data?
    var extractionNote: String

    struct Line: Identifiable {
        var id = UUID()
        var productName: String
        var quantity: Decimal
        var unitPrice: Decimal

        var lineTotal: Decimal { quantity * unitPrice }
    }

    init(
        parsed: ParsedReceipt,
        rawText: String,
        imageData: Data?,
        extractionNote: String = "",
        fallbackDate: Date = .now
    ) {
        storeName = parsed.storeName ?? ""
        purchasedAt = parsed.purchasedAt ?? fallbackDate
        discountTotal = parsed.discountTotal
        ticketTotal = parsed.ticketTotal
        taxTotal = parsed.taxTotal
        lines = parsed.lines.map { line in
            Line(productName: line.productName, quantity: line.quantity, unitPrice: line.unitPrice)
        }
        self.rawText = rawText
        self.imageData = imageData
        self.extractionNote = extractionNote
    }
}
