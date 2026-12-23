import Foundation

/// As seis classes jogáveis oficiais do universo Aetheryon.
/// Na Fase 2B (v0.2.1), o Guardião é o personagem jogável completo;
/// as demais classes possuem arquitetura, identidade e modelos base iniciais em `Assets/Models/Characters/Classes/`.
public enum AetheryonCharacterClass: String, CaseIterable, Sendable, Codable, Identifiable {
    case guardiao = "Guardião"
    case arcanista = "Arcanista"
    case sentinela = "Sentinela"
    case xama = "Xamã"
    case espectro = "Espectro"
    case forjarruna = "Forjarruna"

    public var id: String { rawValue }

    public var isPlayableInCurrentPhase: Bool {
        self == .guardiao
    }

    public var roleSummary: String {
        switch self {
        case .guardiao: return "Vanguarda blindada de Valdren — espada longa, escudo e proteção tática."
        case .arcanista: return "Manipulador das correntes puras de Éter (planejado — modelo base disponível)."
        case .sentinela: return "Especialista em longo alcance e patrulha (planejado — modelo base disponível)."
        case .xama: return "Guardião elemental de totens e restauração (planejado — modelo base disponível)."
        case .espectro: return "Combate ágil nas sombras com lâminas duplas (planejado — modelo base disponível)."
        case .forjarruna: return "Guerreiro artífice de runas de Éter em armas (planejado — modelo base disponível)."
        }
    }

    public var modelRelativePath: String {
        switch self {
        case .guardiao: return "Models/Characters/guardian_hero.usdz"
        case .arcanista: return "Models/Characters/Classes/arcanista_base.usdz"
        case .sentinela: return "Models/Characters/Classes/sentinela_base.usdz"
        case .xama: return "Models/Characters/Classes/xama_base.usdz"
        case .espectro: return "Models/Characters/Classes/espectro_base.usdz"
        case .forjarruna: return "Models/Characters/Classes/forjarruna_base.usdz"
        }
    }
}

/// Estrutura reutilizável preparada para personalização futura de rosto, cabelo, trajes e equipamentos.
public struct CharacterCustomizationProfile: Sendable, Equatable, Codable {
    public var characterClass: AetheryonCharacterClass
    public var facePresetId: String
    public var hairStyleId: String
    public var hairColorHex: String
    public var outfitPaletteId: String
    public var rightHandWeaponId: String?
    public var leftHandEquipmentId: String?
    public var capeStyleId: String

    public init(
        characterClass: AetheryonCharacterClass = .guardiao,
        facePresetId: String = "valdren_adult_01",
        hairStyleId: String = "layered_short_01",
        hairColorHex: String = "#423021",
        outfitPaletteId: String = "valdren_steel_ether",
        rightHandWeaponId: String? = "Models/Weapons/guardian_sword.usdz",
        leftHandEquipmentId: String? = "Models/Weapons/guardian_shield.usdz",
        capeStyleId: String = "valdren_ether_cloak"
    ) {
        self.characterClass = characterClass
        self.facePresetId = facePresetId
        self.hairStyleId = hairStyleId
        self.hairColorHex = hairColorHex
        self.outfitPaletteId = outfitPaletteId
        self.rightHandWeaponId = rightHandWeaponId
        self.leftHandEquipmentId = leftHandEquipmentId
        self.capeStyleId = capeStyleId
    }
}

/// Catálogo oficial das 5 criaturas originais preparadas na Fase 2B (modelos rigged em `Assets/Models/Creatures/`).
public enum AetheryonCreatureSpecies: String, CaseIterable, Sendable, Codable, Identifiable {
    case loboCinzento = "Lobo Cinzento de Valdren"
    case golemDeEter = "Golem de Éter"
    case aranhaDasRuinas = "Aranha das Ruínas"
    case saqueadorDasFronteiras = "Saqueador das Fronteiras"
    case guardiaoCorrompido = "Guardião Corrompido"

    public var id: String { rawValue }

    public var modelRelativePath: String {
        switch self {
        case .loboCinzento: return "Models/Creatures/lobo_cinzento_valdren.usdz"
        case .golemDeEter: return "Models/Creatures/golem_de_eter.usdz"
        case .aranhaDasRuinas: return "Models/Creatures/aranha_das_ruinas.usdz"
        case .saqueadorDasFronteiras: return "Models/Creatures/saqueador_das_fronteiras.usdz"
        case .guardiaoCorrompido: return "Models/Creatures/guardiao_corrompido.usdz"
        }
    }
}
