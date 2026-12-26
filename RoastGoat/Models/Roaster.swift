import Foundation
import SwiftData

/// A coffee roaster profile that links both logged beans and cafes.
/// Designed for CloudKit private database sync (defaults on all non-optional properties,
/// optional relationships, external storage for binary image data).
@Model
final class Roaster {
    var id: UUID = UUID()
    var name: String = ""
    var location: String = ""
    var story: String = ""
    var hasCoffeeShop: Bool = false

    // Optional coordinates resolved from roaster metadata for the 3D Globe View
    var latitude: Double?
    var longitude: Double?

    @Attribute(.externalStorage)
    var logoData: Data?

    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    @Relationship(deleteRule: .nullify, inverse: \Bean.roaster)
    var beans: [Bean]?

    @Relationship(deleteRule: .nullify, inverse: \Cafe.roaster)
    var cafes: [Cafe]?

    init(
        id: UUID = UUID(),
        name: String = "",
        location: String = "",
        story: String = "",
        hasCoffeeShop: Bool = false,
        latitude: Double? = nil,
        longitude: Double? = nil,
        logoData: Data? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.location = location
        self.story = story
        self.hasCoffeeShop = hasCoffeeShop
        self.latitude = latitude
        self.longitude = longitude
        self.logoData = logoData
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var hasCoordinates: Bool {
        latitude != nil && longitude != nil
    }

    var sortedBeans: [Bean] {
        (beans ?? []).sorted { $0.createdAt > $1.createdAt }
    }

    var sortedCafes: [Cafe] {
        (cafes ?? []).sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
