import AppKit
import RealityKit
import AetheryonCore
import AetheryonWorld

/// Instância de prop gerenciada com suporte a LOD0/LOD1, culling e vento ambiental.
@MainActor
public final class ManagedSceneProp {
    public let container: Entity
    public let lod0Entity: Entity
    public var lod1Entity: Entity?
    public let lod1ModelRelativePath: String?
    public let position: Vec2
    public let baseRotationY: Float
    public let isDetailProp: Bool
    public let swaysInWind: Bool
    public let windPhase: Float
    public var usingLOD1: Bool = false

    init(
        container: Entity,
        lod0Entity: Entity,
        lod1Entity: Entity?,
        lod1ModelRelativePath: String?,
        position: Vec2,
        baseRotationY: Float,
        isDetailProp: Bool,
        swaysInWind: Bool,
        windPhase: Float
    ) {
        self.container = container
        self.lod0Entity = lod0Entity
        self.lod1Entity = lod1Entity
        self.lod1ModelRelativePath = lod1ModelRelativePath
        self.position = position
        self.baseRotationY = baseRotationY
        self.isDetailProp = isDetailProp
        self.swaysInWind = swaysInWind
        self.windPhase = windPhase
    }
}

/// Referência aos elementos da cena 3D de Valdren para iluminação, ciclo dia/noite, partículas, LOD e oclusão.
@MainActor
public final class ValdrenBuiltScene {
    public let rootAnchor: AnchorEntity
    public let sunLight: DirectionalLight
    public let skyFillLight: DirectionalLight
    public let cameraEntity: PerspectiveCamera
    public let guardianRig: GuardianCharacterRig
    public let animatedLights: [(light: PointLight, kind: WorldPointLightDescriptor.Kind, baseIntensity: Float, phase: Float)]
    public let occludableItems: [(entity: Entity, position: Vec2, radius: Double)]
    public let managedProps: [ManagedSceneProp]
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
        managedProps: [ManagedSceneProp],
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
        self.managedProps = managedProps
        self.particleEmitters = particleEmitters
        self.riverWaterEntity = riverWaterEntity
    }
}

/// Construtor artístico da região jogável **Pátio de Valdren** (Fase 2B — v0.2.1).
@MainActor
public enum ValdrenSceneBuilder {

