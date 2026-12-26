import SwiftData
import SwiftUI

/// Passport-styled Settings sheet (custom letterpress cards + Space Mono / Work Sans, zero default Apple List chrome).
struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let isCloudSyncActive: Bool
    @Query private var beans: [Bean]
    @Query private var cafes: [Cafe]
    @Query private var roasters: [Roaster]

    @State private var seededConfirmation = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Settings") {
                    EmptyView()
                } trailing: {
                    PassportToolbarButton(title: "Done", prominent: true) {
                        dismiss()
                    }
                }

                ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Sync & Security card
                    VStack(alignment: .leading, spacing: 12) {
                        Text("SYNC & SECURITY")
                            .font(RoastTypography.sectionHeading(10.5))
                            .tracking(1.4)
                            .foregroundStyle(RoastPalette.milkyCoffee)

                        HStack {
                            Label("iCloud Private Sync", systemImage: isCloudSyncActive ? "icloud.fill" : "internaldrive")
                                .font(RoastTypography.workSans(15, weight: .semibold))
                                .foregroundStyle(RoastPalette.darkInk)
                            Spacer()
                            Text(isCloudSyncActive ? "ACTIVE" : "LOCAL")
                                .font(RoastTypography.spaceMono(10, bold: true))
                                .tracking(0.8)
                                .foregroundStyle(RoastPalette.darkInk)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    isCloudSyncActive ? RoastPalette.eucalyptus : RoastPalette.cream,
                                    in: RoundedRectangle(cornerRadius: 6)
                                )
                        }

                        DottedRule()

                        Text("Your journal is stored exclusively on your device and in your private Apple iCloud database. Roast Goat includes zero third-party analytics or external servers.")
                            .font(RoastTypography.body(13))
                            .foregroundStyle(RoastPalette.secondaryText)
                    }
                    .padding(16)
                    .letterpressCard(swatch: .linen, cornerRadius: 18)

                    // Starter Deck card
                    VStack(alignment: .leading, spacing: 12) {
                        Text("STARTER DECK")
                            .font(RoastTypography.sectionHeading(10.5))
                            .tracking(1.4)
                            .foregroundStyle(RoastPalette.milkyCoffee)

                        Button {
                            SampleDataSeeder.seedSampleRoasts(into: modelContext)
                            try? modelContext.save()
                            seededConfirmation = true
                            Haptics.mediumTap()
                        } label: {
                            Label("ADD SAMPLE ROASTS & CAFES", systemImage: "sparkles")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(RoastPrimaryButtonStyle())
                        .disabled(seededConfirmation)

                        if seededConfirmation {
                            Text("Added 4 sample roasts and 4 cafes to your deck!")
                                .font(RoastTypography.body(13))
                                .foregroundStyle(RoastPalette.secondaryText)
                        }
                    }
                    .padding(16)
                    .letterpressCard(swatch: .linen, cornerRadius: 18)

                    // About card
                    VStack(alignment: .leading, spacing: 10) {
                        Text("ABOUT")
                            .font(RoastTypography.sectionHeading(10.5))
                            .tracking(1.4)
                            .foregroundStyle(RoastPalette.milkyCoffee)

                        HStack {
                            Text("ROASTS")
                                .font(RoastTypography.specLabel(10))
                                .foregroundStyle(RoastPalette.secondaryText)
                            Spacer()
                            Text(String(format: "%02d", beans.count))
                                .font(RoastTypography.spaceMono(14, bold: true))
                                .foregroundStyle(RoastPalette.darkInk)
                        }

                        DottedRule()

                        HStack {
                            Text("CAFES")
                                .font(RoastTypography.specLabel(10))
                                .foregroundStyle(RoastPalette.secondaryText)
                            Spacer()
                            Text(String(format: "%02d", cafes.count))
                                .font(RoastTypography.spaceMono(14, bold: true))
                                .foregroundStyle(RoastPalette.darkInk)
                        }

                        DottedRule()

                        HStack {
                            Text("ROASTERS")
                                .font(RoastTypography.specLabel(10))
                                .foregroundStyle(RoastPalette.secondaryText)
                            Spacer()
                            Text(String(format: "%02d", roasters.count))
                                .font(RoastTypography.spaceMono(14, bold: true))
                                .foregroundStyle(RoastPalette.darkInk)
                        }
                    }
                    .padding(16)
                    .letterpressCard(swatch: .linen, cornerRadius: 18)
                }
                .padding(16)
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}
