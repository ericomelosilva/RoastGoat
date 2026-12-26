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
            HomeView(isCloudSyncActive: persistence.isCloudSyncActive)
                .font(RoastTypography.body())
                .tint(RoastPalette.primaryAccent)
        }
        .modelContainer(persistence.container)
    }
}
