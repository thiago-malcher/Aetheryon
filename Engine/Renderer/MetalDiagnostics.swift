import Foundation
import Metal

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
}

/// Telemetria em tempo real da cena 3D (FPS, GPU, posição e câmera).
public struct SceneTelemetry: Sendable, Equatable {
    public var fps: Double
    public var frameTimeMs: Double
    public var playerPosition: (x: Double, z: Double)
    public var cameraZoom: Double
    public var cameraYawDegrees: Double
    public var isMoving: Bool
    public var colliderCount: Int
    public var propCount: Int
    public var gpuInfo: MetalGPUInfo

    public static func == (lhs: SceneTelemetry, rhs: SceneTelemetry) -> Bool {
        lhs.fps == rhs.fps &&
        lhs.frameTimeMs == rhs.frameTimeMs &&
        lhs.playerPosition.x == rhs.playerPosition.x &&
        lhs.playerPosition.z == rhs.playerPosition.z &&
        lhs.cameraZoom == rhs.cameraZoom &&
        lhs.cameraYawDegrees == rhs.cameraYawDegrees &&
        lhs.isMoving == rhs.isMoving &&
        lhs.colliderCount == rhs.colliderCount &&
        lhs.propCount == rhs.propCount &&
        lhs.gpuInfo == rhs.gpuInfo
    }

    public static func initial(gpuInfo: MetalGPUInfo = .detect()) -> SceneTelemetry {
        SceneTelemetry(
            fps: 0,
            frameTimeMs: 0,
            playerPosition: (0, 0),
            cameraZoom: 22,
            cameraYawDegrees: 45,
            isMoving: false,
            colliderCount: 0,
            propCount: 0,
            gpuInfo: gpuInfo
        )
    }
}

/// Configurações gráficas e de câmera ajustáveis em tempo real pelo jogador.
public struct RendererSettings: Sendable, Equatable {
    public var showFPSOverlay: Bool
    public var enableDynamicShadows: Bool
    public var enableObstacleOcclusion: Bool
    public var enableCameraRotation: Bool

    public init(
        showFPSOverlay: Bool = true,
        enableDynamicShadows: Bool = true,
        enableObstacleOcclusion: Bool = true,
        enableCameraRotation: Bool = true
    ) {
        self.showFPSOverlay = showFPSOverlay
        self.enableDynamicShadows = enableDynamicShadows
        self.enableObstacleOcclusion = enableObstacleOcclusion
        self.enableCameraRotation = enableCameraRotation
    }
}
