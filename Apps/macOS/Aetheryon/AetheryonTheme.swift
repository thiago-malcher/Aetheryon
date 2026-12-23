import SwiftUI
import AppKit

/// Identidade visual oficial de Aetheryon:
/// - #10161C Grafite profundo
/// - #BDC5CB Prata forjada
/// - #087D83 Éter
/// - #E8E5DD Marfim antigo
enum AetheryonTheme {
    static let graphite = Color(red: 0x10 / 255.0, green: 0x16 / 255.0, blue: 0x1C / 255.0)
    static let graphiteElevated = Color(red: 0x17 / 255.0, green: 0x20 / 255.0, blue: 0x29 / 255.0)
    static let silver = Color(red: 0xBD / 255.0, green: 0xC5 / 255.0, blue: 0xCB / 255.0)
    static let ether = Color(red: 0x08 / 255.0, green: 0x7D / 255.0, blue: 0x83 / 255.0)
    static let etherGlow = Color(red: 0x14 / 255.0, green: 0xA8 / 255.0, blue: 0xB0 / 255.0)
    static let ivory = Color(red: 0xE8 / 255.0, green: 0xE5 / 255.0, blue: 0xDD / 255.0)
    static let goldAccent = Color(red: 0xC9 / 255.0, green: 0xA8 / 255.0, blue: 0x5A / 255.0)

    static func titleFont(size: CGFloat) -> Font {
        .system(size: size, weight: .semibold, design: .serif)
    }

    static func bodyFont(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    static func monoFont(size: CGFloat) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }

    /// Carrega o logotipo oficial `Aetheryon_Logo.png` do bundle do app ou do diretório de branding.
    static func loadOfficialLogo() -> NSImage? {
        if let url = Bundle.main.url(forResource: "Aetheryon_Logo", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        let fallbackPath = "/Volumes/Apps/Aetheryon/Assets/Branding/Aetheryon_Logo.png"
        if FileManager.default.fileExists(atPath: fallbackPath),
           let image = NSImage(contentsOfFile: fallbackPath) {
            return image
        }
        return nil
    }
}

struct AetheryonMenuButtonStyle: ButtonStyle {
    var isPrimary: Bool = false
    var isDisabledLook: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AetheryonTheme.titleFont(size: 16))
            .foregroundColor(isDisabledLook ? AetheryonTheme.silver.opacity(0.45) : AetheryonTheme.ivory)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(backgroundColor(pressed: configuration.isPressed))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(borderColor(pressed: configuration.isPressed), lineWidth: isPrimary ? 1.4 : 1.0)
            )
            .scaleEffect(configuration.isPressed && !isDisabledLook ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }

    private func backgroundColor(pressed: Bool) -> Color {
        if isDisabledLook {
            return AetheryonTheme.graphiteElevated.opacity(0.45)
        }
        if isPrimary {
            return pressed ? AetheryonTheme.ether.opacity(0.85) : AetheryonTheme.ether.opacity(0.95)
        }
        return pressed ? AetheryonTheme.graphiteElevated.opacity(0.95) : AetheryonTheme.graphiteElevated.opacity(0.75)
    }

    private func borderColor(pressed: Bool) -> Color {
        if isDisabledLook {
            return AetheryonTheme.silver.opacity(0.18)
        }
        if isPrimary {
            return AetheryonTheme.etherGlow.opacity(pressed ? 0.6 : 0.95)
        }
        return AetheryonTheme.silver.opacity(pressed ? 0.55 : 0.30)
    }
}
