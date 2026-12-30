import AppKit
import Foundation
import Metal
import RealityKit
import AetheryonCore
import AetheryonWorld

/// Formatos de modelos 3D reconhecidos pelo pipeline do Aetheryon.
public enum SupportedModelFormat: String, CaseIterable, Sendable {
    case usdz
    case usda
    case usdc
    case glb
    case gltf

    /// Formatos carregados nativamente pelo RealityKit no macOS sem conversão em runtime.
    public var isNativelySupportedByRealityKit: Bool {
        switch self {
        case .usdz, .usda, .usdc: return true
        case .glb, .gltf: return false
        }
    }
}

/// Métricas reais do cache de recursos e LOD (exibidas no diagnóstico F3).
public struct AssetCacheStats: Sendable, Equatable {
    public var cachedTextures: Int
    public var cachedMaterials: Int
    public var cachedModelTemplates: Int
    public var instancedClonesCreated: Int

    public static let empty = AssetCacheStats(cachedTextures: 0, cachedMaterials: 0, cachedModelTemplates: 0, instancedClonesCreated: 0)
}

/// Gerenciador modular de recursos 3D (.usdz/.usda) e texturas PBR com cache e instanciamento.
/// Preserva integralmente os materiais PBR embutidos nos modelos exportados pelo Blender 4.5 LTS.
@MainActor
public final class AetheryonAssetManager {
    public static let shared = AetheryonAssetManager()

    private var textureCache: [String: TextureResource] = [:]
    private var materialCache: [String: PhysicallyBasedMaterial] = [:]
    private var modelTemplateCache: [String: Entity] = [:]
    private var totalInstancedClones: Int = 0
    // Modelos animados são consumidos pelo rig diretamente, sem clonar nem manter duplicata.
    private var preparedAnimationModels: [String: Entity] = [:]

    public func takePreparedAnimation(relativePath: String) -> Entity? {
        preparedAnimationModels.removeValue(forKey: relativePath)
    }

    // Carrega os recursos da fase 026 ou posterior, sem transferir Entity para outra thread.
    public func prepareJourney(zone: WorldZoneDefinition, position: Vec2, settings: RendererSettings,
                               progress: @MainActor (Int, Int) -> Void) async {
        let art: [String: String] = [
            "valdren_timber_house": "valdren_026_house",
            "valdren_smithy": "valdren_026_smithy",
            "valdren_market_stall_ivory": "valdren_026_market_teal",
            "valdren_market_stall_burgundy": "valdren_026_market_red",
            "valdren_fountain": "valdren_026_fountain",
            "valdren_ether_lantern": "valdren_026_lantern",
            "valdren_gatehouse": "valdren_026_gatehouse",
            "valdren_stone_bridge": "valdren_026_bridge"
        ]
        func exists(_ path: String) -> Bool {
            FileManager.default.fileExists(atPath: assetsRootURL.appendingPathComponent(path).path)
        }
        var paths: [String] = []
        var seen = Set<String>()
        func append(_ path: String) {
            if exists(path), seen.insert(path).inserted { paths.append(path) }
        }
        append("Models/Environment/valdren_ground.usdz")
        append("Models/Stylized025/Environment/valdren_surround_025.usdz")
        let lodDistance: Double = settings.qualityPreset == .low ? 14 : (settings.qualityPreset == .medium ? 22 : 30)
        for prop in zone.props {
            guard let path = prop.modelRelativePath else { continue }
            let base = URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
            var main = path
            var lod = prop.lod1ModelRelativePath
            if prop.id == "valdren_tavern_ne" && exists("Models/Buildings/tavern032b.usdz") {
                main = "Models/Buildings/tavern032b.usdz"
                lod = "Models/Buildings/tavern032b_lod1.usdz"
            } else if let replacement = art[base], exists("Models/Art026/\(replacement).usdz") {
                main = "Models/Art026/\(replacement).usdz"
                lod = "Models/Art026/\(replacement)_lod1.usdz"
            }
            append(main)
            // Só antecipa LODs que poderão ser necessários já na primeira visão.
            if let lod, prop.position.xz.distance(to: position) > lodDistance,
               prop.position.xz.distance(to: position) <= settings.renderDistance { append(lod) }
        }
        // A fase 027 adiciona salto; a 026 utiliza os clipes 025.
        let prefix = exists("Models/Characters/guardian_032b_idle.usdz") ? "guardian_032b" : "guardian_025"
        let clips = ["idle", "walk", "run", "attack", "block", "dodge", "hit", "interact", "jump"]
            .map { "Models/Characters/\(prefix)_\($0).usdz" }.filter { exists($0) }
        preparedAnimationModels.removeAll()
        let total = paths.count + clips.count
        var done = 0
        progress(done, total)
        for path in paths {
            if Task.isCancelled { return }
            if modelTemplateCache[path] == nil {
                let start = ProcessInfo.processInfo.systemUptime
                if let loaded = await loadPreparedEntity(path) {
                    modelTemplateCache[path] = loaded
                }
                print("AETH_PRELOAD_MODEL: \(path) ms=\(Int((ProcessInfo.processInfo.systemUptime-start)*1000))")
            }
            done += 1
            progress(done, total)
            await Task.yield()
        }
        for path in clips {
            if Task.isCancelled { return }
            if let loaded = await loadPreparedEntity(path) { preparedAnimationModels[path] = loaded }
            done += 1
            progress(done, total)
            await Task.yield()
        }
    }

