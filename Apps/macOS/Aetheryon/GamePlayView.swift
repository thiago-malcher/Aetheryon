import SwiftUI
import AppKit
import AetheryonCore
import AetheryonWorld
import AetheryonRenderer

/// Interface de Gameplay da Fase 2: HUD limpa e funcional preservando a maior área possível do cenário 3D.
struct GamePlayView: View {
    @ObservedObject var appState: AetheryonAppState
    @StateObject private var commandBridge = ViewportCommandBridge()

    private var benchmark1080: Bool {
        if case .fullComparativeSuite = appState.verifyMode { return true }
        if case .fullScene1080p = appState.verifyMode { return true }
        return false
    }

    var body: some View {
        ZStack {
            // Viewport 3D Isométrico Nativo (RealityKit + Metal)
            IsometricViewportView(
                zone: appState.valdrenZone,
                initialPosition: appState.activeJourney.position,
                initialFacing: appState.activeJourney.facingRadians,
                settings: appState.rendererSettings,
                commandBridge: commandBridge,
                verifyMode: appState.verifyMode,
                onPauseRequested: { appState.togglePause() },
                onToggleFPSRequested: { appState.toggleFPSOverlay() },
                onToggleInventoryRequested: { appState.toggleInventoryPreview() },
                onTelemetryUpdate: { telemetry in
                    appState.receiveGameplayTelemetry(telemetry)
                },
                onVerificationCompleted: { telemetry, saved in
                    print(String(
                        format: "APP_VERIFY_V2: fps=%.1f frame_ms=%.2f pos=(%.2f,%.2f) anim=%@ mem_mb=%.1f vis_props=%d/%d cache_tex=%d cache_mdl=%d clones=%d gpu=%@ snapshot_saved=%@",
                        telemetry.fps,
                        telemetry.frameTimeMs,
                        telemetry.playerPosition.x,
                        telemetry.playerPosition.z,
                        telemetry.animationState.rawValue,
                        telemetry.residentMemoryMB,
                        telemetry.visiblePropCount,
                        telemetry.propCount,
                        telemetry.cacheStats.cachedTextures,
                        telemetry.cacheStats.cachedModelTemplates,
                        telemetry.cacheStats.instancedClonesCreated,
                        telemetry.gpuInfo.deviceName,
                        saved ? "true" : "false"
                    ))
                    fflush(stdout)
                    NSApp.terminate(nil)
                }
            )
            .frame(width: benchmark1080 ? 1920 : nil, height: benchmark1080 ? 1080 : nil)
            .ignoresSafeArea()

            // HUD Comercial Limpa (Cantos e barra inferior compacta — centro 100% livre)
            VStack {
                HStack(alignment: .top) {
                    // Canto Superior Esquerdo: Retrato, Nome, Nível, Vida e Mana/Éter
                    VStack(alignment: .leading, spacing: 8) {
                        CharacterUnitFrameView(journey: appState.activeJourney)
                        let hits = appState.telemetry.trainingHits
                        let distance = appState.telemetry.playerPosition.distance(to: BridgeTraining.target)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Clareira da Guarda  ·  Arte provisória 032B").font(.caption)
                            if hits == BridgeTraining.goal {
                                Text("Treino concluído • Ponte de Valdren").bold()
                            } else {
                                Text("Treino da ponte   \(hits)/\(BridgeTraining.goal)").bold()
                                Text(distance > 2
                                     ? "Alvo junto à taverna • \(Int(distance.rounded(.up))) m"
                                     : "Olhe para o alvo e ataque com J")
                            }
                        }
                        .font(.callout).foregroundStyle(.white)
                        .padding(12).background(.black.opacity(0.68), in: RoundedRectangle(cornerRadius: 9))
                    }

                    Spacer()

                    // Canto Superior Direito: Minimapa real de Valdren + Diagnóstico F3 opcional abaixo
                    VStack(alignment: .trailing, spacing: 10) {
                        ValdrenMinimapView(
                            zone: appState.valdrenZone,
                            playerPosition: appState.telemetry.playerPosition,
                            playerFacingRadians: appState.telemetry.playerFacingRadians
                        )

                        if appState.rendererSettings.showFPSOverlay {
                            DiagnosticsOverlayView(telemetry: appState.telemetry, settings: appState.rendererSettings)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)

                Spacer()

                // Mensagem transitória discreta (ex.: salvamento)
                if let toast = appState.statusToastMessage {
                    Text(toast)
                        .font(AetheryonTheme.bodyFont(size: 12.5, weight: .medium))
                        .foregroundColor(AetheryonTheme.ivory)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(AetheryonTheme.graphiteDeep.opacity(0.88))
                                .overlay(Capsule().strokeBorder(AetheryonTheme.etherGlow.opacity(0.7), lineWidth: 1))
                        )
                        .padding(.bottom, 8)
                        .transition(.opacity)
                }

                // Barra Inferior: Atalhos de Ações/Habilidades + Inventário + Câmera/Pausa
                HStack(alignment: .bottom) {
                    // Controles rápidos discretos à esquerda
                    HStack(spacing: 6) {
                        quickControlButton(icon: "plus.magnifyingglass", help: "Aproximar zoom (+)") {
                            commandBridge.onZoomIn?()
                            commandBridge.onFocusViewport?()
                        }
                        quickControlButton(icon: "minus.magnifyingglass", help: "Afastar zoom (-)") {
                            commandBridge.onZoomOut?()
                            commandBridge.onFocusViewport?()
                        }
                        quickControlButton(icon: "arrow.counterclockwise", help: "Restaurar câmera isométrica (R)") {
                            commandBridge.onResetCamera?()
                            commandBridge.onFocusViewport?()
                        }
                    }
                    .padding(6)
                    .background(hudPanelBackground)

                    Spacer()

                    // Barra Central de Habilidades (honesta: demonstrações das 12 animações do Guardião + slots futuros da Fase 3)
                    HStack(spacing: 7) {
                        skillSlotButton(key: "J", icon: "bolt.horizontal.fill", label: "Ataque", isAvailable: true, isAccent: true) {
                            commandBridge.onTriggerAnimation?(.attackDemo)
                            commandBridge.onFocusViewport?()
                        }
                        .help("Ataque básico (demonstração técnica — combate completo na Fase 3).")

                        skillSlotButton(key: "B", icon: "shield.fill", label: "Defesa", isAvailable: true) {
                            commandBridge.onTriggerAnimation?(.blockDemo)
                            commandBridge.onFocusViewport?()
                        }
                        .help("Defesa com escudo de Valdren (demonstração técnica).")

                        skillSlotButton(key: "V", icon: "wind", label: "Esquiva", isAvailable: true) {
                            commandBridge.onTriggerAnimation?(.dodgeDemo)
                            commandBridge.onFocusViewport?()
                        }
                        .help("Esquiva tática (demonstração técnica).")

                        skillSlotButton(key: "F", icon: "hand.raised.fill", label: "Interagir", isAvailable: true) {
                            commandBridge.onTriggerAnimation?(.interact)
                            commandBridge.onFocusViewport?()
                        }
                        .help("Animação de interação.")

                        skillSlotButton(key: "X", icon: "arrow.triangle.2.circlepath", label: "Arma", isAvailable: true) {
                            commandBridge.onTriggerAnimation?(.equipWeaponDemo)
                            commandBridge.onFocusViewport?()
                        }
                        .help("Equipar ou guardar a espada separável nas costas (X).")

                        skillSlotButton(key: "Esp.", icon: "arrow.up.circle.fill", label: "Salto", isAvailable: true) {
                            commandBridge.onTriggerAnimation?(.jump)
                            commandBridge.onFocusViewport?()
                        }
                        .help("Saltar (Espaço). Alternar câmera com C; orbitar arrastando com o botão direito.")

                        Divider()
                            .frame(height: 36)
                            .overlay(AetheryonTheme.silver.opacity(0.25))
                            .padding(.horizontal, 2)

                        skillSlotButton(key: "I", icon: "bag.fill", label: "Equip.", isAvailable: true) {
                            appState.toggleInventoryPreview()
                        }
                        .help("Equipamentos separáveis do Guardião (inventário completo previsto para Fase 3).")

                        skillSlotButton(key: "Esc", icon: "line.3.horizontal", label: "Menu", isAvailable: true) {
                            appState.togglePause()
                        }
                        .help("Menu de pausa (Esc).")
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(hudPanelBackground)

                    Spacer()

                    // Seletor rápido de horário do dia (iluminação dinâmica ao vivo)
                    Menu {
                        ForEach(TimeOfDayPreset.allCases) { tod in
                            Button(tod.rawValue) {
                                appState.rendererSettings.autoDayNightCycle = false
                                appState.rendererSettings.timeOfDay = tod
                                commandBridge.onFocusViewport?()
                            }
                        }
                        Divider()
                        Button(appState.rendererSettings.autoDayNightCycle ? "✓ Ciclo Dinâmico Dia/Noite" : "Ciclo Dinâmico Dia/Noite") {
                            appState.rendererSettings.autoDayNightCycle.toggle()
                            commandBridge.onFocusViewport?()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: appState.rendererSettings.autoDayNightCycle ? "clock.arrow.circlepath" : timeOfDayIcon(appState.rendererSettings.timeOfDay))
                                .foregroundColor(AetheryonTheme.goldAccent)
                            Text(appState.rendererSettings.autoDayNightCycle ? "Ciclo Dia/Noite" : appState.rendererSettings.timeOfDay.rawValue)
                                .font(AetheryonTheme.bodyFont(size: 11.5, weight: .medium))
                                .foregroundColor(AetheryonTheme.ivory)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background(hudPanelBackground)
                    }
                    .menuStyle(.borderlessButton)
                    .help("Alternar horário do dia e iluminação em tempo real")
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }

            // Prévia Honesta de Equipamento / Inventário (I)
            if appState.activeModal == .inventoryPreview {
                Color.black.opacity(0.55)
                    .ignoresSafeArea()
                    .onTapGesture {
                        appState.activeModal = .none
                        commandBridge.onFocusViewport?()
                    }
                InventoryPreviewModal(journey: appState.activeJourney) {
                    appState.activeModal = .none
                    commandBridge.onFocusViewport?()
                }
            }

            // Menu de Pausa (Esc)
            if appState.isPaused && appState.activeModal == .none {
                Color.black.opacity(0.58)
                    .ignoresSafeArea()

                VStack(spacing: 11) {
                    Text("Pausa")
                        .font(AetheryonTheme.titleFont(size: 24))
                        .foregroundColor(AetheryonTheme.ivory)
                    Text("Pátio de Valdren")
                        .font(AetheryonTheme.bodyFont(size: 12))
                        .foregroundColor(AetheryonTheme.silver.opacity(0.8))
                        .padding(.bottom, 6)

                    CommercialMenuButton(title: "Continuar", icon: "play.fill", isPrimary: true) {
                        appState.isPaused = false
                        commandBridge.onFocusViewport?()
                    }

                    CommercialMenuButton(title: "Salvar jornada", icon: "square.and.arrow.down") {
                        let snap = commandBridge.onRequestSaveSnapshot?() ?? (appState.telemetry.playerPosition, appState.telemetry.playerFacingRadians)
                        appState.saveCurrentJourney(position: snap.0, facingRadians: snap.1)
                        appState.isPaused = false
                        commandBridge.onFocusViewport?()
                    }

                    CommercialMenuButton(title: "Configurações", icon: "slider.horizontal.3") {
                        appState.activeModal = .settings
                    }

                    CommercialMenuButton(title: "Voltar ao Menu Inicial", icon: "house") {
                        let snap = commandBridge.onRequestSaveSnapshot?() ?? (appState.telemetry.playerPosition, appState.telemetry.playerFacingRadians)
                        appState.returnToMainMenu(savePosition: snap)
                    }

                    CommercialMenuButton(title: "Sair", icon: "power") {
                        NSApp.terminate(nil)
                    }
                }
                .frame(width: 320)
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(AetheryonTheme.graphite)
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .strokeBorder(AetheryonTheme.ether.opacity(0.58), lineWidth: 1.2)
                        )
                )
                .shadow(color: .black.opacity(0.65), radius: 28, y: 10)
            }
        }
    }

