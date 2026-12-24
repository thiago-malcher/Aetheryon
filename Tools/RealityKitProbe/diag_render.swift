import AppKit
import ImageIO
import RealityKit
import Foundation

@main
struct RKDiagRender {
    @MainActor
    static func main() async {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)

        let window = NSWindow(
            contentRect: NSRect(x: 80, y: 80, width: 1280, height: 1080),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Aetheryon — Diagnóstico RealityKit vs Blender"

        let arView = ARView(frame: NSRect(x: 0, y: 0, width: 1280, height: 1080))
        window.contentView = arView
        window.makeKeyAndOrderFront(nil)

        let anchor = AnchorEntity(world: .zero)

        let hdrURL = URL(fileURLWithPath: "/Volumes/Apps/Aetheryon/Assets/Lighting/valdren_day_cc0.hdr")
        if #available(macOS 15.0, *),
           let src = CGImageSourceCreateWithURL(hdrURL as CFURL, nil),
           let cgImg = CGImageSourceCreateImageAtIndex(src, 0, nil),
           let env = try? await EnvironmentResource(equirectangular: cgImg) {
            arView.environment.lighting.resource = env
            arView.environment.background = .skybox(env)
            arView.environment.lighting.intensityExponent = -0.55
            print("DIAG_HDRI_OK")
        }

        let sun = DirectionalLight()
        sun.light.color = NSColor(red: 1.0, green: 0.94, blue: 0.85, alpha: 1.0)
        sun.light.intensity = 3400
        sun.shadow = DirectionalLightComponent.Shadow(maximumDistance: 20, depthBias: 0.5)
        sun.look(at: [0, 0.9, 0], from: [-3.5, 4.5, 4.2], relativeTo: nil)
        anchor.addChild(sun)

        var floorMat = PhysicallyBasedMaterial()
        if let alb = try? await TextureResource(contentsOf: URL(fileURLWithPath: "/Volumes/Apps/Aetheryon/Assets/Textures/CC0/cobblestone_cc0_albedo.jpg")) {
            floorMat.baseColor = .init(texture: .init(alb))
        }
        if let nor = try? await TextureResource(contentsOf: URL(fileURLWithPath: "/Volumes/Apps/Aetheryon/Assets/Textures/CC0/cobblestone_cc0_normal.jpg")) {
            floorMat.normal = .init(texture: .init(nor))
        }
        if let rgh = try? await TextureResource(contentsOf: URL(fileURLWithPath: "/Volumes/Apps/Aetheryon/Assets/Textures/CC0/cobblestone_cc0_roughness.jpg")) {
            floorMat.roughness = .init(texture: .init(rgh))
        }
        let floor = ModelEntity(mesh: .generatePlane(width: 8.0, depth: 8.0), materials: [floorMat])
        anchor.addChild(floor)

        let heroURL = URL(fileURLWithPath: "/Volumes/Apps/Aetheryon/Assets/Models/Characters/guardian_mpfb2_idle.usdz")
        let walkURL = URL(fileURLWithPath: "/Volumes/Apps/Aetheryon/Assets/Models/Characters/guardian_mpfb2_walk.usdz")
        do {
            let hero = try await Entity(contentsOf: heroURL)
            let b = hero.visualBounds(relativeTo: nil)
            print("DIAG_HERO_LOADED: anims=\(hero.availableAnimations.count) min=\(b.min) max=\(b.max)")
            if let idleAnim = hero.availableAnimations.first {
                hero.playAnimation(idleAnim.repeat())
            }
            let walkEnt = try await Entity(contentsOf: walkURL)
            print("DIAG_WALK_CLIP_OK: anims=\(walkEnt.availableAnimations.count)")
            anchor.addChild(hero)
        } catch {
            print("DIAG_HERO_ERROR: \(error)")
            exit(1)
        }

        let cam = PerspectiveCamera()
        cam.camera.fieldOfViewInDegrees = 24.5
        cam.look(at: [0, 0.98, 0], from: [1.28, 1.52, 4.15], relativeTo: nil)
        anchor.addChild(cam)
        arView.scene.addAnchor(anchor)

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            arView.snapshot(saveToHDR: false) { image in
                guard let image,
                      let tiff = image.tiffRepresentation,
                      let rep = NSBitmapImageRep(data: tiff),
                      let png = rep.representation(using: .png, properties: [:]) else {
                    print("DIAG_SNAP_FAIL")
                    exit(1)
                }
                let outPath = "/Volumes/Apps/Aetheryon/Documentation/Captures/guardian_rk_v0.2.3.png"
                do {
                    try png.write(to: URL(fileURLWithPath: outPath))
                    print("DIAG_RK_RENDER_OK: \(outPath) bytes=\(png.count)")
                } catch {
                    print("DIAG_WRITE_ERR: \(error)")
                    exit(1)
                }
                exit(0)
            }
        }
        app.run()
    }
}
