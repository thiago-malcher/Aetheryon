import AppKit
import RealityKit
import AetheryonCore
import AetheryonAnimation

/// Personagem 3D articulado original da classe **Guardião** (Fase 2).
///
/// Características implementadas:
/// - Proporções humanas adultas (~1.82m)
/// - Armadura medieval em aço forjado com mapas PBR (`forged_steel`)
/// - Capa azul-petróleo (`#087D83`) articulada em dois segmentos
/// - Esqueleto hierárquico real (pelve, coluna/peito, cabeça, quadris, joelhos, ombros, cotovelos)
/// - Equipamentos separáveis carregados de modelos USD (`guardian_sword.usda` e `guardian_shield.usda`)
@MainActor
public final class GuardianCharacterRig {
    public let root: Entity
    public let facingPivot: Entity
    public let pelvisJoint: Entity
    public let spineJoint: Entity
    public let headJoint: Entity

    public let leftHipJoint: Entity
    public let leftKneeJoint: Entity
    public let rightHipJoint: Entity
    public let rightKneeJoint: Entity

    public let leftShoulderJoint: Entity
    public let leftElbowJoint: Entity
    public let rightShoulderJoint: Entity
    public let rightElbowJoint: Entity

    public let capeUpperJoint: Entity
    public let capeLowerJoint: Entity

    // Sockets separáveis de equipamento
    public let swordSocket: Entity
    public let shieldSocket: Entity
    public let selectionRing: Entity
    public let swingArcEffect: ModelEntity
    public let interactPulseRing: ModelEntity

    private let armorNormalMaterial: PhysicallyBasedMaterial
    private let armorHitMaterial: PhysicallyBasedMaterial
    private var armorPieces: [ModelEntity] = []
    private var isShowingHitFlash = false

