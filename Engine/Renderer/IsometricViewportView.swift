import AppKit
import Combine
import QuartzCore
import RealityKit
import SwiftUI
import AetheryonCore
import AetheryonWorld
import AetheryonAnimation

/// Ponte de comandos da UI SwiftUI para o viewport 3D (incluindo todas as demonstrações de animação do Guardião).
public final class ViewportCommandBridge: ObservableObject {
    @MainActor public var onZoomIn: (() -> Void)?
    @MainActor public var onZoomOut: (() -> Void)?
    @MainActor public var onResetCamera: (() -> Void)?
    @MainActor public var onFocusViewport: (() -> Void)?
    @MainActor public var onTriggerAnimation: ((CharacterAnimationState) -> Void)?
    @MainActor public var onRequestSaveSnapshot: (() -> (Vec2, Double))?

    public init() {}
}

/// Modo de verificação automatizada para capturas reais comparativas e benchmarks em hardware.
public enum AutomatedVerifyMode: Equatable {
    case fullScene1080p(outputPath: String)
    case guardianCloseUp(outputPath: String)
    case fullComparativeSuite(outputDir: String)
}

/// ARView macOS com LOD0/LOD1, Frustum + Distance Culling, vento ambiental, ciclo dia/noite,
/// oclusão seletiva com OpacityComponent e todas as 12 animações do Guardião.
@MainActor
public final class AetheryonARView: ARView {
    public var onPauseRequested: (() -> Void)?
    public var onToggleFPSRequested: (() -> Void)?
    public var onToggleInventoryRequested: (() -> Void)?
    public var onTelemetryUpdate: ((SceneTelemetry) -> Void)?

    public var settings: RendererSettings = RendererSettings() {
        didSet { applySettingsChange(from: oldValue) }
    }

    private let zone: WorldZoneDefinition
    private let collisionWorld: CollisionWorld
    private let simulator = CharacterMovementSimulator(acceleration: 12.0, braking: 18.0)
    private var training = BridgeTraining()
    private var animationController = CharacterAnimationController()
    private let assetManager = AetheryonAssetManager.shared

    private var builtScene: ValdrenBuiltScene!
    private var characterState: CharacterState
    private var cameraState: IsometricCameraState
    private let gpuInfo = MetalGPUInfo.detect()

    private var pressedKeyCodes: Set<UInt16> = []
    private var shiftHeld: Bool = false
    private var jumpQueued = false
    private var requestedZoom: Double?
    private var shotElevation: Float = 0
    private let wideCull = !CommandLine.arguments.contains("--legacy-culling")
    private var closeCamera = false
    private var updateSubscription: Cancellable?
    private var lastUpdateTimestamp: CFTimeInterval = 0
    private var lastProcessedFrameTime: CFTimeInterval = 0
    private var fpsWindowStart: CFTimeInterval = 0
    private var fpsWindowFrames: Int = 0
    private var currentFPS: Double = 0
    private var currentFrameTimeMs: Double = 0
    private var elapsedTime: Float = 0
    private var dayNightPhase: Float = 0.45
    private var occludedStates: [Bool] = []
    private var visiblePropsCount: Int = 0
    private var towardBridge = true
    private var updateSeconds = 0.0
    private var updateCount = 0
    // 032C • ensaio diferencial restrito à rota automática.
    private var probeExclusions = Set<String>()
    private var frozenPose = false
    private func configureProbe() {
        guard let mode = ProcessInfo.processInfo.environment["AETH_PROBE"] else { return }
        var prefixes: [String] = []
        switch mode {
        case "hero": builtScene.guardianRig.root.isEnabled = false
        case "pose":
            frozenPose = true
            builtScene.guardianRig.root.stopAllAnimations(recursive: true)
        case "foliage":
            prefixes = ["oak_", "pine_", "bush_", "fern_", "flowers_", "grass_", "ivy_", "garden_", "watch_", "bank032b"]
        case "buildings":
            prefixes = ["valdren_tavern", "valdren_house", "valdren_smithy", "market_stall", "nw_castle"]
        case "lights":
            for item in builtScene.animatedLights { item.light.isEnabled = false }
        case "water": builtScene.riverWaterEntity?.isEnabled = false
        case "materials":
            let flat = SimpleMaterial(color: .gray, isMetallic: false)
            func simplify(_ entity: Entity) {
                if var model = entity.components[ModelComponent.self] {
                    model.materials = model.materials.map { _ in flat }
                    entity.components.set(model)
                }
                for child in entity.children { simplify(child) }
            }
            for prop in builtScene.managedProps { simplify(prop.lod0Entity) }
        default: break
        }
        for prop in builtScene.managedProps where prefixes.contains(where: prop.container.name.hasPrefix) {
            probeExclusions.insert(prop.container.name)
        }
        print("PROBE", mode, "excluded", probeExclusions.count)
    }

    private var syntheticVerificationActive: Bool = false
    public var isComparativeSuiteActive: Bool = false

    public init(
        frame frameRect: NSRect,
        zone: WorldZoneDefinition,
        initialPosition: Vec2,
        initialFacing: Double,
        settings: RendererSettings
    ) {
        self.zone = zone
        self.collisionWorld = zone.collisionWorld
        self.settings = settings
        self.characterState = CharacterState(position: initialPosition, facingRadians: initialFacing, moveSpeed: 1.75, runSpeedMultiplier: 2.05)
        self.cameraState = IsometricCameraState(targetPosition: initialPosition, zoomDistance: 16.0, minZoomDistance: 4.0, maxZoomDistance: 38.0)
        super.init(frame: frameRect)
        setupScene()
    }

