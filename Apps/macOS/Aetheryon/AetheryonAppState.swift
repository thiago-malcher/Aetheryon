import SwiftUI
import AppKit
import AetheryonCore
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
    case inventoryPreview
}

@MainActor
final class AetheryonAppState: ObservableObject {
    private static let settingsStorageKey = "com.thiagomalcher.aetheryon.rendererSettings.v2"

    @Published var screen: AppScreen = .mainMenu
    @Published var activeModal: ActiveModal = .none
    @Published var isPaused: Bool = false
    @Published var rendererSettings: RendererSettings {
        didSet {
            persistSettings()
            if oldValue.displayMode != rendererSettings.displayMode {
                applyWindowDisplayMode(rendererSettings.displayMode)
            }
        }
    }
    @Published var telemetry: SceneTelemetry = .initial()
    @Published var activeJourney: LocalJourneySave = LocalJourneySave()
    @Published private(set) var hasValidSave: Bool = false
    @Published var statusToastMessage: String? = nil
    @Published private(set) var loadingProgress: Double? = nil
    @Published private(set) var loadingMessage = "Preparando Valdren..."
    private var entryStartedAt: TimeInterval?
    private var sceneStartedAt: TimeInterval?

    let valdrenZone: WorldZoneDefinition = ValdrenCourtyardBuilder.build()
    let gpuInfo: MetalGPUInfo = MetalGPUInfo.detect()
    let verifyMode: AutomatedVerifyMode?
    let verifyMenuSnapshotPath: String?

    private let saveFileURL: URL

