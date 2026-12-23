import AppKit
import Combine
import QuartzCore
import RealityKit
import SwiftUI
import AetheryonCore
import AetheryonWorld
import AetheryonAnimation

/// Ações pontuais enviadas da UI SwiftUI para o viewport 3D.
public final class ViewportCommandBridge: ObservableObject {
    @MainActor public var onZoomIn: (() -> Void)?
    @MainActor public var onZoomOut: (() -> Void)?
    @MainActor public var onResetCamera: (() -> Void)?
    @MainActor public var onFocusViewport: (() -> Void)?
    @MainActor public var onTriggerAttackDemo: (() -> Void)?
    @MainActor public var onTriggerHitDemo: (() -> Void)?
    @MainActor public var onTriggerInteract: (() -> Void)?
    @MainActor public var onRequestSaveSnapshot: (() -> (Vec2, Double))?

    public init() {}
}

/// ARView customizada para macOS com controles completos do Guardião, configurações gráficas efetivas,
/// LOD/culling por distância, oclusão seletiva e telemetria real de desempenho.
@MainActor
public final class AetheryonARView: ARView {
    public var onPauseRequested: (() -> Void)?
    public var onToggleFPSRequested: (() -> Void)?
    public var onToggleInventoryRequested: (() -> Void)?
    public var onTelemetryUpdate: ((SceneTelemetry) -> Void)?

    public var settings: RendererSettings = RendererSettings() {
        didSet {
            applySettingsChange(from: oldValue)
        }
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
    private var occludedStates: [Bool] = []
    private var visiblePropsCount: Int = 0

    // Suporte opcional à verificação automatizada via linha de comando (--verify-scene <path>)
    private var syntheticVerificationActive: Bool = false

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
        self.cameraState = IsometricCameraState(targetPosition: initialPosition, zoomDistance: 27.0, minZoomDistance: 14.0, maxZoomDistance: 44.0)
        super.init(frame: frameRect)
        setupScene()
    }

    @MainActor @preconcurrency required dynamic init(frame frameRect: NSRect) {
        let defaultZone = ValdrenCourtyardBuilder.build()
        self.zone = defaultZone
        self.collisionWorld = defaultZone.collisionWorld
        self.characterState = CharacterState(position: defaultZone.spawnPoint)
        self.cameraState = IsometricCameraState(targetPosition: defaultZone.spawnPoint, zoomDistance: 27.0, minZoomDistance: 14.0, maxZoomDistance: 44.0)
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
        if event.keyCode == 53 { // Esc
            pressedKeyCodes.removeAll()
            onPauseRequested?()
            return
        }
        if event.keyCode == 99 { // F3
            onToggleFPSRequested?()
            return
        }
        if event.keyCode == 34 { // I -> Inventário / Equipamentos
            onToggleInventoryRequested?()
            return
        }
        if event.keyCode == 15 { // R -> Reset câmera
            resetCamera()
            return
        }
        if event.keyCode == 24 || event.keyCode == 69 { // + / =
            zoomIn()
            return
        }
        if event.keyCode == 27 || event.keyCode == 78 { // -
            zoomOut()
            return
        }
        if event.keyCode == 49 { // Espaço -> Ataque básico de demonstração
            triggerAttackDemo()
            return
        }
        if event.keyCode == 3 { // F -> Interação
            triggerInteract()
            return
        }
        if event.keyCode == 4 { // H -> Recebimento de dano (demonstração)
            triggerHitDemo()
            return
        }

        pressedKeyCodes.insert(event.keyCode)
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
    public func triggerAttackDemo() { animationController.trigger(.attackDemo) }
    public func triggerHitDemo() { animationController.trigger(.hitReact) }
    public func triggerInteract() { animationController.trigger(.interact) }
    public func currentCharacterSnapshot() -> (Vec2, Double) { (characterState.position, characterState.facingRadians) }

    /// Verificação automatizada em hardware real (executa movimentação, ataque demo, mede FPS estável pós-aquecimento e captura PNG).
    public func runAutomatedVerification(snapshotPath: String, completion: @escaping @MainActor (SceneTelemetry, Bool) -> Void) {
        syntheticVerificationActive = true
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

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.55) { [weak self] in
            self?.animationController.trigger(.attackDemo)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 3.4) { [weak self] in
            monitorSub.cancel()
            guard let self else { return }
            self.syntheticVerificationActive = false
            let dt = steadyStartTime > 0 ? max(CACurrentMediaTime() - steadyStartTime, 0.001) : 1.0
            let measuredFps = Double(steadyFrames) / dt
            let telemetry = self.buildTelemetry(fps: measuredFps, frameMs: measuredFps > 0 ? 1000.0 / measuredFps : 0)

            self.snapshot(saveToHDR: false) { image in
                var saved = false
                if let image,
                   let tiff = image.tiffRepresentation,
                   let rep = NSBitmapImageRep(data: tiff),
                   let png = rep.representation(using: .png, properties: [:]) {
                    do {
                        try png.write(to: URL(fileURLWithPath: snapshotPath))
                        saved = true
                    } catch {
                        saved = false
                    }
                }
                Task { @MainActor in
                    completion(telemetry, saved)
                }
            }
        }
    }

