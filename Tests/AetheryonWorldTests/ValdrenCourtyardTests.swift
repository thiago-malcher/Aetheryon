import XCTest
@testable import AetheryonCore
@testable import AetheryonWorld

final class ValdrenCourtyardTests: XCTestCase {
    func testValdrenCourtyardSpawnIsSafeAndMarkedProvisional() {
        let zone = ValdrenCourtyardBuilder.build()

        XCTAssertEqual(zone.id, "valdren_courtyard")
        XCTAssertTrue(zone.isProvisionalPrototype, "Cena da Fase 1 deve estar marcada como protótipo provisório")
        XCTAssertFalse(zone.props.isEmpty)
        XCTAssertFalse(zone.colliders.isEmpty)
        XCTAssertFalse(zone.pointLights.isEmpty)
        XCTAssertTrue(zone.props.allSatisfy { $0.isProvisionalPrototype })

        let collisionWorld = zone.collisionWorld
        XCTAssertFalse(
            collisionWorld.hasCollision(at: zone.spawnPoint, radius: 0.42),
            "Ponto de spawn no Pátio de Valdren não pode colidir com obstáculos"
        )
    }

    func testBridgeIsWalkableAndRiverBlocksPassage() {
        let zone = ValdrenCourtyardBuilder.build()
        let collisionWorld = zone.collisionWorld
        let radius = 0.42

        // Centro da ponte leste (z = 0, x = 14) deve ser transitável
        XCTAssertFalse(
            collisionWorld.hasCollision(at: Vec2(x: 14.0, z: 0.0), radius: radius),
            "Ponte leste de Valdren deve permitir travessia"
        )

        // Água do rio ao norte da ponte (x = 14, z = -6) deve bloquear o personagem
        XCTAssertTrue(
            collisionWorld.hasCollision(at: Vec2(x: 14.0, z: -6.0), radius: radius),
            "Canal do rio ao norte da ponte deve impedir passagem"
        )

        // Água do rio ao sul da ponte (x = 14, z = 6) deve bloquear o personagem
        XCTAssertTrue(
            collisionWorld.hasCollision(at: Vec2(x: 14.0, z: 6.0), radius: radius),
            "Canal do rio ao sul da ponte deve impedir passagem"
        )
    }

    func testCharacterCanWalkFromCenterOntoBridgeWithoutGettingStuck() {
        let zone = ValdrenCourtyardBuilder.build()
        let collisionWorld = zone.collisionWorld
        let simulator = CharacterMovementSimulator()
        var player = CharacterState(position: zone.spawnPoint)

        // Câmera com yaw = 0 -> right aponta exatamente para +X (direção da ponte leste)
        for _ in 0..<80 {
            simulator.step(
                state: &player,
                input: DirectionalInput(right: true),
                cameraYawRadians: 0.0,
                collisionWorld: collisionWorld,
                deltaTime: 0.05
            )
        }

        XCTAssertGreaterThan(player.position.x, 12.0, "Personagem deve conseguir atravessar a praça e entrar na ponte leste")
        XCTAssertFalse(collisionWorld.hasCollision(at: player.position, radius: player.colliderRadius))
    }
}