    private var hudPanelBackground: some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(AetheryonTheme.graphiteDeep.opacity(0.82))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(AetheryonTheme.silver.opacity(0.26), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
    }

    private func quickControlButton(icon: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AetheryonTheme.ivory)
                .frame(width: 30, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(AetheryonTheme.graphiteElevated.opacity(0.92))
                )
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private func skillSlotButton(
        key: String,
        icon: String,
        label: String,
        isAvailable: Bool,
        isAccent: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isAvailable ? (isAccent ? AetheryonTheme.ether.opacity(0.32) : AetheryonTheme.graphiteElevated.opacity(0.92)) : AetheryonTheme.graphite.opacity(0.55))
                        .frame(width: 46, height: 42)
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(isAvailable ? (isAccent ? AetheryonTheme.etherGlow.opacity(0.85) : AetheryonTheme.silver.opacity(0.38)) : AetheryonTheme.silver.opacity(0.14), lineWidth: 1)
                        )

                    Image(systemName: icon)
                        .font(.system(size: isAvailable ? 16 : 13, weight: .semibold))
                        .foregroundColor(isAvailable ? (isAccent ? AetheryonTheme.etherGlow : AetheryonTheme.ivory) : AetheryonTheme.silver.opacity(0.32))
                        .frame(width: 46, height: 42)

                    Text(key)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundColor(isAvailable ? AetheryonTheme.goldAccent : AetheryonTheme.silver.opacity(0.32))
                        .padding(.leading, 4)
                        .padding(.top, 2)
                }

                Text(label)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundColor(isAvailable ? AetheryonTheme.silver : AetheryonTheme.silver.opacity(0.38))
            }
        }
        .buttonStyle(.plain)
        .disabled(!isAvailable)
    }

    private func timeOfDayIcon(_ tod: TimeOfDayPreset) -> String {
        switch tod {
        case .dawn: return "sunrise.fill"
        case .noon: return "sun.max.fill"
        case .sunset: return "sunset.fill"
        case .etherNight: return "moon.stars.fill"
        }
    }
}

