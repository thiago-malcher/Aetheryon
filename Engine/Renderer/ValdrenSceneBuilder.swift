import AppKit
import RealityKit
import AetheryonCore
import AetheryonWorld

/// Referência aos elementos da cena 3D de Valdren para iluminação dinâmica, partículas, oclusão e LOD/culling.
@MainActor
public final class ValdrenBuiltScene {
    public let rootAnchor: AnchorEntity
    public let sunLight: DirectionalLight
    public let skyFillLight: DirectionalLight
    public let cameraEntity: PerspectiveCamera
    public let guardianRig: GuardianCharacterRig
    public let animatedLights: [(light: PointLight, kind: WorldPointLightDescriptor.Kind, baseIntensity: Float, phase: Float)]
    public let occludableItems: [(entity: Entity, position: Vec2, radius: Double)]
    public let cullableProps: [(entity: Entity, position: Vec2, isDetailProp: Bool)]
    public let particleEmitters: [(entity: Entity, baseBirthRate: Float)]
    public let riverWaterEntity: ModelEntity?

    init(
        rootAnchor: AnchorEntity,
        sunLight: DirectionalLight,
        skyFillLight: DirectionalLight,
        cameraEntity: PerspectiveCamera,
        guardianRig: GuardianCharacterRig,
        animatedLights: [(light: PointLight, kind: WorldPointLightDescriptor.Kind, baseIntensity: Float, phase: Float)],
        occludableItems: [(entity: Entity, position: Vec2, radius: Double)],
        cullableProps: [(entity: Entity, position: Vec2, isDetailProp: Bool)],
        particleEmitters: [(entity: Entity, baseBirthRate: Float)],
        riverWaterEntity: ModelEntity?
    ) {
        self.rootAnchor = rootAnchor
        self.sunLight = sunLight
        self.skyFillLight = skyFillLight
        self.cameraEntity = cameraEntity
        self.guardianRig = guardianRig
        self.animatedLights = animatedLights
        self.occludableItems = occludableItems
        self.cullableProps = cullableProps
        self.particleEmitters = particleEmitters
        self.riverWaterEntity = riverWaterEntity
    }
}

/// Construtor profissional da região jogável **Pátio de Valdren** (Fase 2).
/// Combina modelos USD em cache (`AetheryonAssetManager`), texturas PBR de 5 canais,
/// iluminação por horário do dia, partículas ambientais RealityKit e personagem Guardião articulado.
@MainActor
public enum ValdrenSceneBuilder {

    public static func buildScene(
        zone: WorldZoneDefinition,
        settings: RendererSettings,
        assetManager: AetheryonAssetManager = .shared
    ) -> ValdrenBuiltScene {
        let rootAnchor = AnchorEntity(world: .zero)

        // 1. Terreno PBR de paralelepípedos, rosa-dos-ventos 1024x1024, margens naturais, rio e ponte
        let riverWaterEntity = buildTerrainRiverAndBridge(into: rootAnchor, assetManager: assetManager)

        // 2. Modelos USD modulares e props detalhados definidos em AetheryonWorld
        var occludableItems: [(entity: Entity, position: Vec2, radius: Double)] = []
        var cullableProps: [(entity: Entity, position: Vec2, isDetailProp: Bool)] = []

        for prop in zone.props {
            let entity = buildPropEntity(prop: prop, assetManager: assetManager)
            rootAnchor.addChild(entity)
            cullableProps.append((entity: entity, position: prop.position.xz, isDetailProp: prop.isDetailProp))

            if prop.occludesPlayer {
                let rad = max(max(prop.size.x, prop.size.z) * 0.55, 2.4)
                occludableItems.append((entity: entity, position: prop.position.xz, radius: rad))
            }
        }

        // 3. Motor de Iluminação (Sol direcional com sombras configuráveis + luz ambiente + luzes locais)
        let sunLight = DirectionalLight()
        rootAnchor.addChild(sunLight)

        let skyFillLight = DirectionalLight()
        rootAnchor.addChild(skyFillLight)

        var animatedLights: [(light: PointLight, kind: WorldPointLightDescriptor.Kind, baseIntensity: Float, phase: Float)] = []
        for (idx, desc) in zone.pointLights.enumerated() {
            let pt = PointLight()
            switch desc.kind {
            case .brazierFire:
                pt.light.color = NSColor(red: 1.0, green: 0.56, blue: 0.18, alpha: 1.0)
            case .etherLantern:
                pt.light.color = NSColor(red: 0.06, green: 0.82, blue: 0.88, alpha: 1.0)
            case .windowWarm:
                pt.light.color = NSColor(red: 1.0, green: 0.75, blue: 0.36, alpha: 1.0)
            }
            pt.light.intensity = Float(desc.intensity)
            pt.light.attenuationRadius = Float(desc.attenuationRadius)
            pt.position = SIMD3(Float(desc.position.x), Float(desc.position.y), Float(desc.position.z))
            rootAnchor.addChild(pt)
            animatedLights.append((pt, desc.kind, Float(desc.intensity), Float(idx) * 1.37))
        }

        // 4. Partículas Ambientais RealityKit (brasas nos braseiros, motas de Éter, névoa do rio)
        let particleEmitters = buildAtmosphericParticles(into: rootAnchor, zone: zone, particleQuality: settings.particleQuality)

        // 5. Personagem Principal Articulado — Guardião de Valdren
        let guardianRig = GuardianCharacterRig(at: zone.spawnPoint, assetManager: assetManager)
        rootAnchor.addChild(guardianRig.root)

        // 6. Câmera Isométrica Elevada (FOV reduzido 25° para excelente leitura tática e estética)
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 25
        camera.camera.near = 0.5
        camera.camera.far = 170
        rootAnchor.addChild(camera)

        let built = ValdrenBuiltScene(
            rootAnchor: rootAnchor,
            sunLight: sunLight,
            skyFillLight: skyFillLight,
            cameraEntity: camera,
            guardianRig: guardianRig,
            animatedLights: animatedLights,
            occludableItems: occludableItems,
            cullableProps: cullableProps,
            particleEmitters: particleEmitters,
            riverWaterEntity: riverWaterEntity
        )

        applyLightingPreset(settings.timeOfDay, shadowQuality: settings.shadowQuality, to: built, on: nil)
        return built
    }

