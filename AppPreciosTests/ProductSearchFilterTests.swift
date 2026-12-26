import SwiftData
import Testing
@testable import AppPrecios

@MainActor
private func sampleProducts() throws -> [Product] {
    let container = try ModelContainer(
        for: Product.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let context = ModelContext(container)
    let names = ["Leche Entera", "Jitomate", "Pan de Caja"]
    let products = names.map(Product.init(name:))
    for product in products {
        context.insert(product)
    }
    return products
}

@MainActor
@Test func filterProductsEmptyQueryReturnsAll() throws {
    let products = try sampleProducts()
    let result = ProductName.filterProducts(products: products, query: "")
    #expect(result.count == products.count)
}

@MainActor
@Test func filterProductsPartialMatchIgnoresAccentsAndCase() throws {
    let products = try sampleProducts()
    let byAccent = ProductName.filterProducts(products: products, query: "jitómate")
    #expect(byAccent.map(\.name) == ["Jitomate"])

    let byPartial = ProductName.filterProducts(products: products, query: "leche")
    #expect(byPartial.map(\.name) == ["Leche Entera"])
}

@MainActor
@Test func filterProductsNoMatchesReturnsEmpty() throws {
    let products = try sampleProducts()
    let result = ProductName.filterProducts(products: products, query: "xyz")
    #expect(result.isEmpty)
}
