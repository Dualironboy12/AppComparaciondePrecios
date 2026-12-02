import Foundation

/// Clave estable para tratar como el mismo producto dos textos de ticket.
nonisolated enum ProductName {
    /// Minúsculas, sin acentos y con espacios colapsados.
    static func normalized(_ name: String) -> String {
        let folded = name.folding(options: .diacriticInsensitive, locale: Locale(identifier: "es_MX"))
        let lowered = folded.lowercased(with: Locale(identifier: "es_MX"))
        return lowered.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

/// Monto estable de dos decimales para pruebas y accesibilidad, independiente del locale visible.
nonisolated func stableAmount(_ value: Decimal) -> String {
    value.formatted(
        .number
            .precision(.fractionLength(2))
            .locale(Locale(identifier: "en_US_POSIX"))
    )
}
