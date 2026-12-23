import Foundation
import AetheryonCore

/// Paleta cromática / conjunto de materiais PBR (independente de AppKit/SwiftUI).
public enum WorldMaterialTag: String, Sendable, Equatable, Codable {
    case cobblestonePlaza
    case darkStoneWall
    case lightStoneTrim
    case timberDark
    case plasterWarm
    case slateRoof
    case awningIvory
    case awningBurgundy
    case bannerEther
    case goldAccent
    case ironGate
    case woodCrate
    case foliageGreen
    case flowerPurple
    case riverWater
    case etherCrystalEmissive
    case brazierFireEmissive
}

/// Categoria semântica de um módulo 3D da cena.
public enum PropShapeKind: String, Sendable, Equatable, Codable {
    case box
    case cylinder
    case sphere
    case cone
    case roofPrism
    case usdModel
    case marketStall
    case foliageCluster
}

/// Elemento visual modular da cena 3D com suporte a LOD0/LOD1, oclusão seletiva e animação de vento.
public struct WorldPropDescriptor: Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let shape: PropShapeKind
    /// Caminho relativo em `Assets/` do modelo LOD0 (`.usdz` / `.usda`).
    public let modelRelativePath: String?
    /// Caminho opcional do modelo simplificado LOD1 (`_lod1.usdz`) gerado via Decimate no Blender.
    public let lod1ModelRelativePath: String?
    public let position: Vec3
    public let size: Vec3
    public let rotationYRadians: Double
    public let material: WorldMaterialTag
    public let castsShadow: Bool
    public let occludesPlayer: Bool
    public let isDetailProp: Bool
    /// Indica se o objeto responde suavemente ao vento ambiental (árvores, arbustos, estandartes).
    public let swaysInWind: Bool
    public let isProvisionalPrototype: Bool

    public init(
        id: String,
        name: String,
        shape: PropShapeKind = .box,
        modelRelativePath: String? = nil,
        lod1ModelRelativePath: String? = nil,
        position: Vec3,
        size: Vec3,
        rotationYRadians: Double = 0,
        material: WorldMaterialTag,
        castsShadow: Bool = true,
        occludesPlayer: Bool = false,
        isDetailProp: Bool = false,
        swaysInWind: Bool = false,
        isProvisionalPrototype: Bool = false
    ) {
        self.id = id
        self.name = name
        self.shape = shape
        self.modelRelativePath = modelRelativePath
        self.lod1ModelRelativePath = lod1ModelRelativePath
        self.position = position
        self.size = size
        self.rotationYRadians = rotationYRadians
        self.material = material
        self.castsShadow = castsShadow
        self.occludesPlayer = occludesPlayer
        self.isDetailProp = isDetailProp
        self.swaysInWind = swaysInWind
        self.isProvisionalPrototype = isProvisionalPrototype
    }
}

/// Fonte de luz pontual local (braseiros, lanternas de Éter, janelas e forja).
public struct WorldPointLightDescriptor: Sendable, Equatable, Identifiable {
    public enum Kind: String, Sendable, Equatable {
        case brazierFire
        case etherLantern
        case windowWarm
        case forgeGlow
    }

    public let id: String
    public let kind: Kind
    public let position: Vec3
    public let intensity: Double
    public let attenuationRadius: Double

    public init(id: String, kind: Kind, position: Vec3, intensity: Double, attenuationRadius: Double) {
        self.id = id
        self.kind = kind
        self.position = position
        self.intensity = intensity
        self.attenuationRadius = attenuationRadius
    }
}

/// Região semântica para o minimapa real.
public struct MinimapRegionDescriptor: Sendable, Equatable, Identifiable {
    public enum Kind: String, Sendable, Equatable {
        case plaza
        case river
        case bridge
        case gate
        case building
        case market
    }

    public let id: String
    public let kind: Kind
    public let bounds: AABB2D

    public init(id: String, kind: Kind, bounds: AABB2D) {
        self.id = id
        self.kind = kind
        self.bounds = bounds
    }
}

/// Descrição completa de uma zona jogável independente de motor gráfico.
public struct WorldZoneDefinition: Sendable, Equatable {
    public let id: String
    public let displayName: String
    public let realmName: String
    public let isProvisionalPrototype: Bool
    public let spawnPoint: Vec2
    public let playableBounds: AABB2D
    public let colliders: [SolidCollider]
    public let props: [WorldPropDescriptor]
    public let pointLights: [WorldPointLightDescriptor]
    public let minimapRegions: [MinimapRegionDescriptor]

    public var collisionWorld: CollisionWorld {
        CollisionWorld(playableBounds: playableBounds, colliders: colliders)
    }

    public init(
        id: String,
        displayName: String,
        realmName: String,
        isProvisionalPrototype: Bool,
        spawnPoint: Vec2,
        playableBounds: AABB2D,
        colliders: [SolidCollider],
        props: [WorldPropDescriptor],
        pointLights: [WorldPointLightDescriptor],
        minimapRegions: [MinimapRegionDescriptor] = []
    ) {
        self.id = id
        self.displayName = displayName
        self.realmName = realmName
        self.isProvisionalPrototype = isProvisionalPrototype
        self.spawnPoint = spawnPoint
        self.playableBounds = playableBounds
        self.colliders = colliders
        self.props = props
        self.pointLights = pointLights
        self.minimapRegions = minimapRegions
    }
}
