import AppKit
import RealityKit
import AetheryonCore
import AetheryonWorld

/// Referência para elementos animáveis e oclusíveis montados na cena 3D.
@MainActor
public final class ValdrenBuiltScene {
    public let rootAnchor: AnchorEntity
    public let sunLight: DirectionalLight
    public let cameraEntity: PerspectiveCamera
    public let heroRoot: Entity
    public let heroBodyGroup: Entity
    public let leftLeg: Entity
    public let rightLeg: Entity
    public let heroCape: Entity
    public let selectionRing: Entity
    public let animatedLights: [(light: PointLight, kind: WorldPointLightDescriptor.Kind, baseIntensity: Float, phase: Float)]
    public let occludableProps: [(entity: ModelEntity, position: Vec2, opaqueMaterial: PhysicallyBasedMaterial, transparentMaterial: PhysicallyBasedMaterial)]

    init(
        rootAnchor: AnchorEntity,
        sunLight: DirectionalLight,
        cameraEntity: PerspectiveCamera,
        heroRoot: Entity,
        heroBodyGroup: Entity,
        leftLeg: Entity,
        rightLeg: Entity,
        heroCape: Entity,
        selectionRing: Entity,
        animatedLights: [(light: PointLight, kind: WorldPointLightDescriptor.Kind, baseIntensity: Float, phase: Float)],
        occludableProps: [(entity: ModelEntity, position: Vec2, opaqueMaterial: PhysicallyBasedMaterial, transparentMaterial: PhysicallyBasedMaterial)]
    ) {
        self.rootAnchor = rootAnchor
        self.sunLight = sunLight
        self.cameraEntity = cameraEntity
        self.heroRoot = heroRoot
        self.heroBodyGroup = heroBodyGroup
        self.leftLeg = leftLeg
        self.rightLeg = rightLeg
        self.heroCape = heroCape
        self.selectionRing = selectionRing
        self.animatedLights = animatedLights
        self.occludableProps = occludableProps
    }
}

/// Construtor procedural da cena 3D provisória do **Pátio de Valdren** em RealityKit.
/// Todos os modelos gerados aqui são protótipos geométricos temporários identificados conforme `ASSET_MANIFEST.md`.
@MainActor
public enum ValdrenSceneBuilder {

    public static func buildScene(zone: WorldZoneDefinition, enableShadows: Bool) -> ValdrenBuiltScene {
        let rootAnchor = AnchorEntity(world: .zero)

        // 1. Piso da praça, lajes modulares, rosa-dos-ventos de Éter, rio e ponte
        buildTerrainAndWater(into: rootAnchor)

        // 2. Módulos arquitetônicos e props provisórios definidos em AetheryonWorld
        var occludableProps: [(entity: ModelEntity, position: Vec2, opaqueMaterial: PhysicallyBasedMaterial, transparentMaterial: PhysicallyBasedMaterial)] = []

        for prop in zone.props {
            let opaqueMat = makeMaterial(for: prop.material, opacity: 1.0)
            let entity = makePropEntity(prop: prop, material: opaqueMat)
            rootAnchor.addChild(entity)

            if prop.occludesPlayer {
                let fadedMat = makeMaterial(for: prop.material, opacity: 0.28)
                occludableProps.append((
                    entity: entity,
                    position: prop.position.xz,
                    opaqueMaterial: opaqueMat,
                    transparentMaterial: fadedMat
                ))
            }
        }

        // 3. Iluminação principal (Sol direcional + preenchimento suave + luzes locais de braseiros e Éter)
        let sunLight = DirectionalLight()
        sunLight.light.color = NSColor(red: 1.0, green: 0.93, blue: 0.80, alpha: 1.0)
        sunLight.light.intensity = 2850
        if enableShadows {
            sunLight.shadow = DirectionalLightComponent.Shadow(maximumDistance: 65, depthBias: 1.2)
        }
        sunLight.look(at: [0, 0, 0], from: [-16, 24, -10], relativeTo: nil)
        rootAnchor.addChild(sunLight)

        // Luz de preenchimento fria para legibilidade das áreas sombreadas (sem sombra)
        let skyFill = DirectionalLight()
        skyFill.light.color = NSColor(red: 0.68, green: 0.82, blue: 0.92, alpha: 1.0)
        skyFill.light.intensity = 520
        skyFill.look(at: [0, 0, 0], from: [14, 14, 18], relativeTo: nil)
        rootAnchor.addChild(skyFill)

        var animatedLights: [(light: PointLight, kind: WorldPointLightDescriptor.Kind, baseIntensity: Float, phase: Float)] = []
        for (idx, desc) in zone.pointLights.enumerated() {
            let pt = PointLight()
            switch desc.kind {
            case .brazierFire:
                pt.light.color = NSColor(red: 1.0, green: 0.58, blue: 0.20, alpha: 1.0)
            case .etherLantern:
                pt.light.color = NSColor(red: 0.06, green: 0.80, blue: 0.84, alpha: 1.0)
            }
            pt.light.intensity = Float(desc.intensity)
            pt.light.attenuationRadius = Float(desc.attenuationRadius)
            pt.position = SIMD3(Float(desc.position.x), Float(desc.position.y), Float(desc.position.z))
            rootAnchor.addChild(pt)
            animatedLights.append((pt, desc.kind, Float(desc.intensity), Float(idx) * 1.37))
        }

        // 4. Personagem adulto proporcional (protótipo geométrico)
        let heroRig = buildHeroPrototype(at: zone.spawnPoint)
        rootAnchor.addChild(heroRig.root)

        // 5. Câmera isométrica elevada (FOV reduzido 26° conforme ADR-004)
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 26
        camera.camera.near = 0.5
        camera.camera.far = 160
        rootAnchor.addChild(camera)

        return ValdrenBuiltScene(
            rootAnchor: rootAnchor,
            sunLight: sunLight,
            cameraEntity: camera,
            heroRoot: heroRig.root,
            heroBodyGroup: heroRig.bodyGroup,
            leftLeg: heroRig.leftLeg,
            rightLeg: heroRig.rightLeg,
            heroCape: heroRig.cape,
            selectionRing: heroRig.selectionRing,
            animatedLights: animatedLights,
            occludableProps: occludableProps
        )
    }

