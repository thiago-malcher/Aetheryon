import Foundation
import AetheryonCore

/// Constrói a região artística completa da Fase 2B:
/// **Pátio de Valdren** — utilizando os modelos USDZ (LOD0 + LOD1) produzidos no Blender 4.5 LTS:
/// - Portão fortificado com arco e ameias, muralhas modulares, torre defensiva e estátuas monumentais
/// - Taverna de dois andares, casa medieval em enxaimel e Ferraria com forja/bigorna
/// - Fonte octogonal com cristal de Éter, escadaria de pedra, mercado com 2 bancas, carroça, barris, caixotes e bancos
/// - Ponte de pedra arqueada, rio de Éter, cachoeira lateral em penhasco, rochas musgosas, carvalhos, pinheiros, arbustos, grama, flores e cordilheira distante
public enum ValdrenCourtyardBuilder {
    public static func build() -> WorldZoneDefinition {
        let playableBounds = AABB2D(minX: -15.0, maxX: 20.5, minZ: -13.0, maxZ: 13.0)
        var colliders: [SolidCollider] = []
        var props: [WorldPropDescriptor] = []
        var lights: [WorldPointLightDescriptor] = []
        var minimapRegions: [MinimapRegionDescriptor] = [
            MinimapRegionDescriptor(id: "mm_plaza", kind: .plaza, bounds: AABB2D(minX: -15.0, maxX: 9.8, minZ: -13.0, maxZ: 13.0)),
            MinimapRegionDescriptor(id: "mm_river", kind: .river, bounds: AABB2D(minX: 9.8, maxX: 20.5, minZ: -13.0, maxZ: 13.0)),
            MinimapRegionDescriptor(id: "mm_bridge", kind: .bridge, bounds: AABB2D(minX: 9.4, maxX: 20.5, minZ: -2.4, maxZ: 2.4))
        ]

        func addBlenderModel(
            id: String,
            name: String,
            path: String,
            lod1Path: String? = nil,
            center: Vec2,
            baseY: Double = 0,
            scale: Vec3 = Vec3(x: 1, y: 1, z: 1),
            rotationY: Double = 0,
            colliderSize: Vec2? = nil,
            occludesPlayer: Bool = false,
            isDetailProp: Bool = false,
            swaysInWind: Bool = false
        ) {
            props.append(
                WorldPropDescriptor(
                    id: id,
                    name: name,
                    shape: .usdModel,
                    modelRelativePath: path,
                    lod1ModelRelativePath: lod1Path,
                    position: Vec3(x: center.x, y: baseY, z: center.z),
                    size: scale,
                    rotationYRadians: rotationY,
                    material: .darkStoneWall,
                    castsShadow: true,
                    occludesPlayer: occludesPlayer,
                    isDetailProp: isDetailProp,
                    swaysInWind: swaysInWind,
                    isProvisionalPrototype: path.hasPrefix("Models/Art032/") || id == "valdren_tavern_ne"
                )
            )
            if let cSize = colliderSize {
                colliders.append(
                    SolidCollider(
                        id: "col_\(id)",
                        bounds: AABB2D(center: center, width: cSize.x, depth: cSize.z)
                    )
                )
            }
        }

        // ------------------------------------------------------------------
        // Clareira da Guarda • modelos provisórios das fases 030 e 031.
        addBlenderModel(id: "training_dummy", name: "Espantalho da Guarda",
                        path: "Models/Art032/q_Dummy.usdz", center: BridgeTraining.target,
                        rotationY: -0.45, colliderSize: Vec2(x: 0.85, z: 0.75))
        addBlenderModel(id: "watch_oak", name: "Carvalho da margem",
                        path: "Models/Art032/oak.usdz", center: Vec2(x: 9.35, z: -4.85),
                        colliderSize: Vec2(x: 0.85, z: 0.85), occludesPlayer: true)
        for (i, bed) in [Vec2(x: 3.6, z: -4.25), Vec2(x: 6.8, z: -4.45),
                         Vec2(x: 9.15, z: -3.75), Vec2(x: 9.2, z: 3.7)].enumerated() {
            // Relevo decorativo provisório 032B fora da faixa de treino.
            if i == 0 || i == 1 {
                addBlenderModel(id: "bank032b_\(i)", name: "Juncos do carvalho",
                                path: "Models/Art032/bank032b.usdz",
                                center: Vec2(x: bed.x + (i == 0 ? -0.28 : 0.36), z: bed.z + 0.26),
                                rotationY: Double(i), isDetailProp: true)
            }
            let side = bed.z < 0 ? 1.0 : -1.0
            addBlenderModel(id: "watch_bush_\(i)", name: "Moita florida",
                            path: "Models/Art032/q_Bush_Common_Flowers.usdz", center: bed,
                            rotationY: Double(i), swaysInWind: true)
            for j in 0...1 {
                let scale = 0.85 + Double(j) * 0.35
                addBlenderModel(id: "watch_bloom_\(i)_\(j)", name: "Flores da margem",
                                path: "Models/Art032/q_Flower_4_Group.usdz",
                                center: Vec2(x: bed.x - 0.54 + Double(j)*0.65, z: bed.z + side*0.58),
                                scale: Vec3(x: scale, y: scale, z: scale),
                                rotationY: Double(i+j), isDetailProp: true, swaysInWind: true)
            }
        }

        // 1. PORTÃO MONUMENTAL, MURALHAS, TORRE DEFENSIVA E ESTÁTUAS (-Z)
        // ------------------------------------------------------------------
        addBlenderModel(
            id: "valdren_gatehouse",
            name: "Portão Monumental de Valdren",
            path: "Models/Environment/valdren_gatehouse.usdz",
            lod1Path: "Models/Environment/valdren_gatehouse_lod1.usdz",
            center: Vec2(x: -1.5, z: -11.2)
        )
        colliders.append(SolidCollider(id: "col_gate_tower_west", bounds: AABB2D(center: Vec2(x: -5.1, z: -11.2), width: 3.4, depth: 3.2)))
        colliders.append(SolidCollider(id: "col_gate_tower_east", bounds: AABB2D(center: Vec2(x: 2.1, z: -11.2), width: 3.4, depth: 3.2)))
        colliders.append(SolidCollider(id: "col_gate_portcullis", bounds: AABB2D(center: Vec2(x: -1.5, z: -11.5), width: 4.2, depth: 0.8)))
        minimapRegions.append(MinimapRegionDescriptor(id: "mm_gate", kind: .gate, bounds: AABB2D(center: Vec2(x: -1.5, z: -11.2), width: 10.6, depth: 3.0)))

        // Muralha modular oeste + Torre defensiva noroeste
        addBlenderModel(
            id: "north_wall_west",
            name: "Muralha Norte-Oeste",
            path: "Models/Environment/valdren_stone_wall.usdz",
            lod1Path: "Models/Environment/valdren_stone_wall_lod1.usdz",
            center: Vec2(x: -9.8, z: -11.4),
            colliderSize: Vec2(x: 6.1, z: 2.3)
        )
        addBlenderModel(
            id: "nw_castle_tower",
            name: "Torre de Vigia Noroeste",
            path: "Models/Buildings/valdren_castle_tower.usdz",
            lod1Path: "Models/Buildings/valdren_castle_tower_lod1.usdz",
            center: Vec2(x: -14.2, z: -11.4),
            colliderSize: Vec2(x: 4.5, z: 4.5)
        )

        // Estátuas góticas 3D reais CC0 flanqueando o portão
        addBlenderModel(
            id: "statue_gate_west",
            name: "Estátua do Guardião Antigo Oeste",
            path: "Models/Props/cc0_gothic_statue.usdz",
            lod1Path: "Models/Props/cc0_gothic_statue_lod1.usdz",
            center: Vec2(x: -6.8, z: -9.2),
            colliderSize: Vec2(x: 1.8, z: 1.8)
        )
        addBlenderModel(
            id: "statue_gate_east",
            name: "Estátua do Guardião Antigo Leste",
            path: "Models/Props/cc0_gothic_statue.usdz",
            lod1Path: "Models/Props/cc0_gothic_statue_lod1.usdz",
            center: Vec2(x: 3.6, z: -9.5),
            colliderSize: Vec2(x: 1.8, z: 1.8)
        )

        // Estandartes oficiais de Valdren (com suave movimento de vento)
        for (idx, pos) in [Vec2(x: -4.4, z: -9.3), Vec2(x: 1.4, z: -9.3), Vec2(x: 8.2, z: 5.1)].enumerated() {
            addBlenderModel(
                id: "valdren_banner_\(idx)",
                name: "Estandarte Oficial de Valdren",
                path: "Models/Props/valdren_banner.usdz",
                center: pos,
                occludesPlayer: false,
                swaysInWind: true
            )
        }

        // Braseiros forjados flanqueando o portão
        for (idx, xPos) in [-3.3, 0.3].enumerated() {
            addBlenderModel(
                id: "gate_brazier_\(idx)",
                name: "Braseiro Forjado do Portão",
                path: "Models/Props/valdren_brazier.usdz",
                center: Vec2(x: xPos, z: -8.6),
                colliderSize: Vec2(x: 1.0, z: 1.0)
            )
            lights.append(
                WorldPointLightDescriptor(
                    id: "light_brazier_\(idx)",
                    kind: .brazierFire,
                    position: Vec3(x: xPos, y: 2.1, z: -8.5),
                    intensity: 1850,
                    attenuationRadius: 12.5
                )
            )
        }

        // ------------------------------------------------------------------
        // 2. ARQUITETURA MEDIEVAL VARIADA: TAVERNA, CASA ENXAIMEL E FERRARIA
        // ------------------------------------------------------------------
        // Taverna Heroica 3D de Valdren (Nordeste — área-padrão com porta CC0, cunhais, venezianas e telhas 3D reais)
        addBlenderModel(
            id: "valdren_tavern_ne",
            name: "Taverna da Rosa de Éter",
            path: "Models/Buildings/valdren_hero_tavern.usdz",
            lod1Path: "Models/Buildings/valdren_hero_tavern_lod1.usdz",
            center: Vec2(x: 6.5, z: -7.6),
            scale: Vec3(x: 0.90, y: 0.92, z: 0.90),
            colliderSize: Vec2(x: 6.2, z: 5.0),
            occludesPlayer: true
        )
        // Lanterna provisória 032B no alpendre e balde de carvalho CC0
        addBlenderModel(
            id: "tavern_porch_pavio032b",
            name: "Lanterna Medieval da Taverna",
            path: "Models/Art032/pavio032b.usdz",
            center: Vec2(x: 5.2, z: -4.25),
            baseY: 0,
            isDetailProp: true
        )
        addBlenderModel(
            id: "tavern_bucket_cc0",
            name: "Balde de Carvalho",
            path: "Models/Props/cc0_wooden_bucket.usdz",
            center: Vec2(x: 4.5, z: -4.6),
            isDetailProp: true
        )
        lights.append(
            WorldPointLightDescriptor(
                id: "light_tavern_porch",
                kind: .windowWarm,
                position: Vec3(x: 5.2, y: 1.62, z: -4.1),
                intensity: 850,
                attenuationRadius: 9.0
            )
        )
        minimapRegions.append(MinimapRegionDescriptor(id: "mm_tavern", kind: .building, bounds: AABB2D(center: Vec2(x: 6.5, z: -7.6), width: 6.2, depth: 5.0)))

        // Casa medieval em enxaimel (Sudeste — rotacionada para frente ao pátio)
        addBlenderModel(
            id: "valdren_house_se",
            name: "Residência dos Guardas",
            path: "Models/Buildings/valdren_timber_house.usdz",
            lod1Path: "Models/Buildings/valdren_timber_house_lod1.usdz",
            center: Vec2(x: 3.6, z: 9.8),
            scale: Vec3(x: 0.94, y: 0.92, z: 0.92),
            rotationY: .pi,
            colliderSize: Vec2(x: 5.1, z: 4.5),
            occludesPlayer: true
        )
        minimapRegions.append(MinimapRegionDescriptor(id: "mm_house_se", kind: .building, bounds: AABB2D(center: Vec2(x: 3.6, z: 9.8), width: 5.1, depth: 4.5)))

        // Ferraria de Valdren (Sudoeste — forja com brasas, bigorna e teto de madeira)
        addBlenderModel(
            id: "valdren_smithy_sw",
            name: "Ferraria de Valdren",
            path: "Models/Buildings/valdren_smithy.usdz",
            lod1Path: "Models/Buildings/valdren_smithy_lod1.usdz",
            center: Vec2(x: -5.8, z: 9.7),
            scale: Vec3(x: 0.92, y: 0.92, z: 0.92),
            rotationY: .pi,
            colliderSize: Vec2(x: 5.0, z: 4.1),
            occludesPlayer: true
        )
        lights.append(
            WorldPointLightDescriptor(
                id: "light_smithy_forge",
                kind: .forgeGlow,
                position: Vec3(x: -4.7, y: 1.9, z: 8.6),
                intensity: 1400,
                attenuationRadius: 10.0
            )
        )
        minimapRegions.append(MinimapRegionDescriptor(id: "mm_smithy", kind: .building, bounds: AABB2D(center: Vec2(x: -5.8, z: 9.7), width: 5.0, depth: 4.1)))

        // Escadaria de pedra lateral ao muro oeste
        addBlenderModel(
            id: "valdren_staircase_w",
            name: "Escadaria da Muralha",
            path: "Models/Environment/valdren_staircase.usdz",
            lod1Path: "Models/Environment/valdren_staircase_lod1.usdz",
            center: Vec2(x: -10.8, z: -8.6),
            rotationY: .pi,
            colliderSize: Vec2(x: 2.9, z: 2.6)
        )

        // ------------------------------------------------------------------
        // 3. MERCADO, FONTE DE ÉTER, CARROÇA, BARRIS, CAIXOTES E BANCOS
        // ------------------------------------------------------------------
        addBlenderModel(
            id: "valdren_fountain",
            name: "Fonte de Éter de Valdren",
            path: "Models/Props/valdren_fountain.usdz",
            lod1Path: "Models/Props/valdren_fountain_lod1.usdz",
            center: Vec2(x: -6.4, z: -3.8),
            scale: Vec3(x: 0.85, y: 0.85, z: 0.85),
            colliderSize: Vec2(x: 3.6, z: 3.6)
        )
        lights.append(
            WorldPointLightDescriptor(
                id: "light_fountain_ether",
                kind: .etherLantern,
                position: Vec3(x: -6.4, y: 2.6, z: -3.8),
                intensity: 1200,
                attenuationRadius: 9.5
            )
        )

        addBlenderModel(
            id: "market_stall_ivory",
            name: "Banca de Alquimia",
            path: "Models/Props/valdren_market_stall_ivory.usdz",
            lod1Path: "Models/Props/valdren_market_stall_ivory_lod1.usdz",
            center: Vec2(x: -11.4, z: -2.2),
            rotationY: .pi * 0.5,
            colliderSize: Vec2(x: 2.7, z: 3.8),
            occludesPlayer: true
        )
        minimapRegions.append(MinimapRegionDescriptor(id: "mm_market_n", kind: .market, bounds: AABB2D(center: Vec2(x: -11.4, z: -2.2), width: 2.7, depth: 3.8)))

        addBlenderModel(
            id: "market_stall_burgundy",
            name: "Banca de Suprimentos",
            path: "Models/Props/valdren_market_stall_burgundy.usdz",
            lod1Path: "Models/Props/valdren_market_stall_burgundy_lod1.usdz",
            center: Vec2(x: -11.4, z: 3.4),
            rotationY: .pi * 0.5,
            colliderSize: Vec2(x: 2.7, z: 3.8),
            occludesPlayer: true
        )
        minimapRegions.append(MinimapRegionDescriptor(id: "mm_market_s", kind: .market, bounds: AABB2D(center: Vec2(x: -11.4, z: 3.4), width: 2.7, depth: 3.8)))

        // Carroça, barris, caixotes, bancos e aglomerado de cristais de Éter
        addBlenderModel(
            id: "valdren_cart_west",
            name: "Carroça de Mercador",
            path: "Models/Props/valdren_cart.usdz",
            lod1Path: "Models/Props/valdren_cart_lod1.usdz",
            center: Vec2(x: -7.2, z: 4.2),
            rotationY: 0.45,
            colliderSize: Vec2(x: 2.2, z: 1.6)
        )

        for (id, pos, hasCol) in [
            ("barrel_1", Vec2(x: -9.1, z: -0.3), true),
            ("barrel_2", Vec2(x: -8.6, z: 0.4), false),
            ("barrel_3", Vec2(x: -9.2, z: 5.5), true),
            ("barrel_4", Vec2(x: 3.1, z: -5.4), true),
            ("barrel_5", Vec2(x: 3.8, z: -5.1), false),
            ("barrel_6", Vec2(x: -2.9, z: 8.6), true)
        ] {
            addBlenderModel(
                id: id,
                name: "Barril de Carvalho CC0",
                path: "Models/Props/cc0_wine_barrel.usdz",
                lod1Path: "Models/Props/cc0_wine_barrel_lod1.usdz",
                center: pos,
                colliderSize: hasCol ? Vec2(x: 0.85, z: 0.85) : nil,
                isDetailProp: true
            )
        }

        for (id, pos, rot) in [
            ("crate_1", Vec2(x: -8.9, z: 1.5), 0.22),
            ("crate_2", Vec2(x: -3.2, z: 7.4), -0.15)
        ] {
            addBlenderModel(
                id: id,
                name: "Caixote de Carga CC0",
                path: "Models/Props/cc0_wooden_crate.usdz",
                center: pos,
                rotationY: rot,
                colliderSize: Vec2(x: 0.98, z: 0.98),
                isDetailProp: true
            )
        }

        addBlenderModel(
            id: "bench_west",
            name: "Banco da Praça CC0",
            path: "Models/Props/cc0_wooden_bench.usdz",
            center: Vec2(x: -3.8, z: 3.6),
            rotationY: 0.35,
            colliderSize: Vec2(x: 1.8, z: 0.7),
            isDetailProp: true
        )
        addBlenderModel(
            id: "bench_river",
            name: "Banco da Vista do Rio CC0",
            path: "Models/Props/cc0_wooden_bench.usdz",
            center: Vec2(x: 7.6, z: -3.4),
            rotationY: -.pi * 0.5,
            colliderSize: Vec2(x: 0.7, z: 1.8),
            isDetailProp: true
        )

        addBlenderModel(
            id: "ether_crystals_river",
            name: "Cristais Naturais de Éter",
            path: "Models/Props/valdren_ether_crystal_cluster.usdz",
            center: Vec2(x: 8.2, z: 5.8),
            colliderSize: Vec2(x: 1.1, z: 1.1),
            isDetailProp: true
        )

        // ------------------------------------------------------------------
        // 4. RIO DE ÉTER, PONTE ARQUEADA, CACHOEIRA E LANTERNAS (+X)
        // ------------------------------------------------------------------
        addBlenderModel(
            id: "valdren_stone_bridge",
            name: "Ponte Arqueada de Valdren",
            path: "Models/Environment/valdren_stone_bridge.usdz",
            lod1Path: "Models/Environment/valdren_stone_bridge_lod1.usdz",
            center: Vec2(x: 15.0, z: 0.0)
        )
        // Parapeitos e limites sólidos do rio e guardas da ponte
        colliders.append(SolidCollider(id: "col_parapet_n", bounds: AABB2D(center: Vec2(x: 9.5, z: -7.7), width: 1.0, depth: 10.6)))
        colliders.append(SolidCollider(id: "col_parapet_s", bounds: AABB2D(center: Vec2(x: 9.5, z: 7.7), width: 1.0, depth: 10.6)))
        colliders.append(SolidCollider(id: "col_river_north", bounds: AABB2D(minX: 10.0, maxX: 21.0, minZ: -13.0, maxZ: -2.2)))
        colliders.append(SolidCollider(id: "col_river_south", bounds: AABB2D(minX: 10.0, maxX: 21.0, minZ: 2.2, maxZ: 13.0)))
        colliders.append(SolidCollider(id: "col_bridge_rail_n", bounds: AABB2D(center: Vec2(x: 15.0, z: -2.38), width: 10.4, depth: 0.65)))
        colliders.append(SolidCollider(id: "col_bridge_rail_s", bounds: AABB2D(center: Vec2(x: 15.0, z: 2.38), width: 10.4, depth: 0.65)))

        // Lanternas de Cristal de Éter (entrada e meio da ponte)
        for (idx, (pos, hasCol)) in [
            (Vec2(x: 8.6, z: -2.85), true),
            (Vec2(x: 8.6, z:  2.85), true),
            (Vec2(x: 14.9, z: -2.38), false),
            (Vec2(x: 14.9, z:  2.38), false)
        ].enumerated() {
            addBlenderModel(
                id: "ether_lantern_\(idx)",
                name: "Lanterna de Cristal de Éter",
                path: idx == 0 ? "Models/Art032/gota032b.usdz" : "Models/Props/valdren_ether_lantern.usdz",
                lod1Path: idx == 0 ? nil : "Models/Props/valdren_ether_lantern_lod1.usdz",
                center: pos,
                colliderSize: hasCol ? Vec2(x: 0.95, z: 0.95) : nil
            )
            lights.append(
                WorldPointLightDescriptor(
                    id: "light_ether_\(idx)",
                    kind: .etherLantern,
                    position: Vec3(x: pos.x, y: 2.95, z: pos.z),
                    intensity: 1450,
                    attenuationRadius: 12.0
                )
            )
        }

        // Cachoeira natural no cânion do rio (nordeste) + montanhas ao horizonte
        addBlenderModel(
            id: "valdren_waterfall",
            name: "Cachoeira do Vale de Valdren",
            path: "Models/Environment/valdren_waterfall_cliff.usdz",
            lod1Path: "Models/Environment/valdren_waterfall_cliff_lod1.usdz",
            center: Vec2(x: 16.2, z: -13.8),
            baseY: -1.4,
            scale: Vec3(x: 1.25, y: 1.35, z: 1.25)
        )
        addBlenderModel(
            id: "distant_mountains",
            name: "Cordilheira de Valdren",
            path: "Models/Environment/valdren_mountain_ridge.usdz",
            lod1Path: "Models/Environment/valdren_mountain_ridge_lod1.usdz",
            center: Vec2(x: 12.0, z: -30.0),
            baseY: -2.5,
            scale: Vec3(x: 1.7, y: 1.5, z: 1.4)
        )

        // ------------------------------------------------------------------
        // 5. VEGETAÇÃO 3D REAL CC0 (ÁRVORES RAMIFICADAS COM FOLHAS RECORTADAS,
        //    ARBUSTOS, SAMAMBAIAS, GRAMA, FLORES E ROCHAS MUSGOSAS — ZERO ESFERAS!)
        // ------------------------------------------------------------------
        let treePlacements: [(String, String, String, Vec2, Double, Double)] = [
            ("oak_nw", "Models/Environment/cc0_tall_oak_tree.usdz", "Models/Environment/cc0_tall_oak_tree_lod1.usdz", Vec2(x: -12.6, z: -7.2), 0.95, 0.4),
            ("oak_sw", "Models/Environment/cc0_deciduous_tree.usdz", "Models/Environment/cc0_deciduous_tree_lod1.usdz", Vec2(x: -12.4, z: 8.8), 1.08, 1.7),
            ("oak_ne", "Models/Environment/cc0_deciduous_tree.usdz", "Models/Environment/cc0_deciduous_tree_lod1.usdz", Vec2(x: 1.9, z: -6.2), 1.02, 2.5),
            ("pine_se", "Models/Environment/cc0_fir_pine_tree.usdz", "Models/Environment/cc0_fir_pine_tree_lod1.usdz", Vec2(x: 8.1, z: 11.4), 0.92, 0.9),
            ("pine_east_bank_1", "Models/Environment/cc0_fir_pine_tree.usdz", "Models/Environment/cc0_fir_pine_tree_lod1.usdz", Vec2(x: 21.6, z: -6.2), 1.15, 0.3),
            ("pine_east_bank_2", "Models/Environment/cc0_tall_oak_tree.usdz", "Models/Environment/cc0_tall_oak_tree_lod1.usdz", Vec2(x: 21.8, z: 5.8), 1.0, 2.1)
        ]
        for (id, p0, p1, pos, sc, rot) in treePlacements {
            addBlenderModel(
                id: id,
                name: "Árvore Natural de Valdren (CC0)",
                path: p0,
                lod1Path: p1,
                center: pos,
                scale: Vec3(x: sc, y: sc, z: sc),
                rotationY: rot,
                colliderSize: pos.x < 20.0 ? Vec2(x: 0.95, z: 0.95) : nil,
                occludesPlayer: true,
                swaysInWind: true
            )
        }

        // Rochas naturais musgosas photoscanned CC0 ao longo das margens do rio
        for (idx, (pos, sc, rot, useSet)) in [
            (Vec2(x: 10.6, z: -9.5), 1.15, 0.3, false),
            (Vec2(x: 10.7, z: -4.6), 1.05, 1.5, true),
            (Vec2(x: 10.8, z:  4.9), 1.10, 2.2, true),
            (Vec2(x: 10.6, z:  9.2), 1.25, 0.8, false),
            (Vec2(x: 19.6, z: -7.5), 1.35, 1.1, false),
            (Vec2(x: 19.5, z:  7.8), 1.20, 2.6, true)
        ].enumerated() {
            let p0 = useSet ? "Models/Environment/cc0_river_rocks.usdz" : "Models/Environment/cc0_mossy_boulder.usdz"
            let p1 = useSet ? "Models/Environment/cc0_river_rocks_lod1.usdz" : "Models/Environment/cc0_mossy_boulder_lod1.usdz"
            addBlenderModel(
                id: "boulder_\(idx)",
                name: "Rocha Musgosa da Margem (CC0)",
                path: p0,
                lod1Path: p1,
                center: pos,
                baseY: -1.78,
                scale: Vec3(x: sc, y: sc, z: sc),
                rotationY: rot,
                isDetailProp: true
            )
        }

        // Arbustos, samambaias, grama e flores botânicas reais CC0 (com brisa natural)
        for (idx, (pos, alt)) in [
            (Vec2(x: -7.8, z: -9.6), false),
            (Vec2(x: -13.2, z: 0.6), true),
            (Vec2(x: 8.3, z: -5.4), false),
            (Vec2(x: 8.3, z: 6.8), true),
            (Vec2(x: 2.5, z: -4.2), false)
        ].enumerated() {
            addBlenderModel(
                id: "bush_\(idx)",
                name: "Arbusto Botânico (CC0)",
                path: alt ? "Models/Environment/cc0_shrub_02.usdz" : "Models/Environment/cc0_shrub_01.usdz",
                center: pos,
                rotationY: Double(idx) * 1.1,
                isDetailProp: true,
                swaysInWind: true
            )
        }
        for (idx, pos) in [Vec2(x: 8.2, z: -4.2), Vec2(x: 8.3, z: 4.4), Vec2(x: 2.6, z: -5.4), Vec2(x: -5.2, z: -7.6)].enumerated() {
            addBlenderModel(
                id: "fern_\(idx)",
                name: "Samambaia Natural (CC0)",
                path: "Models/Environment/cc0_fern.usdz",
                center: pos,
                rotationY: Double(idx) * 1.4,
                isDetailProp: true,
                swaysInWind: true
            )
        }
        for (idx, pos) in [Vec2(x: -11.0, z: 6.8), Vec2(x: 3.1, z: -6.1), Vec2(x: 8.1, z: -4.5), Vec2(x: 6.4, z: 8.3)].enumerated() {
            addBlenderModel(
                id: "flowers_\(idx)",
                name: "Flores Silvestres (CC0)",
                path: "Models/Environment/cc0_wildflowers.usdz",
                center: pos,
                rotationY: Double(idx) * 0.9,
                isDetailProp: true,
                swaysInWind: true
            )
        }
        for (idx, pos) in [Vec2(x: -4.8, z: -7.4), Vec2(x: 8.4, z: -8.6), Vec2(x: -1.2, z: 9.2), Vec2(x: 8.5, z: 4.5), Vec2(x: 2.0, z: -5.2)].enumerated() {
            addBlenderModel(
                id: "grass_\(idx)",
                name: "Grama Natural (CC0)",
                path: "Models/Environment/cc0_grass_clump.usdz",
                center: pos,
                rotationY: Double(idx) * 1.2,
                isDetailProp: true,
                swaysInWind: true
            )
        }

        // Trepadeiras 3D orgânicas subindo rente às torres do portão e fachada lateral da taverna
        for (idx, (pos, rot)) in [
            (Vec2(x: -5.4, z: -9.4), 0.0),
            (Vec2(x:  2.4, z: -9.4), 0.0),
            (Vec2(x:  3.65, z: -5.25), 0.08)
        ].enumerated() {
            addBlenderModel(
                id: "ivy_vine_\(idx)",
                name: "Trepadeira Medieval",
                path: "Models/Environment/valdren_ivy_vine.usdz",
                center: pos,
                rotationY: rot,
                isDetailProp: true,
                swaysInWind: false
            )
        }

        // Jardins botânicos reais CC0 junto à taverna e ao mercado (substituindo arbustos esféricos antigos!)
        for (idx, (pos, path)) in [
            (Vec2(x: 2.6, z: -4.1), "Models/Environment/cc0_shrub_01.usdz"),
            (Vec2(x: 3.4, z: -4.1), "Models/Environment/cc0_wildflowers.usdz"),
            (Vec2(x: 3.9, z: -4.4), "Models/Environment/cc0_fern.usdz"),
            (Vec2(x: -8.8, z: -6.1), "Models/Environment/cc0_shrub_02.usdz"),
            (Vec2(x: -8.6, z: -5.3), "Models/Environment/cc0_wildflowers.usdz")
        ].enumerated() {
            addBlenderModel(
                id: "garden_botanical_\(idx)",
                name: "Jardim Botânico de Valdren (CC0)",
                path: path,
                center: pos,
                rotationY: Double(idx) * 1.15,
                isDetailProp: true,
                swaysInWind: true
            )
        }

        return WorldZoneDefinition(
            id: "valdren_courtyard",
            displayName: "Pátio de Valdren",
            realmName: "Valdren — Reino de Ferro",
            isProvisionalPrototype: false,
            spawnPoint: Vec2(x: 0.0, z: 0.0),
            playableBounds: playableBounds,
            colliders: colliders,
            props: props,
            pointLights: lights,
            minimapRegions: minimapRegions
        )
    }
}