    public init(at spawn: Vec2, assetManager: AetheryonAssetManager) {
        root = Entity()
        root.name = "GuardianHeroRoot"
        root.position = [Float(spawn.x), 0, Float(spawn.z)]

        facingPivot = Entity()
        root.addChild(facingPivot)

        // Materiais PBR do Guardião
        let localArmorMat = assetManager.pbrMaterial(
            textureSet: "forged_steel",
            fallbackTint: NSColor(red: 0.74, green: 0.78, blue: 0.82, alpha: 1),
            roughnessScalar: 0.26,
            metallicScalar: 0.90
        )
        armorNormalMaterial = localArmorMat

        var hitMat = localArmorMat
        hitMat.emissiveColor = .init(color: NSColor(red: 0.90, green: 0.16, blue: 0.14, alpha: 1))
        hitMat.emissiveIntensity = 1.25
        armorHitMaterial = hitMat

        var chainmailMat = PhysicallyBasedMaterial()
        chainmailMat.baseColor = .init(tint: NSColor(red: 0.20, green: 0.23, blue: 0.27, alpha: 1))
        chainmailMat.metallic = .init(floatLiteral: 0.65)
        chainmailMat.roughness = .init(floatLiteral: 0.52)

        var leatherMat = PhysicallyBasedMaterial()
        leatherMat.baseColor = .init(tint: NSColor(red: 0.19, green: 0.14, blue: 0.11, alpha: 1))
        leatherMat.roughness = .init(floatLiteral: 0.80)

        var capeMat = PhysicallyBasedMaterial()
        capeMat.baseColor = .init(tint: NSColor(red: 0.03, green: 0.45, blue: 0.48, alpha: 1))
        capeMat.roughness = .init(floatLiteral: 0.72)

        let goldMat = assetManager.material(for: .goldAccent)

        var skinMat = PhysicallyBasedMaterial()
        skinMat.baseColor = .init(tint: NSColor(red: 0.85, green: 0.73, blue: 0.62, alpha: 1))
        skinMat.roughness = .init(floatLiteral: 0.64)

        var hairMat = PhysicallyBasedMaterial()
        hairMat.baseColor = .init(tint: NSColor(red: 0.34, green: 0.26, blue: 0.18, alpha: 1))
        hairMat.roughness = .init(floatLiteral: 0.68)

        var builtArmorPieces: [ModelEntity] = []

        // ------------------------------------------------------------------
        // HIERARQUIA DO ESQUELETO (Altura total ~1.82m)
        // ------------------------------------------------------------------
        let localPelvis = Entity()
        localPelvis.position = [0, 0.92, 0]
        facingPivot.addChild(localPelvis)
        pelvisJoint = localPelvis

        // Cinturão e tassets (proteção de quadril)
        let belt = ModelEntity(mesh: .generateBox(width: 0.40, height: 0.14, depth: 0.26, cornerRadius: 0.04), materials: [leatherMat])
        localPelvis.addChild(belt)
        let buckle = ModelEntity(mesh: .generateBox(width: 0.10, height: 0.09, depth: 0.04, cornerRadius: 0.01), materials: [goldMat])
        buckle.position = [0, 0, 0.13]
        localPelvis.addChild(buckle)

        // Pernas esquerda e direita (coxa + joelho + greva/bota)
        func buildLeg(sideX: Float) -> (hip: Entity, knee: Entity) {
            let hip = Entity()
            hip.position = [sideX, -0.04, 0]
            localPelvis.addChild(hip)

            let thigh = ModelEntity(mesh: .generateBox(width: 0.16, height: 0.44, depth: 0.18, cornerRadius: 0.05), materials: [chainmailMat])
            thigh.position = [0, -0.22, 0]
            hip.addChild(thigh)

            let cuisse = ModelEntity(mesh: .generateBox(width: 0.175, height: 0.26, depth: 0.19, cornerRadius: 0.05), materials: [localArmorMat])
            cuisse.position = [0, -0.20, 0.01]
            hip.addChild(cuisse)

            let knee = Entity()
            knee.position = [0, -0.44, 0]
            hip.addChild(knee)

            let poleyn = ModelEntity(mesh: .generateSphere(radius: 0.095), materials: [localArmorMat])
            poleyn.position = [0, 0.0, 0.03]
            knee.addChild(poleyn)

            let greave = ModelEntity(mesh: .generateBox(width: 0.14, height: 0.38, depth: 0.15, cornerRadius: 0.04), materials: [localArmorMat])
            greave.position = [0, -0.20, 0]
            knee.addChild(greave)

            let boot = ModelEntity(mesh: .generateBox(width: 0.14, height: 0.10, depth: 0.25, cornerRadius: 0.03), materials: [leatherMat])
            boot.position = [0, -0.39, 0.05]
            knee.addChild(boot)

            return (hip, knee)
        }

        let leftLeg = buildLeg(sideX: -0.12)
        leftHipJoint = leftLeg.hip
        leftKneeJoint = leftLeg.knee

        let rightLeg = buildLeg(sideX: 0.12)
        rightHipJoint = rightLeg.hip
        rightKneeJoint = rightLeg.knee

        // Coluna e Peitoral Blindado
        let localSpine = Entity()
        localSpine.position = [0, 0.06, 0]
        localPelvis.addChild(localSpine)
        spineJoint = localSpine

        let breastplate = ModelEntity(
            mesh: .generateBox(width: 0.46, height: 0.52, depth: 0.28, cornerRadius: 0.08),
            materials: [localArmorMat]
        )
        breastplate.position = [0, 0.28, 0]
        localSpine.addChild(breastplate)
        builtArmorPieces.append(breastplate)

        // Faixa peitoral e brasão de Valdren em Éter/ouro
        let tabard = ModelEntity(mesh: .generateBox(width: 0.24, height: 0.48, depth: 0.30, cornerRadius: 0.02), materials: [capeMat])
        tabard.position = [0, 0.24, 0]
        localSpine.addChild(tabard)

        let chestCrest = ModelEntity(mesh: .generateBox(width: 0.12, height: 0.12, depth: 0.04, cornerRadius: 0.01), materials: [goldMat])
        chestCrest.position = [0, 0.34, 0.15]
        chestCrest.orientation = simd_quatf(angle: .pi / 4.0, axis: [0, 0, 1])
        localSpine.addChild(chestCrest)

        // Cabeça e gorjal de aço
        let gorget = ModelEntity(mesh: .generateBox(width: 0.24, height: 0.09, depth: 0.20, cornerRadius: 0.04), materials: [localArmorMat])
        gorget.position = [0, 0.56, 0]
        localSpine.addChild(gorget)

        headJoint = Entity()
        headJoint.position = [0, 0.61, 0]
        localSpine.addChild(headJoint)

        let headMesh = ModelEntity(mesh: .generateSphere(radius: 0.135), materials: [skinMat])
        headMesh.scale = [0.92, 1.08, 0.96]
        headMesh.position = [0, 0.13, 0]
        headJoint.addChild(headMesh)

        let hairCrown = ModelEntity(mesh: .generateSphere(radius: 0.145), materials: [hairMat])
        hairCrown.scale = [0.98, 0.92, 1.04]
        hairCrown.position = [0, 0.17, -0.02]
        headJoint.addChild(hairCrown)

        // Diadema / proteção frontal de aço do Guardião
        let browBand = ModelEntity(mesh: .generateBox(width: 0.24, height: 0.055, depth: 0.24, cornerRadius: 0.02), materials: [localArmorMat])
        browBand.position = [0, 0.20, 0.01]
        headJoint.addChild(browBand)

        // Braços esquerdo (Escudo) e direito (Espada)
        func buildArm(sideX: Float) -> (shoulder: Entity, elbow: Entity, handSocket: Entity) {
            let shoulder = Entity()
            shoulder.position = [sideX, 0.48, 0]
            localSpine.addChild(shoulder)

            let pauldron = ModelEntity(mesh: .generateSphere(radius: 0.135), materials: [localArmorMat])
            pauldron.scale = [1.15, 0.82, 1.08]
            pauldron.position = [sideX > 0 ? 0.04 : -0.04, 0.03, 0]
            shoulder.addChild(pauldron)
            builtArmorPieces.append(pauldron)

            let pauldronRim = ModelEntity(mesh: .generateBox(width: 0.22, height: 0.04, depth: 0.22, cornerRadius: 0.02), materials: [goldMat])
            pauldronRim.position = [sideX > 0 ? 0.04 : -0.04, -0.04, 0]
            shoulder.addChild(pauldronRim)

            let upperArm = ModelEntity(mesh: .generateBox(width: 0.12, height: 0.30, depth: 0.12, cornerRadius: 0.04), materials: [chainmailMat])
            upperArm.position = [0, -0.15, 0]
            shoulder.addChild(upperArm)

            let elbow = Entity()
            elbow.position = [0, -0.30, 0]
            shoulder.addChild(elbow)

            let vambrace = ModelEntity(mesh: .generateBox(width: 0.115, height: 0.28, depth: 0.115, cornerRadius: 0.035), materials: [localArmorMat])
            vambrace.position = [0, -0.14, 0]
            elbow.addChild(vambrace)
            builtArmorPieces.append(vambrace)

            let gauntlet = ModelEntity(mesh: .generateSphere(radius: 0.068), materials: [leatherMat])
            gauntlet.position = [0, -0.30, 0]
            elbow.addChild(gauntlet)

            let socket = Entity()
            socket.position = [0, -0.30, 0.02]
            elbow.addChild(socket)

            return (shoulder, elbow, socket)
        }

        let leftArm = buildArm(sideX: -0.29)
        leftShoulderJoint = leftArm.shoulder
        leftElbowJoint = leftArm.elbow
        shieldSocket = leftArm.handSocket

        let rightArm = buildArm(sideX: 0.29)
        rightShoulderJoint = rightArm.shoulder
        rightElbowJoint = rightArm.elbow
        swordSocket = rightArm.handSocket

        // Capa azul-petróleo articulada em dois segmentos
        capeUpperJoint = Entity()
        capeUpperJoint.position = [0, 0.50, -0.15]
        spineJoint.addChild(capeUpperJoint)

        let upperCapeMesh = ModelEntity(mesh: .generateBox(width: 0.46, height: 0.56, depth: 0.035, cornerRadius: 0.015), materials: [capeMat])
        upperCapeMesh.position = [0, -0.28, -0.02]
        capeUpperJoint.addChild(upperCapeMesh)

        capeLowerJoint = Entity()
        capeLowerJoint.position = [0, -0.54, -0.02]
        capeUpperJoint.addChild(capeLowerJoint)

        let lowerCapeMesh = ModelEntity(mesh: .generateBox(width: 0.54, height: 0.56, depth: 0.03, cornerRadius: 0.015), materials: [capeMat])
        lowerCapeMesh.position = [0, -0.28, 0]
        capeLowerJoint.addChild(lowerCapeMesh)

        let capeTrim = ModelEntity(mesh: .generateBox(width: 0.55, height: 0.05, depth: 0.036), materials: [goldMat])
        capeTrim.position = [0, -0.54, 0]
        capeLowerJoint.addChild(capeTrim)

        // ------------------------------------------------------------------
        // EQUIPAMENTOS SEPARÁVEIS CARREGADOS VIA ASSET MANAGER (USD)
        // ------------------------------------------------------------------
        if let sword = assetManager.instantiateModel(relativePath: "Models/Weapons/guardian_sword.usda") {
            sword.orientation = simd_quatf(angle: -0.15, axis: [1, 0, 0])
            swordSocket.addChild(sword)
        }
        if let shield = assetManager.instantiateModel(relativePath: "Models/Weapons/guardian_shield.usda") {
            shield.position = [-0.08, 0.08, 0.06]
            shield.orientation = simd_quatf(angle: -.pi * 0.42, axis: [0, 1, 0])
            shieldSocket.addChild(shield)
        }

        // Arco luminoso discreto de demonstração de ataque (oculto quando não está atacando)
        var slashMat = PhysicallyBasedMaterial()
        slashMat.baseColor = .init(tint: NSColor(red: 0.15, green: 0.88, blue: 0.94, alpha: 1))
        slashMat.emissiveColor = .init(color: NSColor(red: 0.15, green: 0.90, blue: 0.95, alpha: 1))
        slashMat.emissiveIntensity = 3.0
        slashMat.blending = .transparent(opacity: .init(floatLiteral: 0.55))
        swingArcEffect = ModelEntity(mesh: .generateBox(width: 1.35, height: 0.05, depth: 0.42, cornerRadius: 0.02), materials: [slashMat])
        swingArcEffect.position = [0.05, 1.12, 0.85]
        swingArcEffect.isEnabled = false
        facingPivot.addChild(swingArcEffect)

        // Anel de seleção em Éter no chão (identidade visual de Aetheryon_Conceito_3D.png)
        var ringMat = PhysicallyBasedMaterial()
        ringMat.baseColor = .init(tint: NSColor(red: 0.08, green: 0.80, blue: 0.85, alpha: 1))
        ringMat.emissiveColor = .init(color: NSColor(red: 0.08, green: 0.86, blue: 0.92, alpha: 1))
        ringMat.emissiveIntensity = 1.9
        ringMat.blending = .transparent(opacity: .init(floatLiteral: 0.58))

        selectionRing = Entity()
        let segMesh = MeshResource.generateBox(width: 0.19, height: 0.016, depth: 0.045)
        for i in 0..<24 {
            let a = Float(i) * (2.0 * .pi / 24.0)
            let seg = ModelEntity(mesh: segMesh, materials: [ringMat])
            seg.position = [cos(a) * 0.62, 0.032, sin(a) * 0.62]
            seg.orientation = simd_quatf(angle: -a + .pi * 0.5, axis: [0, 1, 0])
            selectionRing.addChild(seg)
        }
        root.addChild(selectionRing)

        // Pulso discreto de interação (F)
        var pulseMat = PhysicallyBasedMaterial()
        pulseMat.baseColor = .init(tint: NSColor(red: 0.88, green: 0.74, blue: 0.36, alpha: 1))
        pulseMat.emissiveColor = .init(color: NSColor(red: 0.95, green: 0.78, blue: 0.35, alpha: 1))
        pulseMat.emissiveIntensity = 2.4
        pulseMat.blending = .transparent(opacity: .init(floatLiteral: 0.45))
        interactPulseRing = ModelEntity(mesh: .generateBox(width: 1.5, height: 0.02, depth: 1.5, cornerRadius: 0.72), materials: [pulseMat])
        interactPulseRing.position = [0, 0.04, 0]
        interactPulseRing.isEnabled = false
        root.addChild(interactPulseRing)

        armorPieces = builtArmorPieces
    }

