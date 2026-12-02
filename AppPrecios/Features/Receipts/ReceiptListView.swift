import SwiftData
import SwiftUI

struct ReceiptListView: View {
    @Query(sort: \Receipt.purchasedAt, order: .reverse) private var receipts: [Receipt]
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        Group {
            if receipts.isEmpty {
                ContentUnavailableView(
                    "Sin tickets",
                    systemImage: "receipt",
                    description: Text("Escanea un ticket o usa el ejemplo para guardar el primero.")
                )
            } else {
                List {
                    ForEach(receipts) { receipt in
                        NavigationLink(value: receipt.persistentModelID) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(receipt.storeName)
                                    .font(.headline)
                                Text(receipt.purchasedAt, format: .dateTime.day().month(.wide).year())
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("\(receipt.lines.count) productos")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .onDelete(perform: delete)
                }
                .navigationDestination(for: PersistentIdentifier.self) { identifier in
                    if let receipt = modelContext.model(for: identifier) as? Receipt {
                        ReceiptDetailView(receipt: receipt)
                    } else {
                        ContentUnavailableView("Ticket no disponible", systemImage: "receipt")
                    }
                }
            }
        }
        .navigationTitle("Tickets")
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(receipts[index])
        }
    }
}

struct ReceiptDetailView: View {
    let receipt: Receipt

    var body: some View {
        List {
            Section {
                LabeledContent("Tienda", value: receipt.storeName)
                LabeledContent("Fecha") {
                    Text(receipt.purchasedAt, format: .dateTime.day().month(.wide).year())
                }
                LabeledContent("Descuento") {
                    Text(receipt.discountTotal, format: .currency(code: "MXN"))
                }
                LabeledContent("Total del ticket") {
                    Text(receipt.ticketTotal, format: .currency(code: "MXN"))
                }
                LabeledContent("IVA") {
                    Text(receipt.taxTotal, format: .currency(code: "MXN"))
                }
            }
            Section("Productos") {
                ForEach(receipt.lines) { line in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(line.productName)
                        Text(line.lineTotal, format: .currency(code: "MXN"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(line.productName), \(line.quantity) por \(line.unitPrice)")
                }
            }
            if !receipt.rawText.isEmpty {
                Section("Texto leído") {
                    Text(receipt.rawText)
                        .font(.footnote)
                        .textSelection(.enabled)
                }
            }
        }
        .navigationTitle("Ticket")
    }
}