    // MARK: - Terreno Modular, Rosa-dos-Ventos de Éter, Rio e Ponte

    private static func buildTerrainAndWater(into root: AnchorEntity) {
        // Base principal da praça de paralelepípedos de Valdren
        let plazaMat = makeMaterial(for: .cobblestonePlaza, opacity: 1.0)
        let plaza = ModelEntity(
            mesh: .generateBox(width: 25.0, height: 1.6, depth: 26.5),
            materials: [plazaMat]
        )
        plaza.position = [-2.5, -0.8, 0]
        root.addChild(plaza)

        // Grade modular sutil de lajes sobre a praça para reforçar leitura espacial isométrica
        var slabMat = PhysicallyBasedMaterial()
        slabMat.baseColor = .init(tint: NSColor(red: 0.42, green: 0.44, blue: 0.47, alpha: 1.0))
        slabMat.roughness = .init(floatLiteral: 0.88)
        let slabMesh = MeshResource.generateBox(width: 2.32, height: 0.03, depth: 2.32)
        for gx in -5...3 {
            for gz in -4...4 {
                if (gx + gz).isMultiple(of: 2) {
                    let slab = ModelEntity(mesh: slabMesh, materials: [slabMat])
                    slab.position = [Float(gx) * 2.45 - 0.8, 0.008, Float(gz) * 2.45]
                    root.addChild(slab)
                }
            }
        }

        // Rosa-dos-ventos central inspirada em Assets/Branding/Aetheryon_Conceito_3D.png
        let goldMat = makeMaterial(for: .goldAccent, opacity: 1.0)
        let etherMat = makeMaterial(for: .etherCrystalEmissive, opacity: 1.0)
        let darkStone = makeMaterial(for: .darkStoneWall, opacity: 1.0)

        let compassBase = ModelEntity(
            mesh: makeCylinderMesh(height: 0.03, radius: 2.25),
            materials: [darkStone]
        )
        compassBase.position = [0, 0.015, 0]
        root.addChild(compassBase)

        let compassRing = ModelEntity(
            mesh: makeCylinderMesh(height: 0.04, radius: 1.85),
            materials: [goldMat]
        )
        compassRing.position = [0, 0.02, 0]
        root.addChild(compassRing)

        let compassInner = ModelEntity(
            mesh: makeCylinderMesh(height: 0.046, radius: 1.55),
            materials: [darkStone]
        )
        compassInner.position = [0, 0.023, 0]
        root.addChild(compassInner)

        for i in 0..<4 {
            let ray = ModelEntity(
                mesh: .generateBox(width: 0.24, height: 0.052, depth: 3.4),
                materials: [goldMat]
            )
            ray.position = [0, 0.026, 0]
            ray.orientation = simd_quatf(angle: Float(i) * (.pi / 4.0), axis: [0, 1, 0])
            root.addChild(ray)
        }

        let compassCore = ModelEntity(
            mesh: makeCylinderMesh(height: 0.06, radius: 0.36),
            materials: [etherMat]
        )
        compassCore.position = [0, 0.03, 0]
        root.addChild(compassCore)

        // Leito do rio e água de Éter a leste (+X)
        let riverBed = ModelEntity(
            mesh: .generateBox(width: 14.0, height: 0.4, depth: 28.0),
            materials: [darkStone]
        )
        riverBed.position = [16.5, -2.4, 0]
        root.addChild(riverBed)

        let waterMat = makeMaterial(for: .riverWater, opacity: 1.0)
        let riverWater = ModelEntity(
            mesh: .generateBox(width: 13.8, height: 0.16, depth: 27.6),
            materials: [waterMat]
        )
        riverWater.position = [16.5, -1.45, 0]
        root.addChild(riverWater)

        // Margem leste distante (além da ponte)
        let eastBank = ModelEntity(
            mesh: .generateBox(width: 6.0, height: 1.6, depth: 26.5),
            materials: [plazaMat]
        )
        eastBank.position = [22.8, -0.8, 0]
        root.addChild(eastBank)

        // Tabuleiro e arcos da ponte de pedra sobre o rio
        let bridgeMat = makeMaterial(for: .lightStoneTrim, opacity: 1.0)
        let bridgeDeck = ModelEntity(
            mesh: .generateBox(width: 10.6, height: 0.42, depth: 5.2),
            materials: [plazaMat]
        )
        bridgeDeck.position = [14.9, -0.21, 0]
        root.addChild(bridgeDeck)

        for pillarX in [11.6, 15.0, 18.4] as [Float] {
            let pier = ModelEntity(
                mesh: .generateBox(width: 1.1, height: 2.1, depth: 5.0),
                materials: [bridgeMat]
            )
            pier.position = [pillarX, -1.25, 0]
            root.addChild(pier)
        }
    }

