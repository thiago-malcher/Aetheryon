import SwiftUI
import AetheryonWorld
import AetheryonRenderer

enum AppScreen: Equatable {
    case mainMenu
    case localGameplay
}

enum ActiveModal: Equatable {
    case none
    case settings
    case about
}

@MainActor
final class AetheryonAppState: ObservableObject {
    @Published var screen: AppScreen = .mainMenu
    @Published var activeModal: ActiveModal = .none
    @Published var isPaused: Bool = false
    @Published var rendererSettings: RendererSettings = RendererSettings()
    @Published var telemetry: SceneTelemetry = .initial()

    let valdrenZone: WorldZoneDefinition = ValdrenCourtyardBuilder.build()
    let gpuInfo: MetalGPUInfo = MetalGPUInfo.detect()
    let verifySnapshotPath: String?

    init(arguments: [String] = CommandLine.arguments) {
        if let idx = arguments.firstIndex(of: "--verify-scene"), idx + 1 < arguments.count {
            self.verifySnapshotPath = arguments[idx + 1]
            self.screen = .localGameplay
        } else {
            self.verifySnapshotPath = nil
        }
    }

    func startLocalPlay() {
        activeModal = .none
        isPaused = false
        screen = .localGameplay
    }

    func returnToMainMenu() {
        activeModal = .none
        isPaused = false
        screen = .mainMenu
    }

    func togglePause() {
        if activeModal != .none {
            activeModal = .none
        } else {
            isPaused.toggle()
        }
    }

    func toggleFPSOverlay() {
        rendererSettings.showFPSOverlay.toggle()
    }
}
