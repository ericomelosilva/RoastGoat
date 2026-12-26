import SwiftUI
import UIKit

/// Dyed-cardstock shareable Cafe card rendered on-device via SwiftUI `ImageRenderer`.
struct ShareableCafeCardView: View {
    let cafe: Cafe

    private var swatch: RoastCardSwatch {
        RoastCardSwatch.forSeed(cafe.id)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    if !cafe.cityNeighborhoodDisplay.isEmpty {
                        Text(cafe.cityNeighborhoodDisplay.uppercased())
                            .font(RoastTypography.sectionHeading(10))
                            .tracking(1.2)
                            .foregroundStyle(swatch.accentInk)
                    }

                    Text(cafe.name.isEmpty ? "Untitled Cafe" : cafe.name)
                        .font(RoastTypography.cardTitle(23))
                        .foregroundStyle(swatch.primaryInk)
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 8) {
                    if !cafe.city.isEmpty {
                        CityStampView(
                            city: cafe.city,
                            countryCode: cafe.countryCode,
                            ink: swatch.primaryInk
                        )
                    }
                    if let tier = cafe.ratingTier {
                        RatingBadgeView(tier: tier, tilted: true, onSwatch: swatch)
                    }
                }
            }

            if let data = cafe.shopPhotoData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 170)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(swatch.border, lineWidth: 1)
                    )
            }

            DottedRule(color: swatch.border)

            if !cafe.vibes.isEmpty || !cafe.favoriteDrinks.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    if !cafe.vibes.isEmpty {
                        HStack(spacing: 6) {
                            Text("VIBE")
                                .font(RoastTypography.specLabel(9))
                                .foregroundStyle(swatch.secondaryInk)
                            Text(cafe.vibes.joined(separator: " · ").uppercased())
                                .font(RoastTypography.specLabel(9.5))
                                .foregroundStyle(swatch.primaryInk)
                                .lineLimit(1)
                        }
                    }
                    if !cafe.favoriteDrinks.isEmpty {
                        HStack(spacing: 6) {
                            Text("DRINKS")
                                .font(RoastTypography.specLabel(9))
                                .foregroundStyle(swatch.secondaryInk)
                            Text(cafe.favoriteDrinks.joined(separator: " · "))
                                .font(RoastTypography.specValue(12.5))
                                .foregroundStyle(swatch.primaryInk)
                                .lineLimit(1)
                        }
                    }
                }
            }

            if cafe.renderedMadLibsReview != nil {
                CafeMadLibsRenderedView(cafe: cafe, swatch: swatch)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 12))
            }

            DottedRule(color: swatch.border)

            HStack {
                Label("ROAST GOAT", systemImage: "cup.and.saucer.fill")
                    .font(RoastTypography.sectionHeading(10))
                    .tracking(1.6)
                    .foregroundStyle(swatch.accentInk)
                Spacer()
                if let roaster = cafe.roaster?.name, !roaster.isEmpty {
                    Text(roaster.uppercased())
                        .font(RoastTypography.sectionHeading(10))
                        .tracking(1.0)
                        .foregroundStyle(swatch.secondaryInk)
                }
            }
        }
        .padding(24)
        .frame(width: 390)
        .letterpressCard(swatch: swatch, cornerRadius: 24)
    }

    @MainActor
    static func renderImage(for cafe: Cafe) -> Image? {
        let framed = ShareableCafeCardView(cafe: cafe)
            .padding(22)
            .background(
                ZStack {
                    RoastPalette.cardsCanvasGradient
                    PaperGrainOverlay(intensity: 0.06, seed: 109)
                }
            )
        let renderer = ImageRenderer(content: framed)
        renderer.scale = 3.0
        guard let uiImage = renderer.uiImage else { return nil }
        return Image(uiImage: uiImage)
    }
}