    @MainActor @preconcurrency required dynamic init(frame frameRect: NSRect) {
        let defaultZone = ValdrenCourtyardBuilder.build()
        self.zone = defaultZone
        self.collisionWorld = defaultZone.collisionWorld
        self.characterState = CharacterState(position: defaultZone.spawnPoint, moveSpeed: 1.75, runSpeedMultiplier: 2.05)
        self.cameraState = IsometricCameraState(targetPosition: defaultZone.spawnPoint, zoomDistance: 16.0, minZoomDistance: 4.0, maxZoomDistance: 38.0)
        super.init(frame: frameRect)
        setupScene()
    }

    @MainActor @preconcurrency required dynamic init?(coder decoder: NSCoder) {
        fatalError("init(coder:) não utilizado")
    }

    public override var acceptsFirstResponder: Bool { true }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
        applyRenderScale()
    }

    public override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        triggerAnimation(.attackDemo)
    }

    public override func rightMouseDragged(with event: NSEvent) {
        cameraState.rotateYaw(byRadians: -Double(event.deltaX) * 0.006)
        cameraState.tilt(byRadians: Double(event.deltaY) * 0.006)
    }

    public override func resignFirstResponder() -> Bool {
        pressedKeyCodes.removeAll()
        shiftHeld = false
        jumpQueued = false
        return super.resignFirstResponder()
    }

    public override func flagsChanged(with event: NSEvent) {
        shiftHeld = event.modifierFlags.contains(.shift)
        super.flagsChanged(with: event)
    }

    public override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 53: pressedKeyCodes.removeAll(); jumpQueued = false; onPauseRequested?(); return         // Esc
        case 5: // G alterna entre escudo longo e broquel
            guard !event.isARepeat, !isComparativeSuiteActive, !syntheticVerificationActive else { return }
            Task { await builtScene.guardianRig.switchShield(using: assetManager) }
            return
        case 99: onToggleFPSRequested?(); return                                  // F3
        case 34: onToggleInventoryRequested?(); return                            // I
        case 15: resetCamera(); return                                            // R
        case 24, 69: zoomIn(); return                                             // +
        case 27, 78: zoomOut(); return                                            // -
        case 49: if !event.isARepeat { triggerAnimation(.jump) }; return          // Espaço -> Salto
        case 38: if !event.isARepeat { triggerAnimation(.attackDemo) }; return    // J -> Ataque
        case 8: if !event.isARepeat { toggleCameraMode() }; return               // C -> câmera
        case 11: if !event.isARepeat { triggerAnimation(.blockDemo) }; return                             // B -> Defesa
        case 9: if !event.isARepeat { triggerAnimation(.dodgeDemo) }; return                             // V -> Esquiva
        case 3: if !event.isARepeat { triggerAnimation(.interact) }; return                              // F -> Interação
        case 4: if !event.isARepeat { triggerAnimation(.hitReact) }; return                              // H -> Dano
        case 7: if !event.isARepeat { triggerAnimation(.equipWeaponDemo) }; return                       // X -> Equipar/Guardar Arma
        case 40:                                                                  // K -> Morte / Levantar (Demo)
            if animationController.currentState == .deathDemo {
                triggerAnimation(.standUpDemo)
            } else {
                triggerAnimation(.deathDemo)
            }
            return
        default:
            pressedKeyCodes.insert(event.keyCode)
        }
    }

    public override func keyUp(with event: NSEvent) {
        pressedKeyCodes.remove(event.keyCode)
    }

    public override func scrollWheel(with event: NSEvent) {
        let delta = -Double(event.scrollingDeltaY) * (event.hasPreciseScrollingDeltas ? 0.08 : 0.9)
        requestZoom(delta: delta)
    }

    private func requestZoom(delta: Double) {
        requestedZoom = min(max((requestedZoom ?? cameraState.zoomDistance) + delta, cameraState.minZoomDistance), cameraState.maxZoomDistance)
    }
    public func zoomIn() { requestZoom(delta: -1.6) }
    public func zoomOut() { requestZoom(delta: 1.6) }
    public func resetCamera() {
        closeCamera = false
        cameraState.resetOrientation()
        requestedZoom = 16.0
    }
    private func toggleCameraMode() {
        closeCamera.toggle()
        requestedZoom = closeCamera ? 5.5 : 16.0
        if closeCamera {
            cameraState.pitchRadians = 18 * .pi / 180
            cameraState.yawRadians = characterState.facingRadians + .pi
            cameraState.rotateYaw(byRadians: 0)
        } else {
            cameraState.pitchRadians = IsometricCameraState.defaultPitchRadians
        }
    }
    public func focusKeyboard() { window?.makeFirstResponder(self) }
    public func triggerAnimation(_ state: CharacterAnimationState) {
        guard characterState.isGrounded, animationController.currentState != .jump else { return }
        if state == .jump {
            guard !animationController.currentState.isOneShot, animationController.currentState != .deathDemo else { return }
            jumpQueued = true
            return
        }
        if state == .attackDemo && animationController.currentState.isOneShot { return }
        animationController.trigger(state)
    }
    public func currentCharacterSnapshot() -> (Vec2, Double) { (characterState.position, characterState.facingRadians) }

    /// Verificação automatizada em hardware real (1920x1080, close-up do Guardião ou suíte comparativa completa de 6 ângulos).
    public func runAutomatedVerification(mode: AutomatedVerifyMode, completion: @escaping @MainActor (SceneTelemetry, Bool) -> Void) {
        if case .fullComparativeSuite(let dirPath) = mode {
            runComparativeSuite(outputDir: dirPath, completion: completion)
            return
        }

        let outputPath: String
        switch mode {
        case .fullScene1080p(let path):
            outputPath = path
            characterState.position = .zero
            cameraState.targetPosition = .zero
            cameraState.yawRadians = .pi / 4
            settings.renderScale = .scale100
            configureProbe()
            syntheticVerificationActive = true
        case .guardianCloseUp(let path):
            outputPath = path
            syntheticVerificationActive = false
            characterState.position = Vec2(x: 0.0, z: 0.0)
            characterState.facingRadians = 0.55
            cameraState.targetPosition = Vec2(x: 0.0, z: 0.0)
            cameraState.zoomDistance = 5.4
            cameraState.pitchRadians = 20.0 * .pi / 180.0
            cameraState.yawRadians = 0.55
            syncCameraTransform()
        case .fullComparativeSuite:
            return
        }

        var steadyStartTime: CFTimeInterval = 0
        var steadyFrames = 0
        var warmupFrames = 0
        var sampleStart = 0.0
        var sampleFrames = 0

        let monitorSub = scene.subscribe(to: SceneEvents.Update.self) { _ in
            warmupFrames += 1
            if warmupFrames == 8 {
                steadyStartTime = CACurrentMediaTime()
                sampleStart = steadyStartTime
            } else if warmupFrames > 8 {
                steadyFrames += 1
                sampleFrames += 1
                let now = CACurrentMediaTime()
                if now - sampleStart >= 1 {
                    print("FPS_SAMPLE", Double(sampleFrames) / (now - sampleStart))
                    sampleFrames = 0
                    sampleStart = now
                }
            }
        }

        let waitDuration: Double = (mode == .guardianCloseUp(outputPath: outputPath)) ? 2.0 : 30.0
        DispatchQueue.main.asyncAfter(deadline: .now() + waitDuration) { [weak self] in
            monitorSub.cancel()
            guard let self else { return }
            self.syntheticVerificationActive = false
            let dt = steadyStartTime > 0 ? max(CACurrentMediaTime() - steadyStartTime, 0.001) : 1.0
            let measuredFps = Double(steadyFrames) / dt
            print("UPDATE_MS", self.updateSeconds * 1000 / Double(max(1,self.updateCount)))
            print("LOD1_ACTIVE", self.builtScene.managedProps.filter { $0.container.isEnabled && $0.usingLOD1 }.count, "SHADOW", self.builtScene.sunLight.components.has(DirectionalLightComponent.Shadow.self), "CULL", self.wideCull)
            let telemetry = self.buildTelemetry(fps: measuredFps, frameMs: measuredFps > 0 ? 1000.0 / measuredFps : 0)
            self.saveSnapshotPNG(to: outputPath) { saved in
                completion(telemetry, saved)
            }
        }
    }

    private func saveSnapshotPNG(to path: String, done: @escaping @MainActor (Bool) -> Void) {
        self.snapshot(saveToHDR: false) { image in
            var saved = false
            if let image,
               let tiff = image.tiffRepresentation,
               let rep = NSBitmapImageRep(data: tiff),
               let png = rep.representation(using: .png, properties: [:]) {
                do {
                    try png.write(to: URL(fileURLWithPath: path))
                    saved = true
                } catch {
                    saved = false
                }
            }
            Task { @MainActor in done(saved) }
        }
    }

    /// Executa a suíte comparativa completa exigida pela Fase 2C (6 capturas reais + medição de FPS estável em 1920x1080).
    private func runComparativeSuite(outputDir: String, completion: @escaping @MainActor (SceneTelemetry, Bool) -> Void) {
        var steadyStart: CFTimeInterval = 0
        var steadyFrames = 0
        var warmupFrames = 0
        let monitorSub = scene.subscribe(to: SceneEvents.Update.self) { _ in
            warmupFrames += 1
            if warmupFrames == 12 { steadyStart = CACurrentMediaTime() }
            else if warmupFrames > 12 { steadyFrames += 1 }
        }

        struct Shot {
            let file: String
            let heroPos: Vec2
            let heroFace: Double
            let camTarget: Vec2
            let zoom: Double
            let pitchDeg: Double
            let yawRad: Double
            let tod: TimeOfDayPreset
        }

        let shots: [Shot] = [
            Shot(file: "frente.png", heroPos: Vec2(x: 1.2, z: 0.6), heroFace: 0.36, camTarget: Vec2(x: 1.2, z: 0.6), zoom: 4, pitchDeg: 6, yawRad: 0.36, tod: .noon),
            Shot(file: "costas.png", heroPos: Vec2(x: 1.2, z: 0.6), heroFace: 0.36 + .pi, camTarget: Vec2(x: 1.2, z: 0.6), zoom: 4, pitchDeg: 6, yawRad: 0.36, tod: .noon),
            Shot(file: "rosto.png", heroPos: Vec2(x: 1.2, z: 0.6), heroFace: 0.36, camTarget: Vec2(x: 1.2, z: 0.6), zoom: 0.94, pitchDeg: 3, yawRad: 0.57, tod: .noon),
            Shot(file: "armadura.png", heroPos: Vec2(x: 1.2, z: 0.6), heroFace: 0.36, camTarget: Vec2(x: 1.2, z: 0.6), zoom: 2.35, pitchDeg: 9, yawRad: 0.14, tod: .noon),
            Shot(file: "pavio.png", heroPos: Vec2(x: 4, z: -2), heroFace: 1, camTarget: Vec2(x: 5.2, z: -4.25), zoom: 2.45, pitchDeg: 9, yawRad: 0.28, tod: .noon),
            Shot(file: "gota.png", heroPos: Vec2(x: 7, z: -1), heroFace: 1, camTarget: Vec2(x: 8.6, z: -2.85), zoom: 2.55, pitchDeg: 8, yawRad: 0.42, tod: .noon),
            Shot(file: "margem.png", heroPos: Vec2(x: 7, z: -1), heroFace: 1, camTarget: Vec2(x: 3.45, z: -3.92), zoom: 3.65, pitchDeg: 34, yawRad: -0.39, tod: .noon),
            Shot(file: "agua.png", heroPos: Vec2(x: 8, z: 0), heroFace: 1, camTarget: Vec2(x: 13, z: -4), zoom: 14, pitchDeg: 38, yawRad: 0.41, tod: .noon),
            // 1. Teste Controlado 2E: Guardião + Armadura Medieval Desgastada no RealityKit
            Shot(file: "guardian_rk_v0.2.3e.png", heroPos: Vec2(x: 1.2, z: 0.6), heroFace: 0.28, camTarget: Vec2(x: 1.2, z: 0.6), zoom: 4.5, pitchDeg: 13, yawRad: 0.58, tod: .noon),
            // 2. Gameplay distância normal (iluminação diurna contrastada + solo sem repetição)
            Shot(file: "gameplay_normal_v0.2.3e.png", heroPos: Vec2(x: 1.8, z: -0.6), heroFace: 0.85, camTarget: Vec2(x: 1.8, z: -0.6), zoom: 22.5, pitchDeg: 31, yawRad: .pi / 4.0, tod: .noon),
            // 3. Área-padrão 2E (Taverna telhas 3D + Árvore folhas sólidas + Rio natural + Solo macro)
            Shot(file: "valdren_plaza_v0.2.3e.png", heroPos: Vec2(x: 4.3, z: -3.4), heroFace: 0.6, camTarget: Vec2(x: 4.3, z: -3.4), zoom: 25.5, pitchDeg: 31, yawRad: .pi / 4.0, tod: .noon),
            // 4. Arquitetura Heroica 3D (telhas 3D individuais, venezianas, porta CC0)
            Shot(file: "valdren_architecture_v0.2.3e.png", heroPos: Vec2(x: 2.6, z: -2.2), heroFace: 0.45, camTarget: Vec2(x: 5.5, z: -5.5), zoom: 12.5, pitchDeg: 32, yawRad: 0.52, tod: .noon),
            // 5. Árvore Natural + Rio Natural em Camadas
            Shot(file: "valdren_vegetation_v0.2.3e.png", heroPos: Vec2(x: 5.8, z: -1.4), heroFace: 1.05, camTarget: Vec2(x: 10.6, z: -4.4), zoom: 19.5, pitchDeg: 24, yawRad: 0.48, tod: .noon),
            // 6. Cena Noturna com Alta Legibilidade (luar frontal + lanterna do herói + HDRI equilibrado)
            Shot(file: "valdren_night_v0.2.3e.png", heroPos: Vec2(x: 2.5, z: -2.0), heroFace: 0.72, camTarget: Vec2(x: 2.5, z: -2.0), zoom: 23.0, pitchDeg: 30, yawRad: .pi / 4.0, tod: .etherNight),
            Shot(file: "treino032.png", heroPos: Vec2(x: 4.6, z: -1.15), heroFace: .pi * 0.75,
                 camTarget: Vec2(x: 5.1, z: -1.65), zoom: 7.8, pitchDeg: 24, yawRad: 0.6, tod: .noon),
            Shot(file: "broquel.png", heroPos: Vec2(x: 1.2, z: 0.6), heroFace: 0.36, camTarget: Vec2(x: 1.2, z: 0.6), zoom: 4.0, pitchDeg: 9, yawRad: 0.14, tod: .noon),
        ]

        var shieldAttempted = false
        var allSaved = true
        func runShot(_ index: Int) {
            if index >= shots.count {
                self.shotElevation = 0
                self.isComparativeSuiteActive = false
                monitorSub.cancel()
                let dt = steadyStart > 0 ? max(CACurrentMediaTime() - steadyStart, 0.001) : 1.0
                let measuredFps = Double(steadyFrames) / dt
                let telemetry = self.buildTelemetry(fps: measuredFps, frameMs: measuredFps > 0 ? 1000.0 / measuredFps : 0)
                completion(telemetry, allSaved)
                return
            }
            let s = shots[index]
            if s.file == "broquel.png" && !shieldAttempted {
                shieldAttempted = true
                Task { @MainActor in
                    let changed = await self.builtScene.guardianRig.switchShield(using: self.assetManager)
                    allSaved = allSaved && changed
                    runShot(index)
                }
                return
            }
            self.shotElevation = ["rosto.png": 0.88, "armadura.png": 0.32, "pavio.png": 0.72, "gota.png": 2.05, "margem.png": -0.46][s.file] ?? 0
            self.characterState.position = s.heroPos
            self.characterState.facingRadians = s.heroFace
            self.cameraState.targetPosition = s.camTarget
            self.cameraState.zoomDistance = s.zoom
            self.cameraState.pitchRadians = s.pitchDeg * .pi / 180.0
            self.cameraState.yawRadians = s.yawRad
            if self.settings.timeOfDay != s.tod {
                self.settings.timeOfDay = s.tod
                ValdrenSceneBuilder.applyLightingPreset(s.tod, shadowQuality: self.settings.shadowQuality, to: self.builtScene, on: self)
                ValdrenSceneBuilder.applyHDRIEnvironment(for: s.tod, on: self, assetManager: self.assetManager)
            }
            self.syncCameraTransform()

            let trainingShot = s.file == "treino032.png"
            if trainingShot {
                self.triggerAnimation(.attackDemo)
            }
            let delay = trainingShot ? 0.46 : ((index == 0 || s.tod == .etherNight) ? 1.8 : 0.75)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self else { return }
                let outPath = (outputDir as NSString).appendingPathComponent(s.file)
                self.saveSnapshotPNG(to: outPath) { saved in
                    allSaved = allSaved && saved
                    if trainingShot { print("TRAINING_HITS", self.training.hits) }
                    print("SUITE_SHOT_OK: \(s.file) saved=\(saved)")
                    fflush(stdout)
                    runShot(index + 1)
                }
            }
        }

        // Aguarda 1.6s para o HDRI 2K carregar completamente antes da primeira captura
        self.isComparativeSuiteActive = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            runShot(0)
        }
    }

    // MARK: - Setup e Configurações Gráficas

    private func setupScene() {
        builtScene = ValdrenSceneBuilder.buildScene(zone: zone, settings: settings, assetManager: assetManager)
        ValdrenSceneBuilder.applyLightingPreset(settings.timeOfDay, shadowQuality: settings.shadowQuality, to: builtScene, on: self)
        ValdrenSceneBuilder.applyHDRIEnvironment(for: settings.timeOfDay, on: self, assetManager: assetManager)
        occludedStates = Array(repeating: false, count: builtScene.occludableItems.count)
        visiblePropsCount = builtScene.managedProps.count
        scene.addAnchor(builtScene.rootAnchor)
        syncCameraTransform()
        applyRenderScale()

        let now = CACurrentMediaTime()
        lastUpdateTimestamp = now
        lastProcessedFrameTime = now
        fpsWindowStart = now

        updateSubscription = scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            self?.handleFrameUpdate()
        }
    }

    private func applySettingsChange(from oldValue: RendererSettings) {
        guard builtScene != nil else { return }

        if oldValue.timeOfDay != settings.timeOfDay || oldValue.shadowQuality != settings.shadowQuality {
            ValdrenSceneBuilder.applyLightingPreset(settings.timeOfDay, shadowQuality: settings.shadowQuality, to: builtScene, on: self)
        }
        if oldValue.timeOfDay != settings.timeOfDay {
            ValdrenSceneBuilder.applyHDRIEnvironment(for: settings.timeOfDay, on: self, assetManager: assetManager)
        }

        if oldValue.particleQuality != settings.particleQuality {
            let mult = settings.particleQuality.rateMultiplier
            if #available(macOS 15.0, *) {
                for item in builtScene.particleEmitters {
                    if var emitter = item.entity.components[ParticleEmitterComponent.self] {
                        emitter.mainEmitter.birthRate = item.baseBirthRate * mult
                        item.entity.components.set(emitter)
                    }
                    item.entity.isEnabled = mult > 0.01
                }
            }
        }

        if oldValue.renderScale != settings.renderScale {
            applyRenderScale()
        }

        if !settings.enableObstacleOcclusion {
            for idx in builtScene.occludableItems.indices where occludedStates[idx] {
                occludedStates[idx] = false
                assetManager.setEntityOcclusionOpacity(builtScene.occludableItems[idx].entity, occluded: false)
            }
        }
    }

    private func applyRenderScale() {
        let baseScale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 1.0
        let desiredScale = max(0.75, baseScale * CGFloat(settings.renderScale.rawValue))
        self.layer?.contentsScale = desiredScale
        self.layer?.sublayers?.forEach { $0.contentsScale = desiredScale }
    }

    private func currentDirectionalInput() -> (input: DirectionalInput, isRunning: Bool) {
        if syntheticVerificationActive {
            // Travessia repetida entre praça e ponte com yaw de 45°.
            if characterState.position.x > 14 { towardBridge = false }
            if characterState.position.x < 0 { towardBridge = true }
            return towardBridge ? (DirectionalInput(down: true, right: true), false)
                                : (DirectionalInput(up: true, left: true), false)
        }
        let up = pressedKeyCodes.contains(13) || pressedKeyCodes.contains(126)
        let down = pressedKeyCodes.contains(1) || pressedKeyCodes.contains(125)
        let left = pressedKeyCodes.contains(0) || pressedKeyCodes.contains(123)
        let right = pressedKeyCodes.contains(2) || pressedKeyCodes.contains(124)
        return (DirectionalInput(up: up, down: down, left: left, right: right), shiftHeld)
    }

    private func handleFrameUpdate() {
        let now = CACurrentMediaTime()

        if settings.fpsLimit != .unlimited {
            let minInterval = 1.0 / Double(settings.fpsLimit.rawValue)
            if (now - lastProcessedFrameTime) < (minInterval * 0.94) { return }
        }
        lastProcessedFrameTime = now

        defer {
            if syntheticVerificationActive {
                updateSeconds += CACurrentMediaTime() - now
                updateCount += 1
            }
        }
        let rawDT = now - lastUpdateTimestamp
        lastUpdateTimestamp = now
        let dt = min(max(rawDT, 0.0), 0.05)
        elapsedTime += Float(dt)

        if settings.enableCameraRotation {
            let rotSpeed = 1.6
            if pressedKeyCodes.contains(12) { cameraState.rotateYaw(byRadians: -rotSpeed * dt) }
            if pressedKeyCodes.contains(14) { cameraState.rotateYaw(byRadians: rotSpeed * dt) }
        }

        // Ciclo contínuo opcional de Dia/Noite
        if settings.autoDayNightCycle {
            dayNightPhase = (dayNightPhase + Float(dt) * 0.015).truncatingRemainder(dividingBy: 1.0)
            ValdrenSceneBuilder.applyDayNightPhase(dayNightPhase, shadowQuality: settings.shadowQuality, to: builtScene, on: self)
        }

        // 1. Simulação de movimento + colisões
        let (input, wantsRun) = currentDirectionalInput()
        let jumping = jumpQueued && characterState.isGrounded
        jumpQueued = false
        if jumping { animationController.trigger(.jump) }
        let groundedAction = animationController.currentState.isOneShot && animationController.currentState != .jump
        if groundedAction { characterState.velocity = .zero }
        simulator.step(
            state: &characterState,
            input: groundedAction ? .idle : input,
            isRunning: wantsRun,
            cameraYawRadians: cameraState.yawRadians,
            collisionWorld: collisionWorld,
            deltaTime: dt,
            jumpRequested: jumping
        )

        // 2. Máquina de estados (12 animações)
        let previousTime = animationController.stateElapsed
        let pose = animationController.update(
            horizontalSpeed: characterState.velocity.length,
            isRunning: characterState.isRunning,
            angularVelocityRadiansPerSec: characterState.angularVelocityRadiansPerSec,
            deltaTime: dt
        )

        // 3. Aplica pose + clipe esquelético real ao Guardião contínuo
        if frozenPose {
            builtScene.guardianRig.root.position = [Float(characterState.position.x), 0, Float(characterState.position.z)]
            builtScene.guardianRig.facingPivot.orientation = simd_quatf(angle: Float(characterState.facingRadians), axis: [0, 1, 0])
        } else {
            builtScene.guardianRig.apply(
                state: animationController.currentState,
                pose: pose,
                position: characterState.position,
                facingRadians: characterState.facingRadians,
                elapsedTime: elapsedTime,
                stateElapsed: animationController.stateElapsed,
                elevationY: characterState.elevationY
            )
        }

        // Uma única janela de contato por golpe, mesmo com variação de FPS.
        if animationController.currentState == .attackDemo,
           previousTime < 0.3, animationController.stateElapsed >= 0.3,
           training.strike(from: characterState.position, facing: characterState.facingRadians),
           let target = builtScene.managedProps.first(where: { $0.container.name == "training_dummy" }) {
            let entity = target.container
            let rest = entity.transform
            var recoil = rest
            recoil.rotation = rest.rotation * simd_quatf(angle: -0.18, axis: [1, 0, 0])
            entity.move(to: recoil, relativeTo: entity.parent, duration: 0.09)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak entity] in
                entity?.move(to: rest, relativeTo: entity?.parent, duration: 0.24)
            }
        }
        // Respeitar o alvo explícito nas tomadas de arquitetura e vegetação.
        if !isComparativeSuiteActive {
            cameraState.updateFollow(desiredTarget: characterState.position, deltaTime: dt)
        }
        if let desired = requestedZoom {
            cameraState.zoomDistance += (desired - cameraState.zoomDistance) * (1 - exp(-10 * dt))
            if abs(cameraState.zoomDistance - desired) < 0.01 {
                cameraState.zoomDistance = desired
                requestedZoom = nil
            }
        }
        syncCameraTransform()

        // 5. Luzes locais, água animada e vento ambiental em árvores/folhagem/estandartes
        updateLightsWaterAndWind()

        // 6. Oclusão seletiva com OpacityComponent
        if settings.enableObstacleOcclusion {
            updateSelectiveOcclusion()
        }

        // 7. Otimização: Frustum Culling + Distance Culling + Troca Automática LOD0/LOD1
        updateFrustumCullingAndLOD()

        // 8. Telemetria real
        fpsWindowFrames += 1
        let windowElapsed = now - fpsWindowStart
        if windowElapsed >= 0.25 {
            currentFPS = Double(fpsWindowFrames) / windowElapsed
            currentFrameTimeMs = currentFPS > 0 ? (1000.0 / currentFPS) : 0
            fpsWindowFrames = 0
            fpsWindowStart = now
            onTelemetryUpdate?(buildTelemetry(fps: currentFPS, frameMs: currentFrameTimeMs))
        }
    }

    private func buildTelemetry(fps: Double, frameMs: Double) -> SceneTelemetry {
        SceneTelemetry(
            trainingHits: training.hits,
            fps: fps,
            frameTimeMs: frameMs,
            playerPosition: characterState.position,
            playerFacingRadians: characterState.facingRadians,
            animationState: animationController.currentState,
            isRunning: characterState.isRunning,
            cameraZoom: cameraState.zoomDistance,
            cameraYawDegrees: cameraState.yawRadians * 180.0 / .pi,
            isMoving: characterState.isMoving,
            colliderCount: zone.colliders.count,
            propCount: zone.props.count,
            visiblePropCount: visiblePropsCount,
            residentMemoryMB: MetalGPUInfo.currentResidentMemoryMB(),
            cacheStats: assetManager.stats,
            gpuInfo: gpuInfo
        )
    }

    private func syncCameraTransform() {
        let pos = cameraState.worldPosition
        let target = cameraState.lookAtTarget
        builtScene.cameraEntity.camera.fieldOfViewInDegrees = closeCamera ? 47 : 32
        let followHeight = shotElevation + Float(characterState.elevationY * 0.40)
        builtScene.cameraEntity.look(
            at: SIMD3(Float(target.x), Float(target.y) + followHeight, Float(target.z)),
            from: SIMD3(Float(pos.x), Float(pos.y) + followHeight, Float(pos.z)),
            relativeTo: nil
        )
    }

    private func updateLightsWaterAndWind() {
        let nightBoost: Float = settings.timeOfDay == .etherNight ? 3.8 : (settings.timeOfDay == .sunset ? 1.55 : 0.95)
        for item in builtScene.animatedLights {
            switch item.kind {
            case .brazierFire, .forgeGlow:
                let flicker = 1.0 + sin(elapsedTime * 8.5 + item.phase) * 0.13 + sin(elapsedTime * 14.2 + item.phase) * 0.06
                item.light.light.intensity = item.baseIntensity * flicker * nightBoost
            case .etherLantern:
                let pulse = 1.0 + sin(elapsedTime * 2.1 + item.phase) * 0.15
                item.light.light.intensity = item.baseIntensity * pulse * nightBoost
            case .windowWarm:
                let warm: Float = settings.timeOfDay == .noon ? 0.45 : (settings.timeOfDay == .etherNight ? 3.2 : 1.45)
                item.light.light.intensity = item.baseIntensity * warm
            }
        }
        if let water = builtScene.riverWaterEntity, water.name != "ValdrenNaturalRiver" {
            water.position.y = -1.42 + sin(elapsedTime * 1.5) * 0.022
        }
        // Vento suave em árvores, arbustos, grama e estandartes
        for prop in builtScene.managedProps where prop.swaysInWind && prop.container.isEnabled {
            let sway = sin(elapsedTime * 1.55 + prop.windPhase) * 0.022
            let baseQ = simd_quatf(angle: prop.baseRotationY, axis: [0, 1, 0])
            let windQ = simd_quatf(angle: sway, axis: [0, 0, 1])
            prop.container.orientation = baseQ * windQ
        }
    }

    private func updateSelectiveOcclusion() {
        let camXZ = cameraState.worldPosition.xz
        let playerXZ = characterState.position
        let camToPlayer = playerXZ - camXZ
        let camToPlayerLenSq = max(camToPlayer.lengthSquared, 1e-6)

        for idx in builtScene.occludableItems.indices {
            let item = builtScene.occludableItems[idx]
            let camToProp = item.position - camXZ
            let t = (camToProp.x * camToPlayer.x + camToProp.z * camToPlayer.z) / camToPlayerLenSq
            let nearest = camXZ + camToPlayer * min(max(t, 0.0), 1.0)
            let lateralDist = item.position.distance(to: nearest)
            let shouldOcclude = t > 0.52 && t < 0.96 && lateralDist < item.radius

            if shouldOcclude != occludedStates[idx] {
                occludedStates[idx] = shouldOcclude
                assetManager.setEntityOcclusionOpacity(item.entity, occluded: shouldOcclude)
            }
        }
    }

    private func updateFrustumCullingAndLOD() {
        let camXZ = cameraState.worldPosition.xz
        let playerXZ = characterState.position
        let camForward = (cameraState.targetPosition - camXZ).normalized
        let slope = tan(Double(builtScene.cameraEntity.camera.fieldOfViewInDegrees) * .pi / 360)
        let aspect = max(1, Double(bounds.width / max(bounds.height, 1)))
        let pitch = cameraState.pitchRadians

        let maxDist = settings.renderDistance
        let detailDist = maxDist * (settings.qualityPreset == .low ? 0.52 : (settings.qualityPreset == .medium ? 0.72 : 0.94))
        let lodSwitchDist: Double = settings.qualityPreset == .low ? 14.0 : (settings.qualityPreset == .medium ? 22.0 : 30.0)
        var visible = 0

        for prop in builtScene.managedProps {
            let distToPlayer = playerXZ.distance(to: prop.position)
            let limit = prop.isDetailProp ? detailDist : maxDist

            // Frustum horizontal simplificado em relação à câmera (mantém objetos atrás apenas se muito próximos para sombras)
            let toProp = prop.position - camXZ
            let forwardDot = (toProp.x * camForward.x + toProp.z * camForward.z)
            let lateral = abs(toProp.x * camForward.z - toProp.z * camForward.x)
            let depth = forwardDot * cos(pitch) + cameraState.worldPosition.y * sin(pitch)
            let margin = prop.boundingRadius * (1 + slope * aspect) + 3
            let inFrustum = distToPlayer < 10 || (forwardDot > -6 &&
                (!wideCull || lateral <= max(0, depth) * slope * aspect + margin))

            let shouldShow = (distToPlayer <= limit) && inFrustum && !probeExclusions.contains(prop.container.name)
            if prop.container.isEnabled != shouldShow {
                prop.container.isEnabled = shouldShow
            }

            if shouldShow {
                visible += 1
                if let lod1Path = prop.lod1ModelRelativePath {
                    let wantLOD1 = distToPlayer > lodSwitchDist
                    if wantLOD1 != prop.usingLOD1 {
                        if wantLOD1 && prop.lod1Entity == nil && !prop.requestedLOD {
                            prop.requestedLOD = true
                            Task { [weak prop, assetManager] in
                                let start = CACurrentMediaTime()
                                guard let entity = await assetManager.loadLOD(lod1Path), let prop else { return }
                                entity.isEnabled = false
                                prop.container.addChild(entity)
                                prop.lod1Entity = entity
                                print("LOD_READY", lod1Path, (CACurrentMediaTime() - start) * 1000)
                            }
                        }
                        if let lod1 = prop.lod1Entity {
                            prop.usingLOD1 = wantLOD1
                            prop.lod0Entity.isEnabled = !wantLOD1
                            lod1.isEnabled = wantLOD1
                        }
                    }
                }
            }
        }
        visiblePropsCount = visible
    }
}

