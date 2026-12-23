import Foundation

/// Vetor bidimensional no plano horizontal do mundo (X = Leste/Oeste, Z = Sul/Norte).
/// Implementado em Swift puro sem dependências de frameworks gráficas da Apple.
public struct Vec2: Sendable, Equatable, Hashable, Codable {
    public var x: Double
    public var z: Double

    public static let zero = Vec2(x: 0, z: 0)

    public init(x: Double, z: Double) {
        self.x = x
        self.z = z
    }

    public var lengthSquared: Double {
        x * x + z * z
    }

    public var length: Double {
        sqrt(lengthSquared)
    }

    public var normalized: Vec2 {
        let len = length
        guard len > 1e-9 else { return .zero }
        return Vec2(x: x / len, z: z / len)
    }

    public func distance(to other: Vec2) -> Double {
        (self - other).length
    }

    public func rotated(byRadians radians: Double) -> Vec2 {
        let c = cos(radians)
        let s = sin(radians)
        return Vec2(
            x: x * c - z * s,
            z: x * s + z * c
        )
    }

    public static func + (lhs: Vec2, rhs: Vec2) -> Vec2 {
        Vec2(x: lhs.x + rhs.x, z: lhs.z + rhs.z)
    }

    public static func - (lhs: Vec2, rhs: Vec2) -> Vec2 {
        Vec2(x: lhs.x - rhs.x, z: lhs.z - rhs.z)
    }

    public static func * (lhs: Vec2, rhs: Double) -> Vec2 {
        Vec2(x: lhs.x * rhs, z: lhs.z * rhs)
    }

    public static func * (lhs: Double, rhs: Vec2) -> Vec2 {
        Vec2(x: lhs * rhs.x, z: lhs * rhs.z)
    }
}

/// Vetor tridimensional puro para coordenadas espaciais do mundo 3D.
public struct Vec3: Sendable, Equatable, Hashable, Codable {
    public var x: Double
    public var y: Double
    public var z: Double

    public static let zero = Vec3(x: 0, y: 0, z: 0)

    public init(x: Double, y: Double, z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }

    public var xz: Vec2 {
        Vec2(x: x, z: z)
    }
}

/// Caixa delimitadora alinhada aos eixos no plano XZ (AABB 2D usada para colisões no solo).
public struct AABB2D: Sendable, Equatable, Hashable, Codable {
    public var minX: Double
    public var maxX: Double
    public var minZ: Double
    public var maxZ: Double

    public init(minX: Double, maxX: Double, minZ: Double, maxZ: Double) {
        self.minX = min(minX, maxX)
        self.maxX = max(minX, maxX)
        self.minZ = min(minZ, maxZ)
        self.maxZ = max(minZ, maxZ)
    }

    public init(center: Vec2, width: Double, depth: Double) {
        let halfW = abs(width) * 0.5
        let halfD = abs(depth) * 0.5
        self.minX = center.x - halfW
        self.maxX = center.x + halfW
        self.minZ = center.z - halfD
        self.maxZ = center.z + halfD
    }

    public var center: Vec2 {
        Vec2(x: (minX + maxX) * 0.5, z: (minZ + maxZ) * 0.5)
    }

    public var width: Double { maxX - minX }
    public var depth: Double { maxZ - minZ }

    public func contains(_ point: Vec2) -> Bool {
        point.x >= minX && point.x <= maxX && point.z >= minZ && point.z <= maxZ
    }

    public func intersectsCircle(center: Vec2, radius: Double) -> Bool {
        let clampedX = min(max(center.x, minX), maxX)
        let clampedZ = min(max(center.z, minZ), maxZ)
        let dx = center.x - clampedX
        let dz = center.z - clampedZ
        return (dx * dx + dz * dz) < (radius * radius) - 1e-9
    }
}
