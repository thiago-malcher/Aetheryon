import AppKit
import Metal
import RealityKit
import QuartzCore

/// Probe mínimo de validação de compatibilidade RealityKit + Metal em macOS Intel (x86_64).
/// Compilar:
///   swiftc -target x86_64-apple-macosx14.0 -framework AppKit -framework Metal -framework RealityKit -framework QuartzCore Tools/RealityKitProbe/main.swift -o build/rk_probe
/// Executar:
///   ./build/rk_probe
@MainActor
final class ProbeAppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var arView: ARView!
    var playerEntity: ModelEntity!
    var startTime: CFTimeInterval = 0
    var lastSecondTime: CFTimeInterval = 0
    var framesInCurrentSecond: Int = 0
    var totalFrames: Int = 0
    var steadyStateFrames: Int = 0
    var steadyStartTime: CFTimeInterval = 0
    var secondIndex: Int = 0
    var updateSub: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let devices = MTLCopyAllDevices()
        print("=== METAL DEVICES (\(devices.count)) ===")
        for (idx, dev) in devices.enumerated() {
            print("[\(idx)] name=\(dev.name) mac2=\(dev.supportsFamily(.mac2)) metal3=\(dev.supportsFamily(.metal3)) raytracing=\(dev.supportsRaytracing)")
        }

        let rect = NSRect(x: 120, y: 120, width: 1280, height: 720)
        window = NSWindow(
            contentRect: rect,
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Aetheryon — Validação RealityKit + Metal"

        arView = ARView(frame: rect)
        arView.environment.background = .color(NSColor(red: 0.06, green: 0.09, blue: 0.11, alpha: 1.0))
        window.contentView = arView
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        let rootAnchor = AnchorEntity(world: .zero)

        var groundMat = PhysicallyBasedMaterial()
        groundMat.baseColor = .init(tint: NSColor(red: 0.35, green: 0.37, blue: 0.40, alpha: 1.0))
        groundMat.roughness = .init(floatLiteral: 0.85)
        let ground = ModelEntity(mesh: .generateBox(width: 20, height: 0.2, depth: 20), materials: [groundMat])
        ground.position = [0, -0.1, 0]
        rootAnchor.addChild(ground)

        var stoneMat = PhysicallyBasedMaterial()
        stoneMat.baseColor = .init(tint: NSColor(red: 0.48, green: 0.50, blue: 0.53, alpha: 1.0))
        stoneMat.roughness = .init(floatLiteral: 0.7)
        for i in 0..<24 {
            let angle = Float(i) * (.pi * 2.0 / 24.0)
            let p = ModelEntity(mesh: .generateBox(width: 0.9, height: 2.4, depth: 0.9), materials: [stoneMat])
            p.position = [cos(angle) * 7.5, 1.2, sin(angle) * 7.5]
            rootAnchor.addChild(p)
        }

        var charMat = PhysicallyBasedMaterial()
        charMat.baseColor = .init(tint: NSColor(red: 0.03, green: 0.49, blue: 0.51, alpha: 1.0))
        charMat.metallic = .init(floatLiteral: 0.4)
        charMat.roughness = .init(floatLiteral: 0.3)
        playerEntity = ModelEntity(mesh: .generateBox(width: 0.7, height: 1.7, depth: 0.5), materials: [charMat])
        playerEntity.position = [0, 0.85, 0]
        rootAnchor.addChild(playerEntity)

        let sun = DirectionalLight()
        sun.light.color = NSColor(red: 1.0, green: 0.94, blue: 0.84, alpha: 1.0)
        sun.light.intensity = 2500
        sun.shadow = DirectionalLightComponent.Shadow(maximumDistance: 40, depthBias: 1.0)
        sun.look(at: [0, 0, 0], from: [12, 18, 10], relativeTo: nil)
        rootAnchor.addChild(sun)

        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 26
        camera.look(at: [0, 0.5, 0], from: [16, 17, 16], relativeTo: nil)
        rootAnchor.addChild(camera)

        arView.scene.addAnchor(rootAnchor)

        startTime = CACurrentMediaTime()
        lastSecondTime = startTime

        updateSub = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            guard let self else { return }
            let now = CACurrentMediaTime()
            self.totalFrames += 1
            self.framesInCurrentSecond += 1
            if self.totalFrames == 1 {
                print(String(format: "FIRST_FRAME_AT: %.3fs", now - self.startTime))
                fflush(stdout)
            }
            if self.totalFrames == 5 {
                self.steadyStartTime = now
            }
            if self.totalFrames >= 5 {
                self.steadyStateFrames += 1
            }

            let elapsed = now - self.startTime
            let angle = Float(elapsed * 2.5)
            self.playerEntity.position = [cos(angle) * 3.0, 0.85, sin(angle) * 3.0]

            if now - self.lastSecondTime >= 1.0 {
                self.secondIndex += 1
                let dt = now - self.lastSecondTime
                let secFps = Double(self.framesInCurrentSecond) / dt
                print(String(format: "SEC_%d: frames=%d fps=%.1f", self.secondIndex, self.framesInCurrentSecond, secFps))
                fflush(stdout)
                self.framesInCurrentSecond = 0
                self.lastSecondTime = now
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 4.5) { [weak self] in
            guard let self else { return }
            let now = CACurrentMediaTime()
            let totalElapsed = now - self.startTime
            let steadyElapsed = self.steadyStartTime > 0 ? (now - self.steadyStartTime) : 0
            let steadyFps = steadyElapsed > 0 ? Double(self.steadyStateFrames) / steadyElapsed : 0
            print(String(format: "SUMMARY: total_frames=%d total_elapsed=%.3fs steady_frames=%d steady_elapsed=%.3fs steady_fps=%.1f",
                         self.totalFrames, totalElapsed, self.steadyStateFrames, steadyElapsed, steadyFps))
            fflush(stdout)
            NSApp.terminate(nil)
        }
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let delegate = ProbeAppDelegate()
    app.delegate = delegate
    app.run()
}
