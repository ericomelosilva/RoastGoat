import SwiftData
import SwiftUI

/// Minimal Phase 1 shell proving the SwiftUI + SwiftData + CloudKit wiring before Phase 2 builds
/// the full Apple Wallet card stacks, editors, and filters.
struct HomePlaceholderView: View {
    let isCloudSyncActive: Bool

    @Query private var beans: [Bean]
    @Query private var cafes: [Cafe]
    @Query private var roasters: [Roaster]

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.brown)

                Text("Roast Goat")
                    .font(.largeTitle.bold())

                Text("Phase 1 Foundation Ready")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 16) {
                    statPill(title: "Roasts", count: beans.count)
                    statPill(title: "Cafes", count: cafes.count)
                    statPill(title: "Roasters", count: roasters.count)
                }

                Label(
                    isCloudSyncActive ? "iCloud Private Sync Active" : "Local Storage Active",
                    systemImage: isCloudSyncActive ? "icloud.fill" : "internaldrive"
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 8)
            }
            .padding()
        }
    }

    private func statPill(title: String, count: Int) -> some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.title2.bold())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(minWidth: 84)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    if let container = try? PersistenceController.makeInMemoryContainer() {
        HomePlaceholderView(isCloudSyncActive: false)
            .modelContainer(container)
    }
}
