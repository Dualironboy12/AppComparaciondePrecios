import PhotosUI
import SwiftData
import SwiftUI

struct ScanView: View {
    @Query(sort: \Store.name) private var stores: [Store]
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var draft: ReceiptDraft?
    @State private var isScanning = false
    @State private var isReading = false
    @State private var errorMessage: String?

    var body: some View {
        List {
            Section {
                Text("La foto se queda en este dispositivo. Revisa los datos antes de guardar.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Section {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    Label("Elegir foto", systemImage: "photo")
                }
                .accessibilityIdentifier("scan.photo")
                .accessibilityHint("Abre tus fotos para leer un ticket.")

                Button {
                    isScanning = true
                } label: {
                    Label("Escanear con cámara", systemImage: "doc.viewfinder")
                }
                .accessibilityIdentifier("scan.camera")
                .accessibilityHint("Abre la cámara para fotografiar un ticket.")

                Button {
                    openSample()
                } label: {
                    Label("Usar ticket de ejemplo", systemImage: "text.document")
                }
                .accessibilityIdentifier("scan.sample")
            }

            if isReading {
                ProgressView("Leyendo ticket")
            }
        }
        .navigationTitle("Escanear")
        .task { await ReceiptIntelligence.shared.prewarm() }
        .onChange(of: selectedPhoto) { _, item in
            guard let item else { return }
            Task { await openPhoto(item) }
        }
        .fullScreenCover(isPresented: $isScanning) {
            DocumentScannerView { data in
                isScanning = false
                Task { await open(imageData: data, knownStores: stores.map(\.name)) }
            } onCancel: {
                isScanning = false
            }
            .ignoresSafeArea()
        }
        .sheet(item: $draft) { item in
            ReceiptReviewView(draft: item)
        }
        .alert("No se pudo leer la foto", isPresented: errorIsPresented) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { isPresented in
                if !isPresented { errorMessage = nil }
            }
        )
    }

    private func openPhoto(_ item: PhotosPickerItem) async {
        defer { selectedPhoto = nil }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                errorMessage = String(localized: "No se pudo abrir esa foto.")
                return
            }
            await open(imageData: data, knownStores: stores.map(\.name))
        } catch {
            errorMessage = String(localized: "No se pudo abrir esa foto.")
        }
    }

    private func open(imageData: Data, knownStores: [String]) async {
        isReading = true
        defer { isReading = false }
        draft = await ReceiptScanner.draft(from: imageData, knownStores: knownStores)
    }

    private func openSample() {
        draft = ReceiptDraft(
            parsed: ReceiptTextParser.parse(SampleReceipt.text),
            rawText: SampleReceipt.text,
            imageData: nil,
            extractionNote: String(localized: "Lectura por reglas, sin Apple Intelligence.")
        )
    }
}
