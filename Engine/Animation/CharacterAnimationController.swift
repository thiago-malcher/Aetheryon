import Foundation
import AetheryonCore

/// Estados oficiais de animação do personagem Guardião (Fase 2).
public enum CharacterAnimationState: String, Sendable, Equatable, CaseIterable {
    case idle = "Parado"
    case walk = "Caminhando"
    case run = "Correndo"
    case turn = "Rotação"
    case attackDemo = "Ataque (Demo)"
    case hitReact = "Dano (Demo)"
    case interact = "Interação"

    public var isOneShot: Bool {
        switch self {
        case .attackDemo, .hitReact, .interact:
            return true
        case .idle, .walk, .run, .turn:
            return false
        }
    }

    public var oneShotDuration: Double {
        switch self {
        case .attackDemo: return 0.56
        case .hitReact: return 0.42
        case .interact: return 0.65
        default: return 0.0
        }
    }
}

/// Pose articular calculada pela máquina de estados e aplicada ao esqueleto 3D do Guardião.
/// Todos os ângulos estão em radianos.
public struct GuardianSkeletonPose: Sendable, Equatable {
    public var pelvisOffsetY: Double = 0
    public var spinePitch: Double = 0
    public var spineYaw: Double = 0
    public var headYaw: Double = 0
    public var leftHipPitch: Double = 0
    public var rightHipPitch: Double = 0
    public var leftKneePitch: Double = 0
    public var rightKneePitch: Double = 0
    public var leftShoulderPitch: Double = 0
    public var leftShoulderRoll: Double = 0
    public var leftElbowPitch: Double = 0
    public var rightShoulderPitch: Double = 0
    public var rightShoulderRoll: Double = 0
    public var rightElbowPitch: Double = 0
    public var capeUpperPitch: Double = 0.08
    public var capeLowerPitch: Double = 0.06
    public var weaponSwingIntensity: Double = 0
    public var hitFlashIntensity: Double = 0
    public var interactGlowIntensity: Double = 0

    public init() {}

    public static func lerp(_ a: GuardianSkeletonPose, _ b: GuardianSkeletonPose, t: Double) -> GuardianSkeletonPose {
        let k = min(max(t, 0.0), 1.0)
        func mix(_ x: Double, _ y: Double) -> Double { x + (y - x) * k }
        var out = GuardianSkeletonPose()
        out.pelvisOffsetY = mix(a.pelvisOffsetY, b.pelvisOffsetY)
        out.spinePitch = mix(a.spinePitch, b.spinePitch)
        out.spineYaw = mix(a.spineYaw, b.spineYaw)
        out.headYaw = mix(a.headYaw, b.headYaw)
        out.leftHipPitch = mix(a.leftHipPitch, b.leftHipPitch)
        out.rightHipPitch = mix(a.rightHipPitch, b.rightHipPitch)
        out.leftKneePitch = mix(a.leftKneePitch, b.leftKneePitch)
        out.rightKneePitch = mix(a.rightKneePitch, b.rightKneePitch)
        out.leftShoulderPitch = mix(a.leftShoulderPitch, b.leftShoulderPitch)
        out.leftShoulderRoll = mix(a.leftShoulderRoll, b.leftShoulderRoll)
        out.leftElbowPitch = mix(a.leftElbowPitch, b.leftElbowPitch)
        out.rightShoulderPitch = mix(a.rightShoulderPitch, b.rightShoulderPitch)
        out.rightShoulderRoll = mix(a.rightShoulderRoll, b.rightShoulderRoll)
        out.rightElbowPitch = mix(a.rightElbowPitch, b.rightElbowPitch)
        out.capeUpperPitch = mix(a.capeUpperPitch, b.capeUpperPitch)
        out.capeLowerPitch = mix(a.capeLowerPitch, b.capeLowerPitch)
        out.weaponSwingIntensity = mix(a.weaponSwingIntensity, b.weaponSwingIntensity)
        out.hitFlashIntensity = mix(a.hitFlashIntensity, b.hitFlashIntensity)
        out.interactGlowIntensity = mix(a.interactGlowIntensity, b.interactGlowIntensity)
        return out
    }
}

/// Controlador puro de animações com transição suave (crossfade) e sincronização real de passada
/// para evitar deslizamento dos pés no solo.
public struct CharacterAnimationController: Sendable {
    public private(set) var currentState: CharacterAnimationState = .idle
    public private(set) var previousState: CharacterAnimationState = .idle
    public private(set) var blendProgress: Double = 1.0
    public private(set) var stateElapsed: Double = 0.0
    public private(set) var stridePhase: Double = 0.0
    public private(set) var idleClock: Double = 0.0

    /// Comprimento de um ciclo completo de 2 passos (metros percorridos por 2π radianos de fase).
    public let walkStrideLengthMeters: Double
    public let runStrideLengthMeters: Double
    public let blendDuration: Double

    private var blendedPose = GuardianSkeletonPose()

