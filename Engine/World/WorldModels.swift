import Foundation
import AetheryonCore

/// Paleta cromática lógica (independente de AppKit/SwiftUI) para materiais provisórios.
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
    case riverWater
    case etherCrystalEmissive
    case brazierFireEmissive
}

/// Categoria semântica de um módulo 3D provisório da cena.
public enum PropShapeKind: String, Sendable, Equatable, Codable {
    case box
    case cylinder
    case sphere
    case cone
    case roofPrism
}

/// Elemento visual modular da cena 3D (descrição puramente de dados, renderizada pelo motor).
public struct WorldPropDescriptor: Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let shape: PropShapeKind
    public let position: Vec3
    public let size: Vec3
    public let rotationYRadians: Double
    public let material: WorldMaterialTag
    public let castsShadow: Bool
    /// Indica se este elemento pode ficar semitransparente quando obstruir a câmera do personagem.
    public let occludesPlayer: Bool
    /// Marca explícita de ativo provisório (protótipo geométrico da Fase 1).
    public let isProvisionalPrototype: Bool

    public init(
        id: String,
        name: String,
        shape: PropShapeKind = .box,
        position: Vec3,
        size: Vec3,
        rotationYRadians: Double = 0,
        material: WorldMaterialTag,
        castsShadow: Bool = true,
        occludesPlayer: Bool = false,
        isProvisionalPrototype: Bool = true
    ) {
        self.id = id
        self.name = name
        self.shape = shape
        self.position = position
        self.size = size
        self.rotationYRadians = rotationYRadians
        self.material = material
        self.castsShadow = castsShadow
        self.occludesPlayer = occludesPlayer
        self.isProvisionalPrototype = isProvisionalPrototype
    }
}

/// Fonte de luz pontual local (braseiros de fogo ou lanternas de cristal de Éter).
public struct WorldPointLightDescriptor: Sendable, Equatable, Identifiable {
    public enum Kind: String, Sendable, Equatable {
        case brazierFire
        case etherLantern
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
        pointLights: [WorldPointLightDescriptor]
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
    }
}