    public static func buildScene(
        zone: WorldZoneDefinition,
        settings: RendererSettings,
        assetManager: AetheryonAssetManager = .shared
    ) -> ValdrenBuiltScene {
        let rootAnchor = AnchorEntity(world: .zero)

        // 1. Terreno PBR 2K de paralelepípedos, rosa-dos-ventos, margens do rio e água animada
        let riverWaterEntity = buildTerrainAndRiver(into: rootAnchor, assetManager: assetManager)

        // 2. Modelos USDZ produzidos no Blender 4.5 LTS com LOD0 + LOD1
        var occludableItems: [(entity: Entity, position: Vec2, radius: Double)] = []
        var managedProps: [ManagedSceneProp] = []

        for (idx, prop) in zone.props.enumerated() {
            let container = Entity()
            container.name = prop.id
            container.position = SIMD3(Float(prop.position.x), Float(prop.position.y), Float(prop.position.z))
            container.scale = SIMD3(Float(prop.size.x), Float(prop.size.y), Float(prop.size.z))
            if abs(prop.rotationYRadians) > 1e-5 {
                container.orientation = simd_quatf(angle: Float(prop.rotationYRadians), axis: [0, 1, 0])
            }

            let lod0: Entity
            if let relPath = prop.modelRelativePath,
               let loaded = assetManager.instantiateModel(relativePath: relPath) {
                lod0 = loaded
            } else {
                let fallbackMat = assetManager.material(for: prop.material)
                lod0 = ModelEntity(mesh: .generateBox(width: 1, height: 1, depth: 1), materials: [fallbackMat])
            }
            container.addChild(lod0)

            // Carregamento progressivo de LOD1 sob demanda (evita dobrar consumo de RAM e tempo de boot)
            rootAnchor.addChild(container)
            managedProps.append(
                ManagedSceneProp(
                    container: container,
                    lod0Entity: lod0,
                    lod1Entity: nil,
                    lod1ModelRelativePath: prop.lod1ModelRelativePath,
                    position: prop.position.xz,
                    baseRotationY: Float(prop.rotationYRadians),
                    isDetailProp: prop.isDetailProp,
                    swaysInWind: prop.swaysInWind,
                    windPhase: Float(idx) * 0.83
                )
            )

            if prop.occludesPlayer {
                let rad = max(max(prop.size.x, prop.size.z) * 2.2, 2.8)
                occludableItems.append((entity: container, position: prop.position.xz, radius: rad))
            }
        }

        // 3. Iluminação solar, preenchimento ambiente e luzes locais (braseiros, Éter, janelas e forja)
        let sunLight = DirectionalLight()
        rootAnchor.addChild(sunLight)

        let skyFillLight = DirectionalLight()
        rootAnchor.addChild(skyFillLight)

        // Orçamento otimizado de luzes pontuais dinâmicas (máximo 4 luzes ativas para manter 60+ FPS em 1080p;
        // demais lanternas e janelas usam materiais emissivos PBR com custo zero de iluminação por pixel)
        var animatedLights: [(light: PointLight, kind: WorldPointLightDescriptor.Kind, baseIntensity: Float, phase: Float)] = []
        let prioritizedLights = Array(zone.pointLights.prefix(4))
        for (idx, desc) in prioritizedLights.enumerated() {
            let pt = PointLight()
            switch desc.kind {
            case .brazierFire, .forgeGlow:
                pt.light.color = NSColor(red: 1.0, green: 0.54, blue: 0.16, alpha: 1.0)
            case .etherLantern:
                pt.light.color = NSColor(red: 0.06, green: 0.82, blue: 0.88, alpha: 1.0)
            case .windowWarm:
                pt.light.color = NSColor(red: 1.0, green: 0.76, blue: 0.36, alpha: 1.0)
            }
            pt.light.intensity = Float(desc.intensity)
            pt.light.attenuationRadius = Float(desc.attenuationRadius)
            pt.position = SIMD3(Float(desc.position.x), Float(desc.position.y), Float(desc.position.z))
            rootAnchor.addChild(pt)
            animatedLights.append((pt, desc.kind, Float(desc.intensity), Float(idx) * 1.37))
        }

        // 4. Partículas Ambientais (motas de Éter, brasas, fumaça de chaminé/forja e névoa da cachoeira)
        let particleEmitters = buildAtmosphericParticles(into: rootAnchor, zone: zone, particleQuality: settings.particleQuality)

        // 5. Guardião Articulado
        let guardianRig = GuardianCharacterRig(at: zone.spawnPoint, assetManager: assetManager)
        rootAnchor.addChild(guardianRig.root)

        // 6. Câmera Isométrica Elevada (FOV reduzido 25°)
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 25
        camera.camera.near = 0.5
        camera.camera.far = 190
        rootAnchor.addChild(camera)

        let built = ValdrenBuiltScene(
            rootAnchor: rootAnchor,
            sunLight: sunLight,
            skyFillLight: skyFillLight,
            cameraEntity: camera,
            guardianRig: guardianRig,
            animatedLights: animatedLights,
            occludableItems: occludableItems,
            managedProps: managedProps,
            particleEmitters: particleEmitters,
            riverWaterEntity: riverWaterEntity
        )

        applyLightingPreset(settings.timeOfDay, shadowQuality: settings.shadowQuality, to: built, on: nil)
        return built
    }

    // MARK: - Iluminação por Horário do Dia e Ciclo Dinâmico Contínuo

