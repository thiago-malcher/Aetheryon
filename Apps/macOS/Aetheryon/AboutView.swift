import SwiftUI
import AppKit

struct AboutView: View {
    let onClose: () -> Void
    private let logoImage: NSImage? = AetheryonTheme.loadOfficialLogo()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                if let logoImage {
                    Image(nsImage: logoImage)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 68)
                }
                Spacer()
                Button("Fechar") {
                    onClose()
                }
                .keyboardShortcut(.escape, modifiers: [])
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Aetheryon — Crônicas dos Reinos Perdidos")
                            .font(AetheryonTheme.titleFont(size: 20))
                            .foregroundColor(AetheryonTheme.ivory)
                        Text("Versão 0.1.0 (Fase 1 Revisada — Motor 3D Isométrico) • Criador e Diretor: Thiago Malcher")
                            .font(AetheryonTheme.bodyFont(size: 12.5, weight: .medium))
                            .foregroundColor(AetheryonTheme.etherGlow)
                        Text("Copyright © 2026 Thiago Malcher. Projeto brasileiro (pt-BR). Todos os direitos reservados.")
                            .font(AetheryonTheme.bodyFont(size: 12))
                            .foregroundColor(AetheryonTheme.silver)
                    }

                    Divider().overlay(AetheryonTheme.silver.opacity(0.2))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Universo Original")
                            .font(AetheryonTheme.titleFont(size: 15))
                            .foregroundColor(AetheryonTheme.goldAccent)
                        Text("A Grande Ruptura fragmentou um mundo sustentado por Éter. Cinco reinos resistem às cicatrizes do cataclismo: Valdren (Ferro), Sylvaris (Esmeralda), Azkaroth (Areias), Frosthelm (Glacial) e Nocthar (Sombras).")
                            .font(AetheryonTheme.bodyFont(size: 12.5))
                            .foregroundColor(AetheryonTheme.ivory.opacity(0.92))
                        Text("Classes previstas no universo: Guardião, Arcanista, Sentinela, Xamã, Espectro e Forjarruna.")
                            .font(AetheryonTheme.bodyFont(size: 12))
                            .foregroundColor(AetheryonTheme.silver)
                    }

                    Divider().overlay(AetheryonTheme.silver.opacity(0.2))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Transparência sobre Protótipo (Fase 1)")
                            .font(AetheryonTheme.titleFont(size: 15))
                            .foregroundColor(AetheryonTheme.goldAccent)
                        Text("A cena 3D atual do Pátio de Valdren utiliza geometrias modulares provisórias geradas por código em RealityKit + Metal para validar arquitetura, câmera isométrica, movimentação em 8 direções, colisões e iluminação. A arte conceitual Aetheryon_Conceito_3D.png é exclusivamente referência artística. Combate, inventário, persistência SQLite e servidor autoritativo online são sistemas planejados para fases posteriores.")
                            .font(AetheryonTheme.bodyFont(size: 12))
                            .foregroundColor(AetheryonTheme.silver)
                    }

                    Divider().overlay(AetheryonTheme.silver.opacity(0.2))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Avisos e Licenças de Terceiros")
                            .font(AetheryonTheme.titleFont(size: 15))
                            .foregroundColor(AetheryonTheme.goldAccent)
                        Text("• Swift Standard Library & XCTest — Apache License 2.0 with Runtime Library Exception (Swift.org / Apple).")
                        Text("• Frameworks nativas do macOS SDK (SwiftUI, AppKit, RealityKit, Metal, QuartzCore) — Apple SDK License Agreement.")
                        Text("• Nenhum asset, sprite, malha ou código de terceiros externos é utilizado nesta versão. Registro completo em Documentation/THIRD_PARTY_NOTICES.md e Documentation/ASSET_MANIFEST.md.")
                    }
                    .font(AetheryonTheme.bodyFont(size: 11.8))
                    .foregroundColor(AetheryonTheme.silver.opacity(0.9))
                }
            }
            .frame(maxHeight: 370)
        }
        .padding(26)
        .frame(width: 620)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AetheryonTheme.graphite)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(AetheryonTheme.ether.opacity(0.55), lineWidth: 1.2)
                )
        )
        .shadow(color: .black.opacity(0.55), radius: 28, y: 10)
    }
}
