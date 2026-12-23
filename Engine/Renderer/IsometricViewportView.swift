import AppKit
import Combine
import QuartzCore
import RealityKit
import SwiftUI
import AetheryonCore
import AetheryonWorld

/// Ações pontuais enviadas da UI SwiftUI para o viewport 3D (zoom, reset de câmera, captura de teste).
public final class ViewportCommandBridge: ObservableObject {
    @MainActor public var onZoomIn: (() -> Void)?
    @MainActor public var onZoomOut: (() -> Void)?
    @MainActor public var onResetCamera: (() -> Void)?
    @MainActor public var onFocusViewport: (() -> Void)?

    public init() {}
}

/// ARView customizada para macOS com captura nativa de teclado (WASD/Setas/Q/E/Esc/F3) e scroll de zoom.
@MainActor
public final class AetheryonARView: ARView {
    public var onPauseRequested: (() -> Void)?
    public var onToggleFPSRequested: (() -> Void)?
    public var onTelemetryUpdate: ((SceneTelemetry) -> Void)?

    public var settings: RendererSettings = RendererSettings() {
        didSet {
            applySettingsChange(from: oldValue)
        }
    }

    private let zone: WorldZoneDefinition
    private let collisionWorld: CollisionWorld
    private let simulator = CharacterMovementSimulator()
    private var builtScene: ValdrenBuiltScene!
    private var characterState: CharacterState
    private var cameraState: IsometricCameraState
    private let gpuInfo = MetalGPUInfo.detect()

    private var pressedKeyCodes: Set<UInt16> = []
    private var updateSubscription: Cancellable?
    private var lastUpdateTimestamp: CFTimeInterval = 0
    private var fpsWindowStart: CFTimeInterval = 0
    private var fpsWindowFrames: Int = 0
    private var currentFPS: Double = 0
    private var currentFrameTimeMs: Double = 0
    private var elapsedTime: Float = 0
    private var occludedStates: [Bool] = []

    // Suporte opcional a verificação automatizada via linha de comando (--verify-scene <path>)
    private var syntheticVerificationActive: Bool = false

    public init(frame frameRect: NSRect, zone: WorldZoneDefinition, settings: RendererSettings) {
        self.zone = zone
        self.collisionWorld = zone.collisionWorld
        self.settings = settings
        self.characterState = CharacterState(position: zone.spawnPoint)
        self.cameraState = IsometricCameraState(targetPosition: zone.spawnPoint)
        super.init(frame: frameRect)
        setupScene()
    }

    @MainActor @preconcurrency required dynamic init(frame frameRect: NSRect) {
        let defaultZone = ValdrenCourtyardBuilder.build()
        self.zone = defaultZone
        self.collisionWorld = defaultZone.collisionWorld
        self.characterState = CharacterState(position: defaultZone.spawnPoint)
        self.cameraState = IsometricCameraState(targetPosition: defaultZone.spawnPoint)
        super.init(frame: frameRect)
        setupScene()
    }

    @MainActor @preconcurrency required dynamic init?(coder decoder: NSCoder) {
        fatalError("init(coder:) não utilizado — use init(frame:zone:settings:)")
    }

