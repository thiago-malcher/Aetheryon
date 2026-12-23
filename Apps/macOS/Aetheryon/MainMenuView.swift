import SwiftUI
import AppKit

/// Menu principal com acabamento comercial de fantasia medieval (Fase 2).
/// Sem informações técnicas de fase, motor ou GPU na área principal (mantidas em Sobre e F3).
struct MainMenuView: View {
    @ObservedObject var appState: AetheryonAppState
    private let logoImage: NSImage? = AetheryonTheme.loadOfficialLogo()
    @State private var logoAppeared = false
    @State private var menuAppeared = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)

                // Logotipo oficial do Aetheryon com halo discreto
                VStack(spacing: 14) {
                    if let logoImage {
                        Image(nsImage: logoImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 520, maxHeight: 235)
                            .shadow(color: AetheryonTheme.ether.opacity(0.45), radius: 28, y: 8)
                            .shadow(color: .black.opacity(0.75), radius: 14, y: 6)
                            .opacity(logoAppeared ? 1 : 0)
                            .offset(y: logoAppeared ? 0 : -12)
                    } else {
                        Text("AETHERYON")
                            .font(AetheryonTheme.titleFont(size: 52))
                            .foregroundColor(AetheryonTheme.ivory)
                        Text("CRÔNICAS DOS REINOS PERDIDOS")
                            .font(AetheryonTheme.titleFont(size: 16))
                            .foregroundColor(AetheryonTheme.silver)
                    }

                    // Ornamento divisor em prata e Éter
                    HStack(spacing: 14) {
                        Rectangle()
                            .fill(LinearGradient(colors: [.clear, AetheryonTheme.silver.opacity(0.45)], startPoint: .leading, endPoint: .trailing))
                            .frame(width: 90, height: 1)
                        DiamondShape()
                            .fill(AetheryonTheme.etherGlow)
                            .frame(width: 8, height: 8)
                            .shadow(color: AetheryonTheme.etherGlow.opacity(0.8), radius: 6)
                        Rectangle()
                            .fill(LinearGradient(colors: [AetheryonTheme.silver.opacity(0.45), .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(width: 90, height: 1)
                    }
                    .opacity(logoAppeared ? 0.9 : 0)
                }

                Spacer(minLength: 20)

                // Painel elegante de opções
                VStack(spacing: 11) {
                    if appState.hasValidSave {
                        CommercialMenuButton(
                            title: "Continuar jornada",
                            icon: "arrow.forward.circle.fill",
                            isPrimary: true
                        ) {
                            appState.continueSavedJourney()
                        }
                    }

                    CommercialMenuButton(
                        title: "Novo jogo local",
                        icon: "flame.fill",
                        isPrimary: !appState.hasValidSave
                    ) {
                        appState.startNewLocalGame()
                    }

                    CommercialMenuButton(
                        title: "Jogar online",
                        icon: "globe",
                        badge: "Planejado",
                        isDisabled: true
                    ) {}
                    .help("Servidor autoritativo e mundos persistentes online estão planejados para fases futuras.")

                    CommercialMenuButton(
                        title: "Configurações",
                        icon: "slider.horizontal.3"
                    ) {
                        appState.activeModal = .settings
                    }

                    CommercialMenuButton(
                        title: "Sobre",
                        icon: "book.closed"
                    ) {
                        appState.activeModal = .about
                    }

                    CommercialMenuButton(
                        title: "Sair",
                        icon: "power"
                    ) {
                        NSApp.terminate(nil)
                    }
                }
                .frame(width: 360)
                .padding(.vertical, 24)
                .padding(.horizontal, 24)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(AetheryonTheme.graphiteDeep.opacity(0.76))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [AetheryonTheme.silver.opacity(0.32), AetheryonTheme.ether.opacity(0.38), AetheryonTheme.silver.opacity(0.18)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1.1
                                )
                        )
                        .shadow(color: .black.opacity(0.65), radius: 30, y: 12)
                )
                .opacity(menuAppeared ? 1 : 0)
                .offset(y: menuAppeared ? 0 : 14)

                Spacer(minLength: 24)

                // Rodapé discreto conforme diretriz comercial
                Text("© 2026 Thiago Malcher")
                    .font(AetheryonTheme.bodyFont(size: 12, weight: .medium))
                    .tracking(0.8)
                    .foregroundColor(AetheryonTheme.ivory.opacity(0.82))
                    .shadow(color: .black.opacity(0.9), radius: 4, y: 1)
                    .padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            CinematicMenuBackdrop()
                .ignoresSafeArea()
        )
        .onAppear {
            withAnimation(.easeOut(duration: 0.65)) {
                logoAppeared = true
            }
            withAnimation(.easeOut(duration: 0.65).delay(0.14)) {
                menuAppeared = true
            }
        }
    }
}

/// Fundo cinematográfico do menu com arte original de Valdren ao crepúsculo (`Aetheryon_Menu_BG.png`),
/// vinheta suave para máxima legibilidade do logotipo/botões e partículas sutis de Éter.
private struct CinematicMenuBackdrop: View {
    private let bgArt: NSImage? = AetheryonTheme.loadMenuBackgroundArt()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                Color(red: 0.04, green: 0.06, blue: 0.09)

                if let bgArt {
                    Image(nsImage: bgArt)
                        .resizable()
                        .scaledToFill()
                        .scaleEffect(1.03 + sin(t * 0.14) * 0.015)
                        .saturation(0.95)
                        .brightness(-0.06)
                }

                // Gradiente atmosférico central sutil para legibilidade absoluta dos botões e logotipo
                RadialGradient(
                    colors: [
                        AetheryonTheme.graphiteDeep.opacity(0.42),
                        AetheryonTheme.graphiteDeep.opacity(0.24),
                        Color.black.opacity(0.58)
                    ],
                    center: .center,
                    startRadius: 120,
                    endRadius: 880
                )

                // Brilho suave de Éter atrás do logotipo
                RadialGradient(
                    colors: [
                        AetheryonTheme.ether.opacity(0.18 + sin(t * 0.65) * 0.03),
                        .clear
                    ],
                    center: UnitPoint(x: 0.5, y: 0.24),
                    startRadius: 20,
                    endRadius: 420
                )

                // Partículas discretas de Éter e brasas subindo
                Canvas { context, size in
                    for i in 0..<24 {
                        let seed = Double(i) * 1.61803
                        let xNorm = seed.truncatingRemainder(dividingBy: 1.0)
                        let speed = 0.015 + Double(i % 5) * 0.004
                        let yNorm = 1.0 - ((t * speed + seed * 3.1).truncatingRemainder(dividingBy: 1.0))
                        let drift = sin(t * 0.7 + seed * 5.0) * 16.0
                        let px = xNorm * size.width + drift
                        let py = yNorm * size.height
                        let rad = 1.2 + Double(i % 3) * 0.8
                        let alpha = sin(yNorm * .pi) * 0.42
                        let color = i.isMultiple(of: 3)
                            ? AetheryonTheme.goldAccent.opacity(alpha)
                            : AetheryonTheme.etherGlow.opacity(alpha)
                        context.fill(
                            Path(ellipseIn: CGRect(x: px - rad, y: py - rad, width: rad * 2, height: rad * 2)),
                            with: .color(color)
                        )
                    }
                }
            }
        }
    }
}

private struct DiamondShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        p.closeSubpath()
        return p
    }
}