    // MARK: - Construção de Props e Telhados Inclinados

    private static func makePropEntity(prop: WorldPropDescriptor, material: PhysicallyBasedMaterial) -> ModelEntity {
        let sx = Float(prop.size.x)
        let sy = Float(prop.size.y)
        let sz = Float(prop.size.z)

        let mesh: MeshResource
        switch prop.shape {
        case .box:
            mesh = .generateBox(width: sx, height: sy, depth: sz, cornerRadius: min(sx, sy, sz) * 0.04)
        case .cylinder:
            mesh = makeCylinderMesh(height: sy, radius: max(sx, sz) * 0.5)
        case .sphere:
            mesh = .generateSphere(radius: 0.5)
        case .cone:
            mesh = makeConeMesh(height: sy, radius: max(sx, sz) * 0.5)
        case .roofPrism:
            mesh = generateGableRoofMesh(width: sx, height: sy, depth: sz)
        }

        let entity = ModelEntity(mesh: mesh, materials: [material])
        if prop.shape == .sphere {
            entity.scale = [sx, sy, sz]
        }
        entity.position = SIMD3(Float(prop.position.x), Float(prop.position.y), Float(prop.position.z))
        if abs(prop.rotationYRadians) > 1e-5 {
            entity.orientation = simd_quatf(angle: Float(prop.rotationYRadians), axis: [0, 1, 0])
        }
        return entity
    }

