/// Protótipo em memória. Identificadores de raça e de item pertencem ao catálogo do jogo.
public struct CharacterLoadout: Sendable {
    public enum Slot: Sendable { case weapon, shield, cloak, chest, boots }
    public enum Failure: Error { case duplicate, missing, maximumRank }
    public struct Attributes: Sendable, Equatable {
        public var attack: UInt16
        public var defense: UInt16
        public init(attack: UInt16, defense: UInt16) {
            self.attack = attack
            self.defense = defense
        }
    }
    public struct Item: Sendable {
        public let slot: Slot
        public let bonus: Attributes
        public let maximumRank: UInt8
        public fileprivate(set) var rank: UInt8 = 0
        public init(slot: Slot, bonus: Attributes, maximumRank: UInt8) {
            self.slot = slot
            self.bonus = bonus
            self.maximumRank = maximumRank
        }
    }
    public let raceID: String
    public var profile: CharacterCustomizationProfile
    public let base: Attributes
    public private(set) var inventory: [String: Item] = [:]
    public private(set) var equipped: [Slot: String] = [:]

    public init(raceID: String, profile: CharacterCustomizationProfile, base: Attributes) {
        self.raceID = raceID
        self.profile = profile
        self.base = base
    }
    public mutating func store(_ item: Item, id: String) throws {
        guard inventory[id] == nil else { throw Failure.duplicate }
        inventory[id] = item
    }
    public mutating func equip(_ id: String) throws {
        guard let item = inventory[id] else { throw Failure.missing }
        equipped[item.slot] = id
    }
    public mutating func remove(from slot: Slot) { equipped[slot] = nil }
    public mutating func improve(_ id: String) throws {
        guard var item = inventory[id] else { throw Failure.missing }
        guard item.rank < item.maximumRank else { throw Failure.maximumRank }
        item.rank += 1
        inventory[id] = item
    }
    /// Regra experimental linear com saturação, sem custos ou economia.
    public var attributes: Attributes {
        func total(_ key: KeyPath<Attributes, UInt16>) -> UInt16 {
            let sum = equipped.values.compactMap { inventory[$0] }.reduce(Int(base[keyPath: key])) {
                $0 + Int($1.bonus[keyPath: key]) * (1 + Int($1.rank))
            }
            return UInt16(clamping: sum)
        }
        return Attributes(attack: total(\.attack), defense: total(\.defense))
    }
}
