import SwiftUI
import AppKit
import AetheryonRenderer

struct GamePlayView: View {
    @ObservedObject var appState: AetheryonAppState
    @StateObject private var commandBridge = ViewportCommandBridge()

    var body: some View {
        ZStack {
            // Viewport 3D Isométrico Nativo (RealityKit + Metal)
            IsometricViewportView(
                zone: appState.valdrenZone,
                settings: appState.rendererSettings,
                commandBridge: commandBridge,
                verifySnapshotPath: appState.verifySnapshotPath,
                onPauseRequested: {
                    appState.togglePause()
                },
                onToggleFPSRequested: {
                    appState.toggleFPSOverlay()
                },
                onTelemetryUpdate: { telemetry in
                    appState.telemetry = telemetry
                },
                onVerificationCompleted: { telemetry, saved in
                    print(String(
                        format: "APP_VERIFY_RESULT: fps=%.1f frame_ms=%.2f pos=(%.2f,%.2f) zoom=%.1f yaw=%.1f gpu=%@ snapshot_saved=%@",
                        telemetry.fps,
                        telemetry.frameTimeMs,
                        telemetry.playerPosition.x,
                        telemetry.playerPosition.z,
                        telemetry.cameraZoom,
                        telemetry.cameraYawDegrees,
                        telemetry.gpuInfo.deviceName,
                        saved ? "true" : "false"
                    ))
                    fflush(stdout)
                    NSApp.terminate(nil)
                }
            )
            .ignoresSafeArea()

            // HUD Superior e Inferior
            VStack {
                HStack(alignment: .top) {
                    // Identificação da Zona + Aviso de Protótipo Provisório
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Image(systemName: "shield.lefthalf.filled")
                                .foregroundColor(AetheryonTheme.etherGlow)
                            Text(appState.valdrenZone.displayName)
                                .font(AetheryonTheme.titleFont(size: 17))
                                .foregroundColor(AetheryonTheme.ivory)
                        }
                        Text(appState.valdrenZone.realmName)
                            .font(AetheryonTheme.bodyFont(size: 11.5))
                            .foregroundColor(AetheryonTheme.silver)

                        Text("PROTOTIPAGEM 3D • GEOMETRIAS PROVISÓRIAS (v0.1.0)")
                            .font(AetheryonTheme.monoFont(size: 10))
                            .foregroundColor(AetheryonTheme.goldAccent)
                            .padding(.top, 2)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(hudPanelBackground)

                    Spacer()

                    // Painel Opcional de Diagnóstico FPS / GPU
                    if appState.rendererSettings.showFPSOverlay {
                        VStack(alignment: .trailing, spacing: 3) {
                            HStack(spacing: 8) {
                                Text(String(format: "%.0f FPS", appState.telemetry.fps))
                                    .font(AetheryonTheme.monoFont(size: 14))
                                    .foregroundColor(AetheryonTheme.etherGlow)
                                Text(String(format: "(%.1f ms)", appState.telemetry.frameTimeMs))
                                    .font(AetheryonTheme.monoFont(size: 11))
                                    .foregroundColor(AetheryonTheme.silver)
                            }
                            Text(String(format: "Pos: X %.2f  Z %.2f  •  Zoom: %.1fm  •  Ângulo: %.0f°",
                                        appState.telemetry.playerPosition.x,
                                        appState.telemetry.playerPosition.z,
                                        appState.telemetry.cameraZoom,
                                        appState.telemetry.cameraYawDegrees))
                                .font(AetheryonTheme.monoFont(size: 10.5))
                                .foregroundColor(AetheryonTheme.ivory.opacity(0.88))
                            Text("GPU: \(appState.telemetry.gpuInfo.deviceName)")
                                .font(AetheryonTheme.monoFont(size: 10))
                                .foregroundColor(AetheryonTheme.silver.opacity(0.78))
                                .lineLimit(1)
                            Text("Colisores: \(appState.telemetry.colliderCount) • Módulos 3D: \(appState.telemetry.propCount)")
                                .font(AetheryonTheme.monoFont(size: 10))
                                .foregroundColor(AetheryonTheme.silver.opacity(0.72))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(hudPanelBackground)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)

                Spacer()

                // Barra inferior: dica de controles + ações rápidas de câmera e menu
                HStack(alignment: .bottom) {
                    Text("WASD / Setas: Mover (8 dir)  •  Scroll / + / -: Zoom  •  Q / E: Girar câmera  •  R: Resetar  •  F3: FPS  •  Esc: Menu")
                        .font(AetheryonTheme.bodyFont(size: 11.5))
                        .foregroundColor(AetheryonTheme.ivory.opacity(0.85))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(hudPanelBackground)

                    Spacer()

                    HStack(spacing: 8) {
                        compactButton(icon: "plus.magnifyingglass", help: "Aproximar zoom (+)") {
                            commandBridge.onZoomIn?()
                            commandBridge.onFocusViewport?()
                        }
                        compactButton(icon: "minus.magnifyingglass", help: "Afastar zoom (-)") {
                            commandBridge.onZoomOut?()
                            commandBridge.onFocusViewport?()
                        }
                        compactButton(icon: "arrow.counterclockwise", help: "Restaurar câmera isométrica (R)") {
                            commandBridge.onResetCamera?()
                            commandBridge.onFocusViewport?()
                        }
                        compactButton(icon: "line.3.horizontal", help: "Menu de pausa (Esc)") {
                            appState.togglePause()
                        }
                    }
                    .padding(6)
                    .background(hudPanelBackground)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }

            // Menu de Pausa (Esc)
            if appState.isPaused && appState.activeModal == .none {
                Color.black.opacity(0.55)
                    .ignoresSafeArea()

                VStack(spacing: 12) {
                    Text("Pausa — Pátio de Valdren")
                        .font(AetheryonTheme.titleFont(size: 22))
                        .foregroundColor(AetheryonTheme.ivory)
                        .padding(.bottom, 6)

                    Button("Continuar exploração") {
                        appState.isPaused = false
                        commandBridge.onFocusViewport?()
                    }
                    .buttonStyle(AetheryonMenuButtonStyle(isPrimary: true))

                    Button("Configurações") {
                        appState.activeModal = .settings
                    }
                    .buttonStyle(AetheryonMenuButtonStyle())

                    Button("Voltar ao Menu Inicial") {
                        appState.returnToMainMenu()
                    }
                    .buttonStyle(AetheryonMenuButtonStyle())

                    Button("Sair do Aetheryon") {
                        NSApp.terminate(nil)
                    }
                    .buttonStyle(AetheryonMenuButtonStyle())
                }
                .frame(width: 310)
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AetheryonTheme.graphite)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(AetheryonTheme.ether.opacity(0.6), lineWidth: 1.2)
                        )
                )
                .shadow(color: .black.opacity(0.6), radius: 26, y: 10)
            }
        }
    }

    private var hudPanelBackground: some View {
        RoundedRectangle(cornerRadius: 9, style: .continuous)
            .fill(AetheryonTheme.graphite.opacity(0.80))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(AetheryonTheme.silver.opacity(0.24), lineWidth: 1)
            )
    }

    private func compactButton(icon: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AetheryonTheme.ivory)
                .frame(width: 30, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(AetheryonTheme.graphiteElevated.opacity(0.9))
                )
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