    init(arguments: [String] = CommandLine.arguments) {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let folder = appSupport.appendingPathComponent("Aetheryon", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        self.saveFileURL = folder.appendingPathComponent("journey_save.json")

        // Carrega preferências gráficas salvas localmente
        if let data = UserDefaults.standard.data(forKey: Self.settingsStorageKey),
           let decoded = try? JSONDecoder().decode(RendererSettings.self, from: data) {
            self.rendererSettings = decoded
        } else {
            self.rendererSettings = RendererSettings()
        }

        // Carrega salvamento local válido se existir
        if let saved = Self.loadSave(from: self.saveFileURL) {
            self.activeJourney = saved
            self.hasValidSave = true
        }

        // Suporte a captura automatizada de validação visual/desempenho
        if let idx = arguments.firstIndex(of: "--verify-scene"), idx + 1 < arguments.count {
            self.verifyMode = .fullScene1080p(outputPath: arguments[idx + 1])
            self.verifyMenuSnapshotPath = nil
            self.screen = .localGameplay
        } else if let idx = arguments.firstIndex(of: "--verify-guardian"), idx + 1 < arguments.count {
            self.verifyMode = .guardianCloseUp(outputPath: arguments[idx + 1])
            self.verifyMenuSnapshotPath = nil
            self.screen = .localGameplay
        } else if let idx = arguments.firstIndex(of: "--verify-suite"), idx + 1 < arguments.count {
            self.verifyMode = .fullComparativeSuite(outputDir: arguments[idx + 1])
            self.verifyMenuSnapshotPath = nil
            self.screen = .localGameplay
        } else if let idx = arguments.firstIndex(of: "--verify-menu"), idx + 1 < arguments.count {
            self.verifyMenuSnapshotPath = arguments[idx + 1]
            self.verifyMode = nil
            self.screen = .mainMenu
        } else {
            self.verifyMode = nil
            self.verifyMenuSnapshotPath = nil
        }
    }

    func startNewLocalGame() {
        guard loadingProgress == nil else { return }
        activeJourney = LocalJourneySave(
            zoneId: valdrenZone.id,
            position: valdrenZone.spawnPoint,
            facingRadians: 0,
            timeOfDay: rendererSettings.timeOfDay
        )
        activeModal = .none
        isPaused = false
        beginJourneyLoading()
    }

    func continueSavedJourney() {
        guard loadingProgress == nil else { return }
        guard hasValidSave, let saved = Self.loadSave(from: saveFileURL) else {
            startNewLocalGame()
            return
        }
        activeJourney = saved
        rendererSettings.timeOfDay = saved.timeOfDay
        activeModal = .none
        isPaused = false
        beginJourneyLoading()
    }

    private func beginJourneyLoading() {
        guard loadingProgress == nil else { return }
        entryStartedAt = ProcessInfo.processInfo.systemUptime
        loadingMessage = "Preparando Valdren..."
        loadingProgress = 0
        Task { @MainActor [weak self] in
            guard let self else { return }
            // Permite ao SwiftUI exibir a tela de carregamento antes de preparar recursos.
            try? await Task.sleep(nanoseconds: 100_000_000)
            await AetheryonAssetManager.shared.prepareJourney(
                zone: self.valdrenZone, position: self.activeJourney.position, settings: self.rendererSettings
            ) { done, total in
                self.loadingMessage = "Carregando recursos: \(done)/\(total)"
                self.loadingProgress = total > 0 ? 0.9 * Double(done) / Double(total) : 0.9
            }
            self.loadingMessage = "Montando o mundo..."
            self.loadingProgress = 0.9
            let sceneStart = ProcessInfo.processInfo.systemUptime
            self.sceneStartedAt = sceneStart
            if let entry = self.entryStartedAt {
                print("AETH_ENTRY_PRELOAD_MS: \(Int((sceneStart - entry)*1000))")
            }
            // Mantém a cobertura até o viewport emitir telemetria real.
            try? await Task.sleep(nanoseconds: 40_000_000)
            self.screen = .localGameplay
        }
    }

    func receiveGameplayTelemetry(_ value: SceneTelemetry) {
        telemetry = value
        guard loadingProgress != nil, screen == .localGameplay else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if let start = entryStartedAt, let sceneStart = sceneStartedAt {
            print("AETH_ENTRY_READY: total_ms=\(Int((now-start)*1000)) scene_ms=\(Int((now-sceneStart)*1000)) fps=\(value.fps)")
            fflush(stdout)
        }
        entryStartedAt = nil
        sceneStartedAt = nil
        withAnimation(.easeOut(duration: 0.25)) { loadingProgress = nil }
    }

    func saveCurrentJourney(position: Vec2, facingRadians: Double) {
        activeJourney.position = position
        activeJourney.facingRadians = facingRadians
        activeJourney.timeOfDay = rendererSettings.timeOfDay
        activeJourney.savedAt = Date()
        if let data = try? JSONEncoder().encode(activeJourney) {
            try? data.write(to: saveFileURL, options: .atomic)
            hasValidSave = true
            showToast("Jornada salva em Pátio de Valdren.")
        }
    }

    func returnToMainMenu(savePosition: (Vec2, Double)? = nil) {
        if let pos = savePosition {
            saveCurrentJourney(position: pos.0, facingRadians: pos.1)
        }
        activeModal = .none
        isPaused = false
        withAnimation(.easeInOut(duration: 0.30)) {
            screen = .mainMenu
        }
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

    func toggleInventoryPreview() {
        if activeModal == .inventoryPreview {
            activeModal = .none
        } else {
            isPaused = false
            activeModal = .inventoryPreview
        }
    }

    func showToast(_ message: String) {
        statusToastMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in
            if self?.statusToastMessage == message {
                self?.statusToastMessage = nil
            }
        }
    }

    private func persistSettings() {
        if let data = try? JSONEncoder().encode(rendererSettings) {
            UserDefaults.standard.set(data, forKey: Self.settingsStorageKey)
        }
    }

    private func applyWindowDisplayMode(_ mode: DisplayModeOption) {
        guard let window = NSApp.windows.first else { return }
        let isFullscreen = window.styleMask.contains(.fullScreen)
        if mode == .fullscreen && !isFullscreen {
            window.toggleFullScreen(nil)
        } else if mode == .windowed && isFullscreen {
            window.toggleFullScreen(nil)
        }
    }

    private static func loadSave(from url: URL) -> LocalJourneySave? {
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(LocalJourneySave.self, from: data) else {
            return nil
        }
        return decoded
    }
}
