import Foundation
import SwiftData

@Model
final class ShoppingListItem {
    var quantity: Decimal
    var product: Product?

    init(quantity: Decimal) {
        self.quantity = quantity
    }
}
