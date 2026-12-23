import XCTest
@testable import AetheryonCore
@testable import AetheryonWorld

final class ValdrenCourtyardTests: XCTestCase {
    func testValdrenCourtyardUsesBlenderUSDZModelsWithLODsAndSafeSpawn() {
        let zone = ValdrenCourtyardBuilder.build()

        XCTAssertEqual(zone.id, "valdren_courtyard")
        XCTAssertFalse(zone.props.isEmpty)
        XCTAssertFalse(zone.colliders.isEmpty)
        XCTAssertFalse(zone.pointLights.isEmpty)
        XCTAssertFalse(zone.minimapRegions.isEmpty)

        let usdzModels = zone.props.filter { ($0.modelRelativePath ?? "").hasSuffix(".usdz") }
        XCTAssertGreaterThanOrEqual(usdzModels.count, 30, "Pátio de Valdren Fase 2B deve usar modelos USDZ exportados do Blender")

        let withLod1 = zone.props.filter { ($0.lod1ModelRelativePath ?? "").hasSuffix("_lod1.usdz") }
        XCTAssertGreaterThanOrEqual(withLod1.count, 10, "Estruturas e árvores devem possuir LOD1 configurado")

        let windProps = zone.props.filter { $0.swaysInWind }
        XCTAssertGreaterThanOrEqual(windProps.count, 10, "Vegetação e estandartes devem responder ao vento")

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

        XCTAssertFalse(collisionWorld.hasCollision(at: Vec2(x: 14.0, z: 0.0), radius: radius))
        XCTAssertTrue(collisionWorld.hasCollision(at: Vec2(x: 14.0, z: -6.0), radius: radius))
        XCTAssertTrue(collisionWorld.hasCollision(at: Vec2(x: 14.0, z: 6.0), radius: radius))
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

        XCTAssertGreaterThan(player.position.x, 12.0)
        XCTAssertFalse(collisionWorld.hasCollision(at: player.position, radius: player.colliderRadius))
    }
}