    /// Aplica a pose articular calculada pela máquina de estados ao esqueleto 3D do Guardião.
    public func apply(pose: GuardianSkeletonPose, position: Vec2, facingRadians: Double, elapsedTime: Float) {
        root.position = [Float(position.x), 0, Float(position.z)]
        facingPivot.orientation = simd_quatf(angle: Float(facingRadians), axis: [0, 1, 0])

        pelvisJoint.position.y = 0.92 + Float(pose.pelvisOffsetY)

        let spinePitchQ = simd_quatf(angle: Float(pose.spinePitch), axis: [1, 0, 0])
        let spineYawQ = simd_quatf(angle: Float(pose.spineYaw), axis: [0, 1, 0])
        spineJoint.orientation = spineYawQ * spinePitchQ
        headJoint.orientation = simd_quatf(angle: Float(pose.headYaw), axis: [0, 1, 0])

        leftHipJoint.orientation = simd_quatf(angle: Float(pose.leftHipPitch), axis: [1, 0, 0])
        rightHipJoint.orientation = simd_quatf(angle: Float(pose.rightHipPitch), axis: [1, 0, 0])
        leftKneeJoint.orientation = simd_quatf(angle: Float(pose.leftKneePitch), axis: [1, 0, 0])
        rightKneeJoint.orientation = simd_quatf(angle: Float(pose.rightKneePitch), axis: [1, 0, 0])

        leftShoulderJoint.orientation =
            simd_quatf(angle: Float(pose.leftShoulderRoll), axis: [0, 0, 1]) *
            simd_quatf(angle: Float(pose.leftShoulderPitch), axis: [1, 0, 0])
        leftElbowJoint.orientation = simd_quatf(angle: Float(pose.leftElbowPitch), axis: [1, 0, 0])

        rightShoulderJoint.orientation =
            simd_quatf(angle: Float(pose.rightShoulderRoll), axis: [0, 0, 1]) *
            simd_quatf(angle: Float(pose.rightShoulderPitch), axis: [1, 0, 0])
        rightElbowJoint.orientation = simd_quatf(angle: Float(pose.rightElbowPitch), axis: [1, 0, 0])

        capeUpperJoint.orientation = simd_quatf(angle: Float(pose.capeUpperPitch), axis: [1, 0, 0])
        capeLowerJoint.orientation = simd_quatf(angle: Float(pose.capeLowerPitch), axis: [1, 0, 0])

        // Efeito visual discreto de ataque de demonstração
        if pose.weaponSwingIntensity > 0.12 {
            swingArcEffect.isEnabled = true
            let s = Float(0.75 + pose.weaponSwingIntensity * 0.45)
            swingArcEffect.scale = [s, 1.0, s]
            swingArcEffect.orientation = simd_quatf(angle: Float(pose.spineYaw) * 0.8, axis: [0, 1, 0])
        } else {
            swingArcEffect.isEnabled = false
        }

        // Flash discreto de recebimento de dano (demo)
        let shouldFlash = pose.hitFlashIntensity > 0.25
        if shouldFlash != isShowingHitFlash {
            isShowingHitFlash = shouldFlash
            let targetMat = shouldFlash ? armorHitMaterial : armorNormalMaterial
            for piece in armorPieces {
                piece.model?.materials = [targetMat]
            }
        }

        // Pulso discreto de interação (F)
        if pose.interactGlowIntensity > 0.10 {
            interactPulseRing.isEnabled = true
            let s = Float(0.6 + pose.interactGlowIntensity * 0.75)
            interactPulseRing.scale = [s, 1.0, s]
        } else {
            interactPulseRing.isEnabled = false
        }

        selectionRing.orientation = simd_quatf(angle: elapsedTime * 0.48, axis: [0, 1, 0])
    }
}