    func loadLOD(_ path: String) async -> Entity? {
        if modelTemplateCache[path] == nil {
            guard let entity = await loadPreparedEntity(path) else { return nil }
            modelTemplateCache[path] = entity
        }
        return instantiateModel(relativePath: path)
    }

    func loadPreparedEntity(_ path: String) async -> Entity? {
        let url = assetsRootURL.appendingPathComponent(path)
        do {
            if #available(macOS 15.0, *) {
                return try await Entity(contentsOf: url)
            } else {
                return try Entity.load(contentsOf: url)
            }
        } catch {
            print("AETH_PRELOAD_FAILED: \(path) \(error)")
            return nil
        }
    }

    public let assetsRootURL: URL

    public init(assetsRootURL: URL? = nil) {
        if let custom = assetsRootURL {
            self.assetsRootURL = custom
        } else if let bundleAssets = Bundle.main.resourceURL?.appendingPathComponent("Assets"),
                  FileManager.default.fileExists(atPath: bundleAssets.path) {
            self.assetsRootURL = bundleAssets
        } else {
            self.assetsRootURL = URL(fileURLWithPath: "/Volumes/Apps/Aetheryon/Assets")
        }
    }

    public var stats: AssetCacheStats {
        AssetCacheStats(
            cachedTextures: textureCache.count,
            cachedMaterials: materialCache.count,
            cachedModelTemplates: modelTemplateCache.count,
            instancedClonesCreated: totalInstancedClones
        )
    }

    public func texture(named fileName: String, semantic: TextureResource.Semantic) -> TextureResource? {
        let key = "\(fileName)::\(semantic)"
        if let cached = textureCache[key] { return cached }
        let baseName = URL(fileURLWithPath: fileName).deletingPathExtension().lastPathComponent
        let candidateURLs = [
            assetsRootURL.appendingPathComponent("Textures/CC0").appendingPathComponent("\(baseName).jpg"),
            assetsRootURL.appendingPathComponent("Textures/CC0").appendingPathComponent("\(baseName).png"),
            assetsRootURL.appendingPathComponent("Textures").appendingPathComponent(fileName)
        ]
        guard let url = candidateURLs.first(where: { FileManager.default.fileExists(atPath: $0.path) }) else { return nil }
        do {
            let loaded = try TextureResource.load(contentsOf: url, options: .init(semantic: semantic))
            textureCache[key] = loaded
            return loaded
        } catch {
            return nil
        }
    }

    public func pbrMaterial(
        textureSet: String,
        fallbackTint: NSColor,
        roughnessScalar: Float = 0.78,
        metallicScalar: Float = 0.05,
        emissiveColor: NSColor? = nil,
        emissiveIntensity: Float = 0.0,
        uvScale: SIMD2<Float> = [1, 1],
        opacity: Float = 1.0
    ) -> PhysicallyBasedMaterial {
        let key = "\(textureSet)_\(uvScale.x)x\(uvScale.y)_op\(Int(opacity * 100))_em\(Int(emissiveIntensity * 10))"
        if let cached = materialCache[key] { return cached }

        var mat = PhysicallyBasedMaterial()
        mat.textureCoordinateTransform = .init(scale: uvScale)

        let samplerDesc = MTLSamplerDescriptor()
        samplerDesc.minFilter = .linear
        samplerDesc.magFilter = .linear
        samplerDesc.mipFilter = .linear
        samplerDesc.sAddressMode = .repeat
        samplerDesc.tAddressMode = .repeat
        let repeatSampler = MaterialParameters.Texture.Sampler(samplerDesc)

        if let albedo = texture(named: "\(textureSet)_albedo.png", semantic: .color) {
            mat.baseColor = .init(tint: .white, texture: .init(albedo, sampler: repeatSampler))
        } else {
            mat.baseColor = .init(tint: fallbackTint)
        }

        if let normal = texture(named: "\(textureSet)_normal.png", semantic: .normal) {
            mat.normal = .init(texture: .init(normal, sampler: repeatSampler))
        }
        if let rough = texture(named: "\(textureSet)_roughness.png", semantic: .raw) {
            mat.roughness = .init(texture: .init(rough, sampler: repeatSampler))
        } else {
            mat.roughness = .init(floatLiteral: roughnessScalar)
        }
        if let metal = texture(named: "\(textureSet)_metallic.png", semantic: .raw) {
            mat.metallic = .init(texture: .init(metal, sampler: repeatSampler))
        } else {
            mat.metallic = .init(floatLiteral: metallicScalar)
        }
        if let ao = texture(named: "\(textureSet)_ao.png", semantic: .raw) {
            mat.ambientOcclusion = .init(texture: .init(ao, sampler: repeatSampler))
        }
        if let em = emissiveColor, emissiveIntensity > 0 {
            mat.emissiveColor = .init(color: em)
            mat.emissiveIntensity = emissiveIntensity
        }
        if opacity < 0.99 {
            mat.blending = .transparent(opacity: .init(floatLiteral: opacity))
        }

        materialCache[key] = mat
        return mat
    }

    public func material(for tag: WorldMaterialTag, uvScale: SIMD2<Float> = [1, 1], opacity: Float = 1.0) -> PhysicallyBasedMaterial {
        switch tag {
        case .cobblestonePlaza:
            return pbrMaterial(textureSet: "cobblestone", fallbackTint: NSColor(red: 0.38, green: 0.40, blue: 0.43, alpha: 1), roughnessScalar: 0.85, uvScale: uvScale, opacity: opacity)
        case .darkStoneWall:
            return pbrMaterial(textureSet: "castle_stone", fallbackTint: NSColor(red: 0.34, green: 0.36, blue: 0.39, alpha: 1), roughnessScalar: 0.82, uvScale: uvScale, opacity: opacity)
        case .lightStoneTrim:
            return pbrMaterial(textureSet: "castle_stone", fallbackTint: NSColor(red: 0.54, green: 0.55, blue: 0.56, alpha: 1), roughnessScalar: 0.74, uvScale: uvScale, opacity: opacity)
        case .timberDark, .woodCrate:
            return pbrMaterial(textureSet: "dark_wood", fallbackTint: NSColor(red: 0.28, green: 0.19, blue: 0.12, alpha: 1), roughnessScalar: 0.80, uvScale: uvScale, opacity: opacity)
        case .plasterWarm:
            return pbrMaterial(textureSet: "plaster_timber", fallbackTint: NSColor(red: 0.79, green: 0.74, blue: 0.65, alpha: 1), roughnessScalar: 0.85, uvScale: uvScale, opacity: opacity)
        case .slateRoof:
            return pbrMaterial(textureSet: "slate_roof", fallbackTint: NSColor(red: 0.22, green: 0.24, blue: 0.28, alpha: 1), roughnessScalar: 0.68, uvScale: uvScale, opacity: opacity)
        case .awningIvory:
            return pbrMaterial(textureSet: "awning_ivory", fallbackTint: NSColor(red: 0.85, green: 0.80, blue: 0.69, alpha: 1), roughnessScalar: 0.88, uvScale: uvScale, opacity: opacity)
        case .awningBurgundy:
            return pbrMaterial(textureSet: "awning_burgundy", fallbackTint: NSColor(red: 0.52, green: 0.16, blue: 0.16, alpha: 1), roughnessScalar: 0.88, uvScale: uvScale, opacity: opacity)
        case .bannerEther:
            return pbrMaterial(textureSet: "banner_ether", fallbackTint: NSColor(red: 0.03, green: 0.44, blue: 0.47, alpha: 1), roughnessScalar: 0.76, uvScale: uvScale, opacity: opacity)
        case .goldAccent:
            return makeFlatPBR(key: "gold_\(Int(opacity * 100))", tint: NSColor(red: 0.82, green: 0.67, blue: 0.31, alpha: 1), roughness: 0.28, metallic: 0.86, opacity: opacity)
        case .ironGate:
            return pbrMaterial(textureSet: "forged_steel", fallbackTint: NSColor(red: 0.18, green: 0.20, blue: 0.23, alpha: 1), roughnessScalar: 0.40, metallicScalar: 0.85, uvScale: uvScale, opacity: opacity)
        case .foliageGreen:
            return pbrMaterial(textureSet: "foliage_leaf", fallbackTint: NSColor(red: 0.20, green: 0.39, blue: 0.18, alpha: 1), roughnessScalar: 0.86, uvScale: uvScale, opacity: opacity)
        case .flowerPurple:
            return makeFlatPBR(key: "flower_\(Int(opacity * 100))", tint: NSColor(red: 0.48, green: 0.32, blue: 0.68, alpha: 1), roughness: 0.78, metallic: 0.0, opacity: opacity)
        case .riverWater:
            return pbrMaterial(
                textureSet: "river_water",
                fallbackTint: NSColor(red: 0.04, green: 0.42, blue: 0.48, alpha: 1),
                roughnessScalar: 0.08,
                metallicScalar: 0.16,
                emissiveColor: NSColor(red: 0.02, green: 0.20, blue: 0.24, alpha: 1),
                emissiveIntensity: 0.45,
                uvScale: uvScale,
                opacity: opacity
            )
        case .etherCrystalEmissive:
            return makeFlatPBR(key: "ether_crystal_\(Int(opacity * 100))", tint: NSColor(red: 0.06, green: 0.78, blue: 0.84, alpha: 1), roughness: 0.14, metallic: 0.10, emissive: NSColor(red: 0.08, green: 0.88, blue: 0.94, alpha: 1), emissiveIntensity: 2.8, opacity: opacity)
        case .brazierFireEmissive:
            return makeFlatPBR(key: "brazier_fire_\(Int(opacity * 100))", tint: NSColor(red: 1.0, green: 0.58, blue: 0.16, alpha: 1), roughness: 0.22, metallic: 0.0, emissive: NSColor(red: 1.0, green: 0.48, blue: 0.08, alpha: 1), emissiveIntensity: 3.2, opacity: opacity)
        }
    }

    private func makeFlatPBR(
        key: String,
        tint: NSColor,
        roughness: Float,
        metallic: Float,
        emissive: NSColor? = nil,
        emissiveIntensity: Float = 0,
        opacity: Float = 1.0
    ) -> PhysicallyBasedMaterial {
        if let cached = materialCache[key] { return cached }
        var mat = PhysicallyBasedMaterial()
        mat.baseColor = .init(tint: tint)
        mat.roughness = .init(floatLiteral: roughness)
        mat.metallic = .init(floatLiteral: metallic)
        if let em = emissive, emissiveIntensity > 0 {
            mat.emissiveColor = .init(color: em)
            mat.emissiveIntensity = emissiveIntensity
        }
        if opacity < 0.99 {
            mat.blending = .transparent(opacity: .init(floatLiteral: opacity))
        }
        materialCache[key] = mat
        return mat
    }

    /// Carrega um modelo USDZ/USDA/USDC em cache (preservando os materiais PBR do Blender em .usdz)
    /// e retorna uma instância clonada para reutilização de memória e draw calls.
    public func instantiateModel(relativePath: String) -> Entity? {
        let ext = URL(fileURLWithPath: relativePath).pathExtension.lowercased()
        guard let format = SupportedModelFormat(rawValue: ext), format.isNativelySupportedByRealityKit else {
            return nil
        }

        if CommandLine.arguments.contains("--verify-scene"),
           ProcessInfo.processInfo.environment["AETH_PROBE"] == "reload",
           relativePath.hasPrefix("Models/Art032/") {
            return try? Entity.load(contentsOf: assetsRootURL.appendingPathComponent(relativePath))
        }
        if let template = modelTemplateCache[relativePath] {
            totalInstancedClones += 1
            return template.clone(recursive: true)
        }

        let fullURL = assetsRootURL.appendingPathComponent(relativePath)
        guard FileManager.default.fileExists(atPath: fullURL.path) else {
            return nil
        }

        do {
            let loaded = try Entity.load(contentsOf: fullURL)
            modelTemplateCache[relativePath] = loaded
            totalInstancedClones += 1
            return loaded.clone(recursive: true)
        } catch {
            return nil
        }
    }

    /// Aplica transparência seletiva em tempo real (para oclusão de construções/árvores) preservando materiais PBR embutidos.
    public func setEntityOcclusionOpacity(_ entity: Entity, occluded: Bool) {
        if #available(macOS 15.0, *) {
            if occluded {
                entity.components.set(OpacityComponent(opacity: 0.30))
            } else {
                entity.components.remove(OpacityComponent.self)
            }
        } else {
            entity.isEnabled = !occluded
        }
    }
}