    // MARK: - Setup e Configurações Gráficas Efetivas

    private func setupScene() {
        builtScene = ValdrenSceneBuilder.buildScene(zone: zone, settings: settings, assetManager: assetManager)
        ValdrenSceneBuilder.applyLightingPreset(settings.timeOfDay, shadowQuality: settings.shadowQuality, to: builtScene, on: self)
        occludedStates = Array(repeating: false, count: builtScene.occludableItems.count)
        visiblePropsCount = builtScene.cullableProps.count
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
                assetManager.applyPBRTexturesRecursively(to: builtScene.occludableItems[idx].entity, opacity: 1.0)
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
            if elapsedTime < 0.8 {
                return (DirectionalInput(up: true, right: true), false)
            } else if elapsedTime < 1.45 {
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

        // Limite de FPS configurável (pacing de atualização quando != .unlimited)
        if settings.fpsLimit != .unlimited {
            let minInterval = 1.0 / Double(settings.fpsLimit.rawValue)
            if (now - lastProcessedFrameTime) < (minInterval * 0.94) {
                return
            }
        }
        lastProcessedFrameTime = now

        let rawDT = now - lastUpdateTimestamp
        lastUpdateTimestamp = now
        let dt = min(max(rawDT, 0.0), 0.05)
        elapsedTime += Float(dt)

        // Rotação orbital opcional da câmera: Q (12) / E (14)
        if settings.enableCameraRotation {
            let rotSpeed = 1.6
            if pressedKeyCodes.contains(12) { cameraState.rotateYaw(byRadians: -rotSpeed * dt) }
            if pressedKeyCodes.contains(14) { cameraState.rotateYaw(byRadians: rotSpeed * dt) }
        }

        // 1. Simulação pura de movimento 8 direções + corrida + colisões (AetheryonCore)
        let (input, wantsRun) = currentDirectionalInput()
        simulator.step(
            state: &characterState,
            input: input,
            isRunning: wantsRun,
            cameraYawRadians: cameraState.yawRadians,
            collisionWorld: collisionWorld,
            deltaTime: dt
        )

        // 2. Máquina de estados de animação sincronizada com a velocidade real (AetheryonAnimation)
        let pose = animationController.update(
            horizontalSpeed: characterState.velocity.length,
            isRunning: characterState.isRunning,
            angularVelocityRadiansPerSec: characterState.angularVelocityRadiansPerSec,
            deltaTime: dt
        )

        // 3. Aplica pose ao esqueleto articulado do Guardião
        builtScene.guardianRig.apply(
            pose: pose,
            position: characterState.position,
            facingRadians: characterState.facingRadians,
            elapsedTime: elapsedTime
        )

        // 4. Acompanhamento suave da câmera isométrica
        cameraState.updateFollow(desiredTarget: characterState.position, deltaTime: dt)
        syncCameraTransform()

        // 5. Luzes dinâmicas (braseiros, cristais de Éter, janelas) + leve ondulação do rio
        updateDynamicLightsAndWater()

        // 6. Oclusão seletiva de construções/árvores estritamente à frente do personagem
        if settings.enableObstacleOcclusion {
            updateSelectiveOcclusion()
        }

        // 7. Culling por distância de renderização + LOD de objetos decorativos
        updateDistanceCulling()

        // 8. Telemetria real de FPS e memória (janela de 0.25s)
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

    private func updateDynamicLightsAndWater() {
        let nightBoost: Float = settings.timeOfDay == .etherNight ? 1.45 : (settings.timeOfDay == .sunset ? 1.2 : 1.0)
        for item in builtScene.animatedLights {
            switch item.kind {
            case .brazierFire:
                let flicker = 1.0 + sin(elapsedTime * 8.5 + item.phase) * 0.13 + sin(elapsedTime * 14.2 + item.phase) * 0.06
                item.light.light.intensity = item.baseIntensity * flicker * nightBoost
            case .etherLantern:
                let pulse = 1.0 + sin(elapsedTime * 2.1 + item.phase) * 0.15
                item.light.light.intensity = item.baseIntensity * pulse * nightBoost
            case .windowWarm:
                let warm = settings.timeOfDay == .noon ? 0.35 : 1.35
                item.light.light.intensity = item.baseIntensity * Float(warm)
            }
        }
        // Sutil oscilação vertical da superfície de água do rio
        if let water = builtScene.riverWaterEntity {
            water.position.y = -1.42 + sin(elapsedTime * 1.6) * 0.025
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
            // Oclusão seletiva: só reduz opacidade quando o objeto realmente se interpõe entre câmera e Guardião
            let shouldOcclude = t > 0.50 && t < 0.97 && lateralDist < item.radius

            if shouldOcclude != occludedStates[idx] {
                occludedStates[idx] = shouldOcclude
                assetManager.applyPBRTexturesRecursively(to: item.entity, opacity: shouldOcclude ? 0.30 : 1.0)
            }
        }
    }

    private func updateDistanceCulling() {
        let playerXZ = characterState.position
        let maxDist = settings.renderDistance
        let detailDist = maxDist * (settings.qualityPreset == .low ? 0.55 : (settings.qualityPreset == .medium ? 0.72 : 0.92))
        var visible = 0

        for item in builtScene.cullableProps {
            let d = playerXZ.distance(to: item.position)
            let limit = item.isDetailProp ? detailDist : maxDist
            let shouldShow = d <= limit
            if item.entity.isEnabled != shouldShow {
                item.entity.isEnabled = shouldShow
            }
            if shouldShow { visible += 1 }
        }
        visiblePropsCount = visible
    }
}

/// Representação SwiftUI do viewport 3D isométrico do Aetheryon.
public struct IsometricViewportView: NSViewRepresentable {
    public let zone: WorldZoneDefinition
    public let initialPosition: Vec2
    public let initialFacing: Double
    public let settings: RendererSettings
    public let commandBridge: ViewportCommandBridge
    public let verifySnapshotPath: String?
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
        verifySnapshotPath: String? = nil,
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
        self.verifySnapshotPath = verifySnapshotPath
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
        commandBridge.onTriggerAttackDemo = { [weak view] in view?.triggerAttackDemo() }
        commandBridge.onTriggerHitDemo = { [weak view] in view?.triggerHitDemo() }
        commandBridge.onTriggerInteract = { [weak view] in view?.triggerInteract() }
        commandBridge.onRequestSaveSnapshot = { [weak view] in view?.currentCharacterSnapshot() ?? (.zero, 0) }

        if let verifyPath = verifySnapshotPath {
            view.runAutomatedVerification(snapshotPath: verifyPath) { telemetry, saved in
                onVerificationCompleted?(telemetry, saved)
            }
        }
        return view
    }

    public func updateNSView(_ nsView: AetheryonARView, context: Context) {
        nsView.settings = settings
        nsView.onPauseRequested = onPauseRequested
        nsView.onToggleFPSRequested = onToggleFPSRequested
        nsView.onToggleInventoryRequested = onToggleInventoryRequested
        nsView.onTelemetryUpdate = onTelemetryUpdate
    }
}
