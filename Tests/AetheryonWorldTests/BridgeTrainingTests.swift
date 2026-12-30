import XCTest
import AetheryonWorld
import AetheryonCore

final class BridgeTrainingTests: XCTestCase {
    func testReachFacingAndCompletion() {
        var trial = BridgeTraining()
        let near = Vec2(x: 5.6, z: -0.3)
        XCTAssertFalse(trial.strike(from: .zero, facing: 0))
        XCTAssertFalse(trial.strike(from: near, facing: 0))
        for count in 1...3 {
            XCTAssertTrue(trial.strike(from: near, facing: .pi))
            XCTAssertEqual(trial.hits, count)
        }
        XCTAssertFalse(trial.strike(from: near, facing: .pi))
    }

    func testTargetSolidAndBridgeApproachFree() {
        let world = ValdrenCourtyardBuilder.build().collisionWorld
        XCTAssertTrue(world.hasCollision(at: BridgeTraining.target, radius: 0.42))
        for step in 0...150 {
            XCTAssertFalse(world.hasCollision(at: Vec2(x: Double(step)/10, z: 0), radius: 0.42))
        }
    }
}
