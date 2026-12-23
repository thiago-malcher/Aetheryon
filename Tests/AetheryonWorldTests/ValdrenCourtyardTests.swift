import XCTest
@testable import AetheryonCore
@testable import AetheryonWorld

final class ValdrenCourtyardTests: XCTestCase {
    func testValdrenCourtyardHasDetailedUSDModelsAndSafeSpawn() {
        let zone = ValdrenCourtyardBuilder.build()

        XCTAssertEqual(zone.id, "valdren_courtyard")
        XCTAssertFalse(zone.props.isEmpty)
        XCTAssertFalse(zone.colliders.isEmpty)
        XCTAssertFalse(zone.pointLights.isEmpty)
        XCTAssertFalse(zone.minimapRegions.isEmpty, "Minimapa deve ser alimentado pelas regiões reais da zona")

        let usdModels = zone.props.filter { $0.shape == .usdModel }
        XCTAssertGreaterThanOrEqual(usdModels.count, 10, "Pátio de Valdren Fase 2 deve utilizar modelos 3D USD modulares")
        XCTAssertTrue(usdModels.allSatisfy { ($0.modelRelativePath ?? "").hasSuffix(".usda") })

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

        XCTAssertFalse(
            collisionWorld.hasCollision(at: Vec2(x: 14.0, z: 0.0), radius: radius),
            "Ponte leste de Valdren deve permitir travessia"
        )
        XCTAssertTrue(
            collisionWorld.hasCollision(at: Vec2(x: 14.0, z: -6.0), radius: radius),
            "Canal do rio ao norte da ponte deve impedir passagem"
        )
        XCTAssertTrue(
            collisionWorld.hasCollision(at: Vec2(x: 14.0, z: 6.0), radius: radius),
            "Canal do rio ao sul da ponte deve impedir passagem"
        )
    }

    func testCharacterCanWalkAndRunOntoBridgeWithoutGettingStuck() {
        let zone = ValdrenCourtyardBuilder.build()
        let collisionWorld = zone.collisionWorld
        let simulator = CharacterMovementSimulator()
        var player = CharacterState(position: zone.spawnPoint)

        for _ in 0..<60 {
            simulator.step(
                state: &player,
                input: DirectionalInput(right: true),
                isRunning: true,
                cameraYawRadians: 0.0,
                collisionWorld: collisionWorld,
                deltaTime: 0.05
            )
        }

        XCTAssertGreaterThan(player.position.x, 12.0, "Guardião deve conseguir atravessar a praça correndo até a ponte leste")
        XCTAssertFalse(collisionWorld.hasCollision(at: player.position, radius: player.colliderRadius))
    }
}