    public static func applyLightingPreset(
        _ timeOfDay: TimeOfDayPreset,
        shadowQuality: ShadowQualityOption,
        to built: ValdrenBuiltScene,
        on arView: ARView?
    ) {
        let phase: Float
        switch timeOfDay {
        case .dawn: phase = 0.15
        case .noon: phase = 0.45
        case .sunset: phase = 0.75
        case .etherNight: phase = 0.96
        }
        applyDayNightPhase(phase, shadowQuality: shadowQuality, to: built, on: arView)
    }

    /// Aplica iluminação solar, ambiente e atmosfera para uma fase contínua do dia `0...1` (0=amanhecer, 0.45=meio-dia, 0.75=entardecer, 0.95=noite).
    public static func applyDayNightPhase(
        _ rawPhase: Float,
        shadowQuality: ShadowQualityOption,
        to built: ValdrenBuiltScene,
        on arView: ARView?
    ) {
        let phase = rawPhase.truncatingRemainder(dividingBy: 1.0)
        let sunArc = phase * .pi * 2.0
        let elevation = max(0.18, sin(phase * .pi) * 0.95)
        let sunX = -cos(sunArc) * 24.0
        let sunY = 9.0 + elevation * 20.0
        let sunZ = -12.0 + sin(sunArc * 0.5) * 14.0

        let isNight = phase > 0.84 || phase < 0.06
        let isWarm = (phase >= 0.06 && phase < 0.25) || (phase >= 0.65 && phase <= 0.84)

        let sunColor: NSColor
        let sunIntensity: Float
        let fillColor: NSColor
        let fillIntensity: Float
        let fogBackdrop: NSColor

        if isNight {
            sunColor = NSColor(red: 0.46, green: 0.72, blue: 0.88, alpha: 1.0)
            sunIntensity = 1150
            fillColor = NSColor(red: 0.12, green: 0.34, blue: 0.42, alpha: 1.0)
            fillIntensity = 480
            fogBackdrop = NSColor(red: 0.04, green: 0.07, blue: 0.11, alpha: 1.0)
        } else if isWarm {
            sunColor = NSColor(red: 1.0, green: 0.68, blue: 0.42, alpha: 1.0)
            sunIntensity = 2550
            fillColor = NSColor(red: 0.50, green: 0.54, blue: 0.76, alpha: 1.0)
            fillIntensity = 560
            fogBackdrop = NSColor(red: 0.13, green: 0.11, blue: 0.16, alpha: 1.0)
        } else {
            sunColor = NSColor(red: 1.0, green: 0.94, blue: 0.84, alpha: 1.0)
            sunIntensity = 3150
            fillColor = NSColor(red: 0.68, green: 0.82, blue: 0.94, alpha: 1.0)
            fillIntensity = 700
            fogBackdrop = NSColor(red: 0.08, green: 0.12, blue: 0.17, alpha: 1.0)
        }

        built.sunLight.light.color = sunColor
        built.sunLight.light.intensity = sunIntensity
        built.sunLight.look(at: [0, 0, 0], from: [sunX, sunY, sunZ], relativeTo: nil)

        if shadowQuality == .off {
            built.sunLight.shadow = nil
        } else {
            built.sunLight.shadow = DirectionalLightComponent.Shadow(
                maximumDistance: shadowQuality.maxShadowDistance,
                depthBias: shadowQuality == .high ? 0.9 : 1.4
            )
        }

        built.skyFillLight.light.color = fillColor
        built.skyFillLight.light.intensity = fillIntensity
        built.skyFillLight.look(at: [0, 0, 0], from: [16, 15, 18], relativeTo: nil)

        arView?.environment.background = .color(fogBackdrop)
    }

    // MARK: - Terreno PBR 2K, Rosa-dos-Ventos, Parapeitos e Rio de Éter

