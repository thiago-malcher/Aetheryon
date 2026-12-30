import XCTest
@testable import AetheryonCore
@testable import AetheryonAnimation

final class CharacterAnimationTests: XCTestCase {
    func testAllThirteenGuardianAnimationStatesExist() {
        XCTAssertEqual(CharacterAnimationState.allCases.count, 13)
    }

    func testIdleWalkRunTransitionsAndZeroFootSlidingStrideSync() {
        var controller = CharacterAnimationController(walkStrideLengthMeters: 1.6, runStrideLengthMeters: 2.4, blendDuration: 0.12)

        _ = controller.update(horizontalSpeed: 0.0, isRunning: false, angularVelocityRadiansPerSec: 0.0, deltaTime: 0.05)
        XCTAssertEqual(controller.currentState, .idle)

        let walkSteps = 20
        let dt = 0.02
        let walkSpeed = 1.6 / (Double(walkSteps) * dt)
        for _ in 0..<walkSteps {
            _ = controller.update(horizontalSpeed: walkSpeed, isRunning: false, angularVelocityRadiansPerSec: 0.0, deltaTime: dt)
        }
        XCTAssertEqual(controller.currentState, .walk)
        XCTAssertEqual(controller.stridePhase, 2.0 * .pi, accuracy: 1e-4)

        _ = controller.update(horizontalSpeed: 7.2, isRunning: true, angularVelocityRadiansPerSec: 0.0, deltaTime: 0.02)
        XCTAssertEqual(controller.currentState, .run)
    }

    func testOneShotAnimationsIncludingBlockDodgeEquipReturnToLocomotion() {
        var controller = CharacterAnimationController()

        for action in [CharacterAnimationState.attackDemo, .blockDemo, .dodgeDemo, .hitReact, .interact, .equipWeaponDemo] {
            controller.trigger(action)
            XCTAssertEqual(controller.currentState, action)

            for _ in 0..<30 {
                _ = controller.update(horizontalSpeed: 0.0, isRunning: false, angularVelocityRadiansPerSec: 0.0, deltaTime: 0.04)
            }
            XCTAssertEqual(controller.currentState, .idle, "\(action.rawValue) deve retornar para Repouso")
        }
    }

    func testDeathAndStandUpCycle() {
        var controller = CharacterAnimationController()
        controller.trigger(.deathDemo)
        let downPose = controller.update(horizontalSpeed: 0.0, isRunning: false, angularVelocityRadiansPerSec: 0.0, deltaTime: 0.05)
        XCTAssertEqual(controller.currentState, .deathDemo)
        XCTAssertLessThan(downPose.pelvisOffsetY, 0.0)

        controller.trigger(.standUpDemo)
        XCTAssertEqual(controller.currentState, .standUpDemo)
        for _ in 0..<30 {
            _ = controller.update(horizontalSpeed: 0.0, isRunning: false, angularVelocityRadiansPerSec: 0.0, deltaTime: 0.04)
        }
        XCTAssertEqual(controller.currentState, .idle)
    }

    func testSixClassesAndFiveCreaturesCatalogIntegrity() throws {
        XCTAssertEqual(AetheryonCharacterClass.allCases.count, 6)
        XCTAssertEqual(AetheryonCreatureSpecies.allCases.count, 5)
        XCTAssertTrue(AetheryonCharacterClass.guardiao.isPlayableInCurrentPhase)

        let profile = CharacterCustomizationProfile()
        let encoded = try JSONEncoder().encode(profile)
        let decoded = try JSONDecoder().decode(CharacterCustomizationProfile.self, from: encoded)
        XCTAssertEqual(decoded, profile)
    }
    func testJumpClipReturnsToLocomotion() {
        var controller = CharacterAnimationController()
        controller.trigger(.jump)
        XCTAssertEqual(controller.currentState, .jump)
        for _ in 0..<25 {
            _ = controller.update(horizontalSpeed: 1.75, isRunning: false, angularVelocityRadiansPerSec: 0.0, deltaTime: 0.04)
        }
        XCTAssertEqual(controller.currentState, .walk)
    }
}
