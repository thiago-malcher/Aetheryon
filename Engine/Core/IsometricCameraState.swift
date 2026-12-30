import Foundation

/// Estado puro da câmera isométrica elevada (acompanhamento suave, zoom limitado e órbita opcional).
public struct IsometricCameraState: Sendable, Equatable {
    public var targetPosition: Vec2
    public var zoomDistance: Double
    public var minZoomDistance: Double
    public var maxZoomDistance: Double
    public var pitchRadians: Double
    public var yawRadians: Double
    public var followSmoothing: Double

    /// Ângulo isométrico cinematográfico moderno: 45° no plano XZ, 31° de inclinação vertical
    /// (destacando fachadas medievais, silhueta do Guardião, trepadeiras e profundidade do pátio).
    public static let defaultYawRadians: Double = .pi / 4.0
    public static let defaultPitchRadians: Double = 31.0 * .pi / 180.0

    public init(
        targetPosition: Vec2 = .zero,
        zoomDistance: Double = 22.5,
        minZoomDistance: Double = 11.0,
        maxZoomDistance: Double = 38.0,
        pitchRadians: Double = IsometricCameraState.defaultPitchRadians,
        yawRadians: Double = IsometricCameraState.defaultYawRadians,
        followSmoothing: Double = 8.5
    ) {
        self.targetPosition = targetPosition
        self.minZoomDistance = min(minZoomDistance, maxZoomDistance)
        self.maxZoomDistance = max(minZoomDistance, maxZoomDistance)
        self.zoomDistance = min(max(zoomDistance, self.minZoomDistance), self.maxZoomDistance)
        self.pitchRadians = pitchRadians
        self.yawRadians = yawRadians
        self.followSmoothing = followSmoothing
    }

    /// Aplica incremento de zoom respeitando os limites mínimo e máximo.
    public mutating func applyZoom(delta: Double) {
        zoomDistance = min(max(zoomDistance + delta, minZoomDistance), maxZoomDistance)
    }

    public mutating func tilt(byRadians delta: Double) {
        pitchRadians = min(max(pitchRadians + delta, 10 * .pi / 180), 65 * .pi / 180)
    }

    /// Rotação orbital opcional da câmera em torno do eixo vertical Y.
    public mutating func rotateYaw(byRadians delta: Double) {
        yawRadians += delta
        // Mantém o ângulo normalizado em [-pi, pi]
        while yawRadians > .pi { yawRadians -= 2.0 * .pi }
        while yawRadians < -.pi { yawRadians += 2.0 * .pi }
    }

    /// Restaura a orientação isométrica clássica padrão.
    public mutating func resetOrientation() {
        yawRadians = Self.defaultYawRadians
        pitchRadians = Self.defaultPitchRadians
        zoomDistance = min(max(22.5, minZoomDistance), maxZoomDistance)
    }

    /// Atualiza o acompanhamento suave da câmera em direção ao personagem.
    public mutating func updateFollow(desiredTarget: Vec2, deltaTime: Double) {
        let clampedDT = min(max(deltaTime, 0.0), 0.1)
        let factor = 1.0 - exp(-followSmoothing * clampedDT)
        targetPosition = Vec2(
            x: targetPosition.x + (desiredTarget.x - targetPosition.x) * factor,
            z: targetPosition.z + (desiredTarget.z - targetPosition.z) * factor
        )
    }

    /// Posição 3D calculada da câmera no espaço do mundo.
    public var worldPosition: Vec3 {
        let horizontalDist = zoomDistance * cos(pitchRadians)
        let heightY = zoomDistance * sin(pitchRadians)
        return Vec3(
            x: targetPosition.x + sin(yawRadians) * horizontalDist,
            y: heightY + 0.9,
            z: targetPosition.z + cos(yawRadians) * horizontalDist
        )
    }

    /// Ponto 3D para o qual a câmera olha (altura do torso do personagem).
    public var lookAtTarget: Vec3 {
        Vec3(x: targetPosition.x, y: 0.9, z: targetPosition.z)
    }
}
