import SwiftUI
import AppKit

struct MainMenuView: View {
    @ObservedObject var appState: AetheryonAppState
    private let logoImage: NSImage? = AetheryonTheme.loadOfficialLogo()

    var body: some View {
        ZStack {
            // Fundo grafite com halo sutil de Éter
            LinearGradient(
                colors: [
                    AetheryonTheme.graphite,
                    Color(red: 0.05, green: 0.10, blue: 0.13),
                    AetheryonTheme.graphite
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [
                    AetheryonTheme.ether.opacity(0.24),
                    Color.clear
                ],
                center: .top,
                startRadius: 20,
                endRadius: 520
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer(minLength: 18)

                // Logotipo Oficial Preservado
                VStack(spacing: 10) {
                    if let logoImage {
                        Image(nsImage: logoImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 500, maxHeight: 225)
                            .shadow(color: AetheryonTheme.ether.opacity(0.32), radius: 22, y: 6)
                    } else {
                        Text("AETHERYON")
                            .font(AetheryonTheme.titleFont(size: 48))
                            .foregroundColor(AetheryonTheme.ivory)
                        Text("CRÔNICAS DOS REINOS PERDIDOS")
                            .font(AetheryonTheme.titleFont(size: 16))
                            .foregroundColor(AetheryonTheme.silver)
                    }

                    HStack(spacing: 10) {
                        Text("v0.1.0 • Fase 1")
                        Text("•")
                        Text("3D Isométrico (RealityKit + Metal)")
                    }
                    .font(AetheryonTheme.bodyFont(size: 12, weight: .medium))
                    .foregroundColor(AetheryonTheme.silver.opacity(0.82))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(AetheryonTheme.graphiteElevated.opacity(0.85))
                            .overlay(
                                Capsule().strokeBorder(AetheryonTheme.ether.opacity(0.45), lineWidth: 1)
                            )
                    )
                }

                // Menu Principal
                VStack(spacing: 11) {
                    Button {
                        appState.startLocalPlay()
                    } label: {
                        HStack {
                            Image(systemName: "play.fill")
                            Text("Jogar localmente")
                        }
                    }
                    .buttonStyle(AetheryonMenuButtonStyle(isPrimary: true))

                    // Jogar online — explicitamente desabilitado com estado planejado
                    Button {} label: {
                        HStack {
                            Image(systemName: "globe")
                            Text("Jogar online")
                            Spacer()
                            Text("Planejado")
                                .font(AetheryonTheme.bodyFont(size: 11, weight: .semibold))
                                .foregroundColor(AetheryonTheme.silver.opacity(0.75))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule()
                                        .fill(AetheryonTheme.graphite.opacity(0.9))
                                        .overlay(
                                            Capsule().strokeBorder(AetheryonTheme.silver.opacity(0.28), lineWidth: 1)
                                        )
                                )
                        }
                    }
                    .buttonStyle(AetheryonMenuButtonStyle(isDisabledLook: true))
                    .disabled(true)
                    .help("Modo online com servidor autoritativo em Swift/PostgreSQL/WebSockets planejado para fases futuras.")

                    Button {
                        appState.activeModal = .settings
                    } label: {
                        HStack {
                            Image(systemName: "slider.horizontal.3")
                            Text("Configurações")
                        }
                    }
                    .buttonStyle(AetheryonMenuButtonStyle())

                    Button {
                        appState.activeModal = .about
                    } label: {
                        HStack {
                            Image(systemName: "book.closed")
                            Text("Sobre")
                        }
                    }
                    .buttonStyle(AetheryonMenuButtonStyle())

                    Button {
                        NSApp.terminate(nil)
                    } label: {
                        HStack {
                            Image(systemName: "power")
                            Text("Sair")
                        }
                    }
                    .buttonStyle(AetheryonMenuButtonStyle())
                }
                .frame(width: 340)
                .padding(22)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AetheryonTheme.graphiteElevated.opacity(0.65))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(AetheryonTheme.silver.opacity(0.22), lineWidth: 1)
                        )
                )

                Spacer(minLength: 10)

                // Rodapé de transparência e hardware
                HStack {
                    Text("© 2026 Thiago Malcher • Projeto brasileiro (pt-BR)")
                        .font(AetheryonTheme.bodyFont(size: 11.5))
                        .foregroundColor(AetheryonTheme.silver.opacity(0.68))
                    Spacer()
                    HStack(spacing: 6) {
                        Circle()
                            .fill(appState.gpuInfo.deviceCount > 0 ? AetheryonTheme.etherGlow : Color.orange)
                            .frame(width: 7, height: 7)
                        Text("Metal: \(appState.gpuInfo.deviceName)")
                            .font(AetheryonTheme.monoFont(size: 11))
                            .foregroundColor(AetheryonTheme.silver.opacity(0.75))
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 26)
                .padding(.bottom, 16)
            }
        }
    }
}
