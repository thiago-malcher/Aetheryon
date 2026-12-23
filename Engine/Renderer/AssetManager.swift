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

    /// Formatos carregados diretamente pelo RealityKit no macOS sem conversão externa.
    public var isNativelySupportedByRealityKit: Bool {
        switch self {
        case .usdz, .usda, .usdc: return true
        case .glb, .gltf: return false
        }
    }
}

/// Métricas reais do cache de recursos (exibidas no diagnóstico F3).
public struct AssetCacheStats: Sendable, Equatable {
    public var cachedTextures: Int
    public var cachedMaterials: Int
    public var cachedModelTemplates: Int
    public var instancedClonesCreated: Int

    public static let empty = AssetCacheStats(cachedTextures: 0, cachedMaterials: 0, cachedModelTemplates: 0, instancedClonesCreated: 0)
}

/// Gerenciador modular de recursos 3D e materiais PBR com cache de texturas, materiais e templates USD.
/// Reutiliza modelos carregados via `clone(recursive: true)` para evitar leituras redundantes de disco.
@MainActor
public final class AetheryonAssetManager {
    public static let shared = AetheryonAssetManager()

    private var textureCache: [String: TextureResource] = [:]
    private var materialCache: [String: PhysicallyBasedMaterial] = [:]
    private var modelTemplateCache: [String: Entity] = [:]
    private var totalInstancedClones: Int = 0

    /// Raiz onde os diretórios `Assets/Textures` e `Assets/Models` residem (bundle do app ou pasta do projeto).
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

    // MARK: - Carregamento de Texturas PBR com Cache

    public func texture(named fileName: String, semantic: TextureResource.Semantic) -> TextureResource? {
        let key = "\(fileName)::\(semantic)"
        if let cached = textureCache[key] {
            return cached
        }
        let url = assetsRootURL.appendingPathComponent("Textures").appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }
        do {
            let loaded = try TextureResource.load(contentsOf: url, options: .init(semantic: semantic))
            textureCache[key] = loaded
            return loaded
        } catch {
            return nil
        }
    }

    // MARK: - Materiais PBR Completos (Albedo, Normal, Roughness, Metallic, AO)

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
        if let cached = materialCache[key] {
            return cached
        }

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
            return makeFlatPBR(key: "gold_\(Int(opacity * 100))", tint: NSColor(red: 0.82, green: 0.67, blue: 0.31, alpha: 1), roughness: 0.28, metallic: 0.84, opacity: opacity)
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
                roughnessScalar: 0.09,
                metallicScalar: 0.16,
                emissiveColor: NSColor(red: 0.02, green: 0.18, blue: 0.22, alpha: 1),
                emissiveIntensity: 0.42,
                uvScale: uvScale,
                opacity: opacity
            )
        case .etherCrystalEmissive:
            return makeFlatPBR(
                key: "ether_crystal_\(Int(opacity * 100))",
                tint: NSColor(red: 0.06, green: 0.78, blue: 0.84, alpha: 1),
                roughness: 0.14,
                metallic: 0.10,
                emissive: NSColor(red: 0.08, green: 0.88, blue: 0.94, alpha: 1),
                emissiveIntensity: 2.8,
                opacity: opacity
            )
        case .brazierFireEmissive:
            return makeFlatPBR(
                key: "brazier_fire_\(Int(opacity * 100))",
                tint: NSColor(red: 1.0, green: 0.58, blue: 0.16, alpha: 1),
                roughness: 0.22,
                metallic: 0.0,
                emissive: NSColor(red: 1.0, green: 0.48, blue: 0.08, alpha: 1),
                emissiveIntensity: 3.2,
                opacity: opacity
            )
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

    // MARK: - Carregamento e Instanciamento em Cache de Modelos USD

    /// Carrega um modelo USD (`.usdz`, `.usda`, `.usdc`) com cache e retorna uma instância clonada
    /// já revestida com os mapas PBR completos do projeto.
    public func instantiateModel(relativePath: String) -> Entity? {
        let ext = URL(fileURLWithPath: relativePath).pathExtension.lowercased()
        guard let format = SupportedModelFormat(rawValue: ext), format.isNativelySupportedByRealityKit else {
            // Formatos GLB/glTF exigem conversão prévia para USDZ/USDA antes do runtime RealityKit.
            return nil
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
            applyPBRTexturesRecursively(to: loaded, opacity: 1.0)
            modelTemplateCache[relativePath] = loaded
            totalInstancedClones += 1
            return loaded.clone(recursive: true)
        } catch {
            return nil
        }
    }

    /// Aplica materiais PBR texturizados sobre todas as submalhas de uma entidade USD carregada,
    /// podendo gerar versão opaca ou semitransparente para oclusão de câmera.
    public func applyPBRTexturesRecursively(to entity: Entity, opacity: Float) {
        if let modelEntity = entity as? ModelEntity {
            let mat = resolveMaterialForSubmeshName(modelEntity.name, opacity: opacity)
            modelEntity.model?.materials = [mat]
        }
        for child in entity.children {
            applyPBRTexturesRecursively(to: child, opacity: opacity)
        }
    }

    private func resolveMaterialForSubmeshName(_ name: String, opacity: Float) -> PhysicallyBasedMaterial {
        let n = name.lowercased()
        if n.contains("window") {
            return makeFlatPBR(
                key: "win_glow_\(Int(opacity * 100))",
                tint: NSColor(red: 1.0, green: 0.80, blue: 0.44, alpha: 1),
                roughness: 0.18,
                metallic: 0.0,
                emissive: NSColor(red: 1.0, green: 0.68, blue: 0.24, alpha: 1),
                emissiveIntensity: 1.65,
                opacity: opacity
            )
        }
        if n.contains("roof") {
            return material(for: .slateRoof, uvScale: [2.0, 2.0], opacity: opacity)
        }
        if n.contains("plaster") {
            return material(for: .plasterWarm, uvScale: [1.5, 1.0], opacity: opacity)
        }
        if n.contains("stone") || n.contains("masonry") || n.contains("pedestal") {
            return material(for: .darkStoneWall, uvScale: [1.5, 1.5], opacity: opacity)
        }
        if n.contains("canopy") || n.contains("foliage") {
            return material(for: .foliageGreen, uvScale: [2.0, 2.0], opacity: opacity)
        }
        if n.contains("crystal") {
            return material(for: .etherCrystalEmissive, opacity: opacity)
        }
        if n.contains("ember") || n.contains("fire") {
            return material(for: .brazierFireEmissive, opacity: opacity)
        }
        if n.contains("blade") || n.contains("rim") {
            return pbrMaterial(textureSet: "forged_steel", fallbackTint: NSColor(red: 0.78, green: 0.81, blue: 0.85, alpha: 1), roughnessScalar: 0.24, metallicScalar: 0.90, opacity: opacity)
        }
        if n.contains("hilt") || n.contains("emblem") {
            return material(for: .goldAccent, opacity: opacity)
        }
        if n.contains("face") {
            return material(for: .bannerEther, opacity: opacity)
        }
        if n.contains("iron") || n.contains("hoop") || n.contains("cage") || n.contains("wheel") || n.contains("brazier") || n.contains("leg") {
            return makeFlatPBR(key: "forged_dark_iron_\(Int(opacity * 100))", tint: NSColor(red: 0.17, green: 0.19, blue: 0.22, alpha: 1), roughness: 0.42, metallic: 0.84, opacity: opacity)
        }
        return material(for: .timberDark, uvScale: [1.2, 1.2], opacity: opacity)
    }
}
