import SwiftUI
import UIKit

/// Calm, low-saturation 5-swatch coffee palette from the design reference:
/// - **Milky Coffee** (`#9B7D61`)
/// - **Roasted Peach** (`#DAA38F`)
/// - **Whole Wheat** (`#E9D7C0`) — primary app canvas
/// - **Eucalyptus** (`#92ADA4`) — cool accent
/// - **Cream** (`#FED8A6`) — warm accent
enum RoastPalette {
    // MARK: - Core 5 Swatches
    static let milkyCoffee = Color(hex: 0x9B7D61)
    static let roastedPeach = Color(hex: 0xDAA38F)
    static let wholeWheat = Color(hex: 0xE9D7C0)
    static let eucalyptus = Color(hex: 0x92ADA4)
    static let cream = Color(hex: 0xFED8A6)

    // MARK: - Editorial Inks
    static let darkInk = Color(hex: 0x3F3832)
    static let lightInk = Color(hex: 0xF7EFE4)
    static let softLinen = Color(hex: 0xF4EAE0)
    static let wholeWheatDeep = Color(hex: 0xE2CEB4)
    static let eucalyptusPressed = Color(hex: 0x7E9A91)

    // MARK: - Semantic Mapping
    static let primaryAccent = eucalyptus
    static let primaryAccentPressed = eucalyptusPressed
    static let onPrimaryAccent = darkInk

    static let cardsBackground = wholeWheat
    static let homeBackground = wholeWheat
    static let onCardsCanvas = darkInk

    static let cardSurface = softLinen
    static let inputSurface = Color(hex: 0xEDE0CE)

    static let primaryText = darkInk
    static let secondaryText = darkInk.opacity(0.76)
    static let placeholderText = darkInk.opacity(0.46)

    static let cardBorder = darkInk.opacity(0.18)
    static let innerFrameRule = darkInk.opacity(0.11)
    static let hairlineSeparator = darkInk.opacity(0.16)

