import Foundation
import SwiftData

/// Configures the SwiftData ModelContainer with CloudKit private database sync
/// and safe fallbacks for previews, unit tests, and local-only launches.
enum PersistenceController {
    static let schema = Schema([
        Roaster.self,
        Bean.self,
        BrewNote.self,
        Cafe.self,
    ])

    struct ContainerResult {
        let container: ModelContainer
        let isCloudSyncActive: Bool
        let cloudContainerIdentifier: String?
    }

    /// Creates the app's persistent ModelContainer.
    /// Attempts private CloudKit sync using `iCloud.<bundle-identifier>` first, and
    /// falls back cleanly to local encrypted storage if iCloud entitlements aren't active yet.
    static func makeSharedContainer(bundle: Bundle = .main) -> ContainerResult {
        let bundleID = bundle.bundleIdentifier ?? "com.roastgoat.app"
        let cloudID = "iCloud.\(bundleID)"

        let cloudConfig = ModelConfiguration(
            "RoastGoat",
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .private(cloudID)
        )

        if let cloudContainer = try? ModelContainer(for: schema, configurations: [cloudConfig]) {
            return ContainerResult(
                container: cloudContainer,
                isCloudSyncActive: true,
                cloudContainerIdentifier: cloudID
            )
        }

        let localConfig = ModelConfiguration(
            "RoastGoat",
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )

        do {
            let localContainer = try ModelContainer(for: schema, configurations: [localConfig])
            return ContainerResult(
                container: localContainer,
                isCloudSyncActive: false,
                cloudContainerIdentifier: nil
            )
        } catch {
            fatalError("Failed to initialize RoastGoat ModelContainer: \(error)")
        }
    }

    /// Creates an isolated in-memory ModelContainer for SwiftUI Previews and unit tests.
    static func makeInMemoryContainer() throws -> ModelContainer {
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [config])
    }
}