    // MARK: - Motor de Iluminação por Horário do Dia

    public static func applyLightingPreset(
        _ timeOfDay: TimeOfDayPreset,
        shadowQuality: ShadowQualityOption,
        to built: ValdrenBuiltScene,
        on arView: ARView?
    ) {
        let sunColor: NSColor
        let sunIntensity: Float
        let sunFrom: SIMD3<Float>
        let fillColor: NSColor
        let fillIntensity: Float
        let fogBackdrop: NSColor

        switch timeOfDay {
        case .dawn:
            sunColor = NSColor(red: 1.0, green: 0.78, blue: 0.62, alpha: 1.0)
            sunIntensity = 2400
            sunFrom = [-22, 14, -14]
            fillColor = NSColor(red: 0.56, green: 0.68, blue: 0.86, alpha: 1.0)
            fillIntensity = 620
            fogBackdrop = NSColor(red: 0.12, green: 0.14, blue: 0.20, alpha: 1.0)

        case .noon:
            sunColor = NSColor(red: 1.0, green: 0.94, blue: 0.84, alpha: 1.0)
            sunIntensity = 3100
            sunFrom = [-16, 26, -11]
            fillColor = NSColor(red: 0.68, green: 0.82, blue: 0.94, alpha: 1.0)
            fillIntensity = 680
            fogBackdrop = NSColor(red: 0.08, green: 0.12, blue: 0.16, alpha: 1.0)

        case .sunset:
            sunColor = NSColor(red: 1.0, green: 0.64, blue: 0.36, alpha: 1.0)
            sunIntensity = 2650
            sunFrom = [-24, 12, 8]
            fillColor = NSColor(red: 0.48, green: 0.50, blue: 0.72, alpha: 1.0)
            fillIntensity = 520
            fogBackdrop = NSColor(red: 0.14, green: 0.11, blue: 0.15, alpha: 1.0)

        case .etherNight:
            sunColor = NSColor(red: 0.45, green: 0.72, blue: 0.88, alpha: 1.0)
            sunIntensity = 1050
            sunFrom = [14, 22, -16]
            fillColor = NSColor(red: 0.12, green: 0.32, blue: 0.40, alpha: 1.0)
            fillIntensity = 480
            fogBackdrop = NSColor(red: 0.04, green: 0.07, blue: 0.10, alpha: 1.0)
        }

        built.sunLight.light.color = sunColor
        built.sunLight.light.intensity = sunIntensity
        built.sunLight.look(at: [0, 0, 0], from: sunFrom, relativeTo: nil)

        if shadowQuality == .off {
            built.sunLight.shadow = nil
        } else {
            built.sunLight.shadow = DirectionalLightComponent.Shadow(
                maximumDistance: shadowQuality.maxShadowDistance,
                depthBias: shadowQuality == .high ? 1.0 : 1.5
            )
        }

        built.skyFillLight.light.color = fillColor
        built.skyFillLight.light.intensity = fillIntensity
        built.skyFillLight.look(at: [0, 0, 0], from: [16, 15, 18], relativeTo: nil)

        arView?.environment.background = .color(fogBackdrop)
    }

