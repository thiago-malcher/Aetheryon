import Foundation
import AetheryonCore

/// Exercício local, válido durante a visita ao pátio.
public struct BridgeTraining: Sendable, Equatable {
    public static let target = Vec2(x: 5.6, z: -2.15)
    public static let goal = 3
    public private(set) var hits = 0
    public init() {}

    @discardableResult
    public mutating func strike(from position: Vec2, facing: Double) -> Bool {
        let delta = Self.target - position
        let distance = delta.length
        guard hits < Self.goal, distance > 0, distance <= 2,
              delta.x * sin(facing) + delta.z * cos(facing) >= distance * cos(.pi / 4) else { return false }
        hits += 1
        return true
    }
}
