import SwiftUI

/// Tactile stacked cardstock deck for Uncharted (unvisited) cafes —
/// distinguished by a crisp dashed outer border and `UNCHARTED` stamp pill.
struct WalletUnchartedDeckView: View {
    let cafes: [Cafe]
    let shuffleTrigger: Int
    let onSelect: (Cafe) -> Void

    @State private var isShuffling = false

    private let cardHeight: CGFloat = 192
    private let cardPeek: CGFloat = 88

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(cafes.enumerated()), id: \.element.id) { index, cafe in
                    let isLast = index == cafes.count - 1
                    let depthFromFront = max(cafes.count - 1 - index, 0)
                    let restingScale = max(0.95, 1.0 - CGFloat(min(depthFromFront, 4)) * 0.01)

                    WalletUnchartedCard(cafe: cafe, cardNumber: cafes.count - index)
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

/// Lighter-weight Uncharted wishlist cafe card: dashed outline, linen stationery feel,
/// city stamp, and brief location/notes metadata.
struct WalletUnchartedCard: View {
    let cafe: Cafe
    var cardNumber: Int = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("UNCHARTED")
                            .font(RoastTypography.spaceMono(9, bold: true))
                            .tracking(1.0)
                            .foregroundStyle(RoastPalette.darkInk)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(RoastPalette.cream, in: RoundedRectangle(cornerRadius: 4))
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .strokeBorder(RoastPalette.darkInk.opacity(0.28), lineWidth: 0.8)
                            )

                        if !cafe.cityNeighborhoodDisplay.isEmpty {
                            Text("· \(cafe.cityNeighborhoodDisplay.uppercased())")
                                .font(RoastTypography.sectionHeading(9.5))
                                .tracking(0.8)
                                .foregroundStyle(RoastPalette.secondaryText)
                                .lineLimit(1)
                        }
                    }

                    Text(cafe.name.isEmpty ? "Untitled Spot" : cafe.name)
                        .font(RoastTypography.cardTitle(19))
                        .foregroundStyle(RoastPalette.darkInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                if !cafe.city.isEmpty {
                    CityStampView(
                        city: cafe.city,
                        countryCode: cafe.countryCode,
                        ink: RoastPalette.milkyCoffee
                    )
                }
            }

            DottedRule()

            VStack(alignment: .leading, spacing: 7) {
                if !cafe.wishlistNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(cafe.wishlistNotes)
                        .font(RoastTypography.madLibsProse(13))
                        .foregroundStyle(RoastPalette.secondaryText)
                        .lineLimit(2)
                } else if !cafe.vibes.isEmpty {
                    HStack(spacing: 5) {
                        ForEach(cafe.vibes.prefix(3), id: \.self) { vibe in
                            Text(vibe.uppercased())
                                .font(RoastTypography.specLabel(9))
                                .foregroundStyle(RoastPalette.darkInk)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2.5)
                                .background(RoastPalette.inputSurface, in: RoundedRectangle(cornerRadius: 4))
                        }
                    }
                }

                if !cafe.favoriteDrinks.isEmpty {
                    Text("TRY: \(cafe.favoriteDrinks.prefix(2).joined(separator: " · ").uppercased())")
                        .font(RoastTypography.specLabel(9.5))
                        .tracking(0.7)
                        .foregroundStyle(RoastPalette.milkyCoffee)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 17)
        .background(
            ZStack {
                LinearGradient(
                    colors: [RoastPalette.softLinen, RoastPalette.inputSurface],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                PaperGrainOverlay(intensity: 0.055, seed: 419)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    RoastPalette.milkyCoffee.opacity(0.62),
                    style: StrokeStyle(lineWidth: 1.4, dash: [7, 4])
                )
        )
        .shadow(color: RoastPalette.darkInk.opacity(0.14), radius: 9, x: 0, y: -3)
    }
}
