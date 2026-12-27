import SwiftData
import SwiftUI

@main
struct RoastGoatApp: App {
    private let persistence: PersistenceController.ContainerResult
    @State private var themeStore = RoastThemeStore.shared
    @State private var showingLaunchOverlay = true

    init() {
        self.persistence = PersistenceController.makeSharedContainer()
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                HomeView(isCloudSyncActive: persistence.isCloudSyncActive)
                    .font(RoastTypography.body())
                    .tint(themeStore.activePalette.eucalyptus)

                if showingLaunchOverlay {
                    LaunchScreenOverlay()
                        .transition(.opacity)
                        .zIndex(10)
                }
            }
            .task {
                try? await Task.sleep(for: .milliseconds(550))
                withAnimation(.easeOut(duration: 0.35)) {
                    showingLaunchOverlay = false
                }
            }
        }
        .modelContainer(persistence.container)
    }
}

/// Brief warm stationery stamp splash that smoothly bridges iOS's static LaunchBackground
/// into the active palette's card deck without any harsh white flash.
private struct LaunchScreenOverlay: View {
    var body: some View {
        ZStack {
            PassportPaperBackground()

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .strokeBorder(RoastPalette.darkInk.opacity(0.45), lineWidth: 1.5)
                        .frame(width: 96, height: 96)

                    Circle()
                        .strokeBorder(
                            RoastPalette.darkInk.opacity(0.28),
                            style: StrokeStyle(lineWidth: 1, dash: [4, 3])
                        )
                        .frame(width: 84, height: 84)

                    VStack(spacing: 3) {
                        Text("ROAST")
                            .font(RoastTypography.spaceMono(13, bold: true))
                            .tracking(2.4)
                            .foregroundStyle(RoastPalette.darkInk)

                        Rectangle()
                            .fill(RoastPalette.darkInk.opacity(0.35))
                            .frame(width: 44, height: 1)

                        Text("GOAT")
                            .font(RoastTypography.spaceMono(13, bold: true))
                            .tracking(3.0)
                            .foregroundStyle(RoastPalette.darkInk)
                    }
                }

                Text("COFFEE JOURNAL")
                    .font(RoastTypography.spaceMono(10, bold: false))
                    .tracking(2.2)
                    .foregroundStyle(RoastPalette.secondaryText)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
