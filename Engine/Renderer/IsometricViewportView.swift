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
    private let simulator = CharacterMovementSimulator()
    private var animationController = CharacterAnimationController()
    private let assetManager = AetheryonAssetManager.shared

    private var builtScene: ValdrenBuiltScene!
    private var characterState: CharacterState
    private var cameraState: IsometricCameraState
    private let gpuInfo = MetalGPUInfo.detect()

    private var pressedKeyCodes: Set<UInt16> = []
    private var shiftHeld: Bool = false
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
        self.characterState = CharacterState(position: initialPosition, facingRadians: initialFacing)
        self.cameraState = IsometricCameraState(targetPosition: initialPosition, zoomDistance: 22.5, minZoomDistance: 11.0, maxZoomDistance: 38.0)
        super.init(frame: frameRect)
        setupScene()
    }

    @MainActor @preconcurrency required dynamic init(frame frameRect: NSRect) {
        let defaultZone = ValdrenCourtyardBuilder.build()
        self.zone = defaultZone
        self.collisionWorld = defaultZone.collisionWorld
        self.characterState = CharacterState(position: defaultZone.spawnPoint)
        self.cameraState = IsometricCameraState(targetPosition: defaultZone.spawnPoint, zoomDistance: 22.5, minZoomDistance: 11.0, maxZoomDistance: 38.0)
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
        super.mouseDown(with: event)
    }

    public override func resignFirstResponder() -> Bool {
        pressedKeyCodes.removeAll()
        shiftHeld = false
        return super.resignFirstResponder()
    }

    public override func flagsChanged(with event: NSEvent) {
        shiftHeld = event.modifierFlags.contains(.shift)
        super.flagsChanged(with: event)
    }

    public override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 53: pressedKeyCodes.removeAll(); onPauseRequested?(); return         // Esc
        case 99: onToggleFPSRequested?(); return                                  // F3
        case 34: onToggleInventoryRequested?(); return                            // I
        case 15: resetCamera(); return                                            // R
        case 24, 69: zoomIn(); return                                             // +
        case 27, 78: zoomOut(); return                                            // -
        case 49: triggerAnimation(.attackDemo); return                            // Espaço -> Ataque
        case 11: triggerAnimation(.blockDemo); return                             // B -> Defesa
        case 9:  triggerAnimation(.dodgeDemo); return                             // V -> Esquiva
        case 3:  triggerAnimation(.interact); return                              // F -> Interação
        case 4:  triggerAnimation(.hitReact); return                              // H -> Dano
        case 7:  triggerAnimation(.equipWeaponDemo); return                       // X -> Equipar/Guardar Arma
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
        cameraState.applyZoom(delta: delta)
    }

    public func zoomIn() { cameraState.applyZoom(delta: -2.2) }
    public func zoomOut() { cameraState.applyZoom(delta: 2.2) }
    public func resetCamera() { cameraState.resetOrientation() }
    public func focusKeyboard() { window?.makeFirstResponder(self) }
    public func triggerAnimation(_ state: CharacterAnimationState) { animationController.trigger(state) }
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

        let monitorSub = scene.subscribe(to: SceneEvents.Update.self) { _ in
            warmupFrames += 1
            if warmupFrames == 8 {
                steadyStartTime = CACurrentMediaTime()
            } else if warmupFrames > 8 {
                steadyFrames += 1
            }
        }

        let waitDuration: Double = (mode == .guardianCloseUp(outputPath: outputPath)) ? 2.0 : 3.4
        DispatchQueue.main.asyncAfter(deadline: .now() + waitDuration) { [weak self] in
            monitorSub.cancel()
            guard let self else { return }
            self.syntheticVerificationActive = false
            let dt = steadyStartTime > 0 ? max(CACurrentMediaTime() - steadyStartTime, 0.001) : 1.0
            let measuredFps = Double(steadyFrames) / dt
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
            // 1. Diagnóstico 3/4 FRONTAL do Guardião MPFB2 no RealityKit (comparação direta com guardian_blender_v0.2.3.png!)
            Shot(file: "guardian_rk_v0.2.3.png", heroPos: Vec2(x: 1.2, z: 0.6), heroFace: 0.28, camTarget: Vec2(x: 1.2, z: 0.6), zoom: 4.5, pitchDeg: 13, yawRad: 0.58, tod: .noon),
            // 2. Guardião em distância normal de jogo (câmera isométrica 31°)
            Shot(file: "gameplay_normal_v0.2.3.png", heroPos: Vec2(x: 1.8, z: -0.6), heroFace: 0.85, camTarget: Vec2(x: 1.8, z: -0.6), zoom: 22.5, pitchDeg: 31, yawRad: .pi / 4.0, tod: .noon),
            // 3. Área-padrão / Praça de Valdren — mesmo enquadramento da v0.2.1 e v0.2.2 para comparação direta
            Shot(file: "valdren_plaza_v0.2.3.png", heroPos: Vec2(x: 4.3, z: -3.4), heroFace: 0.6, camTarget: Vec2(x: 4.3, z: -3.4), zoom: 25.5, pitchDeg: 31, yawRad: .pi / 4.0, tod: .noon),
            // 4. Arquitetura Nova vs Anterior: Taverna Heroica 3D (enquadramento limpo sem telhado frontal obstruindo)
            Shot(file: "valdren_architecture_v0.2.3.png", heroPos: Vec2(x: 2.6, z: -2.2), heroFace: 0.45, camTarget: Vec2(x: 5.5, z: -5.5), zoom: 13.5, pitchDeg: 21, yawRad: 0.24, tod: .noon),
            // 5. Vegetação Nova vs Anterior + Rio Natural (árvores ramificadas CC0, arbustos, samambaias, flores, rochas e água)
            Shot(file: "valdren_vegetation_v0.2.3.png", heroPos: Vec2(x: 5.8, z: -1.4), heroFace: 1.05, camTarget: Vec2(x: 10.6, z: -4.4), zoom: 19.5, pitchDeg: 24, yawRad: 0.48, tod: .noon),
            // 6. Cena Noturna Equilibrada (luar prateado + HDRI noturno + braseiros + lanternas + personagem/ambiente legíveis)
            Shot(file: "valdren_night_v0.2.3.png", heroPos: Vec2(x: 2.5, z: -2.0), heroFace: 0.72, camTarget: Vec2(x: 2.5, z: -2.0), zoom: 23.0, pitchDeg: 30, yawRad: .pi / 4.0, tod: .etherNight)
        ]

        func runShot(_ index: Int) {
            if index >= shots.count {
                self.isComparativeSuiteActive = false
                monitorSub.cancel()
                let dt = steadyStart > 0 ? max(CACurrentMediaTime() - steadyStart, 0.001) : 1.0
                let measuredFps = Double(steadyFrames) / dt
                let telemetry = self.buildTelemetry(fps: measuredFps, frameMs: measuredFps > 0 ? 1000.0 / measuredFps : 0)
                completion(telemetry, true)
                return
            }
            let s = shots[index]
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

            let delay = (index == 0 || s.tod == .etherNight) ? 1.8 : 0.75
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self else { return }
                let outPath = (outputDir as NSString).appendingPathComponent(s.file)
                self.saveSnapshotPNG(to: outPath) { saved in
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
            if elapsedTime < 0.75 {
                return (DirectionalInput(up: true, right: true), false)
            } else if elapsedTime < 1.35 {
                return (DirectionalInput(down: true, right: true), true)
            } else {
                return (.idle, false)
            }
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
        simulator.step(
            state: &characterState,
            input: input,
            isRunning: wantsRun,
            cameraYawRadians: cameraState.yawRadians,
            collisionWorld: collisionWorld,
            deltaTime: dt
        )

        // 2. Máquina de estados (12 animações)
        let pose = animationController.update(
            horizontalSpeed: characterState.velocity.length,
            isRunning: characterState.isRunning,
            angularVelocityRadiansPerSec: characterState.angularVelocityRadiansPerSec,
            deltaTime: dt
        )

        // 3. Aplica pose + clipe esquelético real ao Guardião contínuo
        builtScene.guardianRig.apply(
            state: animationController.currentState,
            pose: pose,
            position: characterState.position,
            facingRadians: characterState.facingRadians,
            elapsedTime: elapsedTime
        )

        // 4. Câmera isométrica
        cameraState.updateFollow(desiredTarget: characterState.position, deltaTime: dt)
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
        builtScene.cameraEntity.look(
            at: SIMD3(Float(target.x), Float(target.y), Float(target.z)),
            from: SIMD3(Float(pos.x), Float(pos.y), Float(pos.z)),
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
        if let water = builtScene.riverWaterEntity {
            let baseY: Float = water.name == "ValdrenNaturalRiver" ? -0.64 : -1.42
            water.position.y = baseY + sin(elapsedTime * 1.5) * 0.022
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
        let camForward = (playerXZ - camXZ).normalized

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
            let inFrustum = forwardDot > -6.0 || distToPlayer < 10.0

            let shouldShow = (distToPlayer <= limit) && inFrustum
            if prop.container.isEnabled != shouldShow {
                prop.container.isEnabled = shouldShow
            }

            if shouldShow {
                visible += 1
                if let lod1Path = prop.lod1ModelRelativePath {
                    let wantLOD1 = distToPlayer > lodSwitchDist
                    if wantLOD1 != prop.usingLOD1 {
                        if wantLOD1 && prop.lod1Entity == nil,
                           let loadedLod1 = assetManager.instantiateModel(relativePath: lod1Path) {
                            prop.container.addChild(loadedLod1)
                            prop.lod1Entity = loadedLod1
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
