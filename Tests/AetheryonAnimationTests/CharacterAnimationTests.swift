import XCTest
@testable import AetheryonCore
@testable import AetheryonAnimation

final class CharacterAnimationTests: XCTestCase {
    func testIdleWalkRunTransitionsAndZeroFootSlidingStrideSync() {
        var controller = CharacterAnimationController(walkStrideLengthMeters: 1.6, runStrideLengthMeters: 2.4, blendDuration: 0.12)

        // Parado inicialmente
        _ = controller.update(horizontalSpeed: 0.0, isRunning: false, angularVelocityRadiansPerSec: 0.0, deltaTime: 0.05)
        XCTAssertEqual(controller.currentState, .idle)

        // Caminhando exatamente 1.6 metros (1 ciclo completo de passada = 2π)
        let walkSteps = 20
        let dt = 0.02
        let walkSpeed = 1.6 / (Double(walkSteps) * dt) // 4.0 m/s
        for _ in 0..<walkSteps {
            _ = controller.update(horizontalSpeed: walkSpeed, isRunning: false, angularVelocityRadiansPerSec: 0.0, deltaTime: dt)
        }
        XCTAssertEqual(controller.currentState, .walk)
        XCTAssertEqual(controller.stridePhase, 2.0 * .pi, accuracy: 1e-4, "Fase da passada deve acompanhar exatamente a distância percorrida para evitar deslizamento dos pés")

        // Correndo com Shift
        _ = controller.update(horizontalSpeed: 7.2, isRunning: true, angularVelocityRadiansPerSec: 0.0, deltaTime: 0.02)
        XCTAssertEqual(controller.currentState, .run)
    }

    func testOneShotAttackHitAndInteractReturnToLocomotion() {
        var controller = CharacterAnimationController()

        for action in [CharacterAnimationState.attackDemo, .hitReact, .interact] {
            controller.trigger(action)
            XCTAssertEqual(controller.currentState, action)

            // Avança além da duração da animação one-shot
            for _ in 0..<25 {
                _ = controller.update(horizontalSpeed: 0.0, isRunning: false, angularVelocityRadiansPerSec: 0.0, deltaTime: 0.04)
            }
            XCTAssertEqual(controller.currentState, .idle, "\(action.rawValue) deve retornar suavemente para Parado após concluir")
        }
    }

    func testTurnAnimationActivatesWhenRotatingInPlace() {
        var controller = CharacterAnimationController()
        _ = controller.update(horizontalSpeed: 0.0, isRunning: false, angularVelocityRadiansPerSec: 3.0, deltaTime: 0.03)
        XCTAssertEqual(controller.currentState, .turn)
    }

    func testLocalJourneySaveEncodesAndDecodesCleanly() throws {
        let original = LocalJourneySave(
            position: Vec2(x: 4.5, z: -2.25),
            facingRadians: 1.2,
            timeOfDay: .sunset
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(LocalJourneySave.self, from: data)
        XCTAssertEqual(decoded.position, original.position)
        XCTAssertEqual(decoded.timeOfDay, .sunset)
        XCTAssertEqual(decoded.characterClass, "Guardião")
    }
}