// MARK: - Subcomponentes Originais da HUD

/// Quadro do Personagem (Retrato do Guardião, Nome, Nível, Vida e Mana/Éter).
private struct CharacterUnitFrameView: View {
    let journey: LocalJourneySave

    var body: some View {
        HStack(spacing: 12) {
            // Retrato estilizado do Guardião com moldura metálica e nível
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [AetheryonTheme.ether.opacity(0.55), AetheryonTheme.graphiteDeep],
                            center: .center,
                            startRadius: 4,
                            endRadius: 30
                        )
                    )
                    .frame(width: 54, height: 54)
                    .overlay(
                        Image(systemName: "shield.lefthalf.filled")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(
                                LinearGradient(colors: [AetheryonTheme.ivory, AetheryonTheme.silver], startPoint: .top, endPoint: .bottom)
                            )
                    )
                    .overlay(
                        Circle().strokeBorder(
                            LinearGradient(colors: [AetheryonTheme.goldAccent, AetheryonTheme.silver.opacity(0.7)], startPoint: .top, endPoint: .bottom),
                            lineWidth: 2.0
                        )
                    )

                Text("\(journey.level)")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(AetheryonTheme.ivory)
                    .frame(width: 20, height: 20)
                    .background(Circle().fill(AetheryonTheme.graphiteDeep).overlay(Circle().strokeBorder(AetheryonTheme.goldAccent, lineWidth: 1.2)))
                    .offset(x: 3, y: 3)
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(journey.characterName)
                        .font(AetheryonTheme.titleFont(size: 14.5))
                        .foregroundColor(AetheryonTheme.ivory)
                    Text("Nv. \(journey.level)")
                        .font(AetheryonTheme.bodyFont(size: 11, weight: .semibold))
                        .foregroundColor(AetheryonTheme.goldAccent)
                }

                // Barra de Vida
                resourceBar(
                    current: journey.currentHealth,
                    max: journey.maxHealth,
                    fill: LinearGradient(colors: [Color(red: 0.78, green: 0.16, blue: 0.16), AetheryonTheme.healthRed], startPoint: .leading, endPoint: .trailing)
                )

                // Barra de Mana / Éter
                resourceBar(
                    current: journey.currentMana,
                    max: journey.maxMana,
                    fill: LinearGradient(colors: [AetheryonTheme.etherGlow, AetheryonTheme.manaBlue], startPoint: .leading, endPoint: .trailing)
                )
            }
            .frame(width: 190)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AetheryonTheme.graphiteDeep.opacity(0.84))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(AetheryonTheme.silver.opacity(0.28), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.45), radius: 12, y: 4)
        )
    }

    private func resourceBar(current: Int, max: Int, fill: LinearGradient) -> some View {
        let ratio = max > 0 ? CGFloat(current) / CGFloat(max) : 0
        return ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color.black.opacity(0.55))
                .frame(height: 12)
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(fill)
                .frame(width: 190 * Swift.max(0, Swift.min(1, ratio)), height: 12)
            HStack {
                Spacer()
                Text("\(current) / \(max)")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundColor(AetheryonTheme.ivory)
                    .shadow(color: .black, radius: 2)
                Spacer()
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .strokeBorder(AetheryonTheme.silver.opacity(0.25), lineWidth: 0.7)
        )
    }
}

