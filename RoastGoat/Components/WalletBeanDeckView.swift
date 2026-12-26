import SwiftUI
import UIKit

/// Tactile stacked tasting-card deck over the calm Whole Wheat (`#E9D7C0`) canvas.
/// Each card cycles smoothly across the 4 low-saturation swatches (Milky Coffee, Roasted Peach,
/// Eucalyptus, Cream) and plays a spring reshuffle animation when filters change.
struct WalletBeanDeckView: View {
    let beans: [Bean]
    let shuffleTrigger: Int
    let onSelect: (Bean) -> Void

    @State private var isShuffling = false

    private let cardHeight: CGFloat = 216
    private let cardPeek: CGFloat = 92

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(beans.enumerated()), id: \.element.id) { index, bean in
                    let isLast = index == beans.count - 1
                    let depthFromFront = max(beans.count - 1 - index, 0)
                    let restingScale = max(0.95, 1.0 - CGFloat(min(depthFromFront, 4)) * 0.01)

                    WalletBeanPassCard(bean: bean, cardNumber: beans.count - index)
                        .frame(height: cardHeight)
                        .offset(
                            x: shuffleHorizontalOffset(for: index),
                            y: shuffleVerticalOffset(for: index)
                        )
                        .rotationEffect(.degrees(shuffleAngle(for: index)))
                        .scaleEffect(isShuffling ? restingScale * 0.96 : restingScale)
                        .zIndex(Double(index))
                        .padding(.bottom, isLast ? 30 : -(cardHeight - cardPeek))
                        .animation(
                            .spring(response: 0.44, dampingFraction: 0.74)
                                .delay(Double(min(index, 6)) * 0.03),
                            value: isShuffling
                        )
                        .animation(
                            .spring(response: 0.44, dampingFraction: 0.78),
                            value: beans.map(\.id)
                        )
                        .onTapGesture {
                            Haptics.lightTap()
                            onSelect(bean)
                        }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
        }
        .onChange(of: shuffleTrigger) { _, _ in
            performReshuffleAnimation()
        }
    }

    private func performReshuffleAnimation() {
        Haptics.shuffle()
        withAnimation(.spring(response: 0.22, dampingFraction: 0.8)) {
            isShuffling = true
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(160))
            withAnimation(.spring(response: 0.48, dampingFraction: 0.72)) {
                isShuffling = false
            }
        }
    }

    private func shuffleHorizontalOffset(for index: Int) -> CGFloat {
        guard isShuffling else { return 0 }
        let direction: CGFloat = index.isMultiple(of: 2) ? 1 : -1
        return direction * CGFloat(16 + (index % 3) * 6)
    }

    private func shuffleVerticalOffset(for index: Int) -> CGFloat {
        guard isShuffling else { return 0 }
        return CGFloat(min(index, 5)) * 10
    }

    private func shuffleAngle(for index: Int) -> Double {
        guard isShuffling else { return 0 }
        return index.isMultiple(of: 2) ? 2.6 : -2.6
    }
}

/// Low-saturation letterpress coffee tasting card with Space Mono + Work Sans typography
/// and a custom circular coffee-export postmark stamp (`OriginStampView`).
struct WalletBeanPassCard: View {
    let bean: Bean
    var cardNumber: Int = 1

    private var swatch: RoastCardSwatch {
        RoastCardSwatch.forSeed(bean.id)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            // Top pass strip (`NO. 01 · ROASTER` + `BEAN NAME` + rating stamp + Origin postmark stamp)
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(String(format: "NO. %02d", cardNumber))
                            .font(RoastTypography.sectionHeading(9.5))
                            .tracking(1.1)
                            .foregroundStyle(swatch.accentInk)

                        if let roasterName = bean.roaster?.name, !roasterName.isEmpty {
                            Text("· \(roasterName.uppercased())")
                                .font(RoastTypography.sectionHeading(10))
                                .tracking(0.9)
                                .foregroundStyle(swatch.secondaryInk)
                                .lineLimit(1)
                        }
                    }

                    Text(bean.name.isEmpty ? "Untitled Roast" : bean.name)
                        .font(RoastTypography.cardTitle(19))
                        .foregroundStyle(swatch.primaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                HStack(spacing: 8) {
                    if let tier = bean.ratingTier {
                        RatingBadgeView(tier: tier, compact: true, tilted: true, onSwatch: swatch)
                    }

                    if !bean.originCountryCode.isEmpty {
                        OriginStampView(
                            countryCode: bean.originCountryCode,
                            ink: swatch.primaryInk,
                            size: 44
                        )
                    }
                }
            }

            DottedRule(color: swatch.border)

            // Spec strip & review snippet
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 6) {
                        if !bean.originDisplay.isEmpty {
                            Text(bean.originDisplay.uppercased())
                                .font(RoastTypography.specLabel(10))
                                .tracking(0.7)
                                .foregroundStyle(swatch.primaryInk)
                                .lineLimit(1)
                        }
                        if !bean.process.isEmpty {
                            Text("· \(bean.process.uppercased())")
                                .font(RoastTypography.specLabel(10))
                                .tracking(0.6)
                                .foregroundStyle(swatch.secondaryInk)
                                .lineLimit(1)
                        }
                    }

                    if let review = bean.renderedMadLibsReview {
                        Text("“\(review)”")
                            .font(RoastTypography.madLibsProse(13))
                            .foregroundStyle(swatch.primaryInk.opacity(0.9))
                            .lineLimit(3)
                    } else if !bean.tastingNotes.isEmpty {
                        Text(bean.tastingNotes)
                            .font(RoastTypography.workSans(13, weight: .regular, italic: true))
                            .foregroundStyle(swatch.secondaryInk)
                            .lineLimit(2)
                    }

                    if !recipeSummary.isEmpty {
                        Text(recipeSummary)
                            .font(RoastTypography.specLabel(10))
                            .tracking(0.8)
                            .foregroundStyle(swatch.accentInk)
                    }
                }

                Spacer(minLength: 6)

                if let data = bean.bagPhotoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 64, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(swatch.border, lineWidth: 1)
                        )
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 17)
        .letterpressCard(swatch: swatch, cornerRadius: 20)
        .shadow(color: RoastPalette.darkInk.opacity(0.16), radius: 10, x: 0, y: -3)
    }

    private var recipeSummary: String {
        var parts: [String] = []
        if !bean.brewMethod.isEmpty { parts.append(bean.brewMethod.uppercased()) }
        if let d = bean.doseInGrams, let y = bean.yieldGrams {
            parts.append("\(formatNum(d))G → \(formatNum(y))G")
        }
        if let t = bean.shotTimeSeconds {
            parts.append("\(formatNum(t))S")
        }
        return parts.joined(separator: "  ·  ")
    }

    private func formatNum(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(value)) : String(format: "%.1f", value)
    }
}
