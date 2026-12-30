import XCTest
import AetheryonCore

final class CharacterLoadoutTests: XCTestCase {
    func testReplaceAndUpgrade() throws {
        var hero = CharacterLoadout(raceID: "test", profile: .init(), base: .init(attack: 1, defense: 2))
        let item = CharacterLoadout.Item(slot: .shield, bonus: .init(attack: 0, defense: 3), maximumRank: 1)
        XCTAssertThrowsError(try hero.equip("a"))
        try hero.store(item, id: "a")
        try hero.store(item, id: "b")
        try hero.equip("a")
        try hero.improve("a")
        XCTAssertThrowsError(try hero.improve("a"))
        XCTAssertThrowsError(try hero.store(item, id: "a"))
        XCTAssertEqual(hero.attributes.defense, 8)
        try hero.equip("b")
        XCTAssertEqual(hero.attributes.defense, 5)
        XCTAssertEqual(hero.inventory.count, 2)
        hero.remove(from: .shield)
        XCTAssertEqual(hero.attributes, hero.base)
    }
}