/// Minimapa circular real desenhado a partir de `WorldZoneDefinition` (praça, rio, ponte, portão, casas, mercado e Guardião).
private struct ValdrenMinimapView: View {
    let zone: WorldZoneDefinition
    let playerPosition: Vec2
    let playerFacingRadians: Double

    var body: some View {
        VStack(spacing: 5) {
            ZStack {
                Circle()
                    .fill(AetheryonTheme.graphiteDeep.opacity(0.92))
                    .frame(width: 138, height: 138)

                Canvas { context, size in
                    let bounds = zone.playableBounds
                    let pad: Double = 8.0
                    let drawW = size.width - pad * 2
                    let drawH = size.height - pad * 2

                    func mapPoint(_ p: Vec2) -> CGPoint {
                        let nx = (p.x - bounds.minX) / max(bounds.width, 1.0)
                        let nz = (p.z - bounds.minZ) / max(bounds.depth, 1.0)
                        return CGPoint(x: pad + nx * drawW, y: pad + nz * drawH)
                    }

                    func mapRect(_ r: AABB2D) -> CGRect {
                        let tl = mapPoint(Vec2(x: r.minX, z: r.minZ))
                        let br = mapPoint(Vec2(x: r.maxX, z: r.maxZ))
                        return CGRect(x: tl.x, y: tl.y, width: br.x - tl.x, height: br.y - tl.y)
                    }

                    // Regiões reais do mapa
                    for region in zone.minimapRegions {
                        let rect = mapRect(region.bounds)
                        let color: Color
                        switch region.kind {
                        case .plaza: color = Color(red: 0.30, green: 0.32, blue: 0.35)
                        case .river: color = AetheryonTheme.ether.opacity(0.72)
                        case .bridge: color = Color(red: 0.56, green: 0.55, blue: 0.50)
                        case .gate: color = Color(red: 0.45, green: 0.47, blue: 0.52)
                        case .building: color = Color(red: 0.46, green: 0.34, blue: 0.24)
                        case .market: color = Color(red: 0.65, green: 0.28, blue: 0.24)
                        }
                        context.fill(Path(rect), with: .color(color))
                    }

                    // Rosa-dos-ventos no centro (0,0)
                    let cPt = mapPoint(.zero)
                    context.stroke(
                        Path(ellipseIn: CGRect(x: cPt.x - 5, y: cPt.y - 5, width: 10, height: 10)),
                        with: .color(AetheryonTheme.goldAccent.opacity(0.75)),
                        lineWidth: 1.0
                    )

                    // Seta direcional real do Guardião
                    let pPt = mapPoint(playerPosition)
                    let dx = sin(playerFacingRadians) * 7.5
                    let dz = cos(playerFacingRadians) * 7.5
                    var arrow = Path()
                    arrow.move(to: CGPoint(x: pPt.x + dx, y: pPt.y + dz))
                    arrow.addLine(to: CGPoint(x: pPt.x - dx * 0.6 - dz * 0.5, y: pPt.y - dz * 0.6 + dx * 0.5))
                    arrow.addLine(to: CGPoint(x: pPt.x - dx * 0.6 + dz * 0.5, y: pPt.y - dz * 0.6 - dx * 0.5))
                    arrow.closeSubpath()
                    context.fill(arrow, with: .color(AetheryonTheme.etherGlow))
                    context.stroke(arrow, with: .color(.white), lineWidth: 0.9)
                }
                .frame(width: 128, height: 128)
                .clipShape(Circle())

                // Borda metálica + pontos cardeais
                Circle()
                    .strokeBorder(
                        LinearGradient(colors: [AetheryonTheme.goldAccent, AetheryonTheme.silver.opacity(0.55)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 2.2
                    )
                    .frame(width: 138, height: 138)

                VStack {
                    Text("N").font(.system(size: 9, weight: .bold)).foregroundColor(AetheryonTheme.goldAccent)
                    Spacer()
                    Text("S").font(.system(size: 8.5, weight: .bold)).foregroundColor(AetheryonTheme.silver.opacity(0.75))
                }
                .frame(height: 128)
                HStack {
                    Text("O").font(.system(size: 8.5, weight: .bold)).foregroundColor(AetheryonTheme.silver.opacity(0.75))
                    Spacer()
                    Text("L").font(.system(size: 8.5, weight: .bold)).foregroundColor(AetheryonTheme.silver.opacity(0.75))
                }
                .frame(width: 126)
            }
            .shadow(color: .black.opacity(0.55), radius: 12, y: 4)

            Text(zone.displayName)
                .font(AetheryonTheme.titleFont(size: 12))
                .foregroundColor(AetheryonTheme.ivory)
                .padding(.horizontal, 12)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .fill(AetheryonTheme.graphiteDeep.opacity(0.86))
                        .overlay(Capsule().strokeBorder(AetheryonTheme.goldAccent.opacity(0.45), lineWidth: 0.9))
                )
        }
    }
}

/// Painel técnico F3 (FPS, GPU, animação, memória, culling e cache).
private struct DiagnosticsOverlayView: View {
    let telemetry: SceneTelemetry
    let settings: RendererSettings

