import Foundation
import SwiftData

@Model
final class Product {
    var name: String
    var normalizedName: String

    @Relationship(deleteRule: .cascade, inverse: \PriceObservation.product)
    var observations: [PriceObservation] = []

    @Relationship(deleteRule: .cascade, inverse: \ShoppingListItem.product)
    var listItems: [ShoppingListItem] = []

    @Relationship(deleteRule: .nullify, inverse: \ReceiptLine.product)
    var receiptLines: [ReceiptLine] = []

    init(name: String) {
        self.name = name
        self.normalizedName = ProductName.normalized(name)
    }
}
