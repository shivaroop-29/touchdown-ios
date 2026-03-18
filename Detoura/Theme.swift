import SwiftUI
import UIKit

// ── Design tokens — mirrors the web aurora dark palette ───────────────────────
enum Theme {
    // Backgrounds
    static let night        = Color(hex: "020b18")
    static let nightDeep    = Color(hex: "010810")
    static let cardBg       = Color(white: 1, opacity: 0.04)
    static let cardBgStrong = Color(white: 1, opacity: 0.07)

    // Accents
    static let auroraGreen  = Color(hex: "00f5a0")
    static let auroraTeal   = Color(hex: "00c8e0")
    static let tourGold     = Color(hex: "fbbf24")
    static let detourTeal   = Color(hex: "00c8e0")

    // Text
    static let textPrimary  = Color(hex: "e8f4f8")
    static let textMuted    = Color(hex: "b4dce0").opacity(0.6)
    static let textDim      = Color(hex: "b4dce0").opacity(0.35)

    // Glass borders
    static let glassBorder  = Color(white: 1, opacity: 0.10)
    static let glassBorderWeak = Color(white: 1, opacity: 0.07)

    // Gradients
    static var auroraGradient: LinearGradient {
        LinearGradient(
            colors: [auroraGreen, auroraTeal],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static var tourGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "fbbf24"), Color(hex: "f59e0b")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var detourGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "00f5a0"), Color(hex: "00c8e0")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// ── Color hex init ─────────────────────────────────────────────────────────────
extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: .init(charactersIn: "#"))
        let v = UInt64(h, radix: 16) ?? 0
        let r = Double((v >> 16) & 0xFF) / 255
        let g = Double((v >>  8) & 0xFF) / 255
        let b = Double( v        & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

// ── Typography helpers ─────────────────────────────────────────────────────────
// Uses custom fonts if bundled, otherwise falls back gracefully to system fonts.
extension Font {
    // Display — Cormorant Garamond italic (luxury editorial). Fallback: Georgia italic.
    static func display(_ size: CGFloat, weight: Weight = .light) -> Font {
        if UIFont.fontNames(forFamilyName: "Cormorant Garamond").isEmpty {
            return Font.system(size: size, weight: .light, design: .serif).italic()
        }
        return .custom("CormorantGaramond-LightItalic", size: size)
    }

    // Body — DM Sans. Fallback: system rounded.
    static func body(_ size: CGFloat, weight: Weight = .regular) -> Font {
        let family = "DM Sans"
        if UIFont.fontNames(forFamilyName: family).isEmpty {
            switch weight {
            case .semibold, .bold: return Font.system(size: size, weight: .semibold, design: .rounded)
            case .medium:          return Font.system(size: size, weight: .medium,   design: .rounded)
            default:               return Font.system(size: size, weight: .regular,  design: .rounded)
            }
        }
        switch weight {
        case .semibold, .bold: return .custom("DMSans-SemiBold", size: size)
        case .medium:          return .custom("DMSans-Medium",   size: size)
        default:               return .custom("DMSans-Regular",  size: size)
        }
    }

    // Mono — DM Mono. Fallback: SF Mono.
    static func mono(_ size: CGFloat) -> Font {
        if UIFont.fontNames(forFamilyName: "DM Mono").isEmpty {
            return Font.system(size: size, weight: .regular, design: .monospaced)
        }
        return .custom("DMMono-Regular", size: size)
    }
}

// ── Reusable modifiers ─────────────────────────────────────────────────────────
struct GlassCard: ViewModifier {
    var padding: CGFloat = 16
    var radius: CGFloat  = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.cardBg)
            .overlay(
                RoundedRectangle(cornerRadius: radius)
                    .strokeBorder(Theme.glassBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: radius))
    }
}

extension View {
    func glassCard(padding: CGFloat = 16, radius: CGFloat = 16) -> some View {
        modifier(GlassCard(padding: padding, radius: radius))
    }
}

// ── Aurora primary button ──────────────────────────────────────────────────────
struct AuroraButtonStyle: ButtonStyle {
    var disabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body(15, weight: .semibold))
            .foregroundColor(disabled ? Theme.textDim : Theme.night)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                disabled
                    ? AnyView(Theme.cardBgStrong)
                    : AnyView(Theme.auroraGradient)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: disabled ? .clear : Theme.auroraGreen.opacity(0.3), radius: 12, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.2), value: configuration.isPressed)
    }
}

// ── Glass text field ───────────────────────────────────────────────────────────
struct GlassTextField: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.body(15))
            .foregroundColor(Theme.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(Theme.cardBg)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Theme.glassBorderWeak, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

extension View {
    func glassTextField() -> some View { modifier(GlassTextField()) }
}