    private static func buildTerrainAndRiver(into root: AnchorEntity, assetManager: AetheryonAssetManager) -> ModelEntity {
        let darkStone = assetManager.material(for: .darkStoneWall, uvScale: [6, 6])
        let plazaBase = ModelEntity(mesh: .generateBox(width: 27.0, height: 1.8, depth: 28.5), materials: [darkStone])
        plazaBase.position = [-3.2, -0.92, 0]
        root.addChild(plazaBase)

        let cobbleTileMat = assetManager.material(for: .cobblestonePlaza, uvScale: [2.0, 2.0])
        let cobbleTileAlt = assetManager.material(for: .cobblestonePlaza, uvScale: [2.2, 2.2])
        let tileMesh = MeshResource.generateBox(width: 4.96, height: 0.04, depth: 4.96)
        for gx in -3...2 {
            for gz in -2...2 {
                let xCenter = Float(gx) * 5.0 - 0.2
                let zCenter = Float(gz) * 5.0
                if xCenter > 7.6 || xCenter < -15.5 { continue }
                let tile = ModelEntity(mesh: tileMesh, materials: [(gx + gz).isMultiple(of: 2) ? cobbleTileMat : cobbleTileAlt])
                tile.position = [xCenter, -0.015, zCenter]
                root.addChild(tile)
            }
        }

        // Parapeitos de pedra chanfrados na margem leste do pátio
        let trimMat = assetManager.material(for: .lightStoneTrim, uvScale: [1, 7])
        let parapetN = ModelEntity(mesh: .generateBox(width: 0.95, height: 1.15, depth: 10.6, cornerRadius: 0.04), materials: [trimMat])
        parapetN.position = [9.5, 0.56, -7.7]
        root.addChild(parapetN)
        let parapetS = ModelEntity(mesh: .generateBox(width: 0.95, height: 1.15, depth: 10.6, cornerRadius: 0.04), materials: [trimMat])
        parapetS.position = [9.5, 0.56, 7.7]
        root.addChild(parapetS)

        // Medalhão Monumental da Rosa-dos-Ventos de Valdren
        let compassMat = assetManager.pbrMaterial(
            textureSet: "compass_rose",
            fallbackTint: NSColor(red: 0.78, green: 0.66, blue: 0.32, alpha: 1),
            roughnessScalar: 0.42,
            metallicScalar: 0.58,
            emissiveColor: NSColor(red: 0.04, green: 0.28, blue: 0.30, alpha: 1),
            emissiveIntensity: 0.28
        )
        let compassSlab = ModelEntity(mesh: .generateBox(width: 4.6, height: 0.025, depth: 4.6, cornerRadius: 0.01), materials: [compassMat])
        compassSlab.position = [0, 0.012, 0]
        root.addChild(compassSlab)

        // Leito do rio, água PBR e margem leste natural além da ponte
        let mossyMat = assetManager.pbrMaterial(textureSet: "mossy_rock", fallbackTint: NSColor(red: 0.22, green: 0.26, blue: 0.24, alpha: 1), roughnessScalar: 0.88, uvScale: [4, 6])
        let riverBed = ModelEntity(mesh: .generateBox(width: 16.5, height: 0.5, depth: 34.0), materials: [mossyMat])
        riverBed.position = [16.5, -2.5, -2.0]
        root.addChild(riverBed)

        let waterMat = assetManager.material(for: .riverWater, uvScale: [3.2, 6.5])
        let riverWater = ModelEntity(mesh: .generateBox(width: 14.8, height: 0.14, depth: 32.0), materials: [waterMat])
        riverWater.position = [16.4, -1.42, -1.5]
        root.addChild(riverWater)

        let eastBank = ModelEntity(mesh: .generateBox(width: 9.0, height: 1.8, depth: 30.0), materials: [mossyMat])
        eastBank.position = [24.2, -0.90, 0]
        root.addChild(eastBank)

        return riverWater
    }

    // MARK: - Partículas Ambientais (Éter, Brasas, Fumaça de Chaminé/Forja e Névoa da Cachoeira)