public struct IsometricViewportView: NSViewRepresentable {
    public let zone: WorldZoneDefinition
    public let initialPosition: Vec2
    public let initialFacing: Double
    public let settings: RendererSettings
    public let commandBridge: ViewportCommandBridge
    public let verifyMode: AutomatedVerifyMode?
    public let onPauseRequested: () -> Void
    public let onToggleFPSRequested: () -> Void
    public let onToggleInventoryRequested: () -> Void
    public let onTelemetryUpdate: (SceneTelemetry) -> Void
    public let onVerificationCompleted: ((SceneTelemetry, Bool) -> Void)?

    public init(
        zone: WorldZoneDefinition,
        initialPosition: Vec2,
        initialFacing: Double,
        settings: RendererSettings,
        commandBridge: ViewportCommandBridge,
        verifyMode: AutomatedVerifyMode? = nil,
        onPauseRequested: @escaping () -> Void,
        onToggleFPSRequested: @escaping () -> Void,
        onToggleInventoryRequested: @escaping () -> Void,
        onTelemetryUpdate: @escaping (SceneTelemetry) -> Void,
        onVerificationCompleted: ((SceneTelemetry, Bool) -> Void)? = nil
    ) {
        self.zone = zone
        self.initialPosition = initialPosition
        self.initialFacing = initialFacing
        self.settings = settings
        self.commandBridge = commandBridge
        self.verifyMode = verifyMode
        self.onPauseRequested = onPauseRequested
        self.onToggleFPSRequested = onToggleFPSRequested
        self.onToggleInventoryRequested = onToggleInventoryRequested
        self.onTelemetryUpdate = onTelemetryUpdate
        self.onVerificationCompleted = onVerificationCompleted
    }

