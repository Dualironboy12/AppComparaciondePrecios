import Foundation
import Testing
@testable import AppPrecios

@Test func sampleReceiptExtractsStoreDateLinesAndDiscount() throws {
    let parsed = ReceiptTextParser.parse(SampleReceipt.text)
    #expect(parsed.storeName == "SUPER NORTE")
    #expect(parsed.discountTotal == 5)
    #expect(parsed.ticketTotal == decimal("67.00"))
    #expect(parsed.taxTotal == 0)
    #expect(parsed.lines.count == 2)

    let calendar = Calendar(identifier: .gregorian)
    var mexico = calendar
    mexico.timeZone = TimeZone(identifier: "America/Mexico_City") ?? .gmt
    let date = try #require(parsed.purchasedAt)
    #expect(mexico.component(.day, from: date) == 24)
    #expect(mexico.component(.month, from: date) == 10)
    #expect(mexico.component(.year, from: date) == 2026)

    let leche = try #require(parsed.lines.first { $0.productName == "LECHE ENTERA 1 L" })
    #expect(leche.quantity == 1)
    #expect(leche.unitPrice == decimal("30.00"))
    #expect(leche.lineTotal == decimal("30.00"))
    #expect(parsed.lines.contains { $0.productName == "TOTAL" } == false)
}

@Test func parserReadsQuantitiesAndGroupedAmounts() throws {
    let parsed = ReceiptTextParser.parse("""
    MERCADO
    HUEVO 2 48.00
    ARROZ 1,234.50
    FRIJOL 1.234,50
    """)
    let huevo = try #require(parsed.lines.first { $0.productName == "HUEVO" })
    #expect(huevo.quantity == 2)
    #expect(huevo.lineTotal == decimal("48.00"))
    #expect(huevo.unitPrice == decimal("24.00"))

    let arroz = try #require(parsed.lines.first { $0.productName == "ARROZ" })
    #expect(arroz.unitPrice == decimal("1234.50"))
    let frijol = try #require(parsed.lines.first { $0.productName == "FRIJOL" })
    #expect(frijol.unitPrice == decimal("1234.50"))
}

@Test func parserIgnoresAddressAndTotal() {
    let parsed = ReceiptTextParser.parse("""
    SUPER NORTE
    AV. REFORMA 222
    TOTAL 67.00
    """)
    #expect(parsed.storeName == "SUPER NORTE")
    #expect(parsed.lines.isEmpty)
    #expect(parsed.ticketTotal == decimal("67.00"))
}

@Test func parserCapturesIVAWithoutTurningItIntoAProduct() {
    let parsed = ReceiptTextParser.parse("""
    TIENDA CENTRO
    LECHE 1 28.50 28.50
    IVA 4.56
    TOTAL 33.06
    """)
    #expect(parsed.lines.count == 1)
    #expect(parsed.taxTotal == decimal("4.56"))
    #expect(parsed.ticketTotal == decimal("33.06"))
}

@Test func productNamesMatchWithoutAccents() {
    #expect(ProductName.normalized("Tortilla de maíz 1 kg") == "tortilla de maiz 1 kg")
    #expect(ProductName.normalized("  LECHE   entera ") == ProductName.normalized("leche entera"))
}

@Test func decimalTokensKeepSignAndSeparators() {
    #expect(ReceiptTextParser.parseDecimalToken("30.00") == decimal("30.00"))
    #expect(ReceiptTextParser.parseDecimalToken("-$5.00") == decimal("-5.00"))
    #expect(ReceiptTextParser.parseDecimalToken("1,234.50") == decimal("1234.50"))
}

private func decimal(_ raw: String) -> Decimal {
    Decimal(string: raw, locale: Locale(identifier: "en_US_POSIX")) ?? .zero
}