    var body: some View {
        VStack(alignment: .trailing, spacing: 3) {
            HStack(spacing: 8) {
                Text(String(format: "%.0f FPS", telemetry.fps))
                    .font(AetheryonTheme.monoFont(size: 13.5))
                    .foregroundColor(AetheryonTheme.etherGlow)
                Text(String(format: "(%.1f ms)", telemetry.frameTimeMs))
                    .font(AetheryonTheme.monoFont(size: 10.5))
                    .foregroundColor(AetheryonTheme.silver)
            }
            Text("Estado: \(telemetry.animationState.rawValue) • Qualidade: \(settings.qualityPreset.rawValue) (\(settings.renderScale.displayName))")
                .font(AetheryonTheme.monoFont(size: 10))
                .foregroundColor(AetheryonTheme.ivory.opacity(0.9))
            Text(String(format: "Pos: (%.2f, %.2f) • Zoom: %.1fm • Ângulo: %.0f°",
                        telemetry.playerPosition.x, telemetry.playerPosition.z,
                        telemetry.cameraZoom, telemetry.cameraYawDegrees))
                .font(AetheryonTheme.monoFont(size: 10))
                .foregroundColor(AetheryonTheme.silver)
            Text(String(format: "Visíveis: %d/%d • Cache: %d tex / %d USD (%d inst) • RAM: %.0f MB",
                        telemetry.visiblePropCount, telemetry.propCount,
                        telemetry.cacheStats.cachedTextures,
                        telemetry.cacheStats.cachedModelTemplates,
                        telemetry.cacheStats.instancedClonesCreated,
                        telemetry.residentMemoryMB))
                .font(AetheryonTheme.monoFont(size: 9.5))
                .foregroundColor(AetheryonTheme.silver.opacity(0.82))
            Text("GPU: \(telemetry.gpuInfo.deviceName)")
                .font(AetheryonTheme.monoFont(size: 9.5))
                .foregroundColor(AetheryonTheme.silver.opacity(0.76))
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(AetheryonTheme.graphiteDeep.opacity(0.86))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(AetheryonTheme.ether.opacity(0.45), lineWidth: 1))
        )
    }
}