    static var cardsCanvasGradient: LinearGradient {
        LinearGradient(
            colors: [wholeWheat, wholeWheatDeep],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static var homeCanvasGradient: LinearGradient {
        LinearGradient(
            colors: [wholeWheat, wholeWheatDeep],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

/// Adaptive card swatch that pairs each of the 4 deck card colors
/// (Milky Coffee, Roasted Peach, Eucalyptus, Cream) with its ideal ink & subtle border tones.
struct RoastCardSwatch {
    enum Kind: Equatable {
        case milkyCoffee
        case roastedPeach
        case eucalyptus
        case cream
        case linen
    }

    let kind: Kind
    let background: Color
    let backgroundDeep: Color
    let insetSurface: Color
    let primaryInk: Color
    let secondaryInk: Color
    let accentInk: Color
    let border: Color
    let innerRule: Color
    let usesLightInk: Bool

    static let milkyCoffee = RoastCardSwatch(
        kind: .milkyCoffee,
        background: RoastPalette.milkyCoffee,
        backgroundDeep: Color(hex: 0x8C7055),
        insetSurface: Color(hex: 0x846950),
        primaryInk: RoastPalette.lightInk,
        secondaryInk: RoastPalette.lightInk.opacity(0.78),
        accentInk: RoastPalette.cream,
        border: RoastPalette.lightInk.opacity(0.28),
        innerRule: RoastPalette.lightInk.opacity(0.16),
        usesLightInk: true
    )

    static let roastedPeach = RoastCardSwatch(
        kind: .roastedPeach,
        background: RoastPalette.roastedPeach,
        backgroundDeep: Color(hex: 0xCE9580),
        insetSurface: Color(hex: 0xCE9784),
        primaryInk: RoastPalette.darkInk,
        secondaryInk: RoastPalette.darkInk.opacity(0.72),
        accentInk: Color(hex: 0x5C4034),
        border: RoastPalette.darkInk.opacity(0.20),
        innerRule: RoastPalette.darkInk.opacity(0.12),
        usesLightInk: false
    )

    static let eucalyptus = RoastCardSwatch(
        kind: .eucalyptus,
        background: RoastPalette.eucalyptus,
        backgroundDeep: Color(hex: 0x839F96),
        insetSurface: Color(hex: 0x829D94),
        primaryInk: Color(hex: 0x2C3734),
        secondaryInk: Color(hex: 0x2C3734).opacity(0.74),
        accentInk: Color(hex: 0x24302D),
        border: Color(hex: 0x2C3734).opacity(0.20),
        innerRule: Color(hex: 0x2C3734).opacity(0.12),
        usesLightInk: false
    )

    static let cream = RoastCardSwatch(
        kind: .cream,
        background: RoastPalette.cream,
        backgroundDeep: Color(hex: 0xF5CC96),
        insetSurface: Color(hex: 0xF2C994),
        primaryInk: RoastPalette.darkInk,
        secondaryInk: RoastPalette.darkInk.opacity(0.72),
        accentInk: Color(hex: 0x7A5C43),
        border: RoastPalette.darkInk.opacity(0.18),
        innerRule: RoastPalette.darkInk.opacity(0.11),
        usesLightInk: false
    )

    static let linen = RoastCardSwatch(
        kind: .linen,
        background: RoastPalette.softLinen,
        backgroundDeep: Color(hex: 0xEDE0CE),
        insetSurface: Color(hex: 0xEAE0D1),
        primaryInk: RoastPalette.darkInk,
        secondaryInk: RoastPalette.darkInk.opacity(0.72),
        accentInk: Color(hex: 0x7E634B),
        border: RoastPalette.darkInk.opacity(0.18),
        innerRule: RoastPalette.darkInk.opacity(0.11),
        usesLightInk: false
    )

    static let deckSwatches: [RoastCardSwatch] = [
        .milkyCoffee,
        .roastedPeach,
        .eucalyptus,
        .cream,
    ]

    static func forSeed(_ seed: UUID) -> RoastCardSwatch {
        let bytes = withUnsafeBytes(of: seed.uuid) { Array($0) }
        let hash = bytes.reduce(0) { ($0 &* 31) &+ Int($1) }
        return deckSwatches[abs(hash) % deckSwatches.count]
    }
}

/// Space Mono + Work Sans typography pairing.
enum RoastTypography {
    static func spaceMono(_ size: CGFloat, bold: Bool = false, italic: Bool = false) -> Font {
        let name: String
        switch (bold, italic) {
        case (false, false): name = "SpaceMono-Regular"
        case (true, false): name = "SpaceMono-Bold"
        case (false, true): name = "SpaceMono-Italic"
        case (true, true): name = "SpaceMono-BoldItalic"
        }
        return .custom(name, size: size)
    }

    static func workSans(_ size: CGFloat, weight: Font.Weight = .regular, italic: Bool = false) -> Font {
        if italic {
            return .custom("WorkSans-Italic", size: size).weight(weight)
        }
        return .custom("Work Sans", size: size).weight(weight)
    }

    static func cardTitle(_ size: CGFloat = 20) -> Font {
        spaceMono(size, bold: true)
    }

    static func sectionHeading(_ size: CGFloat = 11) -> Font {
        spaceMono(size, bold: true)
    }

    static func specLabel(_ size: CGFloat = 10.5) -> Font {
        spaceMono(size, bold: false)
    }

    static func specValue(_ size: CGFloat = 14.5) -> Font {
        workSans(size, weight: .medium)
    }

    static func body(_ size: CGFloat = 15, weight: Font.Weight = .regular) -> Font {
        workSans(size, weight: weight)
    }

    static func metricValue(_ size: CGFloat = 15) -> Font {
        spaceMono(size, bold: true)
    }

    static func madLibsProse(_ size: CGFloat = 15.5) -> Font {
        workSans(size, weight: .regular)
    }

    static func madLibsFill(_ size: CGFloat = 15) -> Font {
        spaceMono(size, bold: true, italic: true)
    }

    static func madLibsHint(_ size: CGFloat = 9) -> Font {
        spaceMono(size, italic: true)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}

/// Subtle deterministic grain overlay drawn via SwiftUI `Canvas`
/// (clean, understated, never noisy).
struct PaperGrainOverlay: View {
    var intensity: Double = 0.055
    var seed: UInt64 = 42

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            let area = size.width * size.height
            let speckCount = min(max(Int(area / 320), 160), 1100)
            var state = seed &+ 0x9E3779B97F4A7C15

            for i in 0..<speckCount {
                state = state &* 6364136223846793005 &+ 1442695040888963407
                let rx = Double((state >> 33) & 0xFFFF) / 65535.0
                state = state &* 6364136223846793005 &+ 1442695040888963407
                let ry = Double((state >> 33) & 0xFFFF) / 65535.0

                let x = rx * size.width
                let y = ry * size.height
                let isLight = (i % 3 == 0)
                let radius: CGFloat = (i % 5 == 0) ? 1.25 : 0.85

                if i % 17 == 0 {
                    var fiber = Path()
                    fiber.move(to: CGPoint(x: x, y: y))
                    fiber.addLine(to: CGPoint(x: x + (isLight ? 4.5 : -3.5), y: y + 1.8))
                    context.stroke(
                        fiber,
                        with: .color((isLight ? Color.white : RoastPalette.darkInk).opacity(intensity * 0.85)),
                        lineWidth: 0.6
                    )
                } else {
                    let rect = CGRect(x: x, y: y, width: radius, height: radius)
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .color((isLight ? Color.white : RoastPalette.darkInk).opacity(intensity))
                    )
                }
            }
        }
        .allowsHitTesting(false)
        .drawingGroup()
    }
}

/// Full-screen textured Whole Wheat background canvas.
struct PassportPaperBackground: View {
    var body: some View {
        ZStack {
            RoastPalette.cardsCanvasGradient
            PaperGrainOverlay(intensity: 0.06, seed: 109)
        }
        .ignoresSafeArea()
    }
}

/// Subtle perforated ticket divider reminiscent of specialty coffee bag tasting cards.
struct DottedRule: View {
    var color: Color = RoastPalette.hairlineSeparator

    var body: some View {
        GeometryReader { geo in
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0.5))
                path.addLine(to: CGPoint(x: geo.size.width, y: 0.5))
            }
            .stroke(style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
            .foregroundStyle(color)
        }
        .frame(height: 1)
    }
}

/// Clean letterpress tasting card container with subtle paper grain + stitched inner border.
struct LetterpressCardModifier: ViewModifier {
    var swatch: RoastCardSwatch = .linen
    var cornerRadius: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    LinearGradient(
                        colors: [swatch.background, swatch.backgroundDeep],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    PaperGrainOverlay(intensity: swatch.usesLightInk ? 0.075 : 0.055, seed: 317)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(swatch.border, lineWidth: 1.1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: max(cornerRadius - 5, 8), style: .continuous)
                    .strokeBorder(
                        swatch.innerRule,
                        style: StrokeStyle(lineWidth: 0.85, dash: [5, 3])
                    )
                    .padding(5)
            )
    }
}