    private static func makeCylinderMesh(height: Float, radius: Float) -> MeshResource {
        if #available(macOS 15.0, *) {
            return .generateCylinder(height: height, radius: radius)
        }
        return .generateBox(width: radius * 2, height: height, depth: radius * 2, cornerRadius: radius * 0.45)
    }

    private static func makeConeMesh(height: Float, radius: Float) -> MeshResource {
        if #available(macOS 15.0, *) {
            return .generateCone(height: height, radius: radius)
        }
        return .generateBox(width: radius * 1.6, height: height, depth: radius * 1.6, cornerRadius: radius * 0.25)
    }

    /// Gera um telhado medieval de duas águas (prisma triangular) para casas em enxaimel.
    private static func generateGableRoofMesh(width: Float, height: Float, depth: Float) -> MeshResource {
        let hw = width * 0.5
        let hh = height * 0.5
        let hd = depth * 0.5

        // Vértices do prisma triangular com cumeeira ao longo do eixo X
        let p0 = SIMD3<Float>(-hw, -hh,  hd) // frente-esq
        let p1 = SIMD3<Float>( hw, -hh,  hd) // frente-dir
        let p2 = SIMD3<Float>( hw, -hh, -hd) // trás-dir
        let p3 = SIMD3<Float>(-hw, -hh, -hd) // trás-esq
        let r0 = SIMD3<Float>(-hw,  hh,   0) // cumeeira-esq
        let r1 = SIMD3<Float>( hw,  hh,   0) // cumeeira-dir

        let positions: [SIMD3<Float>] = [
            // Água frontal (+Z)
            p0, p1, r1, p0, r1, r0,
            // Água traseira (-Z)
            p2, p3, r0, p2, r0, r1,
            // Empena esquerda (-X)
            p3, p0, r0,
            // Empena direita (+X)
            p1, p2, r1,
            // Base inferior
            p3, p2, p1, p3, p1, p0
        ]

        var descriptor = MeshDescriptor(name: "proto_gable_roof")
        descriptor.positions = MeshBuffer(positions)
        let indices = Array(UInt32(0)..<UInt32(positions.count))
        descriptor.primitives = .triangles(indices)

        if let generated = try? MeshResource.generate(from: [descriptor]) {
            return generated
        }
        return .generateBox(width: width, height: height, depth: depth)
    }

    // MARK: - Personagem Adulto Proporcional (Protótipo Geométrico)

    private struct HeroRig {
        let root: Entity
        let bodyGroup: Entity
        let leftLeg: Entity
        let rightLeg: Entity
        let cape: Entity
        let selectionRing: Entity
    }

    private static func buildHeroPrototype(at spawn: Vec2) -> HeroRig {
        let root = Entity()
        root.position = [Float(spawn.x), 0, Float(spawn.z)]

        let bodyGroup = Entity()
        root.addChild(bodyGroup)

        // Materiais da paleta oficial: Prata (#BDC5CB), Grafite (#10161C), Éter (#087D83), Marfim (#E8E5DD)
        var armorMat = PhysicallyBasedMaterial()
        armorMat.baseColor = .init(tint: NSColor(red: 0.74, green: 0.77, blue: 0.80, alpha: 1.0))
        armorMat.metallic = .init(floatLiteral: 0.72)
        armorMat.roughness = .init(floatLiteral: 0.30)

        var darkLeatherMat = PhysicallyBasedMaterial()
        darkLeatherMat.baseColor = .init(tint: NSColor(red: 0.14, green: 0.16, blue: 0.19, alpha: 1.0))
        darkLeatherMat.roughness = .init(floatLiteral: 0.78)

        var capeMat = PhysicallyBasedMaterial()
        capeMat.baseColor = .init(tint: NSColor(red: 0.03, green: 0.49, blue: 0.51, alpha: 1.0))
        capeMat.roughness = .init(floatLiteral: 0.65)

        var skinMat = PhysicallyBasedMaterial()
        skinMat.baseColor = .init(tint: NSColor(red: 0.86, green: 0.74, blue: 0.64, alpha: 1.0))
        skinMat.roughness = .init(floatLiteral: 0.62)

        var hairMat = PhysicallyBasedMaterial()
        hairMat.baseColor = .init(tint: NSColor(red: 0.72, green: 0.58, blue: 0.34, alpha: 1.0))
        hairMat.roughness = .init(floatLiteral: 0.55)

        // Pernas (pivô na altura do quadril y = 0.82)
        let leftLegPivot = Entity()
        leftLegPivot.position = [-0.14, 0.82, 0]
        let leftLegMesh = ModelEntity(mesh: .generateBox(width: 0.19, height: 0.82, depth: 0.21, cornerRadius: 0.05), materials: [darkLeatherMat])
        leftLegMesh.position = [0, -0.41, 0]
        leftLegPivot.addChild(leftLegMesh)
        bodyGroup.addChild(leftLegPivot)

        let rightLegPivot = Entity()
        rightLegPivot.position = [0.14, 0.82, 0]
        let rightLegMesh = ModelEntity(mesh: .generateBox(width: 0.19, height: 0.82, depth: 0.21, cornerRadius: 0.05), materials: [darkLeatherMat])
        rightLegMesh.position = [0, -0.41, 0]
        rightLegPivot.addChild(rightLegMesh)
        bodyGroup.addChild(rightLegPivot)

        // Torso blindado (y = 0.82..1.44)
        let torso = ModelEntity(
            mesh: .generateBox(width: 0.48, height: 0.62, depth: 0.28, cornerRadius: 0.07),
            materials: [armorMat]
        )
        torso.position = [0, 1.13, 0]
        bodyGroup.addChild(torso)

        // Ombreiras de Valdren
        for xOffset in [-0.30, 0.30] as [Float] {
            let pauldron = ModelEntity(
                mesh: .generateSphere(radius: 0.14),
                materials: [armorMat]
            )
            pauldron.scale = [1.1, 0.85, 1.05]
            pauldron.position = [xOffset, 1.38, 0]
            bodyGroup.addChild(pauldron)

            let arm = ModelEntity(
                mesh: .generateBox(width: 0.14, height: 0.54, depth: 0.15, cornerRadius: 0.04),
                materials: [darkLeatherMat]
            )
            arm.position = [xOffset * 1.03, 1.08, 0.02]
            bodyGroup.addChild(arm)
        }

        // Cabeça e elmo/cabelo proporcional (altura total ~1.78m)
        let head = ModelEntity(mesh: .generateSphere(radius: 0.16), materials: [skinMat])
        head.position = [0, 1.62, 0]
        bodyGroup.addChild(head)

        let hair = ModelEntity(mesh: .generateSphere(radius: 0.168), materials: [hairMat])
        hair.position = [0, 1.65, -0.03]
        bodyGroup.addChild(hair)

        // Capa de Éter nas costas (-Z local, pois personagem olha para +Z local)
        let capePivot = Entity()
        capePivot.position = [0, 1.38, -0.15]
        let capeMesh = ModelEntity(
            mesh: .generateBox(width: 0.46, height: 1.08, depth: 0.05, cornerRadius: 0.02),
            materials: [capeMat]
        )
        capeMesh.position = [0, -0.54, -0.06]
        capeMesh.orientation = simd_quatf(angle: 0.14, axis: [1, 0, 0])
        capePivot.addChild(capeMesh)
        bodyGroup.addChild(capePivot)

        // Espada na mão direita (+X local) apontando sutilmente à frente
        let blade = ModelEntity(
            mesh: .generateBox(width: 0.05, height: 0.06, depth: 0.92, cornerRadius: 0.01),
            materials: [armorMat]
        )
        blade.position = [0.35, 0.92, 0.36]
        blade.orientation = simd_quatf(angle: -0.22, axis: [1, 0, 0])
        bodyGroup.addChild(blade)

        // Anel de seleção em Éter no chão (inspirado em Aetheryon_Conceito_3D.png)
        var ringMat = PhysicallyBasedMaterial()
        ringMat.baseColor = .init(tint: NSColor(red: 0.08, green: 0.80, blue: 0.85, alpha: 1.0))
        ringMat.emissiveColor = .init(color: NSColor(red: 0.08, green: 0.85, blue: 0.90, alpha: 1.0))
        ringMat.emissiveIntensity = 1.9
        ringMat.blending = .transparent(opacity: .init(floatLiteral: 0.65))

        let selectionRing = Entity()
        let ringSegments = 20
        let ringRadius: Float = 0.62
        let segMesh = MeshResource.generateBox(width: 0.21, height: 0.02, depth: 0.055)
        for i in 0..<ringSegments {
            let angle = Float(i) * (2.0 * .pi / Float(ringSegments))
            let seg = ModelEntity(mesh: segMesh, materials: [ringMat])
            seg.position = [cos(angle) * ringRadius, 0.035, sin(angle) * ringRadius]
            seg.orientation = simd_quatf(angle: -angle + .pi * 0.5, axis: [0, 1, 0])
            selectionRing.addChild(seg)
        }
        root.addChild(selectionRing)

        return HeroRig(
            root: root,
            bodyGroup: bodyGroup,
            leftLeg: leftLegPivot,
            rightLeg: rightLegPivot,
            cape: capePivot,
            selectionRing: selectionRing
        )
    }

    // MARK: - Paleta de Materiais PBR Provisórios

    private static func makeMaterial(for tag: WorldMaterialTag, opacity: Float) -> PhysicallyBasedMaterial {
        var mat = PhysicallyBasedMaterial()
        switch tag {
        case .cobblestonePlaza:
            mat.baseColor = .init(tint: NSColor(red: 0.37, green: 0.39, blue: 0.42, alpha: 1.0))
            mat.roughness = .init(floatLiteral: 0.86)
        case .darkStoneWall:
            mat.baseColor = .init(tint: NSColor(red: 0.33, green: 0.35, blue: 0.38, alpha: 1.0))
            mat.roughness = .init(floatLiteral: 0.82)
        case .lightStoneTrim:
            mat.baseColor = .init(tint: NSColor(red: 0.55, green: 0.56, blue: 0.55, alpha: 1.0))
            mat.roughness = .init(floatLiteral: 0.74)
        case .timberDark:
            mat.baseColor = .init(tint: NSColor(red: 0.24, green: 0.16, blue: 0.11, alpha: 1.0))
            mat.roughness = .init(floatLiteral: 0.82)
        case .plasterWarm:
            mat.baseColor = .init(tint: NSColor(red: 0.78, green: 0.74, blue: 0.66, alpha: 1.0))
            mat.roughness = .init(floatLiteral: 0.85)
        case .slateRoof:
            mat.baseColor = .init(tint: NSColor(red: 0.23, green: 0.25, blue: 0.29, alpha: 1.0))
            mat.roughness = .init(floatLiteral: 0.70)
        case .awningIvory:
            mat.baseColor = .init(tint: NSColor(red: 0.85, green: 0.80, blue: 0.69, alpha: 1.0))
            mat.roughness = .init(floatLiteral: 0.90)
        case .awningBurgundy:
            mat.baseColor = .init(tint: NSColor(red: 0.52, green: 0.16, blue: 0.16, alpha: 1.0))
            mat.roughness = .init(floatLiteral: 0.88)
        case .bannerEther:
            mat.baseColor = .init(tint: NSColor(red: 0.03, green: 0.44, blue: 0.47, alpha: 1.0))
            mat.roughness = .init(floatLiteral: 0.76)
        case .goldAccent:
            mat.baseColor = .init(tint: NSColor(red: 0.80, green: 0.66, blue: 0.32, alpha: 1.0))
            mat.metallic = .init(floatLiteral: 0.78)
            mat.roughness = .init(floatLiteral: 0.30)
        case .ironGate:
            mat.baseColor = .init(tint: NSColor(red: 0.15, green: 0.18, blue: 0.21, alpha: 1.0))
            mat.metallic = .init(floatLiteral: 0.75)
            mat.roughness = .init(floatLiteral: 0.42)
        case .woodCrate:
            mat.baseColor = .init(tint: NSColor(red: 0.42, green: 0.29, blue: 0.18, alpha: 1.0))
            mat.roughness = .init(floatLiteral: 0.84)
        case .foliageGreen:
            mat.baseColor = .init(tint: NSColor(red: 0.22, green: 0.38, blue: 0.20, alpha: 1.0))
            mat.roughness = .init(floatLiteral: 0.88)
        case .riverWater:
            mat.baseColor = .init(tint: NSColor(red: 0.04, green: 0.42, blue: 0.48, alpha: 1.0))
            mat.metallic = .init(floatLiteral: 0.15)
            mat.roughness = .init(floatLiteral: 0.09)
            mat.emissiveColor = .init(color: NSColor(red: 0.02, green: 0.18, blue: 0.22, alpha: 1.0))
            mat.emissiveIntensity = 0.45
        case .etherCrystalEmissive:
            mat.baseColor = .init(tint: NSColor(red: 0.05, green: 0.76, blue: 0.82, alpha: 1.0))
            mat.emissiveColor = .init(color: NSColor(red: 0.08, green: 0.88, blue: 0.94, alpha: 1.0))
            mat.emissiveIntensity = 2.6
            mat.roughness = .init(floatLiteral: 0.15)
        case .brazierFireEmissive:
            mat.baseColor = .init(tint: NSColor(red: 1.0, green: 0.62, blue: 0.18, alpha: 1.0))
            mat.emissiveColor = .init(color: NSColor(red: 1.0, green: 0.52, blue: 0.10, alpha: 1.0))
            mat.emissiveIntensity = 3.1
            mat.roughness = .init(floatLiteral: 0.2)
        }

        if opacity < 0.99 {
            mat.blending = .transparent(opacity: .init(floatLiteral: opacity))
        }
        return mat
    }
}
