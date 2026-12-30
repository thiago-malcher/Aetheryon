import XCTest
@testable import AetheryonCore

final class MovementAndCollisionTests: XCTestCase {
    func testEightDirectionalInputHasConsistentSpeedIncludingDiagonals() {
        let yaw = IsometricCameraState.defaultYawRadians
        let directions: [DirectionalInput] = [
            DirectionalInput(up: true),
            DirectionalInput(down: true),
            DirectionalInput(left: true),
            DirectionalInput(right: true),
            DirectionalInput(up: true, right: true),
            DirectionalInput(up: true, left: true),
            DirectionalInput(down: true, right: true),
            DirectionalInput(down: true, left: true)
        ]

        for input in directions {
            let worldDir = input.worldDirection(cameraYawRadians: yaw)
            XCTAssertEqual(worldDir.length, 1.0, accuracy: 1e-6, "Todas as 8 direções devem ter módulo 1.0")
        }

        // Sem entrada ou entradas opostas cancelam-se
        XCTAssertEqual(DirectionalInput.idle.worldDirection(cameraYawRadians: yaw), .zero)
        XCTAssertEqual(DirectionalInput(up: true, down: true).worldDirection(cameraYawRadians: yaw), .zero)
        XCTAssertEqual(DirectionalInput(left: true, right: true).worldDirection(cameraYawRadians: yaw), .zero)
    }

    func testDiagonalMovementCoversSameDistanceAsCardinalMovement() {
        let openWorld = CollisionWorld(
            playableBounds: AABB2D(minX: -50, maxX: 50, minZ: -50, maxZ: 50),
            colliders: []
        )
        let simulator = CharacterMovementSimulator()
        let yaw = IsometricCameraState.defaultYawRadians

        var cardinal = CharacterState(position: .zero, moveSpeed: 6.0)
        var diagonal = CharacterState(position: .zero, moveSpeed: 6.0)

        for _ in 0..<20 {
            simulator.step(state: &cardinal, input: DirectionalInput(up: true), cameraYawRadians: yaw, collisionWorld: openWorld, deltaTime: 0.05)
            simulator.step(state: &diagonal, input: DirectionalInput(up: true, right: true), cameraYawRadians: yaw, collisionWorld: openWorld, deltaTime: 0.05)
        }

        XCTAssertEqual(cardinal.position.length, 6.0, accuracy: 1e-5)
        XCTAssertEqual(diagonal.position.length, 6.0, accuracy: 1e-5)
        XCTAssertEqual(cardinal.position.length, diagonal.position.length, accuracy: 1e-6)
    }

    func testCollisionPreventsPenetrationAndAllowsSmoothSliding() {
        let wall = SolidCollider(
            id: "wall",
            bounds: AABB2D(minX: 2.0, maxX: 3.0, minZ: -5.0, maxZ: 5.0)
        )
        let world = CollisionWorld(
            playableBounds: AABB2D(minX: -10, maxX: 10, minZ: -10, maxZ: 10),
            colliders: [wall]
        )

        let radius = 0.5
        // Tenta atravessar a parede na diagonal (+X, +Z)
        let start = Vec2(x: 1.4, z: 0.0)
        let resolved = world.resolveMovement(from: start, displacement: Vec2(x: 2.0, z: 1.5), radius: radius)

        // Não pode penetrar a parede (deve parar em x <= 2.0 - radius = 1.5)
        XCTAssertLessThanOrEqual(resolved.x, 1.5 + 1e-5)
        XCTAssertFalse(world.hasCollision(at: resolved, radius: radius))
        // Deve deslizar ao longo do eixo Z
        XCTAssertEqual(resolved.z, 1.5, accuracy: 1e-4)
    }

    func testPlayableBoundsClampCharacter() {
        let world = CollisionWorld(
            playableBounds: AABB2D(minX: -5, maxX: 5, minZ: -5, maxZ: 5),
            colliders: []
        )
        let radius = 0.4
        let resolved = world.resolveMovement(from: Vec2(x: 4.0, z: 4.0), displacement: Vec2(x: 10.0, z: 10.0), radius: radius)

        XCTAssertEqual(resolved.x, 4.6, accuracy: 1e-6)
        XCTAssertEqual(resolved.z, 4.6, accuracy: 1e-6)
        XCTAssertFalse(world.hasCollision(at: resolved, radius: radius))
    }

    func testIsometricCameraZoomClampingAndFollow() {
        var cam = IsometricCameraState(
            targetPosition: .zero,
            zoomDistance: 22.0,
            minZoomDistance: 13.0,
            maxZoomDistance: 34.0
        )

        cam.applyZoom(delta: -100.0)
        XCTAssertEqual(cam.zoomDistance, 13.0, accuracy: 1e-6)

        cam.applyZoom(delta: 200.0)
        XCTAssertEqual(cam.zoomDistance, 34.0, accuracy: 1e-6)

        cam.updateFollow(desiredTarget: Vec2(x: 10.0, z: -4.0), deltaTime: 0.1)
        XCTAssertGreaterThan(cam.targetPosition.x, 0.0)
        XCTAssertLessThan(cam.targetPosition.z, 0.0)
        XCTAssertGreaterThan(cam.worldPosition.y, 10.0, "Câmera isométrica deve permanecer elevada")
    }
    func testJumpRisesAndLandsWithoutDoubleJump() {
        let world = CollisionWorld(playableBounds: AABB2D(minX: -20, maxX: 20, minZ: -20, maxZ: 20), colliders: [])
        let sim = CharacterMovementSimulator()
        var state = CharacterState(position: .zero)
        sim.step(state: &state, input: .idle, cameraYawRadians: 0, collisionWorld: world, deltaTime: 0.02, jumpRequested: true)
        XCTAssertGreaterThan(state.elevationY, 0)
        var maxHeight = state.elevationY
        for i in 0..<40 {
            sim.step(state: &state, input: .idle, cameraYawRadians: 0, collisionWorld: world, deltaTime: 0.02, jumpRequested: i == 5)
            maxHeight = max(maxHeight, state.elevationY)
        }
        XCTAssertTrue(state.isGrounded)
        XCTAssertEqual(state.elevationY, 0, accuracy: 1e-6)
        XCTAssertEqual(maxHeight, 0.735, accuracy: 0.02)
    }

    func testCameraTiltLimits() {
        var cam = IsometricCameraState()
        cam.tilt(byRadians: 10)
        XCTAssertEqual(cam.pitchRadians, 65 * .pi / 180, accuracy: 1e-6)
        cam.tilt(byRadians: -10)
        XCTAssertEqual(cam.pitchRadians, 10 * .pi / 180, accuracy: 1e-6)
        cam.resetOrientation()
        XCTAssertEqual(cam.pitchRadians, IsometricCameraState.defaultPitchRadians)
    }
    func testAccelerationAndBraking() {
        let world = CollisionWorld(playableBounds: AABB2D(minX: -20, maxX: 20, minZ: -20, maxZ: 20), colliders: [])
        let sim = CharacterMovementSimulator(acceleration: 12, braking: 18)
        var state = CharacterState(position: .zero, moveSpeed: 1.75)
        sim.step(state: &state, input: DirectionalInput(up: true), cameraYawRadians: 0, collisionWorld: world, deltaTime: 0.05)
        XCTAssertEqual(state.velocity.length, 0.6, accuracy: 1e-6)
        sim.step(state: &state, input: .idle, cameraYawRadians: 0, collisionWorld: world, deltaTime: 0.05)
        XCTAssertEqual(state.velocity.length, 0, accuracy: 1e-6)
    }
}
