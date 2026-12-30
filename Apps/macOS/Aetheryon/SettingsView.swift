import SwiftUI
import AetheryonCore
import AetheryonRenderer

/// Painel de Configurações Gráficas Reais (Fase 2).
/// Todas as opções exibidas possuem efeito real no motor e são persistidas localmente.
struct SettingsView: View {
    @ObservedObject var appState: AetheryonAppState
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Configurações")
                        .font(AetheryonTheme.titleFont(size: 24))
                        .foregroundColor(AetheryonTheme.ivory)
                    Text("Preferências salvas automaticamente no sistema local")
                        .font(AetheryonTheme.bodyFont(size: 12))
                        .foregroundColor(AetheryonTheme.silver.opacity(0.75))
                }
                Spacer()
                Button("Fechar") { onClose() }
                    .keyboardShortcut(.escape, modifiers: [])
            }

            Divider().overlay(AetheryonTheme.silver.opacity(0.2))

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Presets de Qualidade
                    settingRow("Predefinição de Qualidade") {
                        Picker("", selection: Binding(
                            get: { appState.rendererSettings.qualityPreset },
                            set: { appState.rendererSettings.applyPreset($0) }
                        )) {
                            ForEach(GraphicsQualityPreset.allCases) { preset in
                                Text(preset.rawValue).tag(preset)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 280)
                    }

                    // Modo de Exibição (Janela / Tela cheia)
                    settingRow("Modo de Exibição") {
                        Picker("", selection: $appState.rendererSettings.displayMode) {
                            ForEach(DisplayModeOption.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 240)
                    }

                    // Limite de FPS
                    settingRow("Limite de FPS") {
                        Picker("", selection: $appState.rendererSettings.fpsLimit) {
                            ForEach(FPSLimitOption.allCases) { opt in
                                Text(opt.displayName).tag(opt)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 280)
                    }

                    // Sincronização Vertical — informação honesta do comportamento Metal/Quartz
                    settingRow("Sincronização Vertical (VSync)") {
                        Text("Gerenciada pelo macOS Metal")
                            .font(AetheryonTheme.bodyFont(size: 12, weight: .medium))
                            .foregroundColor(AetheryonTheme.silver.opacity(0.8))
                    }

                    Divider().overlay(AetheryonTheme.silver.opacity(0.16))

                    // Qualidade de Sombras
                    settingRow("Qualidade das Sombras") {
                        Picker("", selection: $appState.rendererSettings.shadowQuality) {
                            ForEach(ShadowQualityOption.allCases) { q in
                                Text(q.rawValue).tag(q)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 290)
                    }

                    // Qualidade das Partículas
                    settingRow("Qualidade das Partículas") {
                        Picker("", selection: $appState.rendererSettings.particleQuality) {
                            ForEach(ParticleQualityOption.allCases) { q in
                                Text(q.rawValue).tag(q)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 290)
                    }

                    // Escala de Renderização
                    settingRow("Escala de Renderização") {
                        Picker("", selection: $appState.rendererSettings.renderScale) {
                            ForEach(RenderScaleOption.allCases) { s in
                                Text(s.displayName).tag(s)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 210)
                    }

                    // Distância de Renderização (Culling/LOD real)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Distância de Renderização")
                                .font(AetheryonTheme.bodyFont(size: 13))
                                .foregroundColor(AetheryonTheme.ivory)
                            Spacer()
                            Text("\(Int(appState.rendererSettings.renderDistance)) m")
                                .font(AetheryonTheme.monoFont(size: 12))
                                .foregroundColor(AetheryonTheme.etherGlow)
                        }
                        Slider(value: $appState.rendererSettings.renderDistance, in: 24...65, step: 1)
                            .tint(AetheryonTheme.ether)
                    }

                    // Horário do Dia (Motor de Iluminação)
                    settingRow("Horário do Dia") {
                        Picker("", selection: $appState.rendererSettings.timeOfDay) {
                            ForEach(TimeOfDayPreset.allCases) { tod in
                                Text(tod.rawValue).tag(tod)
                            }
                        }
                        .pickerStyle(.menu)
                        .frame(width: 170)
                    }

                    Divider().overlay(AetheryonTheme.silver.opacity(0.16))

                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("Ciclo dinâmico de dia e noite automático", isOn: $appState.rendererSettings.autoDayNightCycle)
                        Toggle("Oclusão seletiva de paredes, telhados e árvores", isOn: $appState.rendererSettings.enableObstacleOcclusion)
                        Toggle("Rotação orbital opcional da câmera (Q / E)", isOn: $appState.rendererSettings.enableCameraRotation)
                        Toggle("Exibir painel técnico de diagnóstico e FPS (atalho F3)", isOn: $appState.rendererSettings.showFPSOverlay)
                    }
                    .toggleStyle(.switch)
                    .tint(AetheryonTheme.ether)
                    .font(AetheryonTheme.bodyFont(size: 13))
                    .foregroundColor(AetheryonTheme.ivory)

                    Divider().overlay(AetheryonTheme.silver.opacity(0.16))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Atalhos de Controle")
                            .font(AetheryonTheme.titleFont(size: 14))
                            .foregroundColor(AetheryonTheme.goldAccent)
                        Text("• Mover (8 direções): WASD ou Setas  •  Correr: segurar Shift")
                        Text("• Animações Demo: J / clique esquerdo (Ataque) • Espaço (Salto) • C (Câmera próxima) • botão direito + arrastar (Órbita) • B (Defesa) • V (Esquiva) • F (Interagir) • H (Dano) • X (Arma) • K (Morte/Levantar)")
                        Text("• Zoom: Scroll / + / -  •  Girar câmera: Q / E  •  Resetar câmera: R  •  Equip.: I  •  FPS: F3  •  Pausa: Esc")
                    }
                    .font(AetheryonTheme.bodyFont(size: 11.8))
                    .foregroundColor(AetheryonTheme.silver.opacity(0.88))
                }
                .padding(.trailing, 8)
            }
            .frame(maxHeight: 460)
        }
        .padding(24)
        .frame(width: 640)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AetheryonTheme.graphite)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(AetheryonTheme.ether.opacity(0.55), lineWidth: 1.2)
                )
        )
        .shadow(color: .black.opacity(0.6), radius: 30, y: 12)
    }

    @ViewBuilder
    private func settingRow<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(title)
                .font(AetheryonTheme.bodyFont(size: 13))
                .foregroundColor(AetheryonTheme.ivory)
            Spacer()
            content()
        }
    }
}
