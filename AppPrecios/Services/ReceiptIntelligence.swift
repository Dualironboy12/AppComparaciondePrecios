import Foundation
import FoundationModels
import NaturalLanguage

struct ReceiptExtractionOutcome: Sendable {
    var parsed: ParsedReceipt
    var note: String
}

/// Una sola sesión del modelo del sistema. El texto del ticket va en el prompt, no en las instrucciones.
actor ReceiptIntelligence {
    static let shared = ReceiptIntelligence()

    private var session: LanguageModelSession?
    private var didPrewarm = false

    func prewarm() {
        guard Self.modelIsUsable, let session = preparedSession() else { return }
        guard !didPrewarm else { return }
        session.prewarm()
        didPrewarm = true
    }

    func extract(text: String, knownStores: [String]) async -> ReceiptExtractionOutcome {
        let rules = ReceiptTextParser.parse(text)
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return ReceiptExtractionOutcome(parsed: rules, note: Self.rulesNote)
        }
        guard Self.modelIsUsable, let session = preparedSession() else {
            return ReceiptExtractionOutcome(
                parsed: rules,
                note: Self.unavailableNote(SystemLanguageModel.default.availability)
            )
        }
        if session.isResponding {
            return ReceiptExtractionOutcome(parsed: rules, note: Self.busyNote)
        }

        let clipped = String(text.prefix(6_000))
        let stores = knownStores.prefix(40).joined(separator: ", ")
        let language = Self.receiptLanguage(in: clipped)
        let prompt = """
        Receipt language: \(language).
        Copy every amount exactly as printed. Do not calculate or round.
        Use a known store name when it is the same place. Known stores: \(stores.isEmpty ? "none" : stores).
        Receipt text:
        \(clipped)
        """

        do {
            let response = try await session.respond(
                to: prompt,
                generating: GeneratedReceipt.self,
                options: GenerationOptions(sampling: .greedy, maximumResponseTokens: 800)
            )
            let parsed = ReceiptFieldMapping.parsedReceipt(
                from: response.content.fields,
                knownStores: knownStores
            )
            guard !parsed.lines.isEmpty else {
                return ReceiptExtractionOutcome(parsed: rules, note: Self.failureNote)
            }
            return ReceiptExtractionOutcome(
                parsed: parsed,
                note: String(localized: "Propuesto con Apple Intelligence. Revisa los montos antes de guardar.")
            )
        } catch {
            return ReceiptExtractionOutcome(parsed: rules, note: Self.failureNote)
        }
    }

    private func preparedSession() -> LanguageModelSession? {
        if let session { return session }
        guard Self.modelIsUsable else { return nil }
        let created = LanguageModelSession {
            "You extract supermarket receipt fields."
            "Copy printed amounts exactly. Do not invent prices or do arithmetic."
            "Leave a field empty when the receipt does not show it."
        }
        session = created
        return created
    }

    private static var modelIsUsable: Bool {
        guard case .available = SystemLanguageModel.default.availability else { return false }
        let candidates = [Locale.current, Locale(identifier: "es_MX"), Locale(identifier: "en_US")]
        return candidates.contains { SystemLanguageModel.default.supportsLocale($0) }
    }

    private static func receiptLanguage(in text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.spanish, .english]
        recognizer.processString(text)
        return recognizer.dominantLanguage == .english ? "English" : "Spanish"
    }

    private static var rulesNote: String {
        String(localized: "Lectura por reglas. Revisa tienda, productos, total e IVA.")
    }

    private static var failureNote: String {
        String(localized: "No se pudo usar Apple Intelligence. Se usó la lectura por reglas.")
    }

    private static var busyNote: String {
        String(localized: "Apple Intelligence está ocupado. Se usó la lectura por reglas.")
    }

    private static func unavailableNote(_ availability: SystemLanguageModel.Availability) -> String {
        switch availability {
        case .available:
            return String(localized: "Apple Intelligence no admite este idioma. Se usó la lectura por reglas.")
        case .unavailable(.appleIntelligenceNotEnabled):
            return String(localized: "Apple Intelligence está apagado. Se usó la lectura por reglas.")
        case .unavailable(.modelNotReady):
            return String(localized: "El modelo de Apple Intelligence aún no está listo. Se usó la lectura por reglas.")
        case .unavailable(.deviceNotEligible):
            return String(localized: "Este dispositivo no puede usar Apple Intelligence. Se usó la lectura por reglas.")
        case .unavailable:
            return rulesNote
        }
    }
}

@Generable
nonisolated struct GeneratedReceipt {
    @Guide(description: "Store name printed on the receipt, without the street address")
    var storeName: String

    @Guide(description: "Purchase date copied as dd/MM/yyyy, or empty")
    var purchaseDate: String

    @Guide(description: "Purchased products only, excluding totals, tax, payment, and discounts")
    var lines: [GeneratedReceiptLine]

    @Guide(description: "Discount amount copied exactly, such as 5.00, or empty")
    var discount: String

    @Guide(description: "Final ticket total copied exactly, such as 67.00, or empty")
    var ticketTotal: String

    @Guide(description: "IVA or tax amount copied exactly, or empty")
    var tax: String
}

@Generable
nonisolated struct GeneratedReceiptLine {
    @Guide(description: "Product name in the receipt language, without prices")
    var name: String

    @Guide(description: "Quantity copied exactly, such as 1 or 0.5")
    var quantity: String

    @Guide(description: "Unit price copied exactly, such as 28.50")
    var unitPrice: String
}

extension GeneratedReceipt {
    var fields: ReceiptFieldSet {
        ReceiptFieldSet(
            storeName: storeName,
            purchaseDate: purchaseDate,
            lines: lines.map { ReceiptFieldSet.Line(name: $0.name, quantity: $0.quantity, unitPrice: $0.unitPrice) },
            discount: discount,
            ticketTotal: ticketTotal,
            tax: tax
        )
    }
}