    public override var acceptsFirstResponder: Bool { true }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    public override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        super.mouseDown(with: event)
    }

    public override func resignFirstResponder() -> Bool {
        pressedKeyCodes.removeAll()
        return super.resignFirstResponder()
    }

    public override func keyDown(with event: NSEvent) {
        // Esc (53) -> abrir menu rápido / pausa
        if event.keyCode == 53 {
            pressedKeyCodes.removeAll()
            onPauseRequested?()
            return
        }
        // F3 (99) -> alternar HUD de diagnóstico de FPS
        if event.keyCode == 99 {
            onToggleFPSRequested?()
            return
        }
        // R (15) -> restaurar orientação da câmera
        if event.keyCode == 15 {
            resetCamera()
            return
        }
        // + / = (24 ou 69) -> aproximar zoom
        if event.keyCode == 24 || event.keyCode == 69 {
            zoomIn()
            return
        }
        // - (27 ou 78) -> afastar zoom
        if event.keyCode == 27 || event.keyCode == 78 {
            zoomOut()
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

    public func zoomIn() {
        cameraState.applyZoom(delta: -2.2)
    }

    public func zoomOut() {
        cameraState.applyZoom(delta: 2.2)
    }

    public func resetCamera() {
        cameraState.resetOrientation()
    }

    public func focusKeyboard() {
        window?.makeFirstResponder(self)
    }

    public func clearInput() {
        pressedKeyCodes.removeAll()
    }

    /// Executa rotina determinística de verificação real do aplicativo compilado:
    /// movimenta o personagem pelo Pátio de Valdren, mede FPS real na GPU e salva snapshot PNG.
    public func runAutomatedVerification(snapshotPath: String, completion: @escaping @MainActor (SceneTelemetry, Bool) -> Void) {
        syntheticVerificationActive = true
        let startFramesTime = CACurrentMediaTime()
        var capturedFrames = 0

        let monitorSub = scene.subscribe(to: SceneEvents.Update.self) { _ in
            capturedFrames += 1
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            monitorSub.cancel()
            guard let self else { return }
            self.syntheticVerificationActive = false
            let dt = max(CACurrentMediaTime() - startFramesTime, 0.001)
            let measuredFps = Double(capturedFrames) / dt
            let telemetry = SceneTelemetry(
                fps: measuredFps,
                frameTimeMs: measuredFps > 0 ? (1000.0 / measuredFps) : 0,
                playerPosition: (self.characterState.position.x, self.characterState.position.z),
                cameraZoom: self.cameraState.zoomDistance,
                cameraYawDegrees: self.cameraState.yawRadians * 180.0 / .pi,
                isMoving: self.characterState.isMoving,
                colliderCount: self.zone.colliders.count,
                propCount: self.zone.props.count,
                gpuInfo: self.gpuInfo
            )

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

    // MARK: - Setup e Loop de Atualização

    private func setupScene() {
        environment.background = .color(NSColor(red: 0.06, green: 0.09, blue: 0.11, alpha: 1.0))

        builtScene = ValdrenSceneBuilder.buildScene(zone: zone, enableShadows: settings.enableDynamicShadows)
        occludedStates = Array(repeating: false, count: builtScene.occludableProps.count)
        scene.addAnchor(builtScene.rootAnchor)
        syncCameraTransform()

        let now = CACurrentMediaTime()
        lastUpdateTimestamp = now
        fpsWindowStart = now

        updateSubscription = scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            self?.handleFrameUpdate()
        }
    }

    private func applySettingsChange(from oldValue: RendererSettings) {
        guard builtScene != nil else { return }
        if oldValue.enableDynamicShadows != settings.enableDynamicShadows {
            if settings.enableDynamicShadows {
                builtScene.sunLight.shadow = DirectionalLightComponent.Shadow(maximumDistance: 65, depthBias: 1.2)
            } else {
                builtScene.sunLight.shadow = nil
            }
        }
        if !settings.enableObstacleOcclusion {
            for idx in builtScene.occludableProps.indices where occludedStates[idx] {
                occludedStates[idx] = false
                builtScene.occludableProps[idx].entity.model?.materials = [builtScene.occludableProps[idx].opaqueMaterial]
            }
        }
    }

    private func currentDirectionalInput() -> DirectionalInput {
        if syntheticVerificationActive {
            // Caminha em arco controlado pela praça central em direção à entrada da ponte
            if elapsedTime < 0.7 {
                return DirectionalInput(up: true, right: true)
            } else if elapsedTime < 1.5 {
                return DirectionalInput(down: true, right: true)
            } else {
                return .idle
            }
        }
        // Keycodes macOS: W=13, S=1, A=0, D=2 | Up=126, Down=125, Left=123, Right=124
        let up = pressedKeyCodes.contains(13) || pressedKeyCodes.contains(126)
        let down = pressedKeyCodes.contains(1) || pressedKeyCodes.contains(125)
        let left = pressedKeyCodes.contains(0) || pressedKeyCodes.contains(123)
        let right = pressedKeyCodes.contains(2) || pressedKeyCodes.contains(124)
        return DirectionalInput(up: up, down: down, left: left, right: right)
    }

    private func handleFrameUpdate() {
        let now = CACurrentMediaTime()
        let rawDT = now - lastUpdateTimestamp
        lastUpdateTimestamp = now
        let dt = min(max(rawDT, 0.0), 0.05)
        elapsedTime += Float(dt)

        // Rotação orbital opcional da câmera: Q (12) / E (14)
        if settings.enableCameraRotation {
            let rotSpeed = 1.6
            if pressedKeyCodes.contains(12) {
                cameraState.rotateYaw(byRadians: -rotSpeed * dt)
            }
            if pressedKeyCodes.contains(14) {
                cameraState.rotateYaw(byRadians: rotSpeed * dt)
            }
        }

        // 1. Simulação pura de movimento em 8 direções + colisão (AetheryonCore)
        let input = currentDirectionalInput()
        simulator.step(
            state: &characterState,
            input: input,
            cameraYawRadians: cameraState.yawRadians,
            collisionWorld: collisionWorld,
            deltaTime: dt
        )

        // 2. Acompanhamento suave da câmera isométrica
        cameraState.updateFollow(desiredTarget: characterState.position, deltaTime: dt)
        syncCameraTransform()

        // 3. Atualização visual do personagem + animação procedural fluida
        updateHeroVisuals()

        // 4. Animação sutil das luzes de braseiros e cristais de Éter
        updateDynamicLights()

        // 5. Ocultação/transparência de estruturas altas quando obstruem a visão do personagem
        if settings.enableObstacleOcclusion {
            updateObstacleOcclusion()
        }

        // 6. Telemetria real de FPS (janela de 0.25s)
        fpsWindowFrames += 1
        let windowElapsed = now - fpsWindowStart
        if windowElapsed >= 0.25 {
            currentFPS = Double(fpsWindowFrames) / windowElapsed
            currentFrameTimeMs = currentFPS > 0 ? (1000.0 / currentFPS) : 0
            fpsWindowFrames = 0
            fpsWindowStart = now

            let telemetry = SceneTelemetry(
                fps: currentFPS,
                frameTimeMs: currentFrameTimeMs,
                playerPosition: (characterState.position.x, characterState.position.z),
                cameraZoom: cameraState.zoomDistance,
                cameraYawDegrees: cameraState.yawRadians * 180.0 / .pi,
                isMoving: characterState.isMoving,
                colliderCount: zone.colliders.count,
                propCount: zone.props.count,
                gpuInfo: gpuInfo
            )
            onTelemetryUpdate?(telemetry)
        }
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

    private func updateHeroVisuals() {
        builtScene.heroRoot.position = [Float(characterState.position.x), 0, Float(characterState.position.z)]
        builtScene.heroBodyGroup.orientation = simd_quatf(angle: Float(characterState.facingRadians), axis: [0, 1, 0])

        if characterState.isMoving {
            let phase = Float(characterState.walkCycleTime * 9.5)
            let swing = sin(phase) * 0.48
            builtScene.leftLeg.orientation = simd_quatf(angle: swing, axis: [1, 0, 0])
            builtScene.rightLeg.orientation = simd_quatf(angle: -swing, axis: [1, 0, 0])
            builtScene.heroBodyGroup.position.y = abs(sin(phase)) * 0.05
            builtScene.heroCape.orientation = simd_quatf(angle: 0.24 + sin(phase * 0.5) * 0.08, axis: [1, 0, 0])
        } else {
            let breathe = sin(elapsedTime * 2.4) * 0.015
            builtScene.leftLeg.orientation = simd_quatf(angle: 0, axis: [1, 0, 0])
            builtScene.rightLeg.orientation = simd_quatf(angle: 0, axis: [1, 0, 0])
            builtScene.heroBodyGroup.position.y = breathe
            builtScene.heroCape.orientation = simd_quatf(angle: 0.05 + sin(elapsedTime * 1.8) * 0.03, axis: [1, 0, 0])
        }

        // Rotação suave do anel de Éter
        builtScene.selectionRing.orientation = simd_quatf(angle: elapsedTime * 0.55, axis: [0, 1, 0])
    }

    private func updateDynamicLights() {
        for item in builtScene.animatedLights {
            switch item.kind {
            case .brazierFire:
                let flicker = 1.0 + sin(elapsedTime * 8.5 + item.phase) * 0.12 + sin(elapsedTime * 14.2 + item.phase) * 0.06
                item.light.light.intensity = item.baseIntensity * flicker
            case .etherLantern:
                let pulse = 1.0 + sin(elapsedTime * 2.2 + item.phase) * 0.14
                item.light.light.intensity = item.baseIntensity * pulse
            }
        }
    }

    private func updateObstacleOcclusion() {
        let camXZ = cameraState.worldPosition.xz
        let playerXZ = characterState.position
        let camToPlayer = playerXZ - camXZ
        let camToPlayerLenSq = max(camToPlayer.lengthSquared, 1e-6)

        for idx in builtScene.occludableProps.indices {
            let prop = builtScene.occludableProps[idx]
            let camToProp = prop.position - camXZ
            // Projeção escalar ao longo do segmento câmera -> personagem
            let t = (camToProp.x * camToPlayer.x + camToProp.z * camToPlayer.z) / camToPlayerLenSq
            let nearest = camXZ + camToPlayer * min(max(t, 0.0), 1.0)
            let lateralDist = prop.position.distance(to: nearest)
            let shouldOcclude = t > 0.45 && t < 0.98 && lateralDist < 4.4

            if shouldOcclude != occludedStates[idx] {
                occludedStates[idx] = shouldOcclude
                let targetMat = shouldOcclude ? prop.transparentMaterial : prop.opaqueMaterial
                prop.entity.model?.materials = [targetMat]
            }
        }
    }
}

/// Representação SwiftUI do viewport 3D isométrico de Aetheryon.
public struct IsometricViewportView: NSViewRepresentable {
    public let zone: WorldZoneDefinition
    public let settings: RendererSettings
    public let commandBridge: ViewportCommandBridge
    public let verifySnapshotPath: String?
    public let onPauseRequested: () -> Void
    public let onToggleFPSRequested: () -> Void
    public let onTelemetryUpdate: (SceneTelemetry) -> Void
    public let onVerificationCompleted: ((SceneTelemetry, Bool) -> Void)?

    public init(
        zone: WorldZoneDefinition,
        settings: RendererSettings,
        commandBridge: ViewportCommandBridge,
        verifySnapshotPath: String? = nil,
        onPauseRequested: @escaping () -> Void,
        onToggleFPSRequested: @escaping () -> Void,
        onTelemetryUpdate: @escaping (SceneTelemetry) -> Void,
        onVerificationCompleted: ((SceneTelemetry, Bool) -> Void)? = nil
    ) {
        self.zone = zone
        self.settings = settings
        self.commandBridge = commandBridge
        self.verifySnapshotPath = verifySnapshotPath
        self.onPauseRequested = onPauseRequested
        self.onToggleFPSRequested = onToggleFPSRequested
        self.onTelemetryUpdate = onTelemetryUpdate
        self.onVerificationCompleted = onVerificationCompleted
    }

    public func makeNSView(context: Context) -> AetheryonARView {
        let view = AetheryonARView(frame: NSRect(x: 0, y: 0, width: 1280, height: 760), zone: zone, settings: settings)
        view.onPauseRequested = onPauseRequested
        view.onToggleFPSRequested = onToggleFPSRequested
        view.onTelemetryUpdate = onTelemetryUpdate

        commandBridge.onZoomIn = { [weak view] in view?.zoomIn() }
        commandBridge.onZoomOut = { [weak view] in view?.zoomOut() }
        commandBridge.onResetCamera = { [weak view] in view?.resetCamera() }
        commandBridge.onFocusViewport = { [weak view] in view?.focusKeyboard() }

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
        nsView.onTelemetryUpdate = onTelemetryUpdate
    }
}
