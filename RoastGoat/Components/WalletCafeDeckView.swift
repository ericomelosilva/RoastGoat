import SwiftUI
import UIKit

/// Tactile stacked cardstock deck for Cafes (`CAFE NAME — CITY`) with city postmark stamps,
/// vibe/drink tags, Material paper elevation shadows, and spring deck reshuffle animation.
struct WalletCafeDeckView: View {
    let cafes: [Cafe]
    let shuffleTrigger: Int
    let onSelect: (Cafe) -> Void

    @State private var isShuffling = false

    private let cardHeight: CGFloat = 216
    private let cardPeek: CGFloat = 92

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(cafes.enumerated()), id: \.element.id) { index, cafe in
                    let isLast = index == cafes.count - 1
                    let depthFromFront = max(cafes.count - 1 - index, 0)
                    let restingScale = max(0.95, 1.0 - CGFloat(min(depthFromFront, 4)) * 0.01)

                    WalletCafePassCard(cafe: cafe, cardNumber: cafes.count - index)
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
                            value: cafes.map(\.id)
                        )
                        .onTapGesture {
                            Haptics.lightTap()
                            onSelect(cafe)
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

/// Individual dyed-cardstock Cafe pass card (`CAFE NAME — CITY [CityStamp]`).
struct WalletCafePassCard: View {
    let cafe: Cafe
    var cardNumber: Int = 1

    private var swatch: RoastCardSwatch {
        RoastCardSwatch.forSeed(cafe.id)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            // Top pass strip
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(String(format: "NO. %02d", cardNumber))
                            .font(RoastTypography.sectionHeading(9.5))
                            .tracking(1.1)
                            .foregroundStyle(swatch.accentInk)

                        if !cafe.cityNeighborhoodDisplay.isEmpty {
                            Text("· \(cafe.cityNeighborhoodDisplay.uppercased())")
                                .font(RoastTypography.sectionHeading(9.5))
                                .tracking(0.8)
                                .foregroundStyle(swatch.secondaryInk)
                                .lineLimit(1)
                        }
                    }

                    Text(cafe.name.isEmpty ? "Untitled Cafe" : cafe.name)
                        .font(RoastTypography.cardTitle(19))
                        .foregroundStyle(swatch.primaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                HStack(spacing: 8) {
                    if let tier = cafe.ratingTier {
                        RatingBadgeView(tier: tier, compact: true, tilted: true, onSwatch: swatch)
                    }

                    if !cafe.city.isEmpty {
                        CityStampView(
                            city: cafe.city,
                            countryCode: cafe.countryCode,
                            ink: swatch.primaryInk
                        )
                    }
                }
            }

            DottedRule(color: swatch.border)

            // Body preview: vibes + drinks + Mad Libs excerpt + shop photo
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 7) {
                    if !cafe.vibes.isEmpty {
                        HStack(spacing: 5) {
                            ForEach(cafe.vibes.prefix(3), id: \.self) { vibe in
                                Text(vibe.uppercased())
                                    .font(RoastTypography.specLabel(9))
                                    .tracking(0.6)
                                    .foregroundStyle(swatch.primaryInk)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2.5)
                                    .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 4))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4)
                                            .strokeBorder(swatch.border, lineWidth: 0.7)
                                    )
                            }
                        }
                    }

                    if let review = cafe.renderedMadLibsReview {
                        Text("“\(review)”")
                            .font(RoastTypography.madLibsProse(13))
                            .foregroundStyle(swatch.primaryInk.opacity(0.9))
                            .lineLimit(2)
                    } else if let roasterName = cafe.roaster?.name, !roasterName.isEmpty {
                        Text("Roaster: \(roasterName)")
                            .font(RoastTypography.workSans(13, weight: .regular, italic: true))
                            .foregroundStyle(swatch.secondaryInk)
                            .lineLimit(1)
                    }

                    if !cafe.favoriteDrinks.isEmpty {
                        Text("ORDER: \(cafe.favoriteDrinks.prefix(2).joined(separator: " · ").uppercased())")
                            .font(RoastTypography.specLabel(9.5))
                            .tracking(0.7)
                            .foregroundStyle(swatch.accentInk)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 6)

                if let data = cafe.shopPhotoData, let uiImage = UIImage(data: data) {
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
}