    private static func buildAtmosphericParticles(
        into root: AnchorEntity,
        zone: WorldZoneDefinition,
        particleQuality: ParticleQualityOption
    ) -> [(entity: Entity, baseBirthRate: Float)] {
        var emitters: [(entity: Entity, baseBirthRate: Float)] = []
        guard #available(macOS 15.0, *) else { return emitters }
        let mult = particleQuality.rateMultiplier

        func addEmitter(pos: SIMD3<Float>, shape: ParticleEmitterComponent.EmitterShape, shapeSize: SIMD3<Float>, baseRate: Float, life: Double, size: Float, speed: Float, accel: SIMD3<Float>, startColor: NSColor, endColor: NSColor) {
            let entity = Entity()
            entity.position = pos
            var comp = ParticleEmitterComponent()
            comp.emitterShape = shape
            comp.emitterShapeSize = shapeSize
            comp.speed = speed
            comp.mainEmitter.birthRate = baseRate * mult
            comp.mainEmitter.lifeSpan = life
            comp.mainEmitter.size = size
            comp.mainEmitter.acceleration = accel
            comp.mainEmitter.color = .evolving(start: .single(startColor), end: .single(endColor))
            entity.components.set(comp)
            entity.isEnabled = mult > 0.01
            root.addChild(entity)
            emitters.append((entity, baseRate))
        }

        // 1. Motas de Éter no Pátio de Valdren
        addEmitter(
            pos: [0, 1.9, 0], shape: .box, shapeSize: [24, 3.6, 22],
            baseRate: 22.0, life: 5.5, size: 0.065, speed: 0.24, accel: [0.04, 0.08, 0.02],
            startColor: NSColor(red: 0.14, green: 0.88, blue: 0.92, alpha: 0.72),
            endColor: NSColor(red: 0.92, green: 0.80, blue: 0.44, alpha: 0.0)
        )

        // 2. Brasas quentes nos braseiros e na forja da Ferraria
        for light in zone.pointLights where light.kind == .brazierFire || light.kind == .forgeGlow {
            addEmitter(
                pos: [Float(light.position.x), Float(light.position.y) - 0.55, Float(light.position.z)],
                shape: .sphere, shapeSize: [0.45, 0.25, 0.45],
                baseRate: 26.0, life: 1.8, size: 0.075, speed: 0.85, accel: [0.12, 0.78, 0.05],
                startColor: NSColor(red: 1.0, green: 0.72, blue: 0.22, alpha: 0.95),
                endColor: NSColor(red: 0.85, green: 0.20, blue: 0.04, alpha: 0.0)
            )
        }

        // 3. Fumaça leve subindo da chaminé da Taverna e da Ferraria
        for smokePos in [SIMD3<Float>(4.4, 7.6, -6.3), SIMD3<Float>(-4.7, 6.2, 8.6)] {
            addEmitter(
                pos: smokePos, shape: .sphere, shapeSize: [0.45, 0.25, 0.45],
                baseRate: 9.0, life: 4.2, size: 0.46, speed: 0.42, accel: [0.22, 0.35, 0.08],
                startColor: NSColor(red: 0.62, green: 0.64, blue: 0.68, alpha: 0.26),
                endColor: NSColor(red: 0.72, green: 0.74, blue: 0.78, alpha: 0.0)
            )
        }

        // 4. Névoa e espuma na base da Cachoeira e ao longo do Rio de Éter
        addEmitter(
            pos: [16.2, -0.7, -12.6], shape: .box, shapeSize: [3.2, 0.9, 2.2],
            baseRate: 24.0, life: 2.8, size: 0.58, speed: 0.38, accel: [0.0, 0.24, 0.35],
            startColor: NSColor(red: 0.72, green: 0.92, blue: 0.95, alpha: 0.30),
            endColor: NSColor(red: 0.85, green: 0.96, blue: 0.98, alpha: 0.0)
        )

        return emitters
    }
}
