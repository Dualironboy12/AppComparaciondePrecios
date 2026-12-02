import SwiftData
import SwiftUI
import UIKit

struct ReceiptReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(LocationProvider.self) private var location
    @Environment(EstimateOrigin.self) private var origin
    @Query(sort: \Store.name) private var stores: [Store]

    @State private var draft: ReceiptDraft
    @State private var storeChoice: StoreChoice = .newStore
    @State private var errorMessage: String?

    init(draft: ReceiptDraft) {
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                if draft.rawText.isEmpty {
                    Section {
                        Text("No se leyó texto en la foto. Escribe los productos antes de guardar.")
                    }
                }

                if let data = draft.imageData, let image = UIImage(data: data) {
                    Section {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 180)
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel("Foto del ticket")
                    }
                }

                if !draft.extractionNote.isEmpty {
                    Section {
                        Text(draft.extractionNote)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                storeSection
                linesSection

                if !draft.rawText.isEmpty {
                    Section("Texto leído") {
                        Text(draft.rawText)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }
            }
            .navigationTitle("Revisar ticket")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button("Guardar") { save() }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                    .disabled(!canSave)
                    .accessibilityIdentifier("save.receipt")
                    .accessibilityHint("Guarda el ticket en este dispositivo y actualiza los precios de la tienda.")
                    .padding()
            }
            .onAppear(perform: reconcileStore)
            .onChange(of: storeChoice) { previous, choice in
                switch choice {
                case .existing(let name):
                    draft.storeName = name
                case .newStore:
                    if case .existing = previous {
                        draft.storeName = ""
                    }
                }
            }
            .alert("No se pudo guardar", isPresented: errorIsPresented) {
                Button("Aceptar", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var storeSection: some View {
        Section("Tienda") {
            Picker("Tienda", selection: $storeChoice) {
                ForEach(stores) { store in
                    Text(store.name).tag(StoreChoice.existing(store.name))
                }
                Text("Nueva tienda").tag(StoreChoice.newStore)
            }
            .accessibilityHint("Elige una tienda guardada o registra una nueva.")

            if storeChoice == .newStore {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Nombre de la tienda nueva")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Nombre de la tienda nueva", text: $draft.storeName)
                }
            }

            DatePicker("Fecha", selection: $draft.purchasedAt, displayedComponents: .date)
            amountField("Descuento", value: $draft.discountTotal)
            amountField("Total del ticket", value: $draft.ticketTotal)
            amountField("IVA", value: $draft.taxTotal)
        }
    }

    private func amountField(_ title: String, value: Binding<Decimal>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(title, value: value, format: .number.precision(.fractionLength(2)))
                .accessibilityLabel(title)
        }
    }

    private var linesSection: some View {
        Section("Productos") {
            ForEach($draft.lines) { $line in
                ReceiptLineEditor(line: $line) {
                    draft.lines.removeAll { $0.id == line.id }
                }
            }
            .onDelete { offsets in
                draft.lines.remove(atOffsets: offsets)
            }
            Button("Agregar producto") {
                draft.lines.append(ReceiptDraft.Line(productName: "", quantity: 1, unitPrice: 0))
            }
        }
    }

    private var canSave: Bool {
        !draft.storeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && draft.lines.contains { line in
                !line.productName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && line.quantity > 0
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

    private func reconcileStore() {
        let key = ProductName.normalized(draft.storeName)
        if let match = stores.first(where: { ProductName.normalized($0.name) == key }), !key.isEmpty {
            storeChoice = .existing(match.name)
            draft.storeName = match.name
        } else {
            storeChoice = .newStore
        }
    }

    private func save() {
        let resolved = origin.resolve(gps: location.coordinate, stores: stores)
        do {
            try ReceiptSaver.save(
                draft,
                gps: location.coordinate,
                reference: resolved.point,
                in: modelContext
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct ReceiptLineEditor: View {
    @Binding var line: ReceiptDraft.Line
    var onRemove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            labeledField("Nombre del artículo", text: $line.productName)
            labeledAmount("Cantidad", value: $line.quantity)
            labeledAmount("Precio unitario", value: $line.unitPrice)
            Text("Importe \(line.lineTotal, format: .currency(code: "MXN"))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Quitar", role: .destructive, action: onRemove)
                .accessibilityLabel("Quitar \(line.productName)")
        }
        .accessibilityElement(children: .contain)
    }

    private func labeledField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(title, text: text)
                .accessibilityLabel(title)
        }
    }

    private func labeledAmount(_ title: String, value: Binding<Decimal>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(title, value: value, format: .number)
                .accessibilityLabel(title)
        }
    }
}

private enum StoreChoice: Hashable {
    case existing(String)
    case newStore
}
