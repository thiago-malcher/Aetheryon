import Foundation
import Metal
import Darwin
import AetheryonCore
import AetheryonAnimation

/// Informações reais do dispositivo Metal ativo no macOS.
public struct MetalGPUInfo: Sendable, Equatable {
    public let deviceName: String
    public let supportsMac2: Bool
    public let supportsMetal3: Bool
    public let supportsRaytracing: Bool
    public let hasUnifiedMemory: Bool
    public let deviceCount: Int

    public static func detect() -> MetalGPUInfo {
        let all = MTLCopyAllDevices()
        let active = MTLCreateSystemDefaultDevice() ?? all.first
        guard let dev = active else {
            return MetalGPUInfo(
                deviceName: "Dispositivo Metal indisponível",
                supportsMac2: false,
                supportsMetal3: false,
                supportsRaytracing: false,
                hasUnifiedMemory: false,
                deviceCount: 0
            )
        }
        return MetalGPUInfo(
            deviceName: dev.name,
            supportsMac2: dev.supportsFamily(.mac2),
            supportsMetal3: dev.supportsFamily(.metal3),
            supportsRaytracing: dev.supportsRaytracing,
            hasUnifiedMemory: dev.hasUnifiedMemory,
            deviceCount: all.count
        )
    }

    /// Memória residente real do processo em megabytes (para diagnóstico F3).
    public static func currentResidentMemoryMB() -> Double {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        let result: kern_return_t = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        return Double(info.resident_size) / (1024.0 * 1024.0)
    }
}

/// Telemetria em tempo real da cena 3D (FPS, GPU, animação, memória, cache e culling).
public struct SceneTelemetry: Sendable, Equatable {
    public var trainingHits: Int = 0
    public var fps: Double
    public var frameTimeMs: Double
    public var playerPosition: Vec2
    public var playerFacingRadians: Double
    public var animationState: CharacterAnimationState
    public var isRunning: Bool
    public var cameraZoom: Double
    public var cameraYawDegrees: Double
    public var isMoving: Bool
    public var colliderCount: Int
    public var propCount: Int
    public var visiblePropCount: Int
    public var residentMemoryMB: Double
    public var cacheStats: AssetCacheStats
    public var gpuInfo: MetalGPUInfo

    public static func initial(gpuInfo: MetalGPUInfo = .detect()) -> SceneTelemetry {
        SceneTelemetry(
            fps: 0,
            frameTimeMs: 0,
            playerPosition: .zero,
            playerFacingRadians: 0,
            animationState: .idle,
            isRunning: false,
            cameraZoom: 27,
            cameraYawDegrees: 45,
            isMoving: false,
            colliderCount: 0,
            propCount: 0,
            visiblePropCount: 0,
            residentMemoryMB: 0,
            cacheStats: .empty,
            gpuInfo: gpuInfo
        )
    }
}

/// Configurações gráficas efetivas e persistentes da Fase 2.
/// Todas as propriedades abaixo possuem efeito real implementado no motor RealityKit + Metal.
public struct RendererSettings: Sendable, Equatable, Codable {
    public var qualityPreset: GraphicsQualityPreset
    public var fpsLimit: FPSLimitOption
    public var shadowQuality: ShadowQualityOption
    public var renderDistance: Double
    public var particleQuality: ParticleQualityOption
    public var renderScale: RenderScaleOption
    public var displayMode: DisplayModeOption
    public var timeOfDay: TimeOfDayPreset
    public var autoDayNightCycle: Bool
    public var showFPSOverlay: Bool
    public var enableObstacleOcclusion: Bool
    public var enableCameraRotation: Bool

    public init(
        qualityPreset: GraphicsQualityPreset = .high,
        fpsLimit: FPSLimitOption = .unlimited,
        shadowQuality: ShadowQualityOption = .high,
        renderDistance: Double = 56.0,
        particleQuality: ParticleQualityOption = .high,
        renderScale: RenderScaleOption = .scale100,
        displayMode: DisplayModeOption = .windowed,
        timeOfDay: TimeOfDayPreset = .noon,
        autoDayNightCycle: Bool = false,
        showFPSOverlay: Bool = false,
        enableObstacleOcclusion: Bool = true,
        enableCameraRotation: Bool = true
    ) {
        self.qualityPreset = qualityPreset
        self.fpsLimit = fpsLimit
        self.shadowQuality = shadowQuality
        self.renderDistance = renderDistance
        self.particleQuality = particleQuality
        self.renderScale = renderScale
        self.displayMode = displayMode
        self.timeOfDay = timeOfDay
        self.autoDayNightCycle = autoDayNightCycle
        self.showFPSOverlay = showFPSOverlay
        self.enableObstacleOcclusion = enableObstacleOcclusion
        self.enableCameraRotation = enableCameraRotation
    }

    /// Aplica um preset de qualidade real (ajustando sombras, partículas, distância de renderização e escala).
    public mutating func applyPreset(_ preset: GraphicsQualityPreset) {
        qualityPreset = preset
        switch preset {
        case .low:
            shadowQuality = .off
            renderDistance = 28.0
            particleQuality = .off
            renderScale = .scale75
        case .medium:
            shadowQuality = .low
            renderDistance = 38.0
            particleQuality = .low
            renderScale = .scale85
        case .high:
            shadowQuality = .medium
            renderDistance = 50.0
            particleQuality = .medium
            renderScale = .scale100
        case .ultra:
            shadowQuality = .high
            renderDistance = 65.0
            particleQuality = .high
            renderScale = .scale100
        }
    }
}
