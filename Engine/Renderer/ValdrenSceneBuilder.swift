import AppKit
import ImageIO
import RealityKit
import AetheryonCore
import AetheryonWorld

/// Instância de prop gerenciada com suporte a LOD0/LOD1, culling e vento ambiental.
@MainActor
public final class ManagedSceneProp {
    public let boundingRadius: Double
    public let container: Entity
    public let lod0Entity: Entity
    public var lod1Entity: Entity?
    public let lod1ModelRelativePath: String?
    public let position: Vec2
    public let baseRotationY: Float
    public let isDetailProp: Bool
    public let swaysInWind: Bool
    public let windPhase: Float
    var requestedLOD = false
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
        let box = container.visualBounds(relativeTo: container.parent)
        boundingRadius = Double(simd_length(box.extents) * 0.5 + simd_distance(box.center, container.position))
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
    public let riverWaterEntity: Entity?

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
        riverWaterEntity: Entity?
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
            let originalPath = prop.id == "valdren_tavern_ne"
                ? "Models/Buildings/tavern032b.usdz" : prop.modelRelativePath
            let originalLOD = prop.id == "valdren_tavern_ne"
                ? "Models/Buildings/tavern032b_lod1.usdz" : prop.lod1ModelRelativePath
            // Fase 026: malhas novas onde disponíveis; manter os materiais originais do restante.
            // A repaletização 025 apagava brasões, mapas de cor e detalhes de vegetação.
            var selectedLOD1 = originalLOD
            if let path = originalPath, let modelName = art026Name(path),
               let rebuilt = assetManager.instantiateModel(relativePath: "Models/Art026/\(modelName).usdz") {
                lod0 = rebuilt
                selectedLOD1 = "Models/Art026/\(modelName)_lod1.usdz"
            } else if let path = originalPath,
                      let loaded = assetManager.instantiateModel(relativePath: path) {
                lod0 = loaded
            } else if let path = prop.modelRelativePath,
                      let loaded = assetManager.instantiateModel(relativePath: path) {
                lod0 = loaded
                selectedLOD1 = prop.lod1ModelRelativePath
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
                    lod1ModelRelativePath: selectedLOD1,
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

        // 6. Câmera Isométrica Cinematográfica (FOV 27°, inclinação 31° destacando fachadas e silhueta)
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 27
        camera.camera.near = 0.5
        camera.camera.far = 210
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
        let isNight = phase > 0.84 || phase < 0.06
        let isWarm = (phase >= 0.06 && phase < 0.25) || (phase >= 0.65 && phase <= 0.84)

        let sunX: Float
        let sunY: Float
        let sunZ: Float

        let sunColor: NSColor
        let sunIntensity: Float
        let fillColor: NSColor
        let fillIntensity: Float
        let fogBackdrop: NSColor
        let localLightMultiplier: Float

        if isNight {
            // Cena noturna atmosférica E perfeitamente legível (Fase 2E):
            // luar prateado frontal iluminando rosto/armadura/fachadas + HDRI azul-crepúsculo equilibrado + lanterna do herói.
            sunX = -14.0; sunY = 17.0; sunZ = 22.0
            sunColor = NSColor(red: 0.58, green: 0.76, blue: 1.0, alpha: 1.0)
            sunIntensity = 2180
            fillColor = NSColor(red: 0.22, green: 0.34, blue: 0.54, alpha: 1.0)
            fillIntensity = 380
            fogBackdrop = NSColor(red: 0.04, green: 0.08, blue: 0.16, alpha: 1.0)
            localLightMultiplier = 3.8
            built.guardianRig.nightLanternLight.light.intensity = 2200
            arView?.environment.lighting.intensityExponent = -0.55
        } else if isWarm {
            sunX = -28.0; sunY = 11.5; sunZ = 12.0
            sunColor = NSColor(red: 1.0, green: 0.65, blue: 0.34, alpha: 1.0)
            sunIntensity = 3650
            fillColor = NSColor(red: 0.34, green: 0.42, blue: 0.64, alpha: 1.0)
            fillIntensity = 95
            fogBackdrop = NSColor(red: 0.16, green: 0.12, blue: 0.16, alpha: 1.0)
            localLightMultiplier = 1.65
            built.guardianRig.nightLanternLight.light.intensity = 220
            arView?.environment.lighting.intensityExponent = -1.05
        } else {
            // Iluminação diurna cinematográfica de fim de tarde (chave solar quente baixa + sombras frias profundas — elimina aspecto plano!)
            sunX = -30.0; sunY = 23.5; sunZ = 16.0
            sunColor = NSColor(red: 1.0, green: 0.90, blue: 0.74, alpha: 1.0)
            sunIntensity = 3900
            fillColor = NSColor(red: 0.68, green: 0.79, blue: 0.95, alpha: 1.0)
            fillIntensity = 135
            fogBackdrop = NSColor(red: 0.18, green: 0.27, blue: 0.38, alpha: 1.0)
            localLightMultiplier = 0.85
            built.guardianRig.nightLanternLight.light.intensity = 0
            arView?.environment.lighting.intensityExponent = -1.0
        }

        for item in built.animatedLights {
            item.light.light.intensity = item.baseIntensity * localLightMultiplier
        }

        built.sunLight.light.color = sunColor
        built.sunLight.light.intensity = sunIntensity
        built.sunLight.look(at: [0, 0, 0], from: [sunX, sunY, sunZ], relativeTo: nil)

        if shadowQuality == .off || CommandLine.arguments.contains("--no-shadows") {
            built.sunLight.shadow = nil
            built.sunLight.components.remove(DirectionalLightComponent.Shadow.self)
        } else {
            built.sunLight.shadow = DirectionalLightComponent.Shadow(
                maximumDistance: shadowQuality.maxShadowDistance,
                depthBias: shadowQuality == .high ? 0.65 : 1.1
            )
        }

        built.skyFillLight.light.color = fillColor
        built.skyFillLight.light.intensity = fillIntensity
        built.skyFillLight.look(at: [0, 0, 0], from: [16, 15, 18], relativeTo: nil)

        arView?.environment.background = .color(fogBackdrop)
    }