extension View {
    func letterpressCard(swatch: RoastCardSwatch = .linen, cornerRadius: CGFloat = 18) -> some View {
        modifier(LetterpressCardModifier(swatch: swatch, cornerRadius: cornerRadius))
    }
}

/// Custom passport sheet header bar rendered without iOS Liquid Glass toolbar bubbles,
/// keeping square stitched Space Mono stamp buttons crisp and edge-to-edge textured.
struct PassportSheetHeader<Leading: View, Trailing: View>: View {
    let title: String
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                PassportNavTitle(title: title)

                HStack {
                    leading
                    Spacer()
                    trailing
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            DottedRule(color: RoastPalette.darkInk.opacity(0.20))
                .padding(.horizontal, 16)
        }
    }
}

/// Tactile stamped navigation title view in Space Mono (replaces default SF Pro `navigationTitle`).
struct PassportNavTitle: View {
    let title: String

    var body: some View {
        Text(title.uppercased())
            .font(RoastTypography.spaceMono(13, bold: true))
            .tracking(1.6)
            .foregroundStyle(RoastPalette.darkInk)
    }
}

/// Tactile stamped toolbar text button in Space Mono (replaces default SF Pro toolbar labels).
struct PassportToolbarButton: View {
    let title: String
    var prominent: Bool = false
    var disabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(RoastTypography.spaceMono(11.5, bold: prominent))
                .tracking(0.9)
                .foregroundStyle(disabled ? RoastPalette.placeholderText : RoastPalette.darkInk)
                .padding(.horizontal, prominent ? 10 : 4)
                .padding(.vertical, prominent ? 5 : 4)
                .background {
                    if prominent {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(disabled ? RoastPalette.darkInk.opacity(0.08) : RoastPalette.eucalyptus)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(RoastPalette.darkInk.opacity(0.25), lineWidth: 0.9)
                            )
                    }
                }
        }
        .disabled(disabled)
        .buttonStyle(.plain)
    }
}

