import Foundation
import XCTest
import AetheryonCore

final class AdventureIntentTests: XCTestCase {
    func testWireRoundTripAndPreconditions() throws {
        let order = AdventureRequest(id: "demo", expectedRevision: 7, intent: .buy(merchant: "t", offer: "a", count: 2))
        let decoded = try JSONDecoder().decode(AdventureRequest.self, from: JSONEncoder().encode(order))
        XCTAssertEqual(decoded, order)
        XCTAssertNoThrow(try decoded.validate(currentRevision: 7))
        XCTAssertThrowsError(try decoded.validate(currentRevision: 8))
        let empty = AdventureRequest(id: "zero", expectedRevision: 0, intent: .buy(merchant: "t", offer: "a", count: 0))
        XCTAssertThrowsError(try empty.validate(currentRevision: 0))
    }
    func testProgressAndQuestConsistency() throws {
        let hero = CharacterLoadout(raceID: "demo", profile: .init(), base: .init(attack: 1, defense: 1))
        XCTAssertNil(AdventureProgress(loadout: hero, experience: 0, active: ["a"], completed: ["a"]))
        let state = try XCTUnwrap(AdventureProgress(loadout: hero, experience: 90, active: [], completed: []))
        XCTAssertEqual(state.level(thresholds: [20,90,190]),3)
        XCTAssertNil(state.level(thresholds: [20,20]))
        XCTAssertNil(state.level(thresholds: [0]))
    }
}
