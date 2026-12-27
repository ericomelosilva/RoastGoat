import SwiftData
import SwiftUI

/// Stationery-styled Settings screen with live Color Palette comparison gallery,
/// Sync & Security info, Starter Deck seeder, and journal counts.
struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let isCloudSyncActive: Bool
    @Query private var beans: [Bean]
    @Query private var cafes: [Cafe]
    @Query private var roasters: [Roaster]

    @State private var themeStore = RoastThemeStore.shared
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
                        // Color Palette comparison gallery (live app-wide switcher)
                        colorPaletteSection

                        // Sync & Security card
                        VStack(alignment: .leading, spacing: 12) {
                            Text("SYNC & SECURITY")
                                .font(RoastTypography.sectionHeading(10.5))
                                .tracking(1.4)
                                .foregroundStyle(RoastCardSwatch.linen.accentInk)

                            HStack {
                                Label("iCloud Private Sync", systemImage: isCloudSyncActive ? "icloud.fill" : "internaldrive")
                                    .font(RoastTypography.workSans(15, weight: .semibold))
                                    .foregroundStyle(RoastPalette.darkInk)
                                Spacer()
                                Text(isCloudSyncActive ? "ACTIVE" : "LOCAL")
                                    .font(RoastTypography.spaceMono(10, bold: true))
                                    .tracking(0.8)
                                    .foregroundStyle(isCloudSyncActive ? RoastPalette.onEucalyptusInk : RoastPalette.darkInk)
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
                                .foregroundStyle(RoastCardSwatch.linen.accentInk)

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
                                .foregroundStyle(RoastCardSwatch.linen.accentInk)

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
                                Text(String(format: "%02d", cafes.filter { !$0.isUncharted }.count))
                                    .font(RoastTypography.spaceMono(14, bold: true))
                                    .foregroundStyle(RoastPalette.darkInk)
                            }

                            DottedRule()

                            HStack {
                                Text("UNCHARTED")
                                    .font(RoastTypography.specLabel(10))
                                    .foregroundStyle(RoastPalette.secondaryText)
                                Spacer()
                                Text(String(format: "%02d", cafes.filter { $0.isUncharted }.count))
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

    // MARK: - Live Color Palette Gallery

    private var colorPaletteSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("COLOR PALETTE")
                    .font(RoastTypography.sectionHeading(10.5))
                    .tracking(1.4)
                    .foregroundStyle(RoastPalette.darkInk.opacity(0.68))
                Spacer()
                Text("TAP TO PREVIEW LIVE")
                    .font(RoastTypography.spaceMono(8.5, bold: true))
                    .tracking(0.8)
                    .foregroundStyle(RoastPalette.secondaryText)
            }

            VStack(spacing: 10) {
                ForEach(RoastColorScheme.allPalettes) { palette in
                    let isSelected = themeStore.activePalette.id == palette.id
                    Button {
                        withAnimation(.easeInOut(duration: 0.22)) {
                            themeStore.select(palette)
                        }
                        Haptics.lightTap()
                    } label: {
                        paletteRow(palette, isSelected: isSelected)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .letterpressCard(swatch: .linen, cornerRadius: 18)
    }

    private func paletteRow(_ palette: RoastColorScheme, isSelected: Bool) -> some View {
        HStack(spacing: 12) {
            // Mini stacked deck preview rendered directly in this palette's canvas & card tones
            miniDeckPreview(for: palette)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(palette.name.uppercased())
                        .font(RoastTypography.spaceMono(11.5, bold: true))
                        .tracking(0.7)
                        .foregroundStyle(RoastPalette.darkInk)

                    if isSelected {
                        Text("ACTIVE")
                            .font(RoastTypography.spaceMono(8, bold: true))
                            .tracking(0.7)
                            .foregroundStyle(RoastPalette.lightInk)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(RoastPalette.darkInk, in: RoundedRectangle(cornerRadius: 4))
                    }
                }

                Text(palette.subtitle)
                    .font(RoastTypography.body(11.5))
                    .foregroundStyle(RoastPalette.secondaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                // 5-swatch side-by-side color bar (Canvas + 4 Deck Swatches)
                HStack(spacing: 4) {
                    ForEach(Array(palette.previewSwatches.enumerated()), id: \.offset) { _, color in
                        RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                            .fill(color)
                            .frame(height: 12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                                    .strokeBorder(palette.darkInk.opacity(0.22), lineWidth: 0.7)
                            )
                    }
                }
                .padding(.top, 3)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isSelected ? RoastPalette.inputSurface : RoastPalette.softLinen.opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(
                    isSelected ? RoastPalette.darkInk.opacity(0.65) : RoastPalette.cardBorder,
                    lineWidth: isSelected ? 1.4 : 0.9
                )
        )
    }

    private func miniDeckPreview(for palette: RoastColorScheme) -> some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.wholeWheat)

            // 4 stacked mini tasting cards peeking over each other
            VStack(spacing: -11) {
                ForEach(Array(palette.deckPreviewColors.enumerated()), id: \.offset) { idx, cardColor in
                    let usesLight = palette.deckPreviewUsesLightInk[idx]
                    RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                        .fill(cardColor)
                        .frame(height: idx == 3 ? 22 : 17)
                        .overlay(alignment: .topLeading) {
                            RoundedRectangle(cornerRadius: 1)
                                .fill((usesLight ? palette.lightInk : palette.darkInk).opacity(0.6))
                                .frame(width: 18, height: 2)
                                .padding(.top, 4)
                                .padding(.leading, 5)
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                                .strokeBorder(palette.darkInk.opacity(0.18), lineWidth: 0.5)
                        )
                }
            }
            .padding(.horizontal, 5)
            .padding(.bottom, 5)
        }
        .frame(width: 58, height: 64)
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.darkInk.opacity(0.24), lineWidth: 0.85)
        )
    }
}
