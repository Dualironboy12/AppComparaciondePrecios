import Foundation
import Testing
@testable import AppPrecios

@Test func mappedFieldsKeepCopiedAmountsAndKnownStore() throws {
    let parsed = ReceiptFieldMapping.parsedReceipt(
        from: ReceiptFieldSet(
            storeName: "super norte",
            purchaseDate: "24/10/2026",
            lines: [
                ReceiptFieldSet.Line(name: "Leche entera 1 L", quantity: "2", unitPrice: "30.00")
            ],
            discount: "5.00",
            ticketTotal: "67.00",
            tax: "8.00"
        ),
        knownStores: ["Super Norte"]
    )
    #expect(parsed.storeName == "Super Norte")
    #expect(parsed.discountTotal == decimal("5.00"))
    #expect(parsed.ticketTotal == decimal("67.00"))
    #expect(parsed.taxTotal == decimal("8.00"))
    let line = try #require(parsed.lines.first)
    #expect(line.quantity == 2)
    #expect(line.unitPrice == decimal("30.00"))
    #expect(line.lineTotal == decimal("60.00"))

    var mexico = Calendar(identifier: .gregorian)
    mexico.timeZone = TimeZone(identifier: "America/Mexico_City") ?? .gmt
    let date = try #require(parsed.purchasedAt)
    #expect(mexico.component(.year, from: date) == 2026)
}

private func decimal(_ raw: String) -> Decimal {
    Decimal(string: raw, locale: Locale(identifier: "en_US_POSIX")) ?? .zero
}
