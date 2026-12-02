import SwiftData
import SwiftUI

@main
struct AppPreciosApp: App {
    @State private var locationProvider = LocationProvider()
    @State private var estimateOrigin = EstimateOrigin()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Store.self,
            Product.self,
            PriceObservation.self,
            Receipt.self,
            ReceiptLine.self,
            ShoppingListItem.self,
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            if ProcessInfo.processInfo.arguments.contains("-reset-catalog") {
                try CatalogSeeder.resetAndSeed(in: container.mainContext)
            } else {
                try CatalogSeeder.seedIfNeeded(in: container.mainContext)
            }
            return container
        } catch {
            fatalError("No se pudo preparar la base local: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(locationProvider)
                .environment(estimateOrigin)
                .task {
                    if !ProcessInfo.processInfo.arguments.contains("-skip-location") {
                        locationProvider.start()
                    }
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
