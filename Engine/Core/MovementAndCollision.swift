import Foundation

/// Entrada discreta de movimentação em 8 direções vinda do teclado (WASD / Setas).
public struct DirectionalInput: Sendable, Equatable, Hashable {
    public var up: Bool
    public var down: Bool
    public var left: Bool
    public var right: Bool

    public static let idle = DirectionalInput()

    public init(up: Bool = false, down: Bool = false, left: Bool = false, right: Bool = false) {
        self.up = up
        self.down = down
        self.left = left
        self.right = right
    }

    /// Eixo horizontal da tela (-1 esquerda, 0 neutro, +1 direita).
    public var screenX: Double {
        (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0)
    }

    /// Eixo vertical da tela (+1 para cima/frente da câmera, -1 para baixo/trás da câmera).
    public var screenY: Double {
        (up ? 1.0 : 0.0) - (down ? 1.0 : 0.0)
    }

    /// Vetor 2D normalizado no espaço de tela (comprimento exatamente 0 ou 1 em todas as 8 direções).
    public var normalizedScreenVector: Vec2 {
        let raw = Vec2(x: screenX, z: screenY)
        return raw.normalized
    }

    /// Converte o input de tela para direção no plano XZ do mundo, respeitando o ângulo `cameraYawRadians`.
    /// Com `cameraYawRadians = .pi / 4` (câmera isométrica clássica posicionada em +X, +Z olhando para a origem):
    /// - Frente da tela (`up`) aponta para (-X, -Z) normalizado.
    /// - Direita da tela (`right`) aponta para (+X, -Z) normalizado.
    public func worldDirection(cameraYawRadians: Double) -> Vec2 {
        let screen = normalizedScreenVector
        guard screen.lengthSquared > 1e-9 else { return .zero }

        // Forward da câmera no plano XZ (da câmera em direção ao alvo):
        // Câmera posicionada em (+sin(yaw), +cos(yaw)) -> forward = (-sin(yaw), -cos(yaw))
        let forward = Vec2(x: -sin(cameraYawRadians), z: -cos(cameraYawRadians))
        // Right da câmera no plano XZ (perpendicular à direita do forward):
        let rightVec = Vec2(x: cos(cameraYawRadians), z: -sin(cameraYawRadians))

        let combined = rightVec * screen.x + forward * screen.z
        return combined.normalized
    }
}

/// Estado simulado do personagem jogável no plano 3D.
public struct CharacterState: Sendable, Equatable {
    public var position: Vec2
    public var verticalVelocity: Double = 0
    public var isGrounded: Bool { elevationY <= 0 && verticalVelocity <= 0 }
    public var elevationY: Double
    public var facingRadians: Double
    public var angularVelocityRadiansPerSec: Double
    public var velocity: Vec2
    public var isMoving: Bool
    public var isRunning: Bool
    public var walkCycleTime: Double
    public let colliderRadius: Double
    public let moveSpeed: Double
    public let runSpeedMultiplier: Double

    public init(
        position: Vec2,
        elevationY: Double = 0,
        facingRadians: Double = 0,
        colliderRadius: Double = 0.42,
        moveSpeed: Double = 4.6,
        runSpeedMultiplier: Double = 1.58
    ) {
        self.position = position
        self.elevationY = elevationY
        self.facingRadians = facingRadians
        self.angularVelocityRadiansPerSec = 0
        self.velocity = .zero
        self.isMoving = false
        self.isRunning = false
        self.walkCycleTime = 0
        self.colliderRadius = colliderRadius
        self.moveSpeed = moveSpeed
        self.runSpeedMultiplier = runSpeedMultiplier
    }
}

/// Obstáculo sólido com caixa delimitadora no solo (usado pelo motor de colisão).
public struct SolidCollider: Sendable, Equatable, Hashable, Identifiable {
    public let id: String
    public let bounds: AABB2D
    public let blocksMovement: Bool

    public init(id: String, bounds: AABB2D, blocksMovement: Bool = true) {
        self.id = id
        self.bounds = bounds
        self.blocksMovement = blocksMovement
    }
}

/// Mundo de colisão independente de renderização (Círculo vs AABB com deslizamento suave).
public struct CollisionWorld: Sendable, Equatable {
    public let playableBounds: AABB2D
    public let colliders: [SolidCollider]

    public init(playableBounds: AABB2D, colliders: [SolidCollider]) {
        self.playableBounds = playableBounds
        self.colliders = colliders
    }

    /// Verifica se uma posição com determinado raio colide com algum obstáculo ou sai dos limites jogáveis.
    public func hasCollision(at position: Vec2, radius: Double) -> Bool {
        if position.x - radius < playableBounds.minX ||
            position.x + radius > playableBounds.maxX ||
            position.z - radius < playableBounds.minZ ||
            position.z + radius > playableBounds.maxZ {
            return true
        }
        for collider in colliders where collider.blocksMovement {
            if collider.bounds.intersectsCircle(center: position, radius: radius) {
                return true
            }
        }
        return false
    }

    /// Resolve movimento de um círculo a partir de `origin` somando `displacement`,
    /// garantindo deslizamento suave contra paredes e quinas sem penetração.
    public func resolveMovement(from origin: Vec2, displacement: Vec2, radius: Double) -> Vec2 {
        // Subdivisão para evitar tunelamento mesmo em deslocamentos maiores
        let distance = displacement.length
        let maxStep = max(radius * 0.45, 0.1)
        let steps = max(1, Int(ceil(distance / maxStep)))
        let stepDelta = displacement * (1.0 / Double(steps))

        var current = origin
        for _ in 0..<steps {
            current = current + stepDelta
            current = clampToPlayableBounds(current, radius: radius)
            current = depenetrate(current, radius: radius)
            current = clampToPlayableBounds(current, radius: radius)
        }
        return current
    }

