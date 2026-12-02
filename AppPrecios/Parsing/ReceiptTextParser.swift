import Foundation

nonisolated struct ParsedReceipt: Equatable, Sendable {
    var storeName: String?
    var purchasedAt: Date?
    var lines: [Line]
    var discountTotal: Decimal
    var ticketTotal: Decimal = 0
    var taxTotal: Decimal = 0

    struct Line: Equatable, Sendable {
        var productName: String
        var quantity: Decimal
        var unitPrice: Decimal
        var lineTotal: Decimal
    }
}

/// Interpreta el texto de un ticket de supermercado en español.
nonisolated enum ReceiptTextParser {
    static func parse(_ text: String, calendar: Calendar = mexicoCityCalendar) -> ParsedReceipt {
        let rows = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var storeName: String?
        var purchasedAt: Date?
        var lines: [ParsedReceipt.Line] = []
        var discount = Decimal.zero
        var ticketTotal = Decimal.zero
        var taxTotal = Decimal.zero

        for row in rows {
            if purchasedAt == nil, let date = date(in: row, calendar: calendar), !containsLetter(row) {
                purchasedAt = date
                continue
            }
            if purchasedAt == nil, let date = date(in: row, calendar: calendar) {
                purchasedAt = date
            }
            if isAddress(row) {
                continue
            }

            let split = trailingNumbers(in: row)
            let name = split.name.trimmingCharacters(in: .whitespaces)
            if storeName == nil, split.numbers.isEmpty, isStoreCandidate(name) {
                storeName = name
                continue
            }
            if name.isEmpty {
                continue
            }

            let key = ProductName.normalized(name)
            if key.contains("descuento") {
                discount += split.numbers.reduce(Decimal.zero) { $0 + abs($1) }
                continue
            }
            if isTotalLine(key), let amount = lastPositive(split.numbers) {
                ticketTotal = amount
                continue
            }
            if isTaxLine(key), let amount = lastPositive(split.numbers) {
                taxTotal = amount
                continue
            }
            if isSkipped(key) || split.numbers.contains(where: { $0 < 0 }) {
                continue
            }
            if let line = productLine(name: name, numbers: split.numbers) {
                lines.append(line)
            }
        }

        return ParsedReceipt(
            storeName: storeName,
            purchasedAt: purchasedAt,
            lines: lines,
            discountTotal: discount,
            ticketTotal: ticketTotal,
            taxTotal: taxTotal
        )
    }

    static func parseDate(_ text: String, calendar: Calendar = mexicoCityCalendar) -> Date? {
        date(in: text, calendar: calendar)
    }

    private static var mexicoCityCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Mexico_City") ?? .gmt
        return calendar
    }

    private static func productLine(name: String, numbers: [Decimal]) -> ParsedReceipt.Line? {
        let quantity: Decimal
        let unitPrice: Decimal
        let lineTotal: Decimal

        switch numbers.count {
        case 0:
            return nil
        case 1:
            quantity = 1
            unitPrice = numbers[0]
            lineTotal = numbers[0]
        case 2:
            let first = numbers[0]
            let second = numbers[1]
            if first > 0, first <= 99, isWhole(first) {
                quantity = first
                lineTotal = second
                unitPrice = second / first
            } else if first > 0 {
                unitPrice = first
                lineTotal = second
                quantity = second / first
            } else {
                return nil
            }
        default:
            let first = numbers[0]
            let statedTotal = numbers[numbers.count - 1]
            let statedUnit = numbers[numbers.count - 2]
            guard first > 0 else { return nil }
            quantity = first
            let expected = first * statedUnit
            if difference(expected, statedTotal) > Decimal(string: "0.05")! {
                unitPrice = statedTotal / first
                lineTotal = statedTotal
            } else {
                unitPrice = statedUnit
                lineTotal = statedTotal
            }
        }

        guard quantity > 0, unitPrice >= 0 else { return nil }
        return ParsedReceipt.Line(
            productName: name,
            quantity: quantity,
            unitPrice: unitPrice,
            lineTotal: lineTotal
        )
    }

    private static func trailingNumbers(in line: String) -> (name: String, numbers: [Decimal]) {
        var tokens = line.split(whereSeparator: \.isWhitespace).map(String.init)
        var numbers: [Decimal] = []
        while let last = tokens.last, let value = parseDecimalToken(last) {
            numbers.insert(value, at: 0)
            tokens.removeLast()
        }
        return (tokens.joined(separator: " "), numbers)
    }

    static func parseDecimalToken(_ raw: String) -> Decimal? {
        var token = raw.replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: "MXN", with: "")
            .replacingOccurrences(of: " ", with: "")
        guard !token.isEmpty else { return nil }
        let negative = token.hasPrefix("-")
        if negative {
            token.removeFirst()
        }
        guard !token.isEmpty, token.allSatisfy({ $0.isNumber || $0 == "." || $0 == "," }) else {
            return nil
        }

        let dot = token.lastIndex(of: ".")
        let comma = token.lastIndex(of: ",")
        let decimalIndex: String.Index? = switch (dot, comma) {
        case let (dot?, comma?):
            max(dot, comma)
        case let (dot?, nil):
            dot
        case let (nil, comma?):
            comma
        default:
            nil
        }

        let normalized: String
        if let decimalIndex {
            let fraction = token[token.index(after: decimalIndex)...]
            let integer = token[..<decimalIndex]
                .replacingOccurrences(of: ".", with: "")
                .replacingOccurrences(of: ",", with: "")
            if fraction.count == 3, dot == nil || comma == nil {
                normalized = integer + fraction
            } else if fraction.count <= 2 {
                normalized = integer + "." + fraction
            } else {
                return nil
            }
        } else {
            normalized = token
        }

        guard let value = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")) else {
            return nil
        }
        return negative ? -value : value
    }

    private static func date(in line: String, calendar: Calendar) -> Date? {
        guard let match = line.firstMatch(of: /(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{2,4})/) else {
            return nil
        }
        guard let day = Int(match.output.1), let month = Int(match.output.2), var year = Int(match.output.3) else {
            return nil
        }
        if year < 100 {
            year += 2000
        }
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.day = day
        components.month = month
        components.year = year
        components.hour = 12
        return components.date
    }

    private static func isAddress(_ line: String) -> Bool {
        let key = ProductName.normalized(line)
        let hints = ["av.", "av ", "avenida", "calle", "blvd", "boulevard", "colonia", "c.p", "cdmx", "ciudad de mexico"]
        return hints.contains { key.contains($0) }
    }

    private static func isStoreCandidate(_ name: String) -> Bool {
        let key = ProductName.normalized(name)
        return key.count >= 3 && containsLetter(name) && !isSkipped(key) && !key.contains("descuento")
    }

    private static func isTotalLine(_ key: String) -> Bool {
        if key.contains("subtotal") { return false }
        return key == "total" || key.hasPrefix("total ") || key.hasSuffix(" total") || key.contains("total a pagar")
    }

    private static func isTaxLine(_ key: String) -> Bool {
        key == "iva" || key.hasPrefix("iva ") || key.contains("i.v.a")
    }

    private static func lastPositive(_ numbers: [Decimal]) -> Decimal? {
        numbers.last { $0 > 0 }
    }

    private static func isSkipped(_ key: String) -> Bool {
        let skipped: Set<String> = [
            "total", "subtotal", "iva", "cambio", "efectivo", "tarjeta", "propina",
            "gracias", "rfc", "folio", "pago", "articulos", "importe",
        ]
        return skipped.contains(key) || key.hasPrefix("total ") || key.hasPrefix("subtotal")
    }

    private static func containsLetter(_ text: String) -> Bool {
        text.unicodeScalars.contains { CharacterSet.letters.contains($0) }
    }

    private static func isWhole(_ value: Decimal) -> Bool {
        var source = value
        var rounded = Decimal()
        NSDecimalRound(&rounded, &source, 0, .plain)
        return rounded == value
    }

    private static func difference(_ lhs: Decimal, _ rhs: Decimal) -> Decimal {
        let value = lhs - rhs
        return value < 0 ? -value : value
    }

    private static func abs(_ value: Decimal) -> Decimal {
        value < 0 ? -value : value
    }
}
