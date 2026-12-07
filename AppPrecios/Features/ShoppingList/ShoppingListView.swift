import Foundation
import SwiftData
import SwiftUI

struct ShoppingListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(LocationProvider.self) private var location
    @Environment(EstimateOrigin.self) private var origin
    @Query private var items: [ShoppingListItem]
    @Query(sort: \Store.name) private var stores: [Store]
    @Query private var observations: [PriceObservation]

    var body: some View {
        List {
            Section {
                estimateSection
            } footer: {
                Text(originLabel)
                    .accessibilityIdentifier("basket.origin")
            }

            Section("Tu lista") {
                if sortedItems.isEmpty {
                    ContentUnavailableView(
                        "Lista vacía",
                        systemImage: "cart",
                        description: Text("Agrega productos para calcular el total.")
                    )
                } else {
                    ForEach(sortedItems) { item in
                        if let product = item.product {
                            HStack {
                                Stepper(value: quantityBinding(item), in: 1...99) {
                                    VStack(alignment: .leading) {
                                        Text(product.name)
                                        Text("Cantidad \(item.quantity)")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .accessibilityLabel(product.name)
                                
                                Button {
                                    modelContext.delete(item)
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundColor(.red)
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("Eliminar \(product.name)")
                                .accessibilityIdentifier("list.item.remove")
                            }
                        }
                    }
                    .onDelete(perform: delete)
                }
            }
        }
        .navigationTitle("Lista")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    ProductSearchView()
                } label: {
                    Label("Agregar producto", systemImage: "plus")
                }
            }
        }
    }

    @ViewBuilder
    private var estimateSection: some View {
        if sortedItems.isEmpty {
            Text("Agrega productos para ver el total en la tienda más cercana.")
        } else if let quote = currentEstimate.nearestComplete {
            quoteHeader(
                title: "Tienda más cercana con precios para toda la lista",
                quote: quote,
                coverage: "completa"
            )
            if let cheaper = currentEstimate.cheaperFarther {
                Text("\(cheaper.storeName) sale en \(cheaper.total, format: .currency(code: "MXN")), pero está más lejos.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            quoteLines(quote)
        } else if let quote = currentEstimate.bestPartial {
            quoteHeader(
                title: "Ninguna tienda tiene todos los productos. Esta es la que más cubre.",
                quote: quote,
                coverage: "parcial"
            )
            if !quote.missingProductNames.isEmpty {
                Text("Falta: \(quote.missingProductNames.formatted(.list(type: .and)))")
                    .font(.subheadline)
            }
            quoteLines(quote)
        } else {
            ContentUnavailableView(
                "Sin precios suficientes",
                systemImage: "cart",
                description: Text("Agrega productos o escanea un ticket de esa tienda.")
            )
            .accessibilityIdentifier("basket.coverage")
        }
    }

    private func quoteHeader(title: String, quote: BasketQuote, coverage: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(quote.storeName)
                .font(.title2.bold())
                .accessibilityIdentifier("basket.store")
            Text(quote.total, format: .currency(code: "MXN"))
                .font(.title.bold())
                .accessibilityIdentifier("basket.total")
                .accessibilityValue(stableAmount(quote.total))
            Text(distanceText(quote.distanceMeters))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("basket.coverage.\(coverage)")
    }

    private func quoteLines(_ quote: BasketQuote) -> some View {
        ForEach(quote.lines, id: \.productName) { line in
            LabeledContent(line.productName) {
                Text(line.lineTotal, format: .currency(code: "MXN"))
            }
            .accessibilityLabel("\(line.productName), \(line.lineTotal) pesos")
        }
    }

    private var currentEstimate: BasketEstimate {
        let resolved = origin.resolve(gps: location.coordinate, stores: stores)
        return BasketSnapshot.estimate(
            items: items,
            stores: stores,
            observations: observations,
            origin: resolved.point
        )
    }

    private var originLabel: String {
        switch origin.resolve(gps: location.coordinate, stores: stores).kind {
        case .store(let name):
            String(localized: "Referencia: \(name)")
        case .gps:
            String(localized: "Tu ubicación")
        case .approximate:
            String(localized: "Ubicación aproximada en Reforma")
        }
    }

    private var sortedItems: [ShoppingListItem] {
        items.sorted { ($0.product?.name ?? "") < ($1.product?.name ?? "") }
    }

    private func quantityBinding(_ item: ShoppingListItem) -> Binding<Int> {
        Binding(
            get: { max(1, NSDecimalNumber(decimal: item.quantity).intValue) },
            set: { item.quantity = Decimal($0) }
        )
    }

    private func distanceText(_ meters: Double) -> String {
        Measurement(value: meters, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(sortedItems[index])
        }
    }
}
