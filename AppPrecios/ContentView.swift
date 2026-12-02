mimport SwiftData
import SwiftUI

struct ContentView: View {
    @State private var selectedTab: AppTab = .list

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Lista", systemImage: "list.bullet", value: AppTab.list) {
                NavigationStack {
                    ShoppingListView()
                }
            }
            Tab("Escanear", systemImage: "doc.viewfinder", value: AppTab.scan) {
                NavigationStack {
                    ScanView()
                }
            }
            Tab("Tickets", systemImage: "receipt", value: AppTab.receipts) {
                NavigationStack {
                    ReceiptListView()
                }
            }
            Tab("Tiendas", systemImage: "map", value: AppTab.stores) {
                NavigationStack {
                    StoresView()
                }
            }
        }
    }
}

enum AppTab: Hashable {
    case list
    case scan
    case receipts
    case stores
}

#Preview {
    ContentView()
        .modelContainer(PreviewCatalog.container)
        .environment(LocationProvider())
        .environment(EstimateOrigin())
}

@MainActor
private enum PreviewCatalog {
    static let container: ModelContainer = {
        do {
            let container = try ModelContainer(
                for: Store.self,
                Product.self,
                PriceObservation.self,
                Receipt.self,
                ReceiptLine.self,
                ShoppingListItem.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true)
            )
            try CatalogSeeder.seedIfNeeded(in: container.mainContext)
            return container
        } catch {
            fatalError("No se pudo preparar la preview: \(error)")
        }
    }()
}
