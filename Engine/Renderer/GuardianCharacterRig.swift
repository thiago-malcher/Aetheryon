import AppKit
import RealityKit
import AetheryonCore
import AetheryonAnimation

/// Guardião Anatômico Semirrealista (Fase 2D — v0.2.3) construído com **MPFB2 (MakeHuman)** +
/// armadura medieval forjada ajustada ao corpo + capa em lã CC0 + espada (`antique_estoc`) e
/// escudo (`kite_shield`) 3D reais CC0, com esqueleto `game_engine` (53 ossos) e reprodução real
/// de clipes esqueléticos no RealityKit (`idle`, `walk`, `run`, `attack`, `block`).
@MainActor
public final class GuardianCharacterRig {
    public let root: Entity
    public let facingPivot: Entity
    public let bodyMotionPivot: Entity
    public let skinnedHeroEntity: Entity
    public let selectionRing: Entity
    public let contactShadowDisc: ModelEntity
    public let nightLanternLight: PointLight
    public let swingArcEffect: ModelEntity
    public let blockWardEffect: ModelEntity
    public let interactPulseRing: ModelEntity

    private var skeletalClips: [CharacterAnimationState: (model: Entity, target: Entity, resource: AnimationResource)] = [:]
    private var visibleModel: Entity?
    private var previousStateElapsed: Double = 0

    private static func animationTarget(in entity: Entity) -> (Entity, AnimationResource)? {
        if let clip = entity.availableAnimations.first { return (entity, clip) }
        for child in entity.children {
            if let found = animationTarget(in: child) { return found }
        }
        return nil
    }
    private var activeClipKey: CharacterAnimationState? = nil

    public init(at spawn: Vec2, assetManager: AetheryonAssetManager) {
        root = Entity()
        root.name = "GuardianHeroRoot"
        root.position = [Float(spawn.x), 0, Float(spawn.z)]

        facingPivot = Entity()
        root.addChild(facingPivot)

        bodyMotionPivot = Entity()
        facingPivot.addChild(bodyMotionPivot)

        // Cada USDZ contém o próprio esqueleto, malha, materiais e clipe.
        // Não reaproveitar AnimationResource de uma hierarquia em outra.
        skinnedHeroEntity = Entity()
        bodyMotionPivot.addChild(skinnedHeroEntity)
        for (state, name) in Self.clipFiles {
            let path = "Models/Characters/guardian_032b_\(name).usdz"
            let url = assetManager.assetsRootURL.appendingPathComponent(path)
            guard let model = assetManager.takePreparedAnimation(relativePath: path) ?? (try? Entity.load(contentsOf: url)) else {
                print("AETH_ANIM_MISSING: \(name)")
                continue
            }
            guard let (target, resource) = Self.animationTarget(in: model) else {
                print("AETH_ANIM_NO_RESOURCE: \(name)")
                continue
            }
            model.isEnabled = false
            skinnedHeroEntity.addChild(model)
            skeletalClips[state] = (model, target, resource)
            print("AETH_ANIM_READY: \(name) target=\(target.name)")
        }
        if let idle = skeletalClips[.idle] {
            idle.model.isEnabled = true
            visibleModel = idle.model
            idle.target.playAnimation(idle.resource.repeat(), transitionDuration: 0)
            activeClipKey = .idle
        } else if let fallback = assetManager.instantiateModel(relativePath: "Models/Characters/guardian_mpfb2_idle.usdz") {
            skinnedHeroEntity.addChild(fallback)
            visibleModel = fallback
            print("AETH_ANIM_FALLBACK: modelo antigo; clipe idle inválido")
        }

        // Sombra de contato realista sob as botas do Guardião (grounding visual)
        var shadowMat = PhysicallyBasedMaterial()
        shadowMat.baseColor = .init(tint: NSColor(red: 0.02, green: 0.03, blue: 0.04, alpha: 1))
        shadowMat.roughness = .init(floatLiteral: 1.0)
        shadowMat.metallic = .init(floatLiteral: 0.0)
        shadowMat.blending = .transparent(opacity: .init(floatLiteral: 0.21))
        if #available(macOS 15.0, *) {
            contactShadowDisc = ModelEntity(mesh: .generateCylinder(height: 0.008, radius: 0.44), materials: [shadowMat])
        } else {
            contactShadowDisc = ModelEntity(mesh: .generateBox(width: 0.84, height: 0.008, depth: 0.84, cornerRadius: 0.40), materials: [shadowMat])
        }
        contactShadowDisc.position = [0, 0.022, 0]
        root.addChild(contactShadowDisc)

