import Foundation
import AetheryonCore

/// Todas as 12 animações oficiais do personagem Guardião (Fase 2B).
/// Animações sem sistema completo de combate/morte ativo são identificadas como demonstrações técnicas.
public enum CharacterAnimationState: String, Sendable, Equatable, CaseIterable {
    case idle = "Repouso"
    case walk = "Caminhada"
    case run = "Corrida"
    case turn = "Rotação"
    case jump = "Salto"
    case attackDemo = "Ataque (Demo)"
    case blockDemo = "Defesa (Demo)"
    case dodgeDemo = "Esquiva (Demo)"
    case hitReact = "Dano (Demo)"
    case interact = "Interação"
    case deathDemo = "Morte (Demo)"
    case standUpDemo = "Levantar (Demo)"
    case equipWeaponDemo = "Equipar Arma"

    public var isOneShot: Bool {
        switch self {
        case .attackDemo, .blockDemo, .dodgeDemo, .hitReact, .interact, .standUpDemo, .equipWeaponDemo, .jump:
            return true
        case .idle, .walk, .run, .turn, .deathDemo:
            return false
        }
    }

    public var oneShotDuration: Double {
        switch self {
        case .jump: return 0.80
        case .attackDemo: return 0.66
        case .blockDemo: return 0.72
        case .dodgeDemo: return 0.52
        case .hitReact: return 0.42
        case .interact: return 0.65
        case .standUpDemo: return 0.78
        case .equipWeaponDemo: return 0.58
        default: return 0.0
        }
    }
}

/// Pose articular calculada pela máquina de estados e aplicada ao esqueleto 3D do Guardião.
public struct GuardianSkeletonPose: Sendable, Equatable {
    public var pelvisOffsetY: Double = 0
    public var pelvisPitch: Double = 0
    public var pelvisRoll: Double = 0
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
    public var blockAuraIntensity: Double = 0
    public var hitFlashIntensity: Double = 0
    public var interactGlowIntensity: Double = 0
    public var weaponEquipped: Bool = true

    public init() {}

    public static func lerp(_ a: GuardianSkeletonPose, _ b: GuardianSkeletonPose, t: Double) -> GuardianSkeletonPose {
        let k = min(max(t, 0.0), 1.0)
        func mix(_ x: Double, _ y: Double) -> Double { x + (y - x) * k }
        var out = GuardianSkeletonPose()
        out.pelvisOffsetY = mix(a.pelvisOffsetY, b.pelvisOffsetY)
        out.pelvisPitch = mix(a.pelvisPitch, b.pelvisPitch)
        out.pelvisRoll = mix(a.pelvisRoll, b.pelvisRoll)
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
        out.blockAuraIntensity = mix(a.blockAuraIntensity, b.blockAuraIntensity)
        out.hitFlashIntensity = mix(a.hitFlashIntensity, b.hitFlashIntensity)
        out.interactGlowIntensity = mix(a.interactGlowIntensity, b.interactGlowIntensity)
        out.weaponEquipped = b.weaponEquipped
        return out
    }
}

/// Controlador puro de animações (12 estados) com crossfade suave e sincronização real de passada.
public struct CharacterAnimationController: Sendable {
    public private(set) var currentState: CharacterAnimationState = .idle
    public private(set) var previousState: CharacterAnimationState = .idle
    public private(set) var blendProgress: Double = 1.0
    public private(set) var stateElapsed: Double = 0.0
    public private(set) var stridePhase: Double = 0.0
    public private(set) var idleClock: Double = 0.0
    public private(set) var isWeaponDrawn: Bool = true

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

    public mutating func trigger(_ action: CharacterAnimationState) {
        if action == .equipWeaponDemo {
            isWeaponDrawn.toggle()
            transition(to: .equipWeaponDemo)
            return
        }
        if action == .deathDemo {
            transition(to: .deathDemo)
            return
        }
        if action == .standUpDemo {
            transition(to: .standUpDemo)
            return
        }
        guard action.isOneShot else { return }
        if currentState == .deathDemo {
            transition(to: .standUpDemo)
            return
        }
        transition(to: action)
    }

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

        // Se estava em estado Morte (Demo) e o jogador se move, levanta automaticamente
        if currentState == .deathDemo && horizontalSpeed > 0.25 {
            transition(to: .standUpDemo)
        }

        // Sincronização exata de passada para zero deslizamento dos pés
        if horizontalSpeed > 0.08 && currentState != .deathDemo {
            let strideLen = isRunning ? runStrideLengthMeters : walkStrideLengthMeters
            let cycles = (horizontalSpeed * dt) / max(strideLen, 0.25)
            stridePhase += cycles * (2.0 * .pi)
            if stridePhase > 1000.0 * .pi {
                stridePhase.formTruncatingRemainder(dividingBy: 2.0 * .pi)
            }
        }

