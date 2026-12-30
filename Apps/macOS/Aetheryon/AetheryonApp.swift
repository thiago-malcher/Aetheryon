import SwiftUI
import AppKit

@main
struct AetheryonApp: App {
    @StateObject private var appState = AetheryonAppState()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("Aetheryon — Crônicas dos Reinos Perdidos") {
            ZStack {
                switch appState.screen {
                case .mainMenu:
                    if appState.loadingProgress == nil {
                        MainMenuView(appState: appState)
                            .transition(.opacity)
                    }
                case .localGameplay:
                    GamePlayView(appState: appState)
                        .transition(.opacity)
                }

                if let progress = appState.loadingProgress {
                    JourneyLoadingOverlay(progress: progress, message: appState.loadingMessage)
                        .zIndex(10)
                        .transition(.opacity)
                }

                if appState.activeModal == .settings || appState.activeModal == .about {
                    Color.black.opacity(0.64)
                        .ignoresSafeArea()
                        .onTapGesture {
                            appState.activeModal = .none
                        }

                    switch appState.activeModal {
                    case .settings:
                        SettingsView(appState: appState) {
                            appState.activeModal = .none
                        }
                    case .about:
                        AboutView(gpuInfo: appState.gpuInfo) {
                            appState.activeModal = .none
                        }
                    default:
                        EmptyView()
                    }
                }
            }
            .frame(minWidth: 1024, minHeight: 660)
            .preferredColorScheme(.dark)
            .onAppear {
                NSApp.activate(ignoringOtherApps: true)
                if let menuSnapPath = appState.verifyMenuSnapshotPath {
                    captureMainMenuSnapshot(to: menuSnapPath)
                }
            }
        }
        .defaultSize(width: 1920, height: 1080)
    }

    /// Captura real da janela do Menu Principal para verificação visual (quando invocado com `--verify-menu <path>`).
    @MainActor
    private func captureMainMenuSnapshot(to path: String) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            guard let window = NSApp.windows.first,
                  let contentView = window.contentView else {
                print("MENU_VERIFY_FAILED: no window")
                NSApp.terminate(nil)
                return
            }
            let bounds = contentView.bounds
            guard let rep = contentView.bitmapImageRepForCachingDisplay(in: bounds) else {
                print("MENU_VERIFY_FAILED: bitmap rep")
                NSApp.terminate(nil)
                return
            }
            contentView.cacheDisplay(in: bounds, to: rep)
            if let png = rep.representation(using: .png, properties: [:]) {
                do {
                    try png.write(to: URL(fileURLWithPath: path))
                    print("MENU_VERIFY_OK: path=\(path) size=\(Int(bounds.width))x\(Int(bounds.height)) bytes=\(png.count)")
                } catch {
                    print("MENU_VERIFY_WRITE_ERR: \(error)")
                }
            }
            fflush(stdout)
            NSApp.terminate(nil)
        }
    }
}

/// Tela estática, sem o TimelineView animado do menu durante a preparação da cena.
@MainActor
private struct JourneyLoadingOverlay: View {
    let progress: Double
    let message: String
    private static let artwork = AetheryonTheme.loadMenuBackgroundArt()
    var body: some View {
        ZStack {
            Color(red: 0.025, green: 0.045, blue: 0.06).ignoresSafeArea()
            if let artwork = Self.artwork {
                GeometryReader { geo in
                    Image(nsImage: artwork).resizable().scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height).clipped()
                }.ignoresSafeArea()
                Color.black.opacity(0.68).ignoresSafeArea()
            }
            VStack(spacing: 16) {
                Spacer()
                Text("Pátio de Valdren")
                    .font(AetheryonTheme.titleFont(size: 30))
                    .foregroundStyle(AetheryonTheme.ivory)
                ProgressView(value: progress, total: 1)
                    .tint(AetheryonTheme.etherGlow)
                    .frame(width: 340)
                Text(message)
                    .font(AetheryonTheme.bodyFont(size: 14))
                    .foregroundStyle(AetheryonTheme.silver)
                Spacer().frame(height: 64)
            }.padding(30)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
         .contentShape(Rectangle())
         .onTapGesture {}
    }
}