    public func makeNSView(context: Context) -> AetheryonARView {
        let view = AetheryonARView(
            frame: NSRect(x: 0, y: 0, width: 1920, height: 1080),
            zone: zone,
            initialPosition: initialPosition,
            initialFacing: initialFacing,
            settings: settings
        )
        view.onPauseRequested = onPauseRequested
        view.onToggleFPSRequested = onToggleFPSRequested
        view.onToggleInventoryRequested = onToggleInventoryRequested
        view.onTelemetryUpdate = onTelemetryUpdate

        commandBridge.onZoomIn = { [weak view] in view?.zoomIn() }
        commandBridge.onZoomOut = { [weak view] in view?.zoomOut() }
        commandBridge.onResetCamera = { [weak view] in view?.resetCamera() }
        commandBridge.onFocusViewport = { [weak view] in view?.focusKeyboard() }
        commandBridge.onTriggerAnimation = { [weak view] state in view?.triggerAnimation(state) }
        commandBridge.onRequestSaveSnapshot = { [weak view] in view?.currentCharacterSnapshot() ?? (.zero, 0) }

        if let mode = verifyMode {
            view.runAutomatedVerification(mode: mode) { telemetry, saved in
                onVerificationCompleted?(telemetry, saved)
            }
        }
        return view
    }

    public func updateNSView(_ nsView: AetheryonARView, context: Context) {
        if !nsView.isComparativeSuiteActive {
            nsView.settings = settings
        }
        nsView.onPauseRequested = onPauseRequested
        nsView.onToggleFPSRequested = onToggleFPSRequested
        nsView.onToggleInventoryRequested = onToggleInventoryRequested
        nsView.onTelemetryUpdate = onTelemetryUpdate
    }
}
