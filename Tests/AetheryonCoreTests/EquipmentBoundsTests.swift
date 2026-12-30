import XCTest
import AetheryonCore

final class EquipmentBoundsTests: XCTestCase {
    func testUnequippedUpgradeAndSaturation() throws {
        var hero = CharacterLoadout(raceID: "test", profile: .init(), base: .init(attack: 10, defense: 1))
        try hero.store(.init(slot: .weapon, bonus: .init(attack: 40000, defense: 2), maximumRank: 1), id: "sword")
        try hero.improve("sword")
        XCTAssertEqual(hero.attributes, hero.base)
        try hero.equip("sword")
        XCTAssertEqual(hero.attributes, .init(attack: .max, defense: 5))
        XCTAssertThrowsError(try hero.equip("missing"))
        XCTAssertEqual(hero.equipped[.weapon], "sword")
        hero.remove(from: .weapon)
        XCTAssertEqual(hero.attributes, hero.base)
    }
}
