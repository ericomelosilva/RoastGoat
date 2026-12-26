import SwiftUI
import UIKit

/// Low-saturation letterpress tasting card rendered on-device via SwiftUI `ImageRenderer`,
/// using the bean's swatch framed on soft Whole Wheat (`#E9D7C0`) with a custom `OriginStampView`.
struct ShareableBeanCardView: View {
    let bean: Bean

    private var swatch: RoastCardSwatch {
        RoastCardSwatch.forSeed(bean.id)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    if let roasterName = bean.roaster?.name, !roasterName.isEmpty {
                        Text(roasterName.uppercased())
                            .font(RoastTypography.sectionHeading(10))
                            .tracking(1.3)
                            .foregroundStyle(swatch.accentInk)
                    }

                    Text(bean.name.isEmpty ? "Untitled Roast" : bean.name)
                        .font(RoastTypography.cardTitle(23))
                        .foregroundStyle(swatch.primaryInk)
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 8) {
                    if !bean.originCountryCode.isEmpty {
                        OriginStampView(
                            countryCode: bean.originCountryCode,
                            ink: swatch.primaryInk,
                            size: 48
                        )
                    }
                    if let tier = bean.ratingTier {
                        RatingBadgeView(tier: tier, tilted: true, onSwatch: swatch)
                    }
                }
            }

            if let data = bean.bagPhotoData, let uiImage = UIImage(data: data) {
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

            HStack(spacing: 12) {
                if !bean.originDisplay.isEmpty {
                    metaChip(title: "ORIGIN", value: bean.originDisplay)
                }
                if !bean.process.isEmpty {
                    metaChip(title: "PROCESS", value: bean.process)
                }
            }

            if hasRecipeValues {
                HStack(spacing: 0) {
                    if let dose = bean.doseInGrams {
                        recipeStat(label: "DOSE", value: "\(formatNumber(dose))G")
                    }
                    if let yield = bean.yieldGrams {
                        recipeStat(label: "YIELD", value: "\(formatNumber(yield))G")
                    }
                    if let time = bean.shotTimeSeconds {
                        recipeStat(label: "TIME", value: "\(formatNumber(time))S")
                    }
                    if !bean.grindSize.isEmpty {
                        recipeStat(label: "GRIND", value: bean.grindSize.uppercased())
                    }
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(swatch.innerRule, lineWidth: 1)
                )
            }

            if bean.renderedMadLibsReview != nil {
                BeanMadLibsRenderedView(bean: bean, swatch: swatch)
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
                if !bean.brewMethod.isEmpty {
                    Text(bean.brewMethod.uppercased())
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

    private var hasRecipeValues: Bool {
        bean.doseInGrams != nil || bean.yieldGrams != nil || bean.shotTimeSeconds != nil || !bean.grindSize.isEmpty
    }

    private func metaChip(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(RoastTypography.specLabel(9))
                .tracking(1.0)
                .foregroundStyle(swatch.secondaryInk)
            Text(value)
                .font(RoastTypography.specValue(13))
                .foregroundStyle(swatch.primaryInk)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func recipeStat(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(RoastTypography.specLabel(8.5))
                .tracking(0.8)
                .foregroundStyle(swatch.secondaryInk)
            Text(value)
                .font(RoastTypography.metricValue(13))
                .foregroundStyle(swatch.primaryInk)
        }
        .frame(maxWidth: .infinity)
    }

    private func formatNumber(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(value)) : String(format: "%.1f", value)
    }

    @MainActor
    static func renderImage(for bean: Bean) -> Image? {
        let framed = ShareableBeanCardView(bean: bean)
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
