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
        ZStack {
            // Fundo cinematográfico atmosférico de fantasia medieval (grafite, prata e Éter)
            CinematicMenuBackdrop()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer(minLength: 28)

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
                    .font(AetheryonTheme.bodyFont(size: 11.5, weight: .regular))
                    .tracking(0.6)
                    .foregroundColor(AetheryonTheme.silver.opacity(0.55))
                    .padding(.bottom, 18)
            }
        }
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

/// Fundo atmosférico animado em Canvas com silhueta de fortaleza de Valdren, névoa e motas sutis de Éter.
private struct CinematicMenuBackdrop: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.04, green: 0.07, blue: 0.10),
                        Color(red: 0.07, green: 0.12, blue: 0.16),
                        Color(red: 0.05, green: 0.08, blue: 0.11)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                // Brilho etéreo superior
                RadialGradient(
                    colors: [
                        AetheryonTheme.ether.opacity(0.32 + sin(t * 0.7) * 0.04),
                        AetheryonTheme.ether.opacity(0.08),
                        .clear
                    ],
                    center: UnitPoint(x: 0.5, y: 0.22),
                    startRadius: 30,
                    endRadius: 560
                )

                // Calor sutil de braseiros laterais
                RadialGradient(
                    colors: [Color(red: 0.85, green: 0.45, blue: 0.14).opacity(0.14 + sin(t * 2.1) * 0.025), .clear],
                    center: UnitPoint(x: 0.14, y: 0.82),
                    startRadius: 10,
                    endRadius: 340
                )
                RadialGradient(
                    colors: [Color(red: 0.85, green: 0.45, blue: 0.14).opacity(0.12 + cos(t * 1.9) * 0.025), .clear],
                    center: UnitPoint(x: 0.86, y: 0.82),
                    startRadius: 10,
                    endRadius: 340
                )

                // Silhueta arquitetônica distante + partículas etéreas discretas
                Canvas { context, size in
                    // Silhueta sutil de muralhas e torres ao fundo
                    var skyline = Path()
                    let baseY = size.height
                    skyline.move(to: CGPoint(x: 0, y: baseY))
                    skyline.addLine(to: CGPoint(x: 0, y: baseY * 0.76))
                    skyline.addLine(to: CGPoint(x: size.width * 0.12, y: baseY * 0.70))
                    skyline.addLine(to: CGPoint(x: size.width * 0.16, y: baseY * 0.58))
                    skyline.addLine(to: CGPoint(x: size.width * 0.22, y: baseY * 0.58))
                    skyline.addLine(to: CGPoint(x: size.width * 0.24, y: baseY * 0.72))
                    skyline.addLine(to: CGPoint(x: size.width * 0.74, y: baseY * 0.74))
                    skyline.addLine(to: CGPoint(x: size.width * 0.78, y: baseY * 0.55))
                    skyline.addLine(to: CGPoint(x: size.width * 0.84, y: baseY * 0.55))
                    skyline.addLine(to: CGPoint(x: size.width * 0.88, y: baseY * 0.68))
                    skyline.addLine(to: CGPoint(x: size.width, y: baseY * 0.72))
                    skyline.addLine(to: CGPoint(x: size.width, y: baseY))
                    skyline.closeSubpath()
                    context.fill(skyline, with: .color(Color(red: 0.03, green: 0.05, blue: 0.07).opacity(0.75)))

                    // Motas sutis de Éter subindo suavemente
                    for i in 0..<28 {
                        let seed = Double(i) * 1.61803
                        let xNorm = (seed.truncatingRemainder(dividingBy: 1.0))
                        let speed = 0.018 + Double(i % 5) * 0.004
                        let yNorm = 1.0 - ((t * speed + seed * 3.1).truncatingRemainder(dividingBy: 1.0))
                        let drift = sin(t * 0.8 + seed * 5.0) * 18.0
                        let px = xNorm * size.width + drift
                        let py = yNorm * size.height
                        let rad = 1.4 + Double(i % 3) * 0.9
                        let alpha = sin(yNorm * .pi) * 0.48
                        let color = i.isMultiple(of: 4)
                            ? AetheryonTheme.goldAccent.opacity(alpha)
                            : AetheryonTheme.etherGlow.opacity(alpha)
                        context.fill(
                            Path(ellipseIn: CGRect(x: px - rad, y: py - rad, width: rad * 2, height: rad * 2)),
                            with: .color(color)
                        )
                    }
                }

                // Vinheta cinematográfica periférica
                RadialGradient(
                    colors: [.clear, Color.black.opacity(0.55)],
                    center: .center,
                    startRadius: 260,
                    endRadius: 820
                )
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