        if currentState.isOneShot {
            if stateElapsed >= currentState.oneShotDuration {
                let nextLocomotion = desiredLocomotionState(
                    speed: horizontalSpeed,
                    isRunning: isRunning,
                    angularVel: angularVelocityRadiansPerSec
                )
                transition(to: nextLocomotion)
            }
        } else if currentState != .deathDemo {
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
        p.weaponEquipped = isWeaponDrawn

        switch state {
        case .idle:
            let breathe = sin(idleClock * 2.2)
            p.pelvisOffsetY = breathe * 0.014
            p.spinePitch = 0.03 + breathe * 0.015
            p.headYaw = sin(idleClock * 0.7) * 0.08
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

        case .jump:
            let t = min(1.0, stateElapsed / state.oneShotDuration)
            let tuck = sin(t * .pi)
            p.leftHipPitch = 0.45 * tuck
            p.rightHipPitch = 0.35 * tuck
            p.leftKneePitch = 0.65 * tuck
            p.rightKneePitch = 0.70 * tuck
            p.spinePitch = 0.12 * tuck
            p.capeUpperPitch = 0.30 * tuck

        case .attackDemo:
            let t = min(1.0, stateElapsed / max(state.oneShotDuration, 0.01))
            if t < 0.30 {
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
                let k = (t - 0.65) / 0.35
                p.spineYaw = 0.60 * (1.0 - k)
                p.spinePitch = 0.20 * (1.0 - k)
                p.rightShoulderPitch = 0.70 * (1.0 - k) - 0.10 * k
                p.rightShoulderRoll = -0.40 * (1.0 - k) + 0.14 * k
                p.leftShoulderPitch = -0.65 * (1.0 - k) - 0.22 * k
                p.leftElbowPitch = -0.55
                p.capeUpperPitch = 0.42 * (1.0 - k) + 0.08 * k
            }

        case .blockDemo:
            let t = min(1.0, stateElapsed / max(state.oneShotDuration, 0.01))
            let hold = sin(min(1.0, t * 1.4) * .pi * 0.5) * (t > 0.75 ? (1.0 - (t - 0.75) / 0.25) : 1.0)
            p.pelvisOffsetY = -0.09 * hold
            p.spinePitch = 0.14 * hold
            p.spineYaw = 0.28 * hold
            p.leftHipPitch = 0.26 * hold
            p.leftKneePitch = 0.35 * hold
            p.rightHipPitch = -0.22 * hold
            p.leftShoulderPitch = -1.10 * hold
            p.leftShoulderRoll = 0.45 * hold
            p.leftElbowPitch = -1.15 * hold
            p.rightShoulderPitch = 0.25 * hold
            p.rightElbowPitch = -0.55 * hold
            p.blockAuraIntensity = hold

        case .dodgeDemo:
            let t = min(1.0, stateElapsed / max(state.oneShotDuration, 0.01))
            let arc = sin(t * .pi)
            p.pelvisOffsetY = -0.26 * arc
            p.pelvisRoll = 0.45 * arc
            p.spinePitch = 0.52 * arc
            p.leftHipPitch = 0.65 * arc
            p.leftKneePitch = 0.85 * arc
            p.rightHipPitch = -0.45 * arc
            p.rightKneePitch = 0.55 * arc
            p.capeUpperPitch = 0.55 * arc
            p.capeLowerPitch = 0.45 * arc

        case .hitReact:
            let t = min(1.0, stateElapsed / max(state.oneShotDuration, 0.01))
            let recoil = sin(t * .pi)
            p.pelvisOffsetY = -0.06 * recoil
            p.spinePitch = -0.34 * recoil
            p.spineYaw = -0.22 * recoil
            p.leftShoulderPitch = -0.85 * recoil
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

        case .deathDemo:
            let fall = min(1.0, stateElapsed / 0.65)
            let eased = fall * fall * (3.0 - 2.0 * fall)
            p.pelvisOffsetY = -0.74 * eased
            p.pelvisPitch = -1.42 * eased
            p.pelvisRoll = 0.28 * eased
            p.spinePitch = -0.22 * eased
            p.leftShoulderPitch = -0.55 * eased
            p.rightShoulderPitch = -0.35 * eased
            p.leftKneePitch = 0.32 * eased
            p.capeUpperPitch = 0.12

        case .standUpDemo:
            let t = min(1.0, stateElapsed / max(state.oneShotDuration, 0.01))
            let inv = 1.0 - (t * t * (3.0 - 2.0 * t))
            p.pelvisOffsetY = -0.74 * inv
            p.pelvisPitch = -1.42 * inv
            p.pelvisRoll = 0.28 * inv
            p.spinePitch = 0.32 * sin(t * .pi)
            p.leftKneePitch = 0.72 * sin(t * .pi)
            p.rightKneePitch = 0.55 * sin(t * .pi)

        case .equipWeaponDemo:
            let t = min(1.0, stateElapsed / max(state.oneShotDuration, 0.01))
            let reach = sin(t * .pi)
            p.spineYaw = -0.32 * reach
            p.rightShoulderPitch = -1.35 * reach
            p.rightShoulderRoll = -0.45 * reach
            p.rightElbowPitch = -1.05 * reach
            p.leftShoulderPitch = -0.45 * reach
            p.leftElbowPitch = -0.65 * reach
        }

        return p
    }

    private func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double {
        min(max(v, lo), hi)
    }
}
