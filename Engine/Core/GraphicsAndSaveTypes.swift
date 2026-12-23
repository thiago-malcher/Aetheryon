import Foundation

/// Presets de qualidade gráfica efetivos na Fase 2.
public enum GraphicsQualityPreset: String, CaseIterable, Sendable, Codable, Identifiable {
    case low = "Baixa"
    case medium = "Média"
    case high = "Alta"
    case ultra = "Ultra"

    public var id: String { rawValue }
}

/// Limite de quadros por segundo configurável pelo usuário.
public enum FPSLimitOption: Int, CaseIterable, Sendable, Codable, Identifiable {
    case fps30 = 30
    case fps60 = 60
    case fps120 = 120
    case unlimited = 0

    public var id: Int { rawValue }

    public var displayName: String {
        self == .unlimited ? "Ilimitado" : "\(rawValue) FPS"
    }
}

/// Qualidade real das sombras direcionais do RealityKit.
public enum ShadowQualityOption: String, CaseIterable, Sendable, Codable, Identifiable {
    case off = "Desativadas"
    case low = "Baixa"
    case medium = "Média"
    case high = "Alta"

    public var id: String { rawValue }

    public var maxShadowDistance: Float {
        switch self {
        case .off: return 0
        case .low: return 28
        case .medium: return 52
        case .high: return 85
        }
    }
}

/// Densidade real de partículas ambientais (braseiros, Éter, névoa).
public enum ParticleQualityOption: String, CaseIterable, Sendable, Codable, Identifiable {
    case off = "Desativadas"
    case low = "Baixa"
    case medium = "Média"
    case high = "Alta"

    public var id: String { rawValue }

    public var rateMultiplier: Float {
        switch self {
        case .off: return 0.0
        case .low: return 0.35
        case .medium: return 0.70
        case .high: return 1.0
        }
    }
}

/// Escala real de renderização do framebuffer Metal (`contentScaleFactor`).
public enum RenderScaleOption: Double, CaseIterable, Sendable, Codable, Identifiable {
    case scale75 = 0.75
    case scale85 = 0.85
    case scale100 = 1.0

    public var id: Double { rawValue }

    public var displayName: String {
        "\(Int(round(rawValue * 100)))%"
    }
}

/// Modo de exibição da janela macOS.
public enum DisplayModeOption: String, CaseIterable, Sendable, Codable, Identifiable {
    case windowed = "Modo janela"
    case fullscreen = "Tela cheia"

    public var id: String { rawValue }
}

/// Horários do dia configuráveis no motor de iluminação do Pátio de Valdren.
public enum TimeOfDayPreset: String, CaseIterable, Sendable, Codable, Identifiable {
    case dawn = "Amanhecer"
    case noon = "Meio-dia"
    case sunset = "Entardecer"
    case etherNight = "Noite de Éter"

    public var id: String { rawValue }
}

/// Salvamento local leve (Fase 2) para habilitar honestamente "Continuar jornada".
public struct LocalJourneySave: Sendable, Equatable, Codable {
    public var version: String
    public var characterName: String
    public var characterClass: String
    public var level: Int
    public var currentHealth: Int
    public var maxHealth: Int
    public var currentMana: Int
    public var maxMana: Int
    public var zoneId: String
    public var position: Vec2
    public var facingRadians: Double
    public var timeOfDay: TimeOfDayPreset
    public var savedAt: Date

    public init(
        version: String = "0.2.0",
        characterName: String = "Guardião de Valdren",
        characterClass: String = "Guardião",
        level: Int = 1,
        currentHealth: Int = 420,
        maxHealth: Int = 420,
        currentMana: Int = 180,
        maxMana: Int = 180,
        zoneId: String = "valdren_courtyard",
        position: Vec2 = .zero,
        facingRadians: Double = 0,
        timeOfDay: TimeOfDayPreset = .noon,
        savedAt: Date = Date()
    ) {
        self.version = version
        self.characterName = characterName
        self.characterClass = characterClass
        self.level = level
        self.currentHealth = currentHealth
        self.maxHealth = maxHealth
        self.currentMana = currentMana
        self.maxMana = maxMana
        self.zoneId = zoneId
        self.position = position
        self.facingRadians = facingRadians
        self.timeOfDay = timeOfDay
        self.savedAt = savedAt
    }
}