    /// Carrega e aplica mapa HDRI CC0 real (Poly Haven 2K `.hdr`) na iluminação baseada em imagem (IBL) do RealityKit.
    public static func applyHDRIEnvironment(
        for timeOfDay: TimeOfDayPreset,
        on arView: ARView,
        assetManager: AetheryonAssetManager = .shared
    ) {
        guard #available(macOS 15.0, *) else { return }
        let fileName: String
        switch timeOfDay {
        case .noon: fileName = "valdren_day_cc0.hdr"
        case .dawn, .sunset: fileName = "valdren_sunset_cc0.hdr"
        case .etherNight: fileName = "valdren_night_cc0.hdr"
        }
        let hdrURL = assetManager.assetsRootURL.appendingPathComponent("Lighting").appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: hdrURL.path) else { return }

        Task {
            guard let src = CGImageSourceCreateWithURL(hdrURL as CFURL, nil),
                  let cgImg = CGImageSourceCreateImageAtIndex(src, 0, nil),
                  let env = try? await EnvironmentResource(equirectangular: cgImg) else {
                return
            }
            await MainActor.run {
                arView.environment.lighting.resource = env
            }
        }
    }

    // MARK: - Terreno Orgânico Contínuo CC0 (Sem Tabuleiro), Mosaico Integrado e Rio de Éter

    private static func art026Name(_ path: String) -> String? {
        switch path {
        case "Models/Buildings/valdren_timber_house.usdz": return "valdren_026_house"
        case "Models/Buildings/valdren_smithy.usdz": return "valdren_026_smithy"
        case "Models/Props/valdren_market_stall_ivory.usdz": return "valdren_026_market_teal"
        case "Models/Props/valdren_market_stall_burgundy.usdz": return "valdren_026_market_red"
        case "Models/Props/valdren_fountain.usdz": return "valdren_026_fountain"
        case "Models/Props/valdren_ether_lantern.usdz": return "valdren_026_lantern"
        case "Models/Environment/valdren_gatehouse.usdz": return "valdren_026_gatehouse"
        case "Models/Environment/valdren_stone_bridge.usdz": return "valdren_026_bridge"
        default: return nil
        }
    }

    private static func buildTerrainAndRiver(into root: AnchorEntity, assetManager: AetheryonAssetManager) -> Entity {
        if let ground = assetManager.instantiateModel(relativePath: "Models/Environment/valdren_ground.usdz") {
            root.addChild(ground)
        } else {
            let fallback = ModelEntity(mesh: .generateBox(width: 27, height: 1.8, depth: 28.5), materials: [assetManager.material(for: .cobblestonePlaza)])
            fallback.position = [-3.2, -0.92, 0]
            root.addChild(fallback)
        }
        if let surround = assetManager.instantiateModel(relativePath: "Models/Stylized025/Environment/valdren_surround_025.usdz") {
            root.addChild(surround)
        }
        let stone = assetManager.pbrMaterial(textureSet: "castle_stone_cc0", fallbackTint: NSColor(red: 0.52, green: 0.45, blue: 0.35, alpha: 1), roughnessScalar: 0.83, uvScale: [1, 5])
        for z in [Float(-7.7), Float(7.7)] {
            let wall = ModelEntity(mesh: .generateBox(width: 0.95, height: 1.02, depth: 10.6, cornerRadius: 0.06), materials: [stone])
            wall.position = [9.5, 0.51, z]
            root.addChild(wall)
            let coping = ModelEntity(mesh: .generateBox(width: 1.10, height: 0.19, depth: 10.65, cornerRadius: 0.05), materials: [stone])
            coping.position = [9.5, 1.04, z]
            root.addChild(coping)
        }
        // Superfície opaca contínua. Nada de alpha que revela o vazio do canal.
        var water = PhysicallyBasedMaterial()
        water.baseColor = .init(tint: NSColor(red: 0.045, green: 0.37, blue: 0.39, alpha: 1))
        water.roughness = .init(floatLiteral: 0.18)
        water.metallic = .init(floatLiteral: 0.16)
        if let normal = assetManager.texture(named: "natural_water_normal.png", semantic: .normal) {
            water.normal = .init(texture: .init(normal))
            water.textureCoordinateTransform = .init(scale: [1.7, 12])
        }
        // Ondulação de baixa frequência e corrente irregular sob o mapa de normais.
        var mesh = MeshDescriptor(name: "Corrente de Valdren")
        var points: [SIMD3<Float>] = []
        var uv: [SIMD2<Float>] = []
        var indices: [UInt32] = []
        for row in 0...240 {
            for col in 0...26 {
                let x = Float(col) / 2 - 6.5
                let z = Float(row) / 2 - 60
                let h = 0.038 * sin(x * 1.2 + z * 1.7) + 0.024 * cos(z * 2.5 - x)
                points.append([x, 0.06 + h, z])
                uv.append([(x + sin(z * 0.72 + x * 0.43) * 0.61) / 13,
                           (z + cos(x * 0.88 + z * 0.38) * 0.75) / 120])
                if row < 240 && col < 26 {
                    let i = UInt32(row * 27 + col)
                    indices += [i, i+27, i+1, i+1, i+27, i+28]
                }
            }
        }
        mesh.positions = .init(points)
        mesh.textureCoordinates = .init(uv)
        mesh.primitives = .triangles(indices)
        let river = (try? MeshResource.generate(from: [mesh])) ?? .generatePlane(width: 13, depth: 120)
        let surface = ModelEntity(mesh: river, materials: [water])
        surface.name = "ValdrenRiver025"
        surface.position = [15.4, -1.42, 0]
        root.addChild(surface)
        return surface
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