    // MARK: - Terreno PBR, Rosa-dos-Ventos, Margens Naturais, Rio e Ponte de Pedra

    private static func buildTerrainRiverAndBridge(into root: AnchorEntity, assetManager: AetheryonAssetManager) -> ModelEntity {
        // 1. Sub-base sólida da praça + grade modular de lajes com textura PBR cobblestone (UVs bem dimensionados)
        let darkStone = assetManager.material(for: .darkStoneWall, uvScale: [6, 6])
        let plazaBase = ModelEntity(mesh: .generateBox(width: 26.0, height: 1.8, depth: 27.6), materials: [darkStone])
        plazaBase.position = [-2.8, -0.92, 0]
        root.addChild(plazaBase)

        let cobbleTileMat = assetManager.material(for: .cobblestonePlaza, uvScale: [2.0, 2.0])
        let cobbleTileAlt = assetManager.material(for: .cobblestonePlaza, uvScale: [2.2, 2.2])
        let tileMesh = MeshResource.generateBox(width: 4.95, height: 0.04, depth: 4.95)
        for gx in -2...2 {
            for gz in -2...2 {
                let xCenter = Float(gx) * 5.0 - 2.4
                let zCenter = Float(gz) * 5.0
                if xCenter > 7.8 { continue }
                let tile = ModelEntity(mesh: tileMesh, materials: [(gx + gz).isMultiple(of: 2) ? cobbleTileMat : cobbleTileAlt])
                tile.position = [xCenter, -0.015, zCenter]
                root.addChild(tile)
            }
        }

        // Borda chanfrada da calçada ao longo da margem do rio
        let trimMat = assetManager.material(for: .lightStoneTrim, uvScale: [1, 8])
        let embankmentCap = ModelEntity(mesh: .generateBox(width: 1.2, height: 0.14, depth: 26.8), materials: [trimMat])
        embankmentCap.position = [9.6, -0.04, 0]
        root.addChild(embankmentCap)

        // 2. Medalhão Monumental da Rosa-dos-Ventos de Valdren (textura 1024x1024 PBR)
        let compassMat = assetManager.pbrMaterial(
            textureSet: "compass_rose",
            fallbackTint: NSColor(red: 0.78, green: 0.66, blue: 0.32, alpha: 1),
            roughnessScalar: 0.45,
            metallicScalar: 0.55,
            emissiveColor: NSColor(red: 0.04, green: 0.28, blue: 0.30, alpha: 1),
            emissiveIntensity: 0.25
        )
        let compassSlab = ModelEntity(mesh: .generateBox(width: 4.6, height: 0.025, depth: 4.6, cornerRadius: 0.01), materials: [compassMat])
        compassSlab.position = [0, 0.012, 0]
        root.addChild(compassSlab)

        // 3. Leito do rio, margens rochosas naturais e superfície de água PBR
        let riverBed = ModelEntity(mesh: .generateBox(width: 16.0, height: 0.5, depth: 29.0), materials: [darkStone])
        riverBed.position = [16.5, -2.5, 0]
        root.addChild(riverBed)

        let waterMat = assetManager.material(for: .riverWater, uvScale: [3.0, 6.0])
        let riverWater = ModelEntity(mesh: .generateBox(width: 14.4, height: 0.14, depth: 28.5), materials: [waterMat])
        riverWater.position = [16.4, -1.42, 0]
        root.addChild(riverWater)

        // Rochas naturais irregulares de leito de rio (sem padrão de tijolos)
        var rockMat = PhysicallyBasedMaterial()
        rockMat.baseColor = .init(tint: NSColor(red: 0.23, green: 0.26, blue: 0.27, alpha: 1))
        rockMat.roughness = .init(floatLiteral: 0.90)
        rockMat.metallic = .init(floatLiteral: 0.02)
        let rockCoords: [(Float, Float, Float, Float)] = [
            (10.5, -1.25, -9.8, 1.3), (10.7, -1.30, -6.2, 1.1), (10.4, -1.28, -3.5, 0.9),
            (10.6, -1.25,  3.8, 1.2), (10.5, -1.32,  7.4, 1.4), (10.8, -1.28, 10.6, 1.1),
            (19.6, -1.25, -8.5, 1.5), (19.5, -1.28, -4.4, 1.2), (19.7, -1.25,  5.2, 1.3),
            (19.5, -1.30,  9.4, 1.4)
        ]
        for (rx, ry, rz, rs) in rockCoords {
            let rock = ModelEntity(mesh: .generateSphere(radius: 0.55), materials: [rockMat])
            rock.scale = [rs * 1.1, rs * 0.65, rs * 1.3]
            rock.position = [rx, ry, rz]
            root.addChild(rock)
        }

        // Margem leste além da ponte com vegetação de encosta
        let eastBank = ModelEntity(mesh: .generateBox(width: 7.5, height: 1.8, depth: 27.6), materials: [cobbleTileMat])
        eastBank.position = [23.6, -0.90, 0]
        root.addChild(eastBank)

        // 4. Ponte de Pedra Arqueada sobre o Rio de Éter
        let bridgeDeckMat = assetManager.material(for: .cobblestonePlaza, uvScale: [3.2, 1.5])
        let bridgeDeck = ModelEntity(mesh: .generateBox(width: 11.2, height: 0.44, depth: 5.2), materials: [bridgeDeckMat])
        bridgeDeck.position = [15.0, -0.20, 0]
        root.addChild(bridgeDeck)

        // Pilares de pedra mergulhando no rio + ressaltos em arco sob a ponte
        let stoneArchMat = assetManager.material(for: .lightStoneTrim, uvScale: [1.2, 1.2])
        for pierX in [11.3, 15.0, 18.7] as [Float] {
            let pier = ModelEntity(mesh: .generateBox(width: 1.15, height: 2.35, depth: 5.25, cornerRadius: 0.08), materials: [stoneArchMat])
            pier.position = [pierX, -1.32, 0]
            root.addChild(pier)
            // Quebra-mar triangular na base do pilar
            let cutwater = ModelEntity(mesh: .generateBox(width: 0.85, height: 1.2, depth: 0.85), materials: [stoneArchMat])
            cutwater.position = [pierX, -1.42, 2.65]
            cutwater.orientation = simd_quatf(angle: .pi / 4.0, axis: [0, 1, 0])
            root.addChild(cutwater)
        }

        // Bordas de pedra em arco na lateral da ponte
        for spanX in [13.15, 16.85] as [Float] {
            let archKeystone = ModelEntity(mesh: .generateBox(width: 0.42, height: 0.56, depth: 5.45), materials: [stoneArchMat])
            archKeystone.position = [spanX, -0.30, 0]
            root.addChild(archKeystone)
        }

        return riverWater
    }