        // Luz discreta de lanterna pessoal ativa somente à noite (garante legibilidade nítida do Guardião e do entorno)
        nightLanternLight = PointLight()
        nightLanternLight.light.color = NSColor(red: 1.0, green: 0.78, blue: 0.48, alpha: 1.0)
        nightLanternLight.light.intensity = 0
        nightLanternLight.light.attenuationRadius = 7.5
        nightLanternLight.position = [0.22, 1.48, 0.55]
        root.addChild(nightLanternLight)

        // Anel discreto de seleção em Éter no chão (mais sutil e integrado)
        var ringMat = PhysicallyBasedMaterial()
        ringMat.baseColor = .init(tint: NSColor(red: 0.06, green: 0.72, blue: 0.78, alpha: 1))
        ringMat.emissiveColor = .init(color: NSColor(red: 0.06, green: 0.78, blue: 0.84, alpha: 1))
        ringMat.emissiveIntensity = 1.45
        ringMat.blending = .transparent(opacity: .init(floatLiteral: 0.46))

        selectionRing = Entity()
        let segMesh = MeshResource.generateBox(width: 0.17, height: 0.012, depth: 0.036)
        for i in 0..<24 {
            let a = Float(i) * (2.0 * .pi / 24.0)
            let seg = ModelEntity(mesh: segMesh, materials: [ringMat])
            seg.position = [cos(a) * 0.56, 0.032, sin(a) * 0.56]
            seg.orientation = simd_quatf(angle: -a + .pi * 0.5, axis: [0, 1, 0])
            selectionRing.addChild(seg)
        }
        root.addChild(selectionRing)

        // Efeitos visuais discretos de demonstração (Ataque, Defesa, Interação)
        var slashMat = PhysicallyBasedMaterial()
        slashMat.baseColor = .init(tint: NSColor(red: 0.14, green: 0.82, blue: 0.88, alpha: 1))
        slashMat.emissiveColor = .init(color: NSColor(red: 0.14, green: 0.86, blue: 0.92, alpha: 1))
        slashMat.emissiveIntensity = 2.4
        slashMat.blending = .transparent(opacity: .init(floatLiteral: 0.46))
        swingArcEffect = ModelEntity(mesh: .generateBox(width: 1.30, height: 0.04, depth: 0.38, cornerRadius: 0.02), materials: [slashMat])
        swingArcEffect.position = [0.05, 1.08, 0.82]
        swingArcEffect.isEnabled = false
        facingPivot.addChild(swingArcEffect)

        var wardMat = PhysicallyBasedMaterial()
        wardMat.baseColor = .init(tint: NSColor(red: 0.10, green: 0.72, blue: 0.82, alpha: 1))
        wardMat.emissiveColor = .init(color: NSColor(red: 0.10, green: 0.78, blue: 0.88, alpha: 1))
        wardMat.emissiveIntensity = 2.1
        wardMat.blending = .transparent(opacity: .init(floatLiteral: 0.28))
        blockWardEffect = ModelEntity(mesh: .generateBox(width: 0.96, height: 1.25, depth: 0.05, cornerRadius: 0.22), materials: [wardMat])
        blockWardEffect.position = [-0.15, 1.12, 0.58]
        blockWardEffect.isEnabled = false
        facingPivot.addChild(blockWardEffect)

