import SwiftUI
import AppKit

/// Identidade visual oficial de Aetheryon:
/// - #10161C Grafite profundo
/// - #BDC5CB Prata forjada
/// - #087D83 Éter (azul-petróleo)
/// - #E8E5DD Marfim antigo
enum AetheryonTheme {
    static let graphite = Color(red: 0x10 / 255.0, green: 0x16 / 255.0, blue: 0x1C / 255.0)
    static let graphiteDeep = Color(red: 0x0A / 255.0, green: 0x0F / 255.0, blue: 0x14 / 255.0)
    static let graphiteElevated = Color(red: 0x17 / 255.0, green: 0x20 / 255.0, blue: 0x29 / 255.0)
    static let silver = Color(red: 0xBD / 255.0, green: 0xC5 / 255.0, blue: 0xCB / 255.0)
    static let ether = Color(red: 0x08 / 255.0, green: 0x7D / 255.0, blue: 0x83 / 255.0)
    static let etherGlow = Color(red: 0x16 / 255.0, green: 0xB0 / 255.0, blue: 0xB8 / 255.0)
    static let ivory = Color(red: 0xE8 / 255.0, green: 0xE5 / 255.0, blue: 0xDD / 255.0)
    static let goldAccent = Color(red: 0xC9 / 255.0, green: 0xA8 / 255.0, blue: 0x5A / 255.0)
    static let healthRed = Color(red: 0xA8 / 255.0, green: 0x22 / 255.0, blue: 0x22 / 255.0)
    static let manaBlue = Color(red: 0x12 / 255.0, green: 0x62 / 255.0, blue: 0x9C / 255.0)

    static func titleFont(size: CGFloat) -> Font {
        .system(size: size, weight: .semibold, design: .serif)
    }

    static func bodyFont(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    static func monoFont(size: CGFloat) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }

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

    static func loadMenuBackgroundArt() -> NSImage? {
        if let url = Bundle.main.url(forResource: "Aetheryon_Menu_BG", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        let fallbackPath = "/Volumes/Apps/Aetheryon/Assets/Branding/Aetheryon_Menu_BG.png"
        if FileManager.default.fileExists(atPath: fallbackPath),
           let image = NSImage(contentsOfFile: fallbackPath) {
            return image
        }
        return nil
    }
}

/// Botão comercial com estado real de hover, pressionamento, brilho sutil em Éter/prata e transições suaves.
struct CommercialMenuButton: View {
    let title: String
    let icon: String
    var badge: String? = nil
    var isPrimary: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    @State private var isHovered = false
    @State private var isPressed = false

    var body: some View {
        Button {
            guard !isDisabled else { return }
            action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(iconColor)
                    .frame(width: 20)

                Text(title)
                    .font(AetheryonTheme.titleFont(size: 16.5))
                    .tracking(0.4)
                    .foregroundColor(isDisabled ? AetheryonTheme.silver.opacity(0.42) : AetheryonTheme.ivory)

                Spacer()

                if let badge {
                    Text(badge)
                        .font(AetheryonTheme.bodyFont(size: 10.5, weight: .semibold))
                        .foregroundColor(AetheryonTheme.silver.opacity(0.75))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(AetheryonTheme.graphiteDeep.opacity(0.88))
                                .overlay(Capsule().strokeBorder(AetheryonTheme.silver.opacity(0.25), lineWidth: 0.9))
                        )
                } else if !isDisabled {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(isHovered ? AetheryonTheme.etherGlow : AetheryonTheme.silver.opacity(0.35))
                        .offset(x: isHovered ? 2 : 0)
                }
            }
            .padding(.vertical, 13)
            .padding(.horizontal, 18)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(backgroundGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: isPrimary ? 1.5 : (isHovered ? 1.2 : 0.9))
            )
            .shadow(color: glowColor, radius: isHovered && !isDisabled ? 14 : 4, y: 3)
            .scaleEffect(isPressed && !isDisabled ? 0.985 : (isHovered && !isDisabled ? 1.012 : 1.0))
            .animation(.easeOut(duration: 0.16), value: isHovered)
            .animation(.easeOut(duration: 0.10), value: isPressed)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .onHover { hovering in
            if !isDisabled { isHovered = hovering }
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in if !isDisabled { isPressed = true } }
                .onEnded { _ in isPressed = false }
        )
    }

    private var iconColor: Color {
        if isDisabled { return AetheryonTheme.silver.opacity(0.35) }
        if isPrimary { return AetheryonTheme.ivory }
        return isHovered ? AetheryonTheme.etherGlow : AetheryonTheme.silver.opacity(0.85)
    }

    private var backgroundGradient: LinearGradient {
        if isDisabled {
            return LinearGradient(colors: [AetheryonTheme.graphiteElevated.opacity(0.42), AetheryonTheme.graphite.opacity(0.48)], startPoint: .top, endPoint: .bottom)
        }
        if isPrimary {
            let top = isHovered ? AetheryonTheme.etherGlow.opacity(0.95) : AetheryonTheme.ether.opacity(0.96)
            let bot = AetheryonTheme.ether.opacity(isHovered ? 0.85 : 0.72)
            return LinearGradient(colors: [top, bot], startPoint: .top, endPoint: .bottom)
        }
        let top = isHovered ? AetheryonTheme.graphiteElevated.opacity(0.96) : AetheryonTheme.graphiteElevated.opacity(0.76)
        let bot = isHovered ? Color(red: 0.11, green: 0.18, blue: 0.22).opacity(0.95) : AetheryonTheme.graphite.opacity(0.82)
        return LinearGradient(colors: [top, bot], startPoint: .top, endPoint: .bottom)
    }

    private var borderColor: Color {
        if isDisabled { return AetheryonTheme.silver.opacity(0.16) }
        if isPrimary { return isHovered ? AetheryonTheme.ivory.opacity(0.75) : AetheryonTheme.etherGlow.opacity(0.85) }
        return isHovered ? AetheryonTheme.etherGlow.opacity(0.72) : AetheryonTheme.silver.opacity(0.28)
    }

    private var glowColor: Color {
        if isDisabled { return .clear }
        if isPrimary { return AetheryonTheme.ether.opacity(isHovered ? 0.55 : 0.30) }
        return isHovered ? AetheryonTheme.ether.opacity(0.26) : .black.opacity(0.30)
    }
}