/// Primary CTA button style (`Eucalyptus #92ADA4` stitched stamp button + Space Mono Bold label).
struct RoastPrimaryButtonStyle: ButtonStyle {
    var cornerRadius: CGFloat = 10

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(RoastTypography.spaceMono(12.5, bold: true))
            .tracking(0.8)
            .foregroundStyle(RoastPalette.darkInk)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(configuration.isPressed ? RoastPalette.primaryAccentPressed : RoastPalette.eucalyptus)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(RoastPalette.darkInk.opacity(0.32), lineWidth: 1.0)
            )
            .overlay(
                RoundedRectangle(cornerRadius: max(cornerRadius - 3, 4), style: .continuous)
                    .strokeBorder(
                        RoastPalette.darkInk.opacity(0.20),
                        style: StrokeStyle(lineWidth: 0.75, dash: [3, 2.5])
                    )
                    .padding(3)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

/// Circular passport ink-stamp CTA button (`Milky Coffee` with inner dashed postmark ring).
struct RoastCircleAccentButtonStyle: ButtonStyle {
    var size: CGFloat = 38

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(RoastPalette.lightInk)
            .frame(width: size, height: size)
            .background(
                Circle()
                    .fill(configuration.isPressed ? RoastPalette.milkyCoffee.opacity(0.82) : RoastPalette.milkyCoffee)
            )
            .overlay(
                Circle()
                    .strokeBorder(
                        RoastPalette.lightInk.opacity(0.42),
                        style: StrokeStyle(lineWidth: 0.9, dash: [3, 2.2])
                    )
                    .padding(3)
            )
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

/// Rating stamp colors guaranteed to ALWAYS contrast against the underlying card swatch
/// (never matching Roasted Peach on Peach, Cream on Cream, or Eucalyptus on Eucalyptus).
enum RoastCardTheme {
    static func ratingColors(for tier: RatingTier, on swatch: RoastCardSwatch? = nil) -> (background: Color, foreground: Color) {
        let cardKind = swatch?.kind ?? .linen
        switch tier {
        case .woat:
            return (RoastPalette.darkInk, RoastPalette.lightInk)
        case .nope:
            if cardKind == .roastedPeach {
                return (RoastPalette.milkyCoffee, RoastPalette.lightInk)
            }
            return (RoastPalette.roastedPeach, RoastPalette.darkInk)
        case .mid:
            if cardKind == .cream {
                return (RoastPalette.milkyCoffee, RoastPalette.lightInk)
            }
            return (RoastPalette.cream, RoastPalette.darkInk)
        case .dope:
            if cardKind == .eucalyptus {
                return (RoastPalette.milkyCoffee, RoastPalette.lightInk)
            }
            return (RoastPalette.eucalyptus, Color(hex: 0x24302D))
        case .goat:
            if cardKind == .milkyCoffee {
                return (RoastPalette.lightInk, RoastPalette.darkInk)
            }
            return (RoastPalette.darkInk, RoastPalette.cream)
        }
    }

    static func ratingBackground(for tier: RatingTier, on swatch: RoastCardSwatch? = nil) -> Color {
        ratingColors(for: tier, on: swatch).background
    }

    static func ratingForeground(for tier: RatingTier, on swatch: RoastCardSwatch? = nil) -> Color {
        ratingColors(for: tier, on: swatch).foreground
    }
}