        var pulseMat = PhysicallyBasedMaterial()
        pulseMat.baseColor = .init(tint: NSColor(red: 0.82, green: 0.68, blue: 0.32, alpha: 1))
        pulseMat.emissiveColor = .init(color: NSColor(red: 0.88, green: 0.72, blue: 0.32, alpha: 1))
        pulseMat.emissiveIntensity = 2.0
        pulseMat.blending = .transparent(opacity: .init(floatLiteral: 0.40))
        interactPulseRing = ModelEntity(mesh: .generateBox(width: 1.4, height: 0.016, depth: 1.4, cornerRadius: 0.68), materials: [pulseMat])
        interactPulseRing.position = [0, 0.036, 0]
        interactPulseRing.isEnabled = false
        root.addChild(interactPulseRing)
    }

    private static let clipFiles: [(CharacterAnimationState, String)] = [
            (.idle, "idle"), (.walk, "walk"), (.run, "run"),
            (.attackDemo, "attack"), (.blockDemo, "block"), (.jump, "jump"),
            (.dodgeDemo, "dodge"), (.hitReact, "hit"), (.interact, "interact")
        ]

    private var changingShield = false
    private var buckler = false

    /// O importador consolida partes skinned. Trocar todo o conjunto de forma
    /// atômica evita misturar esqueletos ou perder o equipamento entre poses.
    @discardableResult
    public func switchShield(using assets: AetheryonAssetManager) async -> Bool {
        guard !changingShield else { return false }
        changingShield = true
        defer { changingShield = false }
        let prefix = buckler ? "guardian_032b" : "buckler_032b"
        var next = skeletalClips
        for (state, name) in Self.clipFiles {
            let path = "Models/Characters/\(prefix)_\(name).usdz"
            guard let model = await assets.loadPreparedEntity(path),
                  let (target, resource) = Self.animationTarget(in: model),
                  !Task.isCancelled else { return false }
            model.isEnabled = false
            next[state] = (model, target, resource)
        }
        visibleModel?.stopAllAnimations(recursive: true)
        visibleModel?.removeFromParent()
        for clip in skeletalClips.values { clip.model.removeFromParent() }
        skeletalClips = next
        for clip in next.values { skinnedHeroEntity.addChild(clip.model) }
        visibleModel = nil
        activeClipKey = nil
        buckler.toggle()
        print("SHIELD_READY", prefix, next.count)
        return true
    }

    /// Atualiza posição, orientação, transição de clipes esqueléticos reais e efeitos de demonstração.
    public func apply(
        state: CharacterAnimationState,
        pose: GuardianSkeletonPose,
        position: Vec2,
        facingRadians: Double,
        elapsedTime: Float,
        stateElapsed: Double,
        elevationY: Double = 0
    ) {
        root.position = [Float(position.x), 0, Float(position.z)]
        facingPivot.orientation = simd_quatf(angle: Float(facingRadians), axis: [0, 1, 0])

        let desiredClipKey = skeletalClips[state] != nil ? state : .idle
        let restarted = state.isOneShot && stateElapsed + 0.001 < previousStateElapsed
        previousStateElapsed = stateElapsed
        if (desiredClipKey != activeClipKey || restarted),
           let clip = skeletalClips[desiredClipKey] {
            visibleModel?.stopAllAnimations(recursive: true)
            visibleModel?.isEnabled = false
            clip.model.isEnabled = true
            visibleModel = clip.model
            activeClipKey = desiredClipKey
            if desiredClipKey.isOneShot {
                clip.target.playAnimation(clip.resource, transitionDuration: 0)
            } else {
                clip.target.playAnimation(clip.resource.repeat(), transitionDuration: 0)
            }
            print("AETH_ANIM_PLAY: \(desiredClipKey.rawValue)")
        }

        // Camada sutil de movimento corporal para estados adicionais (Esquiva, Morte, Levantar, Dano, Interação)
        switch state {
        case .deathDemo, .standUpDemo:
            bodyMotionPivot.position = [0, Float(pose.pelvisOffsetY * 0.65), 0]
            bodyMotionPivot.orientation =
                simd_quatf(angle: Float(pose.pelvisRoll), axis: [0, 0, 1]) *
                simd_quatf(angle: Float(pose.pelvisPitch), axis: [1, 0, 0])
        case .dodgeDemo where skeletalClips[.dodgeDemo] == nil:
            bodyMotionPivot.position = [0, Float(pose.pelvisOffsetY * 0.5), 0]
            bodyMotionPivot.orientation =
                simd_quatf(angle: Float(pose.pelvisRoll * 0.7), axis: [0, 0, 1]) *
                simd_quatf(angle: Float(pose.spinePitch * 0.5), axis: [1, 0, 0])
        case .hitReact where skeletalClips[.hitReact] == nil:
            bodyMotionPivot.position = .zero
            bodyMotionPivot.orientation = simd_quatf(angle: Float(pose.spinePitch * 0.45), axis: [1, 0, 0])
        case .interact where skeletalClips[.interact] == nil:
            bodyMotionPivot.position = .zero
            bodyMotionPivot.orientation = simd_quatf(angle: Float(pose.spinePitch * 0.55), axis: [1, 0, 0])
        default:
            bodyMotionPivot.position = .zero
            bodyMotionPivot.orientation = .init()
        }

        bodyMotionPivot.position.y += Float(elevationY)
        // Contato e anel ficam no chão; apenas o corpo acompanha a parábola.
        contactShadowDisc.scale = SIMD3<Float>(repeating: 1.0 + Float(elevationY) * 0.20)
        swingArcEffect.isEnabled = pose.weaponSwingIntensity > 0.14 && state != .jump
        if swingArcEffect.isEnabled {
            let s = Float(0.75 + pose.weaponSwingIntensity * 0.40)
            swingArcEffect.scale = [s, 1.0, s]
        }

        blockWardEffect.isEnabled = pose.blockAuraIntensity > 0.18
        interactPulseRing.isEnabled = pose.interactGlowIntensity > 0.14
        if interactPulseRing.isEnabled {
            let s = Float(0.65 + pose.interactGlowIntensity * 0.65)
            interactPulseRing.scale = [s, 1.0, s]
        }

        selectionRing.orientation = simd_quatf(angle: elapsedTime * 0.42, axis: [0, 1, 0])
    }
}