    public init(
        walkStrideLengthMeters: Double = 1.65,
        runStrideLengthMeters: Double = 2.35,
        blendDuration: Double = 0.14
    ) {
        self.walkStrideLengthMeters = walkStrideLengthMeters
        self.runStrideLengthMeters = runStrideLengthMeters
        self.blendDuration = blendDuration
    }

    /// Dispara uma animação pontual (ataque demo, dano demo ou interação).
    public mutating func trigger(_ action: CharacterAnimationState) {
        guard action.isOneShot else { return }
        transition(to: action)
    }

    /// Atualiza máquina de estados, avança fase de passada proporcional à velocidade real
    /// (zero deslizamento dos pés) e retorna a pose articular interpolada.
    public mutating func update(
        horizontalSpeed: Double,
        isRunning: Bool,
        angularVelocityRadiansPerSec: Double,
        deltaTime: Double
    ) -> GuardianSkeletonPose {
        let dt = min(max(deltaTime, 0.0), 0.05)
        idleClock += dt
        stateElapsed += dt

        if blendProgress < 1.0 {
            blendProgress = min(1.0, blendProgress + dt / max(blendDuration, 0.01))
        }

        // Sincronização exata da passada com a distância percorrida real (d = v * dt)
        if horizontalSpeed > 0.08 {
            let strideLen = isRunning ? runStrideLengthMeters : walkStrideLengthMeters
            let cycles = (horizontalSpeed * dt) / max(strideLen, 0.25)
            stridePhase += cycles * (2.0 * .pi)
            if stridePhase > 1000.0 * .pi {
                stridePhase.formTruncatingRemainder(dividingBy: 2.0 * .pi)
            }
        }

        // Gerenciamento de término de animações one-shot vs locomoção
        if currentState.isOneShot {
            if stateElapsed >= currentState.oneShotDuration {
                let nextLocomotion = desiredLocomotionState(
                    speed: horizontalSpeed,
                    isRunning: isRunning,
                    angularVel: angularVelocityRadiansPerSec
                )
                transition(to: nextLocomotion)
            }
        } else {
            let desired = desiredLocomotionState(
                speed: horizontalSpeed,
                isRunning: isRunning,
                angularVel: angularVelocityRadiansPerSec
            )
            if desired != currentState {
                transition(to: desired)
            }
        }

        let targetPose = evaluatePose(
            for: currentState,
            speed: horizontalSpeed,
            angularVel: angularVelocityRadiansPerSec
        )
        let smoothFactor = 1.0 - exp(-(1.0 / max(blendDuration, 0.02)) * dt * 2.4)
        blendedPose = GuardianSkeletonPose.lerp(blendedPose, targetPose, t: smoothFactor)
        return blendedPose
    }

    private func desiredLocomotionState(speed: Double, isRunning: Bool, angularVel: Double) -> CharacterAnimationState {
        if speed > 0.12 {
            return isRunning ? .run : .walk
        }
        if abs(angularVel) > 0.9 {
            return .turn
        }
        return .idle
    }

    private mutating func transition(to next: CharacterAnimationState) {
        previousState = currentState
        currentState = next
        stateElapsed = 0.0
        blendProgress = 0.0
    }