    private func clampToPlayableBounds(_ pos: Vec2, radius: Double) -> Vec2 {
        let minX = playableBounds.minX + radius
        let maxX = playableBounds.maxX - radius
        let minZ = playableBounds.minZ + radius
        let maxZ = playableBounds.maxZ - radius
        return Vec2(
            x: min(max(pos.x, minX), maxX),
            z: min(max(pos.z, minZ), maxZ)
        )
    }

    private func depenetrate(_ initialPos: Vec2, radius: Double) -> Vec2 {
        var pos = initialPos
        // Múltiplas iterações para resolver quinas com múltiplos obstáculos adjacentes
        for _ in 0..<4 {
            var resolvedAny = false
            for collider in colliders where collider.blocksMovement {
                let box = collider.bounds
                let closestX = min(max(pos.x, box.minX), box.maxX)
                let closestZ = min(max(pos.z, box.minZ), box.maxZ)
                let dx = pos.x - closestX
                let dz = pos.z - closestZ
                let distSq = dx * dx + dz * dz

                if distSq < radius * radius {
                    resolvedAny = true
                    if distSq > 1e-12 {
                        let dist = sqrt(distSq)
                        let overlap = radius - dist
                        pos.x += (dx / dist) * overlap
                        pos.z += (dz / dist) * overlap
                    } else {
                        // Centro do círculo dentro do AABB: empurra pela face mais próxima
                        let leftPen = abs(pos.x - box.minX)
                        let rightPen = abs(box.maxX - pos.x)
                        let topPen = abs(pos.z - box.minZ)
                        let bottomPen = abs(box.maxZ - pos.z)
                        let minPen = min(min(leftPen, rightPen), min(topPen, bottomPen))
                        if minPen == leftPen {
                            pos.x = box.minX - radius
                        } else if minPen == rightPen {
                            pos.x = box.maxX + radius
                        } else if minPen == topPen {
                            pos.z = box.minZ - radius
                        } else {
                            pos.z = box.maxZ + radius
                        }
                    }
                }
            }
            if !resolvedAny { break }
        }
        return pos
    }
}

/// Controlador puro de movimentação e simulação por passo fixo/variável.
public struct CharacterMovementSimulator: Sendable {
    public let maxDeltaTime: Double
    public let acceleration: Double
    public let braking: Double

    public init(maxDeltaTime: Double = 0.05, acceleration: Double = .infinity, braking: Double = .infinity) {
        self.maxDeltaTime = maxDeltaTime
        self.acceleration = acceleration
        self.braking = braking
    }

    public func step(
        state: inout CharacterState,
        input: DirectionalInput,
        isRunning: Bool = false,
        cameraYawRadians: Double,
        collisionWorld: CollisionWorld,
        deltaTime: Double,
        jumpRequested: Bool = false
    ) {
        let clampedDT = min(max(deltaTime, 0.0), maxDeltaTime)
        guard clampedDT > 0 else { return }

        let dir = input.worldDirection(cameraYawRadians: cameraYawRadians)
        let activeSpeed = isRunning ? (state.moveSpeed * state.runSpeedMultiplier) : state.moveSpeed
        if jumpRequested && state.isGrounded {
            state.verticalVelocity = 4.2
        }
        if state.verticalVelocity != 0 || state.elevationY > 0 {
            state.elevationY += state.verticalVelocity * clampedDT - 6.0 * clampedDT * clampedDT
            state.verticalVelocity -= 12.0 * clampedDT
            if state.elevationY <= 0 {
                state.elevationY = 0
                state.verticalVelocity = 0
            }
        }
        let desiredVelocity = dir * activeSpeed
        let limit = (dir.lengthSquared > 1e-9 ? acceleration : braking) * clampedDT
        let deltaVelocity = desiredVelocity - state.velocity
        let nextVelocity = deltaVelocity.length <= limit ? desiredVelocity : state.velocity + deltaVelocity.normalized * limit
        if nextVelocity.lengthSquared > 1e-9 {
            let desiredDisplacement = nextVelocity * clampedDT
            let newPosition = collisionWorld.resolveMovement(
                from: state.position,
                displacement: desiredDisplacement,
                radius: state.colliderRadius
            )
            let actualDisplacement = newPosition - state.position
            state.position = newPosition
            state.velocity = actualDisplacement * (1.0 / clampedDT)
            state.isMoving = actualDisplacement.length > 1e-5
            state.isRunning = state.isMoving && isRunning

            // Rotação suave do personagem em direção ao movimento (evita giros instantâneos rígidos)
            let movementDirection = dir.lengthSquared > 1e-9 ? dir : nextVelocity.normalized
            let targetFacing = atan2(movementDirection.x, movementDirection.z)
            var angleDiff = targetFacing - state.facingRadians
            while angleDiff > .pi { angleDiff -= 2.0 * .pi }
            while angleDiff < -.pi { angleDiff += 2.0 * .pi }
            let turnBlend = 1.0 - exp(-14.0 * clampedDT)
            let appliedDelta = angleDiff * turnBlend
            state.facingRadians += appliedDelta
            state.angularVelocityRadiansPerSec = appliedDelta / clampedDT

            if state.isMoving {
                state.walkCycleTime += clampedDT * (actualDisplacement.length / max(activeSpeed * clampedDT, 1e-6))
            }
        } else {
            state.velocity = .zero
            state.isMoving = false
            state.isRunning = false
            state.angularVelocityRadiansPerSec = 0
        }
    }
}
