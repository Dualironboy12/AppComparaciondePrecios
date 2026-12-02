import Foundation

/// Campos de un ticket ya separados, con montos todavía en texto para no calcularlos.
nonisolated struct ReceiptFieldSet: Equatable, Sendable {
    var storeName: String
    var purchaseDate: String
    var lines: [Line]
    var discount: String
    var ticketTotal: String
    var tax: String

    struct Line: Equatable, Sendable {
        var name: String
        var quantity: String
        var unitPrice: String
    }
}

/// Convierte montos copiados como texto en el recibo analizado.
nonisolated enum ReceiptFieldMapping {
    static func parsedReceipt(from fields: ReceiptFieldSet, knownStores: [String] = []) -> ParsedReceipt {
        let lines = fields.lines.compactMap { line -> ParsedReceipt.Line? in
            let name = line.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }
            let quantity = ReceiptTextParser.parseDecimalToken(line.quantity) ?? 1
            guard quantity > 0, let unitPrice = ReceiptTextParser.parseDecimalToken(line.unitPrice), unitPrice >= 0 else {
                return nil
            }
            return ParsedReceipt.Line(
                productName: name,
                quantity: quantity,
                unitPrice: unitPrice,
                lineTotal: quantity * unitPrice
            )
        }

        return ParsedReceipt(
            storeName: matchedStore(fields.storeName, knownStores: knownStores),
            purchasedAt: ReceiptTextParser.parseDate(fields.purchaseDate),
            lines: lines,
            discountTotal: positiveAmount(fields.discount),
            ticketTotal: positiveAmount(fields.ticketTotal),
            taxTotal: positiveAmount(fields.tax)
        )
    }

    private static func matchedStore(_ name: String, knownStores: [String]) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let key = ProductName.normalized(trimmed)
        if let known = knownStores.first(where: { ProductName.normalized($0) == key }) {
            return known
        }
        return trimmed
    }

    private static func positiveAmount(_ raw: String) -> Decimal {
        guard let value = ReceiptTextParser.parseDecimalToken(raw) else { return 0 }
        return value < 0 ? -value : value
    }
}
