import SwiftUI
import AetheryonRenderer

struct SettingsView: View {
    @ObservedObject var appState: AetheryonAppState
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Configurações")
                        .font(AetheryonTheme.titleFont(size: 24))
                        .foregroundColor(AetheryonTheme.ivory)
                    Text("Ajustes gráficos do motor 3D isométrico (RealityKit + Metal)")
                        .font(AetheryonTheme.bodyFont(size: 12.5))
                        .foregroundColor(AetheryonTheme.silver.opacity(0.8))
                }
                Spacer()
                Button("Fechar") {
                    onClose()
                }
                .keyboardShortcut(.escape, modifiers: [])
            }

            Divider().overlay(AetheryonTheme.silver.opacity(0.2))

            VStack(alignment: .leading, spacing: 12) {
                Toggle("Exibir diagnóstico de FPS e telemetria na cena (atalho F3)", isOn: $appState.rendererSettings.showFPSOverlay)
                Toggle("Sombras dinâmicas direcionais em tempo real", isOn: $appState.rendererSettings.enableDynamicShadows)
                Toggle("Transparência automática de obstáculos altos à frente do personagem", isOn: $appState.rendererSettings.enableObstacleOcclusion)
                Toggle("Permitir rotação orbital da câmera com teclas Q / E", isOn: $appState.rendererSettings.enableCameraRotation)
            }
            .toggleStyle(.switch)
            .tint(AetheryonTheme.ether)
            .font(AetheryonTheme.bodyFont(size: 13.5))
            .foregroundColor(AetheryonTheme.ivory)

            Divider().overlay(AetheryonTheme.silver.opacity(0.2))

            VStack(alignment: .leading, spacing: 6) {
                Text("Dispositivo Gráfico Detectado")
                    .font(AetheryonTheme.titleFont(size: 15))
                    .foregroundColor(AetheryonTheme.goldAccent)

                Text("GPU Metal: \(appState.gpuInfo.deviceName)")
                    .font(AetheryonTheme.monoFont(size: 12))
                    .foregroundColor(AetheryonTheme.ivory)

                HStack(spacing: 16) {
                    Label("Metal 3: \(appState.gpuInfo.supportsMetal3 ? "Sim" : "Não")", systemImage: "cpu")
                    Label("Família Mac2: \(appState.gpuInfo.supportsMac2 ? "Sim" : "Não")", systemImage: "desktopcomputer")
                    Label("Raytracing HW: \(appState.gpuInfo.supportsRaytracing ? "Sim" : "Não")", systemImage: "sparkles")
                }
                .font(AetheryonTheme.bodyFont(size: 12))
                .foregroundColor(AetheryonTheme.silver)
            }

            Divider().overlay(AetheryonTheme.silver.opacity(0.2))

            VStack(alignment: .leading, spacing: 5) {
                Text("Controles do Protótipo (Fase 1)")
                    .font(AetheryonTheme.titleFont(size: 15))
                    .foregroundColor(AetheryonTheme.goldAccent)

                Text("• Movimentação (8 direções): W, A, S, D ou Setas direcionais")
                Text("• Zoom isométrico limitado: Roda do mouse / trackpad ou teclas + e -")
                Text("• Rotação opcional da câmera: Q e E  |  Restaurar câmera: R")
                Text("• Diagnóstico FPS: F3  |  Pausa / Menu: Esc")
            }
            .font(AetheryonTheme.bodyFont(size: 12.5))
            .foregroundColor(AetheryonTheme.silver)
        }
        .padding(26)
        .frame(width: 590)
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
