import SwiftUI
import AppKit
import AetheryonRenderer

struct AboutView: View {
    let gpuInfo: MetalGPUInfo
    let onClose: () -> Void
    private let logoImage: NSImage? = AetheryonTheme.loadOfficialLogo()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                if let logoImage {
                    Image(nsImage: logoImage)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 64)
                }
                Spacer()
                Button("Fechar") { onClose() }
                    .keyboardShortcut(.escape, modifiers: [])
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Aetheryon — Crônicas dos Reinos Perdidos")
                            .font(AetheryonTheme.titleFont(size: 20))
                            .foregroundColor(AetheryonTheme.ivory)
                        Text("Versão 0.2.2 (Fase 2C — Refinamento Artístico: SkinnedMesh, PBR CC0 e HDRI IBL) • Criador e Diretor: Thiago Malcher")
                            .font(AetheryonTheme.bodyFont(size: 12.5, weight: .medium))
                            .foregroundColor(AetheryonTheme.etherGlow)
                        Text("Copyright © 2026 Thiago Malcher. Projeto brasileiro (pt-BR). Todos os direitos reservados.")
                            .font(AetheryonTheme.bodyFont(size: 12))
                            .foregroundColor(AetheryonTheme.silver)
                    }

                    Divider().overlay(AetheryonTheme.silver.opacity(0.2))

                    // Informações Técnicas e Hardware (removidas da tela principal conforme diretriz)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Informações Técnicas e Motor Gráfico")
                            .font(AetheryonTheme.titleFont(size: 15))
                            .foregroundColor(AetheryonTheme.goldAccent)
                        Text("• Motor nativo macOS: Swift + SwiftUI/AppKit + RealityKit + Metal (arquitetura Intel x86_64)")
                        Text("• GPU Metal ativa: \(gpuInfo.deviceName)")
                        Text("• Recursos detectados: Metal 3 (\(gpuInfo.supportsMetal3 ? "Sim" : "Não")) • Família Mac2 (\(gpuInfo.supportsMac2 ? "Sim" : "Não")) • Raytracing HW (\(gpuInfo.supportsRaytracing ? "Sim" : "Não"))")
                        Text("• Pipeline 3D: Blender 4.5.18 LTS (scripts Python em Tools/Blender) gerando .blend, .usdz (LOD0/LOD1) para RealityKit e .glb para futura versão WebGL2, com mapas PBR 512/1024/2048.")
                    }
                    .font(AetheryonTheme.bodyFont(size: 12))
                    .foregroundColor(AetheryonTheme.ivory.opacity(0.9))

                    Divider().overlay(AetheryonTheme.silver.opacity(0.2))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Universo Original")
                            .font(AetheryonTheme.titleFont(size: 15))
                            .foregroundColor(AetheryonTheme.goldAccent)
                        Text("A Grande Ruptura fragmentou um mundo sustentado por Éter. Cinco reinos resistem às cicatrizes do cataclismo: Valdren (Ferro), Sylvaris (Esmeralda), Azkaroth (Areias), Frosthelm (Glacial) e Nocthar (Sombras).")
                            .font(AetheryonTheme.bodyFont(size: 12.2))
                            .foregroundColor(AetheryonTheme.ivory.opacity(0.92))
                        Text("Classes do universo: Guardião (modelo jogável da Fase 2), Arcanista, Sentinela, Xamã, Espectro e Forjarruna.")
                            .font(AetheryonTheme.bodyFont(size: 12))
                            .foregroundColor(AetheryonTheme.silver)
                    }

                    Divider().overlay(AetheryonTheme.silver.opacity(0.2))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Avisos e Licenças de Terceiros")
                            .font(AetheryonTheme.titleFont(size: 15))
                            .foregroundColor(AetheryonTheme.goldAccent)
                        Text("• Swift Standard Library & XCTest — Apache License 2.0 with Runtime Library Exception (Swift.org / Apple).")
                        Text("• Frameworks nativas do macOS SDK (SwiftUI, AppKit, RealityKit, Metal, CoreGraphics, ImageIO) — Apple SDK License Agreement.")
                        Text("• Todos os modelos 3D, texturas PBR, arte conceitual e código são originais do projeto. Nenhum ativo proprietário de terceiros é utilizado. Consulte Documentation/ASSET_MANIFEST.md e THIRD_PARTY_NOTICES.md.")
                    }
                    .font(AetheryonTheme.bodyFont(size: 11.8))
                    .foregroundColor(AetheryonTheme.silver.opacity(0.9))
                }
            }
            .frame(maxHeight: 380)
        }
        .padding(26)
        .frame(width: 640)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AetheryonTheme.graphite)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(AetheryonTheme.ether.opacity(0.55), lineWidth: 1.2)
                )
        )
        .shadow(color: .black.opacity(0.6), radius: 28, y: 10)
    }
}