    // MARK: - Construção de Entidades Modulares (USD + Compostos)

    private static func buildPropEntity(prop: WorldPropDescriptor, assetManager: AetheryonAssetManager) -> Entity {
        if prop.shape == .usdModel, let relPath = prop.modelRelativePath,
           let loaded = assetManager.instantiateModel(relativePath: relPath) {
            loaded.name = prop.id
            loaded.position = SIMD3(Float(prop.position.x), Float(prop.position.y), Float(prop.position.z))
            loaded.scale = SIMD3(Float(prop.size.x), Float(prop.size.y), Float(prop.size.z))
            if abs(prop.rotationYRadians) > 1e-5 {
                loaded.orientation = simd_quatf(angle: Float(prop.rotationYRadians), axis: [0, 1, 0])
            }
            return loaded
        }

        if prop.shape == .marketStall {
            return buildMarketStall(prop: prop, assetManager: assetManager)
        }

        if prop.shape == .foliageCluster {
            return buildFoliageCluster(prop: prop, assetManager: assetManager)
        }

        // Fallback geométrico texturizado com PBR (ex.: muralha estendida, parapeitos, estandartes)
        let sx = Float(prop.size.x), sy = Float(prop.size.y), sz = Float(prop.size.z)
        let uvScale: SIMD2<Float> = prop.material == .bannerEther
            ? [1, 1]
            : [max(1.0, sx * 0.45), max(1.0, max(sy, sz) * 0.45)]
        let mat = assetManager.material(for: prop.material, uvScale: uvScale)

        let mesh: MeshResource
        switch prop.shape {
        case .cylinder:
            if #available(macOS 15.0, *) {
                mesh = .generateCylinder(height: sy, radius: max(sx, sz) * 0.5)
            } else {
                mesh = .generateBox(width: sx, height: sy, depth: sz, cornerRadius: min(sx, sz) * 0.4)
            }
        case .sphere:
            mesh = .generateSphere(radius: 0.5)
        default:
            mesh = .generateBox(width: sx, height: sy, depth: sz, cornerRadius: min(sx, sy, sz) * 0.03)
        }