/// Modal honesto de Equipamento / Inventário (mostra os modelos USD separáveis equipados na Fase 2).
private struct InventoryPreviewModal: View {
    let journey: LocalJourneySave
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Equipamento do \(journey.characterClass)")
                    .font(AetheryonTheme.titleFont(size: 20))
                    .foregroundColor(AetheryonTheme.ivory)
                Spacer()
                Button("Fechar") { onClose() }
                    .keyboardShortcut(.escape, modifiers: [])
            }

            Divider().overlay(AetheryonTheme.silver.opacity(0.2))

            VStack(alignment: .leading, spacing: 10) {
                equipmentRow(slot: "Mão Direita", item: "Espada Longa de Aço Forjado", detail: "Modelo 3D separável Blender USDZ (guardian_sword.usdz — tecla X equipa/guarda)")
                equipmentRow(slot: "Mão Esquerda", item: "Escudo de Valdren", detail: "Modelo 3D separável Blender USDZ (guardian_shield.usdz)")
                equipmentRow(slot: "Armadura", item: "Couraça de Aço & Capa de Éter", detail: "Texturas PBR 2K (Albedo, Normal, Roughness, Metallic, AO)")
            }

            Divider().overlay(AetheryonTheme.silver.opacity(0.2))

            Text("Mochila, coleta de itens, troca de equipamentos em tempo real e sistema de atributos/combate completo serão implementados na Fase 3.")
                .font(AetheryonTheme.bodyFont(size: 12))
                .foregroundColor(AetheryonTheme.silver.opacity(0.82))
        }
        .padding(22)
        .frame(width: 470)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AetheryonTheme.graphite)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(AetheryonTheme.goldAccent.opacity(0.55), lineWidth: 1.2))
        )
        .shadow(color: .black.opacity(0.6), radius: 26, y: 10)
    }

    private func equipmentRow(slot: String, item: String, detail: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.uppercased())
                    .font(AetheryonTheme.monoFont(size: 10))
                    .foregroundColor(AetheryonTheme.goldAccent)
                Text(item)
                    .font(AetheryonTheme.bodyFont(size: 13.5, weight: .semibold))
                    .foregroundColor(AetheryonTheme.ivory)
                Text(detail)
                    .font(AetheryonTheme.bodyFont(size: 11.5))
                    .foregroundColor(AetheryonTheme.silver.opacity(0.75))
            }
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .foregroundColor(AetheryonTheme.etherGlow)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(AetheryonTheme.graphiteElevated.opacity(0.72))
        )
    }
}
