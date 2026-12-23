import SwiftUI
import AppKit

@main
struct AetheryonApp: App {
    @StateObject private var appState = AetheryonAppState()

    init() {
        // Garante ativação correta da janela ao iniciar pelo Terminal ou Finder
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("Aetheryon — Crônicas dos Reinos Perdidos") {
            ZStack {
                switch appState.screen {
                case .mainMenu:
                    MainMenuView(appState: appState)
                case .localGameplay:
                    GamePlayView(appState: appState)
                }

                if appState.activeModal != .none {
                    Color.black.opacity(0.62)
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
                        AboutView {
                            appState.activeModal = .none
                        }
                    case .none:
                        EmptyView()
                    }
                }
            }
            .frame(minWidth: 1024, minHeight: 660)
            .preferredColorScheme(.dark)
            .onAppear {
                NSApp.activate(ignoringOtherApps: true)
            }
        }
        .defaultSize(width: 1280, height: 780)
    }
}
