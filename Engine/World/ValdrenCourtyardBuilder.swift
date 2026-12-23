import Foundation
import AetheryonCore

/// Constrói a definição modular da primeira cena 3D jogável da Fase 1:
/// **Pátio de Valdren** — inspirado artisticamente em `Assets/Branding/Aetheryon_Conceito_3D.png`.
///
/// Todas as geometrias são marcadas como protótipo provisório (`isProvisionalPrototype = true`).
/// Coordenadas (metros):
/// - Origem `(0, 0)`: centro da praça de paralelepípedos com a rosa-dos-ventos de Éter.
/// - Norte (`-Z`): Portão fortificado de Valdren, torres, grade de ferro, estandartes de Éter e braseiros.
/// - Oeste (`-X`): Tendas de mercado com toldos (marfim e bordô) e caixotes.
/// - Leste (`+X`): Parapeito, canal do rio de Éter e ponte de pedra com lanternas cristalinas.
/// - Nordeste / Sudeste: Casas medievais em pedra e enxaimel com telhados inclinados.
public enum ValdrenCourtyardBuilder {
    public static func build() -> WorldZoneDefinition {
        let playableBounds = AABB2D(minX: -14.0, maxX: 20.0, minZ: -12.5, maxZ: 12.5)
        var colliders: [SolidCollider] = []
        var props: [WorldPropDescriptor] = []
        var lights: [WorldPointLightDescriptor] = []

        func addSolidProp(
            id: String,
            name: String,
            shape: PropShapeKind = .box,
            center: Vec2,
            baseY: Double = 0,
            size: Vec3,
            material: WorldMaterialTag,
            occludesPlayer: Bool = false,
            colliderPadding: Double = 0
        ) {
            props.append(
                WorldPropDescriptor(
                    id: id,
                    name: name,
                    shape: shape,
                    position: Vec3(x: center.x, y: baseY + size.y * 0.5, z: center.z),
                    size: size,
                    material: material,
                    castsShadow: true,
                    occludesPlayer: occludesPlayer,
                    isProvisionalPrototype: true
                )
            )
            colliders.append(
                SolidCollider(
                    id: "col_\(id)",
                    bounds: AABB2D(
                        center: center,
                        width: size.x + colliderPadding,
                        depth: size.z + colliderPadding
                    )
                )
            )
        }

        // ------------------------------------------------------------------
        // 1. MURALHA E PORTÃO NORTE DE VALDREN (-Z)
        // ------------------------------------------------------------------
        // Torre esquerda do portão
        addSolidProp(
            id: "gate_tower_west",
            name: "Torre Oeste do Portão (Protótipo)",
            center: Vec2(x: -5.2, z: -10.8),
            size: Vec3(x: 3.4, y: 7.4, z: 3.0),
            material: .darkStoneWall
        )
        // Torre direita do portão
        addSolidProp(
            id: "gate_tower_east",
            name: "Torre Leste do Portão (Protótipo)",
            center: Vec2(x: 2.2, z: -10.8),
            size: Vec3(x: 3.4, y: 7.4, z: 3.0),
            material: .darkStoneWall
        )
        // Arco superior e grade do portão (visual acima do solo + colisão bloqueando saída do mapa)
        props.append(
            WorldPropDescriptor(
                id: "gate_arch_lintel",
                name: "Arco do Portão (Protótipo)",
                position: Vec3(x: -1.5, y: 5.8, z: -10.8),
                size: Vec3(x: 4.4, y: 2.4, z: 2.6),
                material: .lightStoneTrim
            )
        )
        addSolidProp(
            id: "gate_portcullis",
            name: "Grade do Portão de Ferro (Protótipo)",
            center: Vec2(x: -1.5, z: -11.3),
            size: Vec3(x: 4.0, y: 4.4, z: 0.45),
            material: .ironGate
        )
        // Muralha estendida a oeste do portão
        addSolidProp(
            id: "north_wall_west",
            name: "Muralha Norte-Oeste (Protótipo)",
            center: Vec2(x: -10.8, z: -11.0),
            size: Vec3(x: 7.8, y: 5.6, z: 2.2),
            material: .darkStoneWall
        )
        // Estandartes de Éter nas torres do portão
        for (idx, xPos) in [-4.5, 1.5].enumerated() {
            props.append(
                WorldPropDescriptor(
                    id: "gate_banner_\(idx)",
                    name: "Estandarte de Valdren (Protótipo)",
                    position: Vec3(x: xPos, y: 4.3, z: -9.18),
                    size: Vec3(x: 1.15, y: 3.1, z: 0.08),
                    material: .bannerEther
                )
            )
            props.append(
                WorldPropDescriptor(
                    id: "gate_banner_emblem_\(idx)",
                    name: "Estrela de Éter no Estandarte (Protótipo)",
                    shape: .sphere,
                    position: Vec3(x: xPos, y: 4.4, z: -9.10),
                    size: Vec3(x: 0.45, y: 0.45, z: 0.08),
                    material: .goldAccent,
                    castsShadow: false
                )
            )
        }
        // Braseiros acesos flanqueando o portão
        for (idx, xPos) in [-3.4, 0.4].enumerated() {
            addSolidProp(
                id: "gate_brazier_\(idx)",
                name: "Braseiro do Portão (Protótipo)",
                shape: .cylinder,
                center: Vec2(x: xPos, z: -8.7),
                size: Vec3(x: 0.9, y: 1.4, z: 0.9),
                material: .ironGate
            )
            props.append(
                WorldPropDescriptor(
                    id: "gate_brazier_flame_\(idx)",
                    name: "Chama do Braseiro (Protótipo)",
                    shape: .sphere,
                    position: Vec3(x: xPos, y: 1.75, z: -8.7),
                    size: Vec3(x: 0.55, y: 0.72, z: 0.55),
                    material: .brazierFireEmissive,
                    castsShadow: false
                )
            )
            lights.append(
                WorldPointLightDescriptor(
                    id: "light_brazier_\(idx)",
                    kind: .brazierFire,
                    position: Vec3(x: xPos, y: 2.35, z: -8.5),
                    intensity: 1450,
                    attenuationRadius: 11.0
                )
            )
        }

        // ------------------------------------------------------------------
        // 2. CASAS MEDIEVAIS EM ENXAIMEL (NORDESTE E SUL — COM OCLUSÃO)
        // ------------------------------------------------------------------
        // Casa medieval nordeste (inspirada na fachada ao lado do portão no conceito 3D)
        addSolidProp(
            id: "tavern_house_base",
            name: "Casa Medieval Nordeste (Protótipo)",
            center: Vec2(x: 6.4, z: -7.6),
            size: Vec3(x: 5.2, y: 3.4, z: 4.6),
            material: .plasterWarm,
            occludesPlayer: true
        )
        props.append(
            WorldPropDescriptor(
                id: "tavern_house_roof",
                name: "Telhado Casa Nordeste (Protótipo)",
                shape: .roofPrism,
                position: Vec3(x: 6.4, y: 4.55, z: -7.6),
                size: Vec3(x: 5.8, y: 2.3, z: 5.2),
                material: .slateRoof,
                occludesPlayer: true
            )
        )
        // Vigas de madeira decorativas da casa nordeste
        props.append(
            WorldPropDescriptor(
                id: "tavern_timber_band",
                name: "Viga Enxaimel (Protótipo)",
                position: Vec3(x: 6.4, y: 1.8, z: -5.26),
                size: Vec3(x: 5.25, y: 0.24, z: 0.14),
                material: .timberDark,
                occludesPlayer: true
            )
        )

        // Casa medieval ao sul-sudeste (próxima à câmera — ativa oclusão quando personagem passa atrás)
        addSolidProp(
            id: "south_house_base",
            name: "Oficina Sul de Valdren (Protótipo)",
            center: Vec2(x: 3.2, z: 9.6),
            size: Vec3(x: 5.2, y: 3.1, z: 4.0),
            material: .plasterWarm,
            occludesPlayer: true
        )
        props.append(
            WorldPropDescriptor(
                id: "south_house_roof",
                name: "Telhado Oficina Sul (Protótipo)",
                shape: .roofPrism,
                position: Vec3(x: 3.2, y: 4.1, z: 9.6),
                size: Vec3(x: 5.7, y: 2.0, z: 4.5),
                material: .slateRoof,
                occludesPlayer: true
            )
        )

        // ------------------------------------------------------------------
        // 3. TENDAS DE MERCADO NO SETOR OESTE (-X)
        // ------------------------------------------------------------------
        // Tenda 1 — Alquimista / Mercador (toldo marfim)
        addSolidProp(
            id: "market_stall_north",
            name: "Tenda de Alquimia (Protótipo)",
            center: Vec2(x: -10.2, z: -2.8),
            size: Vec3(x: 3.6, y: 1.15, z: 2.4),
            material: .woodCrate
        )
        props.append(
            WorldPropDescriptor(
                id: "market_awning_north",
                name: "Toldo Marfim (Protótipo)",
                position: Vec3(x: -10.2, y: 2.75, z: -2.8),
                size: Vec3(x: 4.1, y: 0.18, z: 3.0),
                material: .awningIvory
            )
        )
        // Tenda 2 — Especiarias / Pães (toldo bordô)
        addSolidProp(
            id: "market_stall_south",
            name: "Tenda de Suprimentos (Protótipo)",
            center: Vec2(x: -10.2, z: 3.2),
            size: Vec3(x: 3.6, y: 1.15, z: 2.6),
            material: .woodCrate
        )
        props.append(
            WorldPropDescriptor(
                id: "market_awning_south",
                name: "Toldo Bordô (Protótipo)",
                position: Vec3(x: -10.2, y: 2.75, z: 3.2),
                size: Vec3(x: 4.1, y: 0.18, z: 3.1),
                material: .awningBurgundy,
                occludesPlayer: true
            )
        )
        // Caixotes e barris de mercado
        addSolidProp(
            id: "market_crate_cluster",
            name: "Caixotes de Carga (Protótipo)",
            center: Vec2(x: -7.5, z: 5.5),
            size: Vec3(x: 1.4, y: 1.0, z: 1.3),
            material: .woodCrate
        )

        // ------------------------------------------------------------------
        // 4. PARAPEITO LESTE, RIO DE ÉTER E PONTE DE PEDRA (+X)
        // ------------------------------------------------------------------
        // Parapeito norte da margem do rio (x = 9.5, de z = -12.5 até z = -2.4)
        addSolidProp(
            id: "river_parapet_north",
            name: "Parapeito Leste Norte (Protótipo)",
            center: Vec2(x: 9.5, z: -7.45),
            size: Vec3(x: 1.0, y: 1.35, z: 10.1),
            material: .lightStoneTrim
        )
        // Parapeito sul da margem do rio (x = 9.5, de z = 2.4 até z = 12.5)
        addSolidProp(
            id: "river_parapet_south",
            name: "Parapeito Leste Sul (Protótipo)",
            center: Vec2(x: 9.5, z: 7.45),
            size: Vec3(x: 1.0, y: 1.35, z: 10.1),
            material: .lightStoneTrim
        )
        // Bloqueios do canal de água ao norte e ao sul da ponte (x = 10..20, mantendo faixa livre z = -2.0..2.0 na ponte)
        colliders.append(
            SolidCollider(
                id: "col_river_north",
                bounds: AABB2D(minX: 10.0, maxX: 20.5, minZ: -12.5, maxZ: -2.2)
            )
        )
        colliders.append(
            SolidCollider(
                id: "col_river_south",
                bounds: AABB2D(minX: 10.0, maxX: 20.5, minZ: 2.2, maxZ: 12.5)
            )
        )
        // Guardas laterais da ponte (norte e sul da travessia)
        addSolidProp(
            id: "bridge_rail_north",
            name: "Guarda Norte da Ponte (Protótipo)",
            center: Vec2(x: 14.8, z: -2.35),
            size: Vec3(x: 9.6, y: 1.15, z: 0.65),
            material: .lightStoneTrim
        )
        addSolidProp(
            id: "bridge_rail_south",
            name: "Guarda Sul da Ponte (Protótipo)",
            center: Vec2(x: 14.8, z: 2.35),
            size: Vec3(x: 9.6, y: 1.15, z: 0.65),
            material: .lightStoneTrim
        )

        // Lanternas de Cristal de Éter na entrada e ao longo da ponte
        let lanternPositions: [Vec2] = [
            Vec2(x: 8.8, z: -2.7),
            Vec2(x: 8.8, z: 2.7),
            Vec2(x: 14.8, z: -2.35),
            Vec2(x: 14.8, z: 2.35)
        ]
        for (idx, pos) in lanternPositions.enumerated() {
            // Pedestal (só adiciona colisor aos 2 pilares da praça; os da ponte já estão dentro da guarda)
            if idx < 2 {
                addSolidProp(
                    id: "ether_post_\(idx)",
                    name: "Pedestal de Lanterna de Éter (Protótipo)",
                    center: pos,
                    size: Vec3(x: 0.9, y: 2.4, z: 0.9),
                    material: .lightStoneTrim
                )
            } else {
                props.append(
                    WorldPropDescriptor(
                        id: "ether_post_\(idx)",
                        name: "Pedestal da Ponte (Protótipo)",
                        position: Vec3(x: pos.x, y: 1.2, z: pos.z),
                        size: Vec3(x: 0.75, y: 2.4, z: 0.75),
                        material: .lightStoneTrim
                    )
                )
            }
            props.append(
                WorldPropDescriptor(
                    id: "ether_crystal_\(idx)",
                    name: "Cristal de Éter (Protótipo)",
                    shape: .sphere,
                    position: Vec3(x: pos.x, y: 2.75, z: pos.z),
                    size: Vec3(x: 0.52, y: 0.72, z: 0.52),
                    material: .etherCrystalEmissive,
                    castsShadow: false
                )
            )
            lights.append(
                WorldPointLightDescriptor(
                    id: "light_ether_\(idx)",
                    kind: .etherLantern,
                    position: Vec3(x: pos.x, y: 3.1, z: pos.z),
                    intensity: 1100,
                    attenuationRadius: 10.5
                )
            )
        }

        // ------------------------------------------------------------------
        // 5. VEGETAÇÃO ESTILIZADA PROVISÓRIA (ÁRVORES EM CANTOS DO PÁTIO)
        // ------------------------------------------------------------------
        let treeSpots: [(String, Vec2, Bool)] = [
            ("tree_nw", Vec2(x: -11.5, z: -7.8), true),
            ("tree_sw", Vec2(x: -11.5, z: 8.8), true),
            ("tree_ne_garden", Vec2(x: 2.2, z: -6.2), true)
        ]
        for (id, pos, occludes) in treeSpots {
            addSolidProp(
                id: "\(id)_trunk",
                name: "Tronco de Árvore (Protótipo)",
                shape: .cylinder,
                center: pos,
                size: Vec3(x: 0.7, y: 2.6, z: 0.7),
                material: .timberDark,
                occludesPlayer: occludes
            )
            props.append(
                WorldPropDescriptor(
                    id: "\(id)_canopy",
                    name: "Copa de Árvore (Protótipo)",
                    shape: .sphere,
                    position: Vec3(x: pos.x, y: 3.7, z: pos.z),
                    size: Vec3(x: 2.8, y: 2.3, z: 2.8),
                    material: .foliageGreen,
                    occludesPlayer: occludes
                )
            )
        }

        // Pilares centrais ornamentais leves (para teste claro de colisão e deslizamento no meio do pátio)
        addSolidProp(
            id: "plaza_obelisk_west",
            name: "Marco de Pedra Oeste (Protótipo)",
            center: Vec2(x: -4.2, z: 3.6),
            size: Vec3(x: 1.1, y: 2.1, z: 1.1),
            material: .lightStoneTrim
        )

        return WorldZoneDefinition(
            id: "valdren_courtyard",
            displayName: "Pátio de Valdren",
            realmName: "Valdren — Reino de Ferro",
            isProvisionalPrototype: true,
            spawnPoint: Vec2(x: 0.0, z: 0.0),
            playableBounds: playableBounds,
            colliders: colliders,
            props: props,
            pointLights: lights
        )
    }
}
