import Testing
@testable import AppPrecios

@Test @MainActor func photoOfSampleReceiptBuildsADraft() async {
    let data = SampleReceiptImage.pngData()
    let draft = await ReceiptScanner.draft(from: data)
    #expect(draft.imageData == data)
    let haystack = (draft.rawText + " " + draft.lines.map(\.productName).joined(separator: " ")).lowercased()
    #expect(haystack.contains("leche") || haystack.contains("super"))
}
