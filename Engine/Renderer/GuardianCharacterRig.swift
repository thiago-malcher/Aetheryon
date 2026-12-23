import AppKit
import RealityKit
import AetheryonCore
import AetheryonAnimation

/// Personagem 3D articulado original da classe **Guardião** (Fase 2B — v0.2.1).
///
/// Recursos implementados:
/// - Proporções humanas adultas (~1.82m) com rosto detalhado (olhos, íris Éter, sobrancelhas, nariz, cabelo e diadema de aço)
/// - Armadura medieval de aço forjado (mapas PBR 2K `forged_steel`) + couro curtido (`leather_brown`)
/// - Capa azul-petróleo (`#087D83`) articulada em dois segmentos com borda dourada
/// - Equipamentos separáveis produzidos no Blender 4.5 LTS (`guardian_sword.usdz` e `guardian_shield.usdz`)
///   com alternância real entre mão e bainha nas costas (`Equipar Arma`)
/// - Suporte completo às 12 animações da máquina de estados `CharacterAnimationController`.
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

    public let swordSocket: Entity
    public let backSwordSocket: Entity
    public let shieldSocket: Entity
    public let selectionRing: Entity
    public let swingArcEffect: ModelEntity
    public let blockWardEffect: ModelEntity
    public let interactPulseRing: ModelEntity

    private let armorNormalMaterial: PhysicallyBasedMaterial
    private let armorHitMaterial: PhysicallyBasedMaterial
    private var armorPieces: [ModelEntity] = []
    private var swordEntity: Entity?
    private var isShowingHitFlash = false
    private var isCurrentlyEquippedInHand = true

    public init(at spawn: Vec2, assetManager: AetheryonAssetManager) {
        root = Entity()
        root.name = "GuardianHeroRoot"
        root.position = [Float(spawn.x), 0, Float(spawn.z)]

        facingPivot = Entity()
        root.addChild(facingPivot)

        let localArmorMat = assetManager.pbrMaterial(
            textureSet: "forged_steel",
            fallbackTint: NSColor(red: 0.74, green: 0.78, blue: 0.82, alpha: 1),
            roughnessScalar: 0.25,
            metallicScalar: 0.90
        )
        armorNormalMaterial = localArmorMat

        var hitMat = localArmorMat
        hitMat.emissiveColor = .init(color: NSColor(red: 0.92, green: 0.16, blue: 0.14, alpha: 1))
        hitMat.emissiveIntensity = 1.35
        armorHitMaterial = hitMat

        let leatherMat = assetManager.pbrMaterial(
            textureSet: "leather_brown",
            fallbackTint: NSColor(red: 0.22, green: 0.15, blue: 0.10, alpha: 1),
            roughnessScalar: 0.72,
            metallicScalar: 0.04
        )

        var chainmailMat = PhysicallyBasedMaterial()
        chainmailMat.baseColor = .init(tint: NSColor(red: 0.21, green: 0.24, blue: 0.28, alpha: 1))
        chainmailMat.metallic = .init(floatLiteral: 0.68)
        chainmailMat.roughness = .init(floatLiteral: 0.48)

        var capeMat = PhysicallyBasedMaterial()
        capeMat.baseColor = .init(tint: NSColor(red: 0.03, green: 0.45, blue: 0.49, alpha: 1))
        capeMat.roughness = .init(floatLiteral: 0.70)

        let goldMat = assetManager.material(for: .goldAccent)
        let etherGemMat = assetManager.material(for: .etherCrystalEmissive)

        var skinMat = PhysicallyBasedMaterial()
        skinMat.baseColor = .init(tint: NSColor(red: 0.85, green: 0.71, blue: 0.60, alpha: 1))
        skinMat.roughness = .init(floatLiteral: 0.58)

        var hairMat = PhysicallyBasedMaterial()
        hairMat.baseColor = .init(tint: NSColor(red: 0.26, green: 0.19, blue: 0.13, alpha: 1))
        hairMat.roughness = .init(floatLiteral: 0.62)

        var scleraMat = PhysicallyBasedMaterial()
        scleraMat.baseColor = .init(tint: NSColor(red: 0.95, green: 0.94, blue: 0.92, alpha: 1))
        scleraMat.roughness = .init(floatLiteral: 0.18)

        var irisMat = PhysicallyBasedMaterial()
        irisMat.baseColor = .init(tint: NSColor(red: 0.06, green: 0.50, blue: 0.56, alpha: 1))
        irisMat.roughness = .init(floatLiteral: 0.14)

        var builtArmorPieces: [ModelEntity] = []

        // ------------------------------------------------------------------
        // ESQUELETO HIERÁRQUICO ADULTO (~1.82m)
        // ------------------------------------------------------------------
        let localPelvis = Entity()
        localPelvis.position = [0, 0.92, 0]
        facingPivot.addChild(localPelvis)
        pelvisJoint = localPelvis

        let belt = ModelEntity(mesh: .generateBox(width: 0.41, height: 0.14, depth: 0.27, cornerRadius: 0.04), materials: [leatherMat])
        localPelvis.addChild(belt)
        let buckle = ModelEntity(mesh: .generateBox(width: 0.10, height: 0.09, depth: 0.04, cornerRadius: 0.01), materials: [goldMat])
        buckle.position = [0, 0, 0.138]
        localPelvis.addChild(buckle)

        // Escarcelas (tassets) laterais blindadas
        for tx in [-0.14, 0.14] as [Float] {
            let tasset = ModelEntity(mesh: .generateBox(width: 0.14, height: 0.21, depth: 0.05, cornerRadius: 0.015), materials: [localArmorMat])
            tasset.position = [tx, -0.14, 0.13]
            tasset.orientation = simd_quatf(angle: -0.10, axis: [1, 0, 0])
            localPelvis.addChild(tasset)
            builtArmorPieces.append(tasset)
        }

        // Pernas esquerda e direita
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

            let poleyn = ModelEntity(mesh: .generateSphere(radius: 0.092), materials: [localArmorMat])
            poleyn.position = [0, 0.0, 0.03]
            knee.addChild(poleyn)

            let greave = ModelEntity(mesh: .generateBox(width: 0.14, height: 0.38, depth: 0.15, cornerRadius: 0.04), materials: [localArmorMat])
            greave.position = [0, -0.20, 0]
            knee.addChild(greave)

            let boot = ModelEntity(mesh: .generateBox(width: 0.14, height: 0.11, depth: 0.26, cornerRadius: 0.035), materials: [leatherMat])
            boot.position = [0, -0.39, 0.05]
            knee.addChild(boot)

            return (hip, knee)
        }

        let leftLeg = buildLeg(sideX: -0.125)
        leftHipJoint = leftLeg.hip
        leftKneeJoint = leftLeg.knee

        let rightLeg = buildLeg(sideX: 0.125)
        rightHipJoint = rightLeg.hip
        rightKneeJoint = rightLeg.knee

        // Coluna, Couraça e Bainha Dorsal
        let localSpine = Entity()
        localSpine.position = [0, 0.06, 0]
        localPelvis.addChild(localSpine)
        spineJoint = localSpine

        let breastplate = ModelEntity(mesh: .generateBox(width: 0.47, height: 0.53, depth: 0.29, cornerRadius: 0.09), materials: [localArmorMat])
        breastplate.position = [0, 0.28, 0]
        localSpine.addChild(breastplate)
        builtArmorPieces.append(breastplate)

        // Correia de couro transversal + tabardo azul-petróleo com brasão dourado
        let strap = ModelEntity(mesh: .generateBox(width: 0.07, height: 0.56, depth: 0.31, cornerRadius: 0.01), materials: [leatherMat])
        strap.position = [0, 0.28, 0]
        strap.orientation = simd_quatf(angle: 0.42, axis: [0, 0, 1])
        localSpine.addChild(strap)

        let tabard = ModelEntity(mesh: .generateBox(width: 0.22, height: 0.50, depth: 0.305, cornerRadius: 0.02), materials: [capeMat])
        tabard.position = [0, 0.24, 0]
        localSpine.addChild(tabard)

        let chestCrest = ModelEntity(mesh: .generateBox(width: 0.12, height: 0.12, depth: 0.04, cornerRadius: 0.01), materials: [goldMat])
        chestCrest.position = [0, 0.34, 0.155]
        chestCrest.orientation = simd_quatf(angle: .pi / 4.0, axis: [0, 0, 1])
        localSpine.addChild(chestCrest)

        // Socket dorsal para guardar a espada quando desarmado (Equipar Arma)
        let localBackSocket = Entity()
        localBackSocket.position = [0.10, 0.44, -0.22]
        localBackSocket.orientation = simd_quatf(angle: 2.45, axis: [0, 0, 1]) * simd_quatf(angle: .pi * 0.5, axis: [1, 0, 0])
        localSpine.addChild(localBackSocket)
        backSwordSocket = localBackSocket

        // Pescoço, Gorjal e Cabeça Detalhada (rosto, olhos, sobrancelhas, nariz, cabelo e diadema)
        let gorget = ModelEntity(mesh: .generateBox(width: 0.24, height: 0.09, depth: 0.20, cornerRadius: 0.04), materials: [localArmorMat])
        gorget.position = [0, 0.56, 0]
        localSpine.addChild(gorget)

        headJoint = Entity()
        headJoint.position = [0, 0.61, 0]
        localSpine.addChild(headJoint)

        let neckMesh = ModelEntity(mesh: .generateBox(width: 0.11, height: 0.10, depth: 0.11, cornerRadius: 0.04), materials: [skinMat])
        neckMesh.position = [0, 0.04, 0]
        headJoint.addChild(neckMesh)

        let headMesh = ModelEntity(mesh: .generateSphere(radius: 0.132), materials: [skinMat])
        headMesh.scale = [0.90, 1.08, 0.96]
        headMesh.position = [0, 0.145, 0]
        headJoint.addChild(headMesh)

        // Nariz, olhos (esclera + íris Éter) e sobrancelhas voltados para +Z (frente)
        let nose = ModelEntity(mesh: .generateBox(width: 0.028, height: 0.045, depth: 0.036, cornerRadius: 0.008), materials: [skinMat])
        nose.position = [0, 0.138, 0.122]
        headJoint.addChild(nose)

        for ex in [-0.042, 0.042] as [Float] {
            let sclera = ModelEntity(mesh: .generateSphere(radius: 0.017), materials: [scleraMat])
            sclera.scale = [1.0, 0.78, 0.72]
            sclera.position = [ex, 0.158, 0.108]
            headJoint.addChild(sclera)

            let iris = ModelEntity(mesh: .generateSphere(radius: 0.010), materials: [irisMat])
            iris.position = [ex, 0.158, 0.118]
            headJoint.addChild(iris)

            let brow = ModelEntity(mesh: .generateBox(width: 0.040, height: 0.011, depth: 0.016, cornerRadius: 0.003), materials: [hairMat])
            brow.position = [ex, 0.180, 0.114]
            brow.orientation = simd_quatf(angle: ex < 0 ? -0.10 : 0.10, axis: [0, 0, 1])
            headJoint.addChild(brow)
        }

        let hairCrown = ModelEntity(mesh: .generateSphere(radius: 0.142), materials: [hairMat])
        hairCrown.scale = [0.96, 0.92, 1.04]
        hairCrown.position = [0, 0.185, -0.024]
        headJoint.addChild(hairCrown)

        let hairBack = ModelEntity(mesh: .generateSphere(radius: 0.115), materials: [hairMat])
        hairBack.scale = [1.02, 0.96, 0.85]
        hairBack.position = [0, 0.115, -0.072]
        headJoint.addChild(hairBack)

        let browBand = ModelEntity(mesh: .generateBox(width: 0.242, height: 0.048, depth: 0.245, cornerRadius: 0.02), materials: [localArmorMat])
        browBand.position = [0, 0.210, 0.008]
        headJoint.addChild(browBand)

        let browGem = ModelEntity(mesh: .generateBox(width: 0.028, height: 0.036, depth: 0.024, cornerRadius: 0.004), materials: [etherGemMat])
        browGem.position = [0, 0.212, 0.130]
        headJoint.addChild(browGem)

        // Braços articulados
        func buildArm(sideX: Float) -> (shoulder: Entity, elbow: Entity, handSocket: Entity) {
            let shoulder = Entity()
            shoulder.position = [sideX, 0.48, 0]
            localSpine.addChild(shoulder)

            let pauldron = ModelEntity(mesh: .generateSphere(radius: 0.138), materials: [localArmorMat])
            pauldron.scale = [1.16, 0.82, 1.10]
            pauldron.position = [sideX > 0 ? 0.04 : -0.04, 0.03, 0]
            shoulder.addChild(pauldron)
            builtArmorPieces.append(pauldron)

            let pauldronRim = ModelEntity(mesh: .generateBox(width: 0.22, height: 0.036, depth: 0.22, cornerRadius: 0.02), materials: [goldMat])
            pauldronRim.position = [sideX > 0 ? 0.04 : -0.04, -0.04, 0]
            shoulder.addChild(pauldronRim)

            let upperArm = ModelEntity(mesh: .generateBox(width: 0.12, height: 0.30, depth: 0.12, cornerRadius: 0.04), materials: [chainmailMat])
            upperArm.position = [0, -0.15, 0]
            shoulder.addChild(upperArm)

            let elbow = Entity()
            elbow.position = [0, -0.30, 0]
            shoulder.addChild(elbow)

            let vambrace = ModelEntity(mesh: .generateBox(width: 0.116, height: 0.28, depth: 0.116, cornerRadius: 0.035), materials: [localArmorMat])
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
        capeUpperJoint.position = [0, 0.50, -0.16]
        localSpine.addChild(capeUpperJoint)

        let upperCapeMesh = ModelEntity(mesh: .generateBox(width: 0.46, height: 0.56, depth: 0.032, cornerRadius: 0.014), materials: [capeMat])
        upperCapeMesh.position = [0, -0.28, -0.02]
        capeUpperJoint.addChild(upperCapeMesh)

        capeLowerJoint = Entity()
        capeLowerJoint.position = [0, -0.54, -0.02]
        capeUpperJoint.addChild(capeLowerJoint)

        let lowerCapeMesh = ModelEntity(mesh: .generateBox(width: 0.55, height: 0.56, depth: 0.028, cornerRadius: 0.014), materials: [capeMat])
        lowerCapeMesh.position = [0, -0.28, 0]
        capeLowerJoint.addChild(lowerCapeMesh)

        let capeTrim = ModelEntity(mesh: .generateBox(width: 0.56, height: 0.05, depth: 0.035), materials: [goldMat])
        capeTrim.position = [0, -0.54, 0]
        capeLowerJoint.addChild(capeTrim)

        // ------------------------------------------------------------------
        // EQUIPAMENTOS SEPARÁVEIS EXPORTADOS PELO BLENDER 4.5 LTS (.usdz)
        // ------------------------------------------------------------------
        if let sword = assetManager.instantiateModel(relativePath: "Models/Weapons/guardian_sword.usdz") {
            sword.scale = [0.95, 0.95, 0.95]
            sword.orientation = simd_quatf(angle: .pi, axis: [0, 1, 0]) * simd_quatf(angle: -0.22, axis: [1, 0, 0])
            swordSocket.addChild(sword)
            swordEntity = sword
        }
        if let shield = assetManager.instantiateModel(relativePath: "Models/Weapons/guardian_shield.usdz") {
            shield.scale = [0.76, 0.76, 0.76]
            shield.position = [-0.08, 0.06, 0.10]
            shield.orientation = simd_quatf(angle: -0.35, axis: [0, 1, 0])
            shieldSocket.addChild(shield)
        }

        // Efeitos visuais discretos de demonstração (Ataque, Defesa com Escudo, Interação)
        var slashMat = PhysicallyBasedMaterial()
        slashMat.baseColor = .init(tint: NSColor(red: 0.15, green: 0.88, blue: 0.94, alpha: 1))
        slashMat.emissiveColor = .init(color: NSColor(red: 0.15, green: 0.90, blue: 0.95, alpha: 1))
        slashMat.emissiveIntensity = 3.0
        slashMat.blending = .transparent(opacity: .init(floatLiteral: 0.52))
        swingArcEffect = ModelEntity(mesh: .generateBox(width: 1.38, height: 0.045, depth: 0.42, cornerRadius: 0.02), materials: [slashMat])
        swingArcEffect.position = [0.05, 1.12, 0.85]
        swingArcEffect.isEnabled = false
        facingPivot.addChild(swingArcEffect)

        var wardMat = PhysicallyBasedMaterial()
        wardMat.baseColor = .init(tint: NSColor(red: 0.10, green: 0.78, blue: 0.88, alpha: 1))
        wardMat.emissiveColor = .init(color: NSColor(red: 0.12, green: 0.84, blue: 0.94, alpha: 1))
        wardMat.emissiveIntensity = 2.6
        wardMat.blending = .transparent(opacity: .init(floatLiteral: 0.34))
        blockWardEffect = ModelEntity(mesh: .generateBox(width: 1.05, height: 1.35, depth: 0.06, cornerRadius: 0.25), materials: [wardMat])
        blockWardEffect.position = [-0.15, 1.15, 0.62]
        blockWardEffect.isEnabled = false
        facingPivot.addChild(blockWardEffect)

        // Anel de seleção em Éter no chão
        var ringMat = PhysicallyBasedMaterial()
        ringMat.baseColor = .init(tint: NSColor(red: 0.08, green: 0.80, blue: 0.85, alpha: 1))
        ringMat.emissiveColor = .init(color: NSColor(red: 0.08, green: 0.86, blue: 0.92, alpha: 1))
        ringMat.emissiveIntensity = 1.9
        ringMat.blending = .transparent(opacity: .init(floatLiteral: 0.56))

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

    public func apply(pose: GuardianSkeletonPose, position: Vec2, facingRadians: Double, elapsedTime: Float) {
        root.position = [Float(position.x), 0, Float(position.z)]
        facingPivot.orientation = simd_quatf(angle: Float(facingRadians), axis: [0, 1, 0])

        pelvisJoint.position.y = 0.92 + Float(pose.pelvisOffsetY)
        pelvisJoint.orientation =
            simd_quatf(angle: Float(pose.pelvisRoll), axis: [0, 0, 1]) *
            simd_quatf(angle: Float(pose.pelvisPitch), axis: [1, 0, 0])

        spineJoint.orientation =
            simd_quatf(angle: Float(pose.spineYaw), axis: [0, 1, 0]) *
            simd_quatf(angle: Float(pose.spinePitch), axis: [1, 0, 0])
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

        // Alternância real da espada separável entre a mão direita e a bainha nas costas
        if pose.weaponEquipped != isCurrentlyEquippedInHand, let sword = swordEntity {
            isCurrentlyEquippedInHand = pose.weaponEquipped
            sword.removeFromParent()
            if pose.weaponEquipped {
                sword.position = .zero
                sword.orientation = simd_quatf(angle: .pi, axis: [0, 1, 0]) * simd_quatf(angle: -0.22, axis: [1, 0, 0])
                swordSocket.addChild(sword)
            } else {
                sword.position = .zero
                sword.orientation = .init()
                backSwordSocket.addChild(sword)
            }
        }

        if pose.weaponSwingIntensity > 0.12 {
            swingArcEffect.isEnabled = true
            let s = Float(0.75 + pose.weaponSwingIntensity * 0.45)
            swingArcEffect.scale = [s, 1.0, s]
            swingArcEffect.orientation = simd_quatf(angle: Float(pose.spineYaw) * 0.8, axis: [0, 1, 0])
        } else {
            swingArcEffect.isEnabled = false
        }

        blockWardEffect.isEnabled = pose.blockAuraIntensity > 0.15

        let shouldFlash = pose.hitFlashIntensity > 0.25
        if shouldFlash != isShowingHitFlash {
            isShowingHitFlash = shouldFlash
            let targetMat = shouldFlash ? armorHitMaterial : armorNormalMaterial
            for piece in armorPieces {
                piece.model?.materials = [targetMat]
            }
        }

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
