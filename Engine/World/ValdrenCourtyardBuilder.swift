import Foundation
import AetheryonCore

/// Constrói a região jogável evoluída da Fase 2:
/// **Pátio de Valdren** — inspirado em `Assets/Branding/Aetheryon_Conceito_3D.png`.
///
/// Utiliza modelos 3D modulares em USD (`Assets/Models/...`) e texturas PBR completas
/// (`Assets/Textures/...`), com variedade arquitetônica, mercado medieval, carroça,
/// barris, bancos, vegetação em camadas, rio com margens naturais, ponte de pedra,
/// estandartes oficiais de Valdren e braseiros/lanternas de Éter.
public enum ValdrenCourtyardBuilder {
    public static func build() -> WorldZoneDefinition {
        let playableBounds = AABB2D(minX: -14.5, maxX: 20.5, minZ: -12.8, maxZ: 12.8)
        var colliders: [SolidCollider] = []
        var props: [WorldPropDescriptor] = []
        var lights: [WorldPointLightDescriptor] = []
        var minimapRegions: [MinimapRegionDescriptor] = [
            MinimapRegionDescriptor(id: "mm_plaza", kind: .plaza, bounds: AABB2D(minX: -14.5, maxX: 9.8, minZ: -12.8, maxZ: 12.8)),
            MinimapRegionDescriptor(id: "mm_river", kind: .river, bounds: AABB2D(minX: 9.8, maxX: 20.5, minZ: -12.8, maxZ: 12.8)),
            MinimapRegionDescriptor(id: "mm_bridge", kind: .bridge, bounds: AABB2D(minX: 9.4, maxX: 20.5, minZ: -2.4, maxZ: 2.4))
        ]

        func addUSDModel(
            id: String,
            name: String,
            path: String,
            center: Vec2,
            baseY: Double = 0,
            scale: Vec3 = Vec3(x: 1, y: 1, z: 1),
            rotationY: Double = 0,
            materialHint: WorldMaterialTag = .darkStoneWall,
            colliderSize: Vec2? = nil,
            occludesPlayer: Bool = false,
            isDetailProp: Bool = false
        ) {
            props.append(
                WorldPropDescriptor(
                    id: id,
                    name: name,
                    shape: .usdModel,
                    modelRelativePath: path,
                    position: Vec3(x: center.x, y: baseY, z: center.z),
                    size: scale,
                    rotationYRadians: rotationY,
                    material: materialHint,
                    castsShadow: true,
                    occludesPlayer: occludesPlayer,
                    isDetailProp: isDetailProp,
                    isProvisionalPrototype: false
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

        func addSolidBox(
            id: String,
            name: String,
            center: Vec2,
            baseY: Double = 0,
            size: Vec3,
            rotationY: Double = 0,
            material: WorldMaterialTag,
            occludesPlayer: Bool = false,
            isDetailProp: Bool = false
        ) {
            props.append(
                WorldPropDescriptor(
                    id: id,
                    name: name,
                    shape: .box,
                    position: Vec3(x: center.x, y: baseY + size.y * 0.5, z: center.z),
                    size: size,
                    rotationYRadians: rotationY,
                    material: material,
                    castsShadow: true,
                    occludesPlayer: occludesPlayer,
                    isDetailProp: isDetailProp,
                    isProvisionalPrototype: false
                )
            )
            colliders.append(
                SolidCollider(
                    id: "col_\(id)",
                    bounds: AABB2D(center: center, width: size.x, depth: size.z)
                )
            )
        }

        // ------------------------------------------------------------------
        // 1. PORTÃO MONUMENTAL, MURALHAS E ESTANDARTES DE VALDREN (-Z)
        // ------------------------------------------------------------------
        addUSDModel(
            id: "valdren_gatehouse",
            name: "Portão Monumental de Valdren",
            path: "Models/Environment/valdren_gatehouse.usda",
            center: Vec2(x: -1.5, z: -11.0),
            materialHint: .darkStoneWall,
            colliderSize: nil,
            occludesPlayer: false
        )
        // Colisores exatos das duas torres + grade fechada do portão
        colliders.append(SolidCollider(id: "col_gate_tower_west", bounds: AABB2D(center: Vec2(x: -5.2, z: -11.0), width: 3.4, depth: 3.1)))
        colliders.append(SolidCollider(id: "col_gate_tower_east", bounds: AABB2D(center: Vec2(x: 2.2, z: -11.0), width: 3.4, depth: 3.1)))
        colliders.append(SolidCollider(id: "col_gate_portcullis", bounds: AABB2D(center: Vec2(x: -1.5, z: -11.4), width: 4.2, depth: 0.7)))
        minimapRegions.append(MinimapRegionDescriptor(id: "mm_gate", kind: .gate, bounds: AABB2D(center: Vec2(x: -1.5, z: -11.0), width: 10.6, depth: 3.0)))

        // Muralhas de pedra estendidas a oeste do portão com ameias
        addSolidBox(
            id: "north_wall_west",
            name: "Muralha Norte-Oeste",
            center: Vec2(x: -10.8, z: -11.2),
            size: Vec3(x: 7.8, y: 5.8, z: 2.2),
            material: .darkStoneWall
        )
        // Estandartes oficiais de Valdren (textura PBR banner_ether)
        for (idx, xPos) in [-4.8, 1.8].enumerated() {
            props.append(
                WorldPropDescriptor(
                    id: "gate_banner_\(idx)",
                    name: "Estandarte Oficial de Valdren",
                    shape: .box,
                    position: Vec3(x: xPos, y: 4.2, z: -9.42),
                    size: Vec3(x: 1.25, y: 3.2, z: 0.06),
                    material: .bannerEther,
                    castsShadow: true,
                    occludesPlayer: false
                )
            )
        }
        // Estandarte lateral próximo à ponte
        props.append(
            WorldPropDescriptor(
                id: "bridge_banner_post",
                name: "Mastro de Estandarte da Ponte",
                shape: .cylinder,
                position: Vec3(x: 7.6, y: 2.1, z: 3.9),
                size: Vec3(x: 0.16, y: 4.2, z: 0.16),
                material: .ironGate
            )
        )
        props.append(
            WorldPropDescriptor(
                id: "bridge_banner_cloth",
                name: "Estandarte da Ponte de Valdren",
                shape: .box,
                position: Vec3(x: 7.6, y: 2.9, z: 4.02),
                size: Vec3(x: 0.92, y: 2.0, z: 0.05),
                material: .bannerEther,
                occludesPlayer: true
            )
        )

        // Braseiros forjados em ferro flanqueando o portão
        for (idx, xPos) in [-3.4, 0.4].enumerated() {
            addUSDModel(
                id: "gate_brazier_\(idx)",
                name: "Braseiro Forjado do Portão",
                path: "Models/Props/valdren_brazier.usda",
                center: Vec2(x: xPos, z: -8.6),
                materialHint: .ironGate,
                colliderSize: Vec2(x: 1.0, z: 1.0)
            )
            lights.append(
                WorldPointLightDescriptor(
                    id: "light_brazier_\(idx)",
                    kind: .brazierFire,
                    position: Vec3(x: xPos, y: 2.2, z: -8.5),
                    intensity: 1750,
                    attenuationRadius: 12.0
                )
            )
        }

        // ------------------------------------------------------------------
        // 2. CASAS MEDIEVAIS EM ENXAIMEL (MODELOS USD MULTIPARTE)
        // ------------------------------------------------------------------
        // Casa Taverna Nordeste (fachada com janelas iluminadas e telhado com telhas)
        addUSDModel(
            id: "tavern_house_ne",
            name: "Taverna de Valdren",
            path: "Models/Buildings/valdren_timber_house.usda",
            center: Vec2(x: 6.4, z: -7.7),
            scale: Vec3(x: 1.0, y: 1.0, z: 1.0),
            rotationY: 0,
            materialHint: .plasterWarm,
            colliderSize: Vec2(x: 5.3, z: 4.7),
            occludesPlayer: true
        )
        lights.append(
            WorldPointLightDescriptor(
                id: "light_tavern_window",
                kind: .windowWarm,
                position: Vec3(x: 7.4, y: 2.4, z: -4.9),
                intensity: 620,
                attenuationRadius: 7.5
            )
        )
        minimapRegions.append(MinimapRegionDescriptor(id: "mm_house_ne", kind: .building, bounds: AABB2D(center: Vec2(x: 6.4, z: -7.7), width: 5.3, depth: 4.7)))

        // Casa Oficina Sul (rotação 180°, escala variada para evitar repetição visual)
        addUSDModel(
            id: "workshop_house_south",
            name: "Oficina do Forjarruna",
            path: "Models/Buildings/valdren_timber_house.usda",
            center: Vec2(x: 3.1, z: 9.8),
            scale: Vec3(x: 0.94, y: 0.92, z: 0.90),
            rotationY: .pi,
            materialHint: .plasterWarm,
            colliderSize: Vec2(x: 5.0, z: 4.2),
            occludesPlayer: true
        )
        minimapRegions.append(MinimapRegionDescriptor(id: "mm_house_s", kind: .building, bounds: AABB2D(center: Vec2(x: 3.1, z: 9.8), width: 5.0, depth: 4.2)))

        // ------------------------------------------------------------------
        // 3. MERCADO MEDIEVAL, CARROÇA, BARRIS E BANCOS (SETOR OESTE)
        // ------------------------------------------------------------------
        // Tenda de Alquimia (toldo marfim listrado)
        props.append(
            WorldPropDescriptor(
                id: "market_stall_north",
                name: "Banca de Alquimia",
                shape: .marketStall,
                position: Vec3(x: -10.3, y: 0, z: -3.0),
                size: Vec3(x: 3.8, y: 2.9, z: 2.6),
                rotationYRadians: 0.04,
                material: .awningIvory,
                occludesPlayer: true
            )
        )
        colliders.append(SolidCollider(id: "col_market_stall_north", bounds: AABB2D(center: Vec2(x: -10.3, z: -3.0), width: 3.8, depth: 2.6)))
        minimapRegions.append(MinimapRegionDescriptor(id: "mm_market_n", kind: .market, bounds: AABB2D(center: Vec2(x: -10.3, z: -3.0), width: 3.8, depth: 2.6)))

        // Tenda de Suprimentos (toldo bordô listrado)
        props.append(
            WorldPropDescriptor(
                id: "market_stall_south",
                name: "Banca de Suprimentos",
                shape: .marketStall,
                position: Vec3(x: -10.3, y: 0, z: 3.3),
                size: Vec3(x: 3.8, y: 2.9, z: 2.7),
                rotationYRadians: -0.05,
                material: .awningBurgundy,
                occludesPlayer: true
            )
        )
        colliders.append(SolidCollider(id: "col_market_stall_south", bounds: AABB2D(center: Vec2(x: -10.3, z: 3.3), width: 3.8, depth: 2.7)))
        minimapRegions.append(MinimapRegionDescriptor(id: "mm_market_s", kind: .market, bounds: AABB2D(center: Vec2(x: -10.3, z: 3.3), width: 3.8, depth: 2.7)))

        // Carroça medieval com rodas raiadas
        addUSDModel(
            id: "valdren_cart_west",
            name: "Carroça de Mercador",
            path: "Models/Props/valdren_cart.usda",
            center: Vec2(x: -6.4, z: 6.4),
            rotationY: 0.42,
            materialHint: .woodCrate,
            colliderSize: Vec2(x: 2.1, z: 1.5),
            isDetailProp: false
        )

        // Barris cooperados com aros de ferro (instanciamento do mesmo modelo USD)
        let barrelSpots: [(String, Vec2, Bool)] = [
            ("barrel_1", Vec2(x: -8.0, z: -1.4), true),
            ("barrel_2", Vec2(x: -7.5, z: -0.8), false),
            ("barrel_3", Vec2(x: -8.1, z: 4.9), true),
            ("barrel_4", Vec2(x: 3.6, z: -5.2), true),
            ("barrel_5", Vec2(x: 4.3, z: -5.0), false)
        ]
        for (id, pos, withCollider) in barrelSpots {
            addUSDModel(
                id: id,
                name: "Barril de Carvalho",
                path: "Models/Props/valdren_barrel.usda",
                center: pos,
                materialHint: .woodCrate,
                colliderSize: withCollider ? Vec2(x: 0.8, z: 0.8) : nil,
                isDetailProp: true
            )
        }

        // Bancos medievais de praça
        addUSDModel(
            id: "plaza_bench_west",
            name: "Banco de Praça Oeste",
            path: "Models/Props/valdren_bench.usda",
            center: Vec2(x: -4.2, z: 3.8),
            rotationY: 0.35,
            materialHint: .timberDark,
            colliderSize: Vec2(x: 1.75, z: 0.65),
            isDetailProp: true
        )
        addUSDModel(
            id: "plaza_bench_east",
            name: "Banco da Vista do Rio",
            path: "Models/Props/valdren_bench.usda",
            center: Vec2(x: 7.4, z: -3.6),
            rotationY: .pi * 0.5,
            materialHint: .timberDark,
            colliderSize: Vec2(x: 0.65, z: 1.75),
            isDetailProp: true
        )

        // Caixas de carga de madeira
        addSolidBox(
            id: "crate_market_1",
            name: "Caixa de Suprimentos",
            center: Vec2(x: -7.6, z: 1.8),
            size: Vec3(x: 0.95, y: 0.85, z: 0.95),
            rotationY: 0.18,
            material: .woodCrate,
            isDetailProp: true
        )

        // ------------------------------------------------------------------
        // 4. PARAPEITO LESTE, RIO DE ÉTER E PONTE DE PEDRA (+X)
        // ------------------------------------------------------------------
        addSolidBox(
            id: "river_parapet_north",
            name: "Parapeito Leste Norte",
            center: Vec2(x: 9.5, z: -7.6),
            size: Vec3(x: 1.0, y: 1.25, z: 10.4),
            material: .lightStoneTrim
        )
        addSolidBox(
            id: "river_parapet_south",
            name: "Parapeito Leste Sul",
            center: Vec2(x: 9.5, z: 7.6),
            size: Vec3(x: 1.0, y: 1.25, z: 10.4),
            material: .lightStoneTrim
        )
        // Bloqueios do rio ao norte e ao sul da ponte (faixa livre z = -2.2..2.2)
        colliders.append(SolidCollider(id: "col_river_north", bounds: AABB2D(minX: 10.0, maxX: 21.0, minZ: -12.8, maxZ: -2.2)))
        colliders.append(SolidCollider(id: "col_river_south", bounds: AABB2D(minX: 10.0, maxX: 21.0, minZ: 2.2, maxZ: 12.8)))

        // Guardas da ponte de pedra
        addSolidBox(
            id: "bridge_rail_north",
            name: "Guarda Norte da Ponte",
            center: Vec2(x: 15.0, z: -2.35),
            size: Vec3(x: 10.0, y: 1.15, z: 0.65),
            material: .lightStoneTrim
        )
        addSolidBox(
            id: "bridge_rail_south",
            name: "Guarda Sul da Ponte",
            center: Vec2(x: 15.0, z: 2.35),
            size: Vec3(x: 10.0, y: 1.15, z: 0.65),
            material: .lightStoneTrim
        )

        // Lanternas Ornamentais de Cristal de Éter (modelo USD dedicado)
        let lanternSpots: [(Vec2, Bool)] = [
            (Vec2(x: 8.6, z: -2.85), true),
            (Vec2(x: 8.6, z:  2.85), true),
            (Vec2(x: 14.8, z: -2.35), false),
            (Vec2(x: 14.8, z:  2.35), false)
        ]
        for (idx, (pos, hasCol)) in lanternSpots.enumerated() {
            addUSDModel(
                id: "ether_lantern_\(idx)",
                name: "Lanterna de Cristal de Éter",
                path: "Models/Props/valdren_ether_lantern.usda",
                center: pos,
                materialHint: .lightStoneTrim,
                colliderSize: hasCol ? Vec2(x: 0.95, z: 0.95) : nil
            )
            lights.append(
                WorldPointLightDescriptor(
                    id: "light_ether_\(idx)",
                    kind: .etherLantern,
                    position: Vec3(x: pos.x, y: 2.95, z: pos.z),
                    intensity: 1350,
                    attenuationRadius: 11.5
                )
            )
        }

        // ------------------------------------------------------------------
        // 5. VEGETAÇÃO EM CAMADAS (ÁRVORES USD, ARBUSTOS, GRAMA E FLORES)
        // ------------------------------------------------------------------
        let trees: [(String, Vec2, Double, Double)] = [
            ("tree_nw", Vec2(x: -11.8, z: -8.0), 1.12, 0.4),
            ("tree_sw", Vec2(x: -11.6, z:  9.0), 1.05, 1.7),
            ("tree_ne", Vec2(x:   2.3, z: -6.3), 0.90, 2.5),
            ("tree_se", Vec2(x:   7.4, z:  9.6), 0.98, 0.9)
        ]
        for (id, pos, sc, rot) in trees {
            addUSDModel(
                id: id,
                name: "Carvalho de Valdren",
                path: "Models/Environment/valdren_tree.usda",
                center: pos,
                scale: Vec3(x: sc, y: sc, z: sc),
                rotationY: rot,
                materialHint: .foliageGreen,
                colliderSize: Vec2(x: 0.9, z: 0.9),
                occludesPlayer: true
            )
        }

        // Arbustos, grama e flores decorativos ao longo de muros, árvores e margens
        let foliagePatches: [(String, Vec2, WorldMaterialTag, Double)] = [
            ("bush_1", Vec2(x: -7.5, z: -9.5), .foliageGreen, 1.1),
            ("bush_2", Vec2(x: -12.6, z: 0.2), .foliageGreen, 1.0),
            ("bush_3", Vec2(x: 8.4, z: -5.4), .foliageGreen, 0.95),
            ("bush_4", Vec2(x: 8.4, z: 6.2), .foliageGreen, 1.05),
            ("flowers_1", Vec2(x: -11.4, z: 6.5), .flowerPurple, 0.85),
            ("flowers_2", Vec2(x: 3.4, z: -5.8), .flowerPurple, 0.78),
            ("flowers_3", Vec2(x: 8.2, z: -4.6), .flowerPurple, 0.80),
            ("flowers_4", Vec2(x: 6.0, z: 8.2), .flowerPurple, 0.85)
        ]
        for (id, pos, mat, sc) in foliagePatches {
            props.append(
                WorldPropDescriptor(
                    id: id,
                    name: mat == .flowerPurple ? "Canteiro de Flores Silvestres" : "Arbusto e Grama",
                    shape: .foliageCluster,
                    position: Vec3(x: pos.x, y: 0, z: pos.z),
                    size: Vec3(x: sc, y: sc, z: sc),
                    material: mat,
                    castsShadow: true,
                    occludesPlayer: false,
                    isDetailProp: true
                )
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
