import Foundation
import UIKit
import Vision

nonisolated enum VisionReceiptReader {
    static func recognizeText(in image: CGImage) async throws -> String {
        var documents = RecognizeDocumentsRequest()
        documents.textRecognitionOptions.recognitionLanguages = [
            Locale.Language(identifier: "es-MX"),
            Locale.Language(identifier: "en-US"),
        ]
        documents.textRecognitionOptions.useLanguageCorrection = true
        documents.textRecognitionOptions.customWords = ["SUPER", "LECHE", "TORTILLA", "JITOMATE", "DESCUENTO", "TOTAL"]
        let documentObservations = try await documents.perform(on: image)
        let documentText = documentObservations
            .map(\.document.text.transcript)
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if documentText.count >= 12 {
            return documentText
        }

        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = [
            Locale.Language(identifier: "es-MX"),
            Locale.Language(identifier: "en-US"),
        ]
        request.usesLanguageCorrection = true
        request.customWords = ["SUPER", "LECHE", "TORTILLA", "JITOMATE", "DESCUENTO", "TOTAL"]
        let observations = try await request.perform(on: image)
        return observations
            .compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n")
    }
}

enum ReceiptScanner {
    static func draft(from imageData: Data, knownStores: [String] = []) async -> ReceiptDraft {
        let text: String
        if let cgImage = cgImage(from: imageData),
           let recognized = try? await VisionReceiptReader.recognizeText(in: cgImage) {
            text = recognized
        } else {
            text = ""
        }
        let outcome = await ReceiptIntelligence.shared.extract(text: text, knownStores: knownStores)
        return ReceiptDraft(
            parsed: outcome.parsed,
            rawText: text,
            imageData: imageData,
            extractionNote: outcome.note
        )
    }

    private static func cgImage(from data: Data) -> CGImage? {
        guard let image = UIImage(data: data) else { return nil }
        let maxSide: CGFloat = 2_000
        let longest = max(image.size.width, image.size.height)
        guard longest > maxSide, longest > 0 else { return image.cgImage }
        let scale = maxSide / longest
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }.cgImage
    }
}