        let entity = ModelEntity(mesh: mesh, materials: [mat])
        entity.name = prop.id
        if prop.shape == .sphere { entity.scale = [sx, sy, sz] }
        entity.position = SIMD3(Float(prop.position.x), Float(prop.position.y), Float(prop.position.z))
        if abs(prop.rotationYRadians) > 1e-5 {
            entity.orientation = simd_quatf(angle: Float(prop.rotationYRadians), axis: [0, 1, 0])
        }
        return entity
    }

    /// Banca de mercado medieval detalhada: 4 postes de carvalho, balcão de madeira,
    /// frascos alquímicos de Éter/poções e toldo inclinado de tecido listrado.
    private static func buildMarketStall(prop: WorldPropDescriptor, assetManager: AetheryonAssetManager) -> Entity {
        let group = Entity()
        group.name = prop.id
        group.position = SIMD3(Float(prop.position.x), Float(prop.position.y), Float(prop.position.z))
        group.orientation = simd_quatf(angle: Float(prop.rotationYRadians), axis: [0, 1, 0])

        let woodMat = assetManager.material(for: .timberDark, uvScale: [1.5, 1.5])
        let awningMat = assetManager.material(for: prop.material, uvScale: [1.0, 1.0])
        let etherBottleMat = assetManager.material(for: .etherCrystalEmissive)
        let goldMat = assetManager.material(for: .goldAccent)

        let w = Float(prop.size.x), d = Float(prop.size.z)
        // 4 postes de madeira
        for sx in [-w * 0.44, w * 0.44] as [Float] {
            for sz in [-d * 0.42, d * 0.42] as [Float] {
                let h: Float = sz < 0 ? 2.75 : 2.35
                let post = ModelEntity(mesh: .generateBox(width: 0.14, height: h, depth: 0.14), materials: [woodMat])
                post.position = [sx, h * 0.5, sz]
                group.addChild(post)
            }
        }
        // Balcão frontal e prateleira
        let counter = ModelEntity(mesh: .generateBox(width: w * 0.92, height: 0.95, depth: d * 0.52, cornerRadius: 0.03), materials: [woodMat])
        counter.position = [0, 0.48, d * 0.12]
        group.addChild(counter)

        let tableTop = ModelEntity(mesh: .generateBox(width: w * 0.98, height: 0.10, depth: d * 0.62, cornerRadius: 0.02), materials: [woodMat])
        tableTop.position = [0, 0.98, d * 0.12]
        group.addChild(tableTop)

        // Frascos alquímicos / mercadorias sobre o balcão
        for i in 0..<4 {
            let fx = -w * 0.30 + Float(i) * (w * 0.20)
            let bottle = ModelEntity(
                mesh: .generateSphere(radius: 0.11),
                materials: [i.isMultiple(of: 2) ? etherBottleMat : goldMat]
            )
            bottle.scale = [0.85, 1.35, 0.85]
            bottle.position = [fx, 1.16, d * 0.18]
            group.addChild(bottle)
        }

        // Toldo inclinado de tecido listrado
        let canopy = ModelEntity(mesh: .generateBox(width: w * 1.12, height: 0.12, depth: d * 1.18, cornerRadius: 0.03), materials: [awningMat])
        canopy.position = [0, 2.58, 0]
        canopy.orientation = simd_quatf(angle: 0.16, axis: [1, 0, 0])
        group.addChild(canopy)

        return group
    }

    /// Arbustos, tufos de grama e flores silvestres em camadas orgânicas.
    private static func buildFoliageCluster(prop: WorldPropDescriptor, assetManager: AetheryonAssetManager) -> Entity {
        let group = Entity()
        group.name = prop.id
        group.position = SIMD3(Float(prop.position.x), Float(prop.position.y), Float(prop.position.z))
        let sc = Float(prop.size.x)

        let leafMat = assetManager.material(for: .foliageGreen, uvScale: [1.5, 1.5])
        let offsets: [(SIMD3<Float>, Float)] = [
            ([0, 0.32, 0], 0.56),
            ([0.42, 0.24, 0.22], 0.42),
            ([-0.38, 0.22, -0.18], 0.44),
            ([0.15, 0.20, -0.38], 0.36)
        ]
        for (off, rad) in offsets {
            let clump = ModelEntity(mesh: .generateSphere(radius: rad * sc), materials: [leafMat])
            clump.scale = [1.15, 0.78, 1.10]
            clump.position = off * sc
            group.addChild(clump)
        }

        if prop.material == .flowerPurple {
            let flowerMat = assetManager.material(for: .flowerPurple)
            for i in 0..<6 {
                let a = Float(i) * (.pi / 3.0)
                let blossom = ModelEntity(mesh: .generateSphere(radius: 0.11 * sc), materials: [flowerMat])
                blossom.position = [cos(a) * 0.42 * sc, 0.52 * sc, sin(a) * 0.42 * sc]
                group.addChild(blossom)
            }
        }
        return group
    }

    // MARK: - Partículas Ambientais RealityKit (Brasas, Motas de Éter e Névoa do Rio)

    private static func buildAtmosphericParticles(
        into root: AnchorEntity,
        zone: WorldZoneDefinition,
        particleQuality: ParticleQualityOption
    ) -> [(entity: Entity, baseBirthRate: Float)] {
        var emitters: [(entity: Entity, baseBirthRate: Float)] = []
        guard #available(macOS 15.0, *) else { return emitters }
        let mult = particleQuality.rateMultiplier

        // 1. Motas etéreas suaves flutuando sobre o Pátio de Valdren
        do {
            let moteEntity = Entity()
            moteEntity.position = [0, 1.8, 0]
            var comp = ParticleEmitterComponent()
            comp.emitterShape = .box
            comp.emitterShapeSize = [22, 3.2, 20]
            comp.speed = 0.25
            comp.mainEmitter.birthRate = 22.0 * mult
            comp.mainEmitter.lifeSpan = 5.5
            comp.mainEmitter.size = 0.065
            comp.mainEmitter.acceleration = [0.04, 0.08, 0.02]
            comp.mainEmitter.color = .evolving(
                start: .single(NSColor(red: 0.15, green: 0.88, blue: 0.92, alpha: 0.75)),
                end: .single(NSColor(red: 0.92, green: 0.82, blue: 0.45, alpha: 0.0))
            )
            moteEntity.components.set(comp)
            root.addChild(moteEntity)
            emitters.append((moteEntity, 22.0))
        }

        // 2. Brasas quentes subindo dos braseiros do portão norte
        for light in zone.pointLights where light.kind == .brazierFire {
            let emberEntity = Entity()
            emberEntity.position = [Float(light.position.x), Float(light.position.y) - 0.55, Float(light.position.z)]
            var comp = ParticleEmitterComponent()
            comp.emitterShape = .sphere
            comp.emitterShapeSize = [0.45, 0.25, 0.45]
            comp.speed = 0.85
            comp.mainEmitter.birthRate = 28.0 * mult
            comp.mainEmitter.lifeSpan = 1.8
            comp.mainEmitter.size = 0.075
            comp.mainEmitter.acceleration = [0.12, 0.75, 0.06]
            comp.mainEmitter.color = .evolving(
                start: .single(NSColor(red: 1.0, green: 0.72, blue: 0.22, alpha: 0.95)),
                end: .single(NSColor(red: 0.85, green: 0.22, blue: 0.05, alpha: 0.0))
            )
            emberEntity.components.set(comp)
            root.addChild(emberEntity)
            emitters.append((emberEntity, 28.0))
        }

        // 3. Névoa leve e cintilações sobre o Rio de Éter
        do {
            let mistEntity = Entity()
            mistEntity.position = [15.5, -0.8, 0]
            var comp = ParticleEmitterComponent()
            comp.emitterShape = .box
            comp.emitterShapeSize = [8.5, 0.7, 22.0]
            comp.speed = 0.18
            comp.mainEmitter.birthRate = 18.0 * mult
            comp.mainEmitter.lifeSpan = 4.5
            comp.mainEmitter.size = 0.42
            comp.mainEmitter.acceleration = [0.0, 0.06, 0.14]
            comp.mainEmitter.color = .evolving(
                start: .single(NSColor(red: 0.28, green: 0.76, blue: 0.82, alpha: 0.22)),
                end: .single(NSColor(red: 0.55, green: 0.88, blue: 0.92, alpha: 0.0))
            )
            mistEntity.components.set(comp)
            root.addChild(mistEntity)
            emitters.append((mistEntity, 18.0))
        }

        return emitters
    }
}
