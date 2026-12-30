/// Contrato experimental 032C. O remetente não escolhe o herói autenticado,
/// recompensas, preços, experiência ou resultados da fabricação.
public enum AdventureIntent: Codable, Equatable, Sendable {
    case customize(face: String, hair: String, palette: String)
    case equip(instance: String)
    case collect(drop: String)
    case forge(smith: String, item: String)
    case craft(station: String, recipe: String)
    case buy(merchant: String, offer: String, count: UInt16)
    case sell(merchant: String, item: String)
    case talk(npc: String)
    case accept(npc: String, quest: String)
    case deliver(npc: String, quest: String)
}

/// A sessão autenticada e o armazenamento das revisões caberão à autoridade.
public struct AdventureRequest: Codable, Equatable, Sendable {
    public let id: String
    public let expectedRevision: UInt64
    public let intent: AdventureIntent

    public init(id: String, expectedRevision: UInt64, intent: AdventureIntent) {
        self.id = id
        self.expectedRevision = expectedRevision
        self.intent = intent
    }

    public enum Invalid: Error { case missingID, stale, emptyOrder }
    /// Pré-condições locais. A autorização e a deduplicação ainda são externas.
    public func validate(currentRevision: UInt64) throws {
        guard !id.isEmpty else { throw Invalid.missingID }
        guard currentRevision == expectedRevision else { throw Invalid.stale }
        if case .buy(_, _, 0) = intent { throw Invalid.emptyOrder }
    }
}

public struct AdventureProgress: Sendable {
    public var loadout: CharacterLoadout
    public let experience: UInt64
    public let activeQuests: Set<String>
    public let completedQuests: Set<String>

    public init?(loadout: CharacterLoadout, experience: UInt64,
                 active: Set<String>, completed: Set<String>) {
        guard active.isDisjoint(with: completed) else { return nil }
        self.loadout = loadout
        self.experience = experience
        activeQuests = active
        completedQuests = completed
    }

    /// Limiares cumulativos fornecidos pelo catálogo a partir do nível 2.
    public func level(thresholds: [UInt64]) -> Int? {
        var last: UInt64 = 0
        var result = 1
        for threshold in thresholds {
            guard threshold > last else { return nil }
            if experience >= threshold { result += 1 }
            last = threshold
        }
        return result
    }
}