    private func evaluatePose(
        for state: CharacterAnimationState,
        speed: Double,
        angularVel: Double
    ) -> GuardianSkeletonPose {
        var p = GuardianSkeletonPose()

        switch state {
        case .idle:
            let breathe = sin(idleClock * 2.2)
            p.pelvisOffsetY = breathe * 0.014
            p.spinePitch = 0.03 + breathe * 0.015
            p.headYaw = sin(idleClock * 0.7) * 0.08
            // Postura de guarda firme com escudo na esquerda e espada na direita
            p.leftShoulderPitch = -0.22
            p.leftShoulderRoll = -0.14
            p.leftElbowPitch = -0.45
            p.rightShoulderPitch = -0.10 + breathe * 0.03
            p.rightShoulderRoll = 0.14
            p.rightElbowPitch = -0.28
            p.capeUpperPitch = 0.07 + sin(idleClock * 1.9) * 0.03
            p.capeLowerPitch = 0.05 + sin(idleClock * 1.9 - 0.6) * 0.04

        case .walk:
            let s = sin(stridePhase)
            let c = cos(stridePhase)
            let amp = min(1.0, speed / 4.2)
            p.pelvisOffsetY = abs(s) * 0.045 * amp
            p.spinePitch = 0.08 * amp
            p.spineYaw = -s * 0.12 * amp + clamp(angularVel * 0.04, -0.18, 0.18)
            p.leftHipPitch = s * 0.56 * amp
            p.rightHipPitch = -s * 0.56 * amp
            p.leftKneePitch = max(0.0, -c) * 0.52 * amp
            p.rightKneePitch = max(0.0, c) * 0.52 * amp
            p.leftShoulderPitch = -0.25 - s * 0.24 * amp
            p.leftShoulderRoll = -0.14
            p.leftElbowPitch = -0.48
            p.rightShoulderPitch = -0.05 + s * 0.34 * amp
            p.rightShoulderRoll = 0.14
            p.rightElbowPitch = -0.25
            p.capeUpperPitch = 0.20 + abs(s) * 0.08
            p.capeLowerPitch = 0.18 + sin(stridePhase - 0.8) * 0.09

        case .run:
            let s = sin(stridePhase)
            let c = cos(stridePhase)
            p.pelvisOffsetY = abs(s) * 0.085
            p.spinePitch = 0.22
            p.spineYaw = -s * 0.19 + clamp(angularVel * 0.05, -0.22, 0.22)
            p.leftHipPitch = s * 0.84
            p.rightHipPitch = -s * 0.84
            p.leftKneePitch = max(0.0, -c) * 0.92
            p.rightKneePitch = max(0.0, c) * 0.92
            p.leftShoulderPitch = -0.45 - s * 0.35
            p.leftShoulderRoll = -0.12
            p.leftElbowPitch = -0.75
            p.rightShoulderPitch = 0.12 + s * 0.55
            p.rightShoulderRoll = 0.18
            p.rightElbowPitch = -0.48
            p.capeUpperPitch = 0.44 + sin(stridePhase * 2.0) * 0.07
            p.capeLowerPitch = 0.36 + sin(stridePhase * 2.0 - 0.7) * 0.12

        case .turn:
            let dir = angularVel >= 0 ? 1.0 : -1.0
            let step = sin(idleClock * 10.0)
            p.spineYaw = dir * 0.24
            p.headYaw = dir * 0.18
            p.leftHipPitch = step * 0.16
            p.rightHipPitch = -step * 0.16
            p.leftShoulderPitch = -0.26
            p.leftElbowPitch = -0.50
            p.rightShoulderPitch = -0.14
            p.rightElbowPitch = -0.32
            p.capeUpperPitch = 0.16
            p.capeLowerPitch = 0.14

        case .attackDemo:
            let t = min(1.0, stateElapsed / max(state.oneShotDuration, 0.01))
            if t < 0.30 {
                // Preparação: ergue espada e gira ombro direito para trás
                let k = t / 0.30
                p.spineYaw = -0.48 * k
                p.spinePitch = -0.06 * k
                p.rightShoulderPitch = -1.65 * k
                p.rightShoulderRoll = 0.55 * k
                p.rightElbowPitch = -0.45 * k
                p.leftShoulderPitch = -0.55 * k
                p.leftElbowPitch = -0.75
                p.capeUpperPitch = 0.28 * k
            } else if t < 0.65 {
                // Corte diagonal rápido com avanço de tronco
                let k = (t - 0.30) / 0.35
                p.spineYaw = -0.48 + 1.08 * k
                p.spinePitch = 0.20 * k
                p.pelvisOffsetY = -0.05 * sin(k * .pi)
                p.leftHipPitch = 0.32 * k
                p.rightHipPitch = -0.24 * k
                p.rightShoulderPitch = -1.65 + 2.35 * k
                p.rightShoulderRoll = 0.55 - 0.95 * k
                p.rightElbowPitch = -0.15
                p.leftShoulderPitch = -0.65
                p.leftElbowPitch = -0.82
                p.capeUpperPitch = 0.42
                p.capeLowerPitch = 0.34
                p.weaponSwingIntensity = sin(k * .pi)
            } else {
                // Recuperação para postura de guarda
                let k = (t - 0.65) / 0.35
                p.spineYaw = 0.60 * (1.0 - k)
                p.spinePitch = 0.20 * (1.0 - k)
                p.rightShoulderPitch = 0.70 * (1.0 - k) - 0.10 * k
                p.rightShoulderRoll = -0.40 * (1.0 - k) + 0.14 * k
                p.leftShoulderPitch = -0.65 * (1.0 - k) - 0.22 * k
                p.leftElbowPitch = -0.55
                p.capeUpperPitch = 0.42 * (1.0 - k) + 0.08 * k
            }

        case .hitReact:
            let t = min(1.0, stateElapsed / max(state.oneShotDuration, 0.01))
            let recoil = sin(t * .pi)
            p.pelvisOffsetY = -0.06 * recoil
            p.spinePitch = -0.34 * recoil
            p.spineYaw = -0.22 * recoil
            p.leftShoulderPitch = -0.85 * recoil // Ergue o escudo instintivamente
            p.leftShoulderRoll = 0.22 * recoil
            p.leftElbowPitch = -0.95
            p.rightShoulderPitch = 0.35 * recoil
            p.rightShoulderRoll = 0.35 * recoil
            p.capeUpperPitch = 0.32 * recoil
            p.hitFlashIntensity = recoil

        case .interact:
            let t = min(1.0, stateElapsed / max(state.oneShotDuration, 0.01))
            let reach = sin(t * .pi)
            p.spinePitch = 0.28 * reach
            p.pelvisOffsetY = -0.07 * reach
            p.rightShoulderPitch = -1.05 * reach
            p.rightElbowPitch = -0.30 * reach
            p.leftShoulderPitch = -0.30
            p.leftElbowPitch = -0.52
            p.capeUpperPitch = 0.18 * reach
            p.interactGlowIntensity = reach
        }

        return p
    }

    private func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double {
        min(max(v, lo), hi)
    }
}
