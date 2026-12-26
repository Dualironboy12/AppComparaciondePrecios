import SwiftData
import SwiftUI

struct ProductSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Product.name) private var products: [Product]
    @Query private var items: [ShoppingListItem]

    @State private var search = ""
    @State private var quantities: [PersistentIdentifier: Int] = [:]

    var body: some View {
        VStack(spacing: 0) {
            TextField("Buscar por nombre", text: $search)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .accessibilityLabel("Buscar por nombre")

            Group {
                if filteredProducts.isEmpty {
                    ContentUnavailableView(
                        "Sin coincidencias",
                        systemImage: "magnifyingglass",
                        description: Text("Prueba con otro nombre.")
                    )
                } else {
                    List(filteredProducts) { product in
                        productRow(product)
                    }
                }
            }
        }
        .searchable(text: $search, prompt: "Buscar producto")
        .navigationTitle("Agregar productos")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Agregar a la lista", action: commit)
                    .disabled(quantities.isEmpty)
            }
        }
    }

    private func productRow(_ product: Product) -> some View {
        let selected = quantities[product.persistentModelID] != nil
        return VStack(alignment: .leading, spacing: 8) {
            Button {
                toggle(product)
            } label: {
                HStack {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    Text(product.name)
                    Spacer()
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(selected ? "Quitar \(product.name)" : "Seleccionar \(product.name)")
            .accessibilityAddTraits(selected ? .isSelected : [])

            if selected {
                Stepper(value: quantityBinding(for: product), in: 1...99) {
                    Text("Cantidad \(quantities[product.persistentModelID] ?? 1)")
                }
                .accessibilityLabel("Cantidad de \(product.name)")
            }
        }
    }

    private var filteredProducts: [Product] {
        ProductName.filterProducts(products: products, query: search)
    }

    private func toggle(_ product: Product) {
        let id = product.persistentModelID
        if quantities[id] == nil {
            quantities[id] = 1
        } else {
            quantities[id] = nil
        }
    }

    private func quantityBinding(for product: Product) -> Binding<Int> {
        let id = product.persistentModelID
        return Binding(
            get: { quantities[id] ?? 1 },
            set: { quantities[id] = $0 }
        )
    }

    private func commit() {
        for product in products {
            guard let quantity = quantities[product.persistentModelID] else { continue }
            if let existing = items.first(where: { $0.product?.persistentModelID == product.persistentModelID }) {
                existing.quantity += Decimal(quantity)
            } else {
                let item = ShoppingListItem(quantity: Decimal(quantity))
                modelContext.insert(item)
                item.product = product
            }
        }
        dismiss()
    }
}
