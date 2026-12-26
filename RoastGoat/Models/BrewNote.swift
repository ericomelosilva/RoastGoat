import Foundation
import SwiftData

/// An individual brewing note attached to a Bean (expandable `Notes re/ Brewing (+)` list).
@Model
final class BrewNote {
    var id: UUID = UUID()
    var text: String = ""
    var createdAt: Date = Date()

    var bean: Bean?

    init(
        id: UUID = UUID(),
        text: String = "",
        createdAt: Date = Date(),
        bean: Bean? = nil
    ) {
        self.id = id
        self.text = text
        self.createdAt = createdAt
        self.bean = bean
    }
}
