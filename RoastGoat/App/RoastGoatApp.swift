import SwiftData
import SwiftUI

@main
struct RoastGoatApp: App {
    private let persistence: PersistenceController.ContainerResult

    init() {
        self.persistence = PersistenceController.makeSharedContainer()
    }

    var body: some Scene {
        WindowGroup {
            HomePlaceholderView(isCloudSyncActive: persistence.isCloudSyncActive)
        }
        .modelContainer(persistence.container)
    }
}
