import SwiftUI

/// Rubber-stamp style badge showing WOAT / NOPE / MID / DOPE / GOAT,
/// automatically contrasting against the card swatch it sits on.
struct RatingBadgeView: View {
    let tier: RatingTier
    var compact: Bool = false
    var tilted: Bool = false
    var onSwatch: RoastCardSwatch? = nil

    private var colors: (background: Color, foreground: Color) {
        RoastCardTheme.ratingColors(for: tier, on: onSwatch)
    }

    var body: some View {
        Text(tier.label)
            .font(RoastTypography.spaceMono(compact ? 10 : 11.5, bold: true))
            .tracking(1.0)
            .foregroundStyle(colors.foreground)
            .padding(.horizontal, compact ? 8 : 11)
            .padding(.vertical, compact ? 4 : 5)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(colors.background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(colors.foreground.opacity(0.36), lineWidth: 0.9)
                    .padding(1.5)
            )
            .rotationEffect(.degrees(tilted ? -3.5 : 0))
    }
}

/// Interactive 5-tier selector matching the boxed WOAT | NOPE | MID | DOPE | GOAT buttons.
struct RatingTierPicker: View {
    @Binding var selection: RatingTier?

    var body: some View {
        HStack(spacing: 6) {
            ForEach(RatingTier.allCases) { tier in
                let isSelected = selection == tier
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.72)) {
                        selection = isSelected ? nil : tier
                    }
                    Haptics.lightTap()
                } label: {
                    Text(tier.label)
                        .font(RoastTypography.spaceMono(11, bold: true))
                        .tracking(0.8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .foregroundStyle(
                            isSelected ? RoastCardTheme.ratingForeground(for: tier) : RoastPalette.darkInk
                        )
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(isSelected ? RoastCardTheme.ratingBackground(for: tier) : RoastPalette.softLinen)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(
                                    isSelected ? RoastCardTheme.ratingForeground(for: tier).opacity(0.45) : RoastPalette.darkInk.opacity(0.28),
                                    lineWidth: isSelected ? 1.4 : 1.0
                                )
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tier.label)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}
