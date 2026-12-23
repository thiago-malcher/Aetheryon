import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import simd

// MARK: - Deterministic Value/FBM Noise for High-Detail Seamless PBR Maps

struct TileNoise {
    static func hash(_ x: Int, _ y: Int, _ seed: Int) -> Float {
        var n = x &* 374761393 &+ y &* 668265263 &+ seed &* 1442695041
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Float(n & 0x7fffffff) / Float(0x7fffffff)
    }

    static func valueNoise(u: Float, v: Float, period: Int, seed: Int) -> Float {
        let fx = u * Float(period)
        let fy = v * Float(period)
        let x0 = Int(floor(fx))
        let y0 = Int(floor(fy))
        let tx = fx - Float(x0)
        let ty = fy - Float(y0)
        let sx = tx * tx * (3 - 2 * tx)
        let sy = ty * ty * (3 - 2 * ty)

        let ix0 = ((x0 % period) + period) % period
        let iy0 = ((y0 % period) + period) % period
        let ix1 = (ix0 + 1) % period
        let iy1 = (iy0 + 1) % period

        let n00 = hash(ix0, iy0, seed)
        let n10 = hash(ix1, iy0, seed)
        let n01 = hash(ix0, iy1, seed)
        let n11 = hash(ix1, iy1, seed)

        let nx0 = n00 + (n10 - n00) * sx
        let nx1 = n01 + (n11 - n01) * sx
        return nx0 + (nx1 - nx0) * sy
    }

    static func fbm(u: Float, v: Float, basePeriod: Int, octaves: Int, seed: Int) -> Float {
        var total: Float = 0
        var amp: Float = 0.5
        var norm: Float = 0
        var p = basePeriod
        for o in 0..<octaves {
            total += valueNoise(u: u, v: v, period: p, seed: seed + o * 31) * amp
            norm += amp
            amp *= 0.5
            p *= 2
        }
        return total / max(norm, 1e-5)
    }
}

struct RGBA {
    var r: Float
    var g: Float
    var b: Float
    var a: Float = 1.0

    func clampedByte(_ v: Float) -> UInt8 {
        UInt8(max(0, min(255, Int(round(v * 255.0)))))
    }
}

func savePNG(width: Int, height: Int, pixels: [UInt8], to url: URL) throws {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
    guard let provider = CGDataProvider(data: Data(pixels) as CFData),
          let cgImage = CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
          ) else {
        throw NSError(domain: "AssetBaker", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed creating CGImage"])
    }

    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "AssetBaker", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed creating PNG destination"])
    }
    CGImageDestinationAddImage(dest, cgImage, nil)
    if !CGImageDestinationFinalize(dest) {
        throw NSError(domain: "AssetBaker", code: 3, userInfo: [NSLocalizedDescriptionKey: "Failed finalizing PNG"])
    }
}

func saveGrayPNG(width: Int, height: Int, values: [Float], to url: URL) throws {
    var rgba = [UInt8](repeating: 255, count: width * height * 4)
    for i in 0..<(width * height) {
        let b = UInt8(max(0, min(255, Int(round(values[i] * 255.0)))))
        rgba[i * 4 + 0] = b
        rgba[i * 4 + 1] = b
        rgba[i * 4 + 2] = b
        rgba[i * 4 + 3] = 255
    }
    try savePNG(width: width, height: height, pixels: rgba, to: url)
}

func generateNormalFromHeight(width: Int, height: Int, heights: [Float], strength: Float) -> [UInt8] {
    var out = [UInt8](repeating: 255, count: width * height * 4)
    for y in 0..<height {
        let ym = (y - 1 + height) % height
        let yp = (y + 1) % height
        for x in 0..<width {
            let xm = (x - 1 + width) % width
            let xp = (x + 1) % width

            let hL = heights[y * width + xm]
            let hR = heights[y * width + xp]
            let hD = heights[ym * width + x]
            let hU = heights[yp * width + x]

            let dx = (hL - hR) * strength
            let dy = (hD - hU) * strength
            let n = normalize(SIMD3<Float>(dx, dy, 1.0))

            let idx = (y * width + x) * 4
            out[idx + 0] = UInt8(max(0, min(255, Int(round((n.x * 0.5 + 0.5) * 255)))))
            out[idx + 1] = UInt8(max(0, min(255, Int(round((n.y * 0.5 + 0.5) * 255)))))
            out[idx + 2] = UInt8(max(0, min(255, Int(round((n.z * 0.5 + 0.5) * 255)))))
            out[idx + 3] = 255
        }
    }
    return out
}

// MARK: - PBR Texture Set Generators

func bakePBRSet(
    name: String,
    size: Int,
    outDir: URL,
    normalStrength: Float,
    generator: (_ u: Float, _ v: Float) -> (albedo: RGBA, height: Float, roughness: Float, metallic: Float, ao: Float)
) throws {
    var albedoBytes = [UInt8](repeating: 255, count: size * size * 4)
    var heights = [Float](repeating: 0, count: size * size)
    var roughs = [Float](repeating: 0.7, count: size * size)
    var metals = [Float](repeating: 0.0, count: size * size)
    var aos = [Float](repeating: 1.0, count: size * size)

    for y in 0..<size {
        let v = Float(y) / Float(size)
        for x in 0..<size {
            let u = Float(x) / Float(size)
            let sample = generator(u, v)
            let idx = y * size + x
            albedoBytes[idx * 4 + 0] = sample.albedo.clampedByte(sample.albedo.r)
            albedoBytes[idx * 4 + 1] = sample.albedo.clampedByte(sample.albedo.g)
            albedoBytes[idx * 4 + 2] = sample.albedo.clampedByte(sample.albedo.b)
            albedoBytes[idx * 4 + 3] = 255
            heights[idx] = sample.height
            roughs[idx] = sample.roughness
            metals[idx] = sample.metallic
            aos[idx] = sample.ao
        }
    }

    let normals = generateNormalFromHeight(width: size, height: size, heights: heights, strength: normalStrength)
    try savePNG(width: size, height: size, pixels: albedoBytes, to: outDir.appendingPathComponent("\(name)_albedo.png"))
    try savePNG(width: size, height: size, pixels: normals, to: outDir.appendingPathComponent("\(name)_normal.png"))
    try saveGrayPNG(width: size, height: size, values: roughs, to: outDir.appendingPathComponent("\(name)_roughness.png"))
    try saveGrayPNG(width: size, height: size, values: metals, to: outDir.appendingPathComponent("\(name)_metallic.png"))
    try saveGrayPNG(width: size, height: size, values: aos, to: outDir.appendingPathComponent("\(name)_ao.png"))
}

func bakeAllTextures(into texDir: URL) throws {
    // Resoluções conforme Diretriz Fase 2B:
    // - 512x512 para objetos pequenos e tecidos simples
    // - 1024x1024 para objetos médios e superfícies naturais
    // - 2048x2048 para personagens e construções/terrenos principais
    let heroSize = 2048
    let medSize = 1024
    let smallSize = 512

    // 1. Paralelepípedos medievais de Valdren (cobblestone - 2048x2048)
    try bakePBRSet(name: "cobblestone", size: heroSize, outDir: texDir, normalStrength: 6.0) { u, v in
        let rows: Float = 8.0
        let cols: Float = 6.0
        let rowIdx = floor(v * rows)
        let offsetU = (Int(rowIdx) % 2 == 0) ? 0.0 : 0.5 / cols
        let gu = (u + offsetU).truncatingRemainder(dividingBy: 1.0) * cols
        let gv = v * rows
        let colIdx = floor(gu)
        let fu = gu - colIdx
        let fv = gv - rowIdx

        let jitter = TileNoise.fbm(u: u, v: v, basePeriod: 12, octaves: 3, seed: 11) * 0.06
        let edgeDist = min(min(fu, 1.0 - fu), min(fv, 1.0 - fv)) + jitter - 0.03
        let mortar = max(0.0, min(1.0, (edgeDist - 0.04) / 0.07))

        let stoneId = TileNoise.hash(Int(colIdx), Int(rowIdx), 77)
        let detail = TileNoise.fbm(u: u, v: v, basePeriod: 16, octaves: 4, seed: 23)
        let moss = max(0.0, (1.0 - mortar) * (TileNoise.fbm(u: u, v: v, basePeriod: 8, octaves: 2, seed: 91) - 0.45) * 1.4)

        let baseLum: Float = 0.34 + stoneId * 0.16 + (detail - 0.5) * 0.10
        let warmShift: Float = (stoneId - 0.5) * 0.05
        let r = mortar * (baseLum + warmShift) + (1 - mortar) * (0.16 - moss * 0.04)
        let g = mortar * (baseLum + 0.01) + (1 - mortar) * (0.17 + moss * 0.14)
        let b = mortar * (baseLum + 0.03 - warmShift * 0.5) + (1 - mortar) * (0.18 - moss * 0.05)

        let h = mortar * (0.65 + detail * 0.35) + (1 - mortar) * 0.15
        let rough = mortar * (0.68 + detail * 0.22) + (1 - mortar) * 0.94
        let ao = 0.42 + mortar * 0.58
        return (RGBA(r: r, g: g, b: b), h, rough, 0.03, ao)
    }

    // 2. Cantaria medieval de muralhas e torres (castle_stone - 2048x2048)
    try bakePBRSet(name: "castle_stone", size: heroSize, outDir: texDir, normalStrength: 6.5) { u, v in
        let rows: Float = 6.0
        let cols: Float = 3.0
        let rowIdx = floor(v * rows)
        let offsetU: Float = (Int(rowIdx) % 2 == 0) ? 0.0 : 0.5 / cols
        let gu = (u + offsetU).truncatingRemainder(dividingBy: 1.0) * cols
        let gv = v * rows
        let colIdx = floor(gu)
        let fu = gu - colIdx
        let fv = gv - rowIdx

        let edgeDist = min(min(fu, 1.0 - fu) * 1.8, min(fv, 1.0 - fv))
        let bevel = max(0.0, min(1.0, (edgeDist - 0.035) / 0.06))
        let blockRand = TileNoise.hash(Int(colIdx), Int(rowIdx), 303)
        let grain = TileNoise.fbm(u: u, v: v, basePeriod: 12, octaves: 4, seed: 41)
        let lichen = max(0.0, (TileNoise.fbm(u: u, v: v, basePeriod: 6, octaves: 3, seed: 120) - 0.62) * 1.8)

        let lum = 0.36 + blockRand * 0.15 + (grain - 0.5) * 0.12
        let r = bevel * (lum + 0.01 - lichen * 0.10) + (1 - bevel) * 0.17
        let g = bevel * (lum + 0.015 + lichen * 0.06) + (1 - bevel) * 0.17
        let b = bevel * (lum + 0.025 - lichen * 0.08) + (1 - bevel) * 0.19

        let h = bevel * (0.62 + grain * 0.36) + (1 - bevel) * 0.12
        let rough = 0.72 + grain * 0.20 + (1 - bevel) * 0.12
        return (RGBA(r: r, g: g, b: b), h, min(1.0, rough), 0.02, 0.45 + bevel * 0.55)
    }

    // 3. Reboco e enxaimel medieval (plaster_timber - 2048x2048)
    try bakePBRSet(name: "plaster_timber", size: heroSize, outDir: texDir, normalStrength: 5.0) { u, v in
        let beamEdge: Float = 0.085
        let isHorizontalBeam = v < beamEdge || v > (1.0 - beamEdge) || abs(v - 0.5) < 0.045
        let isVerticalBeam = u < beamEdge || u > (1.0 - beamEdge) || abs(u - 0.5) < 0.045
        let diagDist = min(abs(u - v), abs((1.0 - u) - v))
        let isBrace = (v < 0.5) && (diagDist < 0.036)
        let isWood = isHorizontalBeam || isVerticalBeam || isBrace

        let grain = TileNoise.fbm(u: u * (isHorizontalBeam ? 1 : 4), v: v * (isHorizontalBeam ? 4 : 1), basePeriod: 10, octaves: 4, seed: 55)
        let plasterNoise = TileNoise.fbm(u: u, v: v, basePeriod: 8, octaves: 4, seed: 67)

        if isWood {
            let r = 0.22 + (grain - 0.5) * 0.08
            let g = 0.14 + (grain - 0.5) * 0.06
            let b = 0.09 + (grain - 0.5) * 0.04
            return (RGBA(r: r, g: g, b: b), 0.85 + grain * 0.15, 0.78 + grain * 0.14, 0.02, 0.88)
        } else {
            // Reboco quente em marfim antigo com leve desgaste perto das vigas
            let stain = max(0.0, (0.5 - abs(v - 0.5)) * 0.12)
            let r = 0.80 + (plasterNoise - 0.5) * 0.10 - stain
            let g = 0.75 + (plasterNoise - 0.5) * 0.10 - stain
            let b = 0.65 + (plasterNoise - 0.5) * 0.09 - stain
            return (RGBA(r: r, g: g, b: b), 0.35 + plasterNoise * 0.16, 0.86 + plasterNoise * 0.10, 0.0, 0.92)
        }
    }

    // 4. Telhas de ardósia / cerâmica escura medieval (slate_roof - 1024x1024)
    try bakePBRSet(name: "slate_roof", size: medSize, outDir: texDir, normalStrength: 7.0) { u, v in
        let rows: Float = 10.0
        let cols: Float = 8.0
        let rowIdx = floor(v * rows)
        let off: Float = (Int(rowIdx) % 2 == 0) ? 0.0 : 0.5 / cols
        let gu = (u + off).truncatingRemainder(dividingBy: 1.0) * cols
        let gv = v * rows
        let colIdx = floor(gu)
        let fu = gu - colIdx
        let fv = gv - rowIdx

        let tileVar = TileNoise.hash(Int(colIdx), Int(rowIdx), 188)
        let grit = TileNoise.fbm(u: u, v: v, basePeriod: 16, octaves: 3, seed: 199)
        let seam = min(fu, 1.0 - fu) < 0.055 ? Float(0.0) : Float(1.0)
        let overlapShade = 0.58 + fv * 0.42

        let baseR = (0.20 + tileVar * 0.11 + (grit - 0.5) * 0.06) * overlapShade * (0.5 + 0.5 * seam)
        let baseG = (0.22 + tileVar * 0.09 + (grit - 0.5) * 0.05) * overlapShade * (0.5 + 0.5 * seam)
        let baseB = (0.26 + tileVar * 0.08 + (grit - 0.5) * 0.05) * overlapShade * (0.5 + 0.5 * seam)
        let h = (fv * 0.72 + grit * 0.20) * seam
        return (RGBA(r: baseR, g: baseG, b: baseB), h, 0.64 + grit * 0.22, 0.06, 0.45 + overlapShade * 0.55)
    }

    // 5. Madeira medieval escura em tábuas (dark_wood - 1024x1024)
    try bakePBRSet(name: "dark_wood", size: medSize, outDir: texDir, normalStrength: 5.0) { u, v in
        let planks: Float = 5.0
        let gv = v * planks
        let plankIdx = floor(gv)
        let fv = gv - plankIdx
        let groove = min(fv, 1.0 - fv) < 0.03 ? Float(0.25) : Float(1.0)
        let pHash = TileNoise.hash(0, Int(plankIdx), 401)
        let streaks = TileNoise.fbm(u: u, v: v * 5.0, basePeriod: 6, octaves: 4, seed: 412)
        let fine = TileNoise.fbm(u: u, v: v * 12.0, basePeriod: 12, octaves: 2, seed: 433)

        let r = (0.31 + pHash * 0.10 + (streaks - 0.5) * 0.12) * groove
        let g = (0.20 + pHash * 0.07 + (streaks - 0.5) * 0.08) * groove
        let b = (0.12 + pHash * 0.04 + (streaks - 0.5) * 0.05) * groove
        let h = (0.55 + streaks * 0.30 + fine * 0.15) * groove
        return (RGBA(r: r, g: g, b: b), h, 0.74 + fine * 0.18, 0.02, 0.55 + groove * 0.45)
    }

    // 6. Aço medieval forjado da armadura do Guardião (forged_steel - 2048x2048)
    try bakePBRSet(name: "forged_steel", size: heroSize, outDir: texDir, normalStrength: 3.4) { u, v in
        let brush = TileNoise.fbm(u: u * 4.0, v: v, basePeriod: 12, octaves: 4, seed: 501)
        let micro = TileNoise.fbm(u: u, v: v, basePeriod: 24, octaves: 3, seed: 523)
        let lum = 0.68 + (brush - 0.5) * 0.14 + (micro - 0.5) * 0.08
        return (
            RGBA(r: lum * 0.96, g: lum * 0.99, b: lum * 1.04),
            0.5 + brush * 0.25 + micro * 0.15,
            0.24 + micro * 0.22,
            0.88,
            0.88 + brush * 0.12
        )
    }

    // 7. Estandarte oficial de Valdren em tecido Éter com bordado dourado (banner_ether - 1024x1024)
    try bakePBRSet(name: "banner_ether", size: medSize, outDir: texDir, normalStrength: 3.4) { u, v in
        let weave = sin(u * 220) * sin(v * 220) * 0.04
        let folds = sin(u * Float.pi * 6.0) * 0.06
        let cx = u - 0.5
        let cy = v - 0.44
        let dist = sqrt(cx * cx + cy * cy)
        let angle = atan2(cy, cx)
        let starRadius = 0.09 + 0.16 * pow(abs(cos(angle * 4.0)), 3.0)
        let isStar = dist < starRadius
        let isBorder = u < 0.09 || u > 0.91 || v < 0.06 || v > 0.94
        let isGold = isStar || (isBorder && (u > 0.04 && u < 0.96 && v > 0.03 && v < 0.97))

        if isGold {
            return (
                RGBA(r: 0.84 + folds, g: 0.69 + folds, b: 0.30 + folds * 0.5),
                0.78 + weave,
                0.34,
                0.78,
                0.95
            )
        } else {
            return (
                RGBA(r: 0.03 + weave * 0.3 + folds * 0.2, g: 0.44 + weave + folds * 0.4, b: 0.47 + weave + folds * 0.4),
                0.45 + weave + folds * 0.6,
                0.78,
                0.04,
                0.86 + folds
            )
        }
    }

    // 8. Toldo de mercado marfim/listrado (awning_ivory) e bordô (awning_burgundy)
    for (name, baseRGB, stripeRGB) in [
        ("awning_ivory", SIMD3<Float>(0.85, 0.80, 0.68), SIMD3<Float>(0.73, 0.66, 0.53)),
        ("awning_burgundy", SIMD3<Float>(0.54, 0.15, 0.15), SIMD3<Float>(0.42, 0.11, 0.12))
    ] {
        try bakePBRSet(name: name, size: smallSize, outDir: texDir, normalStrength: 3.0) { u, v in
            let stripe = Int(floor(u * 10.0)) % 2 == 0
            let weave = TileNoise.fbm(u: u, v: v, basePeriod: 28, octaves: 3, seed: 610)
            let sag = sin(u * Float.pi * 5.0) * 0.04
            let c = (stripe ? baseRGB : stripeRGB) + SIMD3<Float>(repeating: (weave - 0.5) * 0.08 + sag)
            return (RGBA(r: c.x, g: c.y, b: c.z), 0.5 + sag * 2.0 + weave * 0.15, 0.88, 0.0, 0.88 + sag)
        }
    }

    // 9. Folhagem densa medieval (foliage_leaf - 1024x1024)
    try bakePBRSet(name: "foliage_leaf", size: medSize, outDir: texDir, normalStrength: 5.5) { u, v in
        let n1 = TileNoise.fbm(u: u, v: v, basePeriod: 12, octaves: 4, seed: 707)
        let n2 = TileNoise.fbm(u: u, v: v, basePeriod: 24, octaves: 3, seed: 733)
        let r = 0.14 + n1 * 0.16 + n2 * 0.06
        let g = 0.30 + n1 * 0.24 + n2 * 0.08
        let b = 0.11 + n1 * 0.10
        return (RGBA(r: r, g: g, b: b), n1 * 0.65 + n2 * 0.35, 0.78 + n2 * 0.16, 0.0, 0.55 + n1 * 0.45)
    }

    // 10. Água de Éter com ondas suaves (river_water - 1024x1024)
    try bakePBRSet(name: "river_water", size: medSize, outDir: texDir, normalStrength: 4.5) { u, v in
        let w1 = sin((u * 6.0 + v * 2.0) * Float.pi * 2.0) * 0.5 + 0.5
        let w2 = TileNoise.fbm(u: u * 2.0, v: v, basePeriod: 10, octaves: 4, seed: 808)
        let foam = pow(max(0.0, w2 - 0.58) * 2.2, 2.0)
        let r = 0.04 + foam * 0.45
        let g = 0.38 + w1 * 0.10 + foam * 0.45
        let b = 0.44 + w1 * 0.12 + foam * 0.42
        return (RGBA(r: r, g: g, b: b), w1 * 0.4 + w2 * 0.6, 0.08 + foam * 0.35, 0.12, 1.0)
    }

    // 11. Rosa-dos-Ventos monumental do Pátio de Valdren (compass_rose 1024x1024)
    try bakePBRSet(name: "compass_rose", size: medSize, outDir: texDir, normalStrength: 5.5) { u, v in
        let dx = (u - 0.5) * 2.0
        let dy = (v - 0.5) * 2.0
        let rDist = sqrt(dx * dx + dy * dy)
        let angle = atan2(dy, dx)
        let grain = TileNoise.fbm(u: u, v: v, basePeriod: 16, octaves: 4, seed: 912)

        let outerRing = rDist > 0.80 && rDist < 0.92
        let innerRing = rDist > 0.56 && rDist < 0.63
        let primaryStar = rDist < (0.20 + 0.68 * pow(abs(cos(angle * 2.0)), 6.0))
        let secondaryStar = rDist < (0.16 + 0.50 * pow(abs(cos((angle + Float.pi / 4.0) * 2.0)), 6.0))
        let etherCore = rDist < 0.16

        if etherCore {
            let glow = 1.0 - (rDist / 0.16) * 0.35
            return (RGBA(r: 0.06 * glow, g: 0.78 * glow, b: 0.84 * glow), 0.92, 0.18, 0.25, 1.0)
        } else if primaryStar || secondaryStar || outerRing || innerRing {
            let gold = 0.78 + (grain - 0.5) * 0.14
            return (RGBA(r: gold, g: gold * 0.82, b: gold * 0.38), 0.82 + grain * 0.12, 0.28 + grain * 0.15, 0.82, 0.96)
        } else {
            // Pedra escura gravada no medalhão
            let lum = (rDist < 0.94 ? 0.24 : 0.35) + (grain - 0.5) * 0.10
            return (RGBA(r: lum, g: lum + 0.01, b: lum + 0.025), 0.35 + grain * 0.2, 0.80, 0.04, 0.72)
        }
    }

    // 12. Rocha natural com musgo para margens, penhascos e estátuas (mossy_rock - 1024x1024)
    try bakePBRSet(name: "mossy_rock", size: medSize, outDir: texDir, normalStrength: 7.0) { u, v in
        let n1 = TileNoise.fbm(u: u, v: v, basePeriod: 8, octaves: 5, seed: 940)
        let n2 = TileNoise.fbm(u: u, v: v, basePeriod: 20, octaves: 3, seed: 955)
        let moss = max(0.0, (TileNoise.fbm(u: u, v: v, basePeriod: 6, octaves: 3, seed: 977) - 0.52) * 2.1)
        let rockLum = 0.24 + n1 * 0.22 + (n2 - 0.5) * 0.10
        let r = rockLum * (1 - moss * 0.6) + moss * 0.14
        let g = rockLum * (1 - moss * 0.4) + moss * 0.29
        let b = rockLum * (1 - moss * 0.65) + moss * 0.11
        return (RGBA(r: r, g: g, b: b), n1 * 0.7 + n2 * 0.3, 0.82 + n2 * 0.14, 0.02, 0.5 + n1 * 0.5)
    }

    // 13. Casca de carvalho orgânica (bark_oak - 512x512)
    try bakePBRSet(name: "bark_oak", size: smallSize, outDir: texDir, normalStrength: 6.5) { u, v in
        let ridge = TileNoise.fbm(u: u * 4.0, v: v, basePeriod: 8, octaves: 4, seed: 981)
        let fine = TileNoise.fbm(u: u * 2.0, v: v * 2.0, basePeriod: 16, octaves: 3, seed: 992)
        let r = 0.20 + ridge * 0.14 + (fine - 0.5) * 0.05
        let g = 0.14 + ridge * 0.10 + (fine - 0.5) * 0.04
        let b = 0.09 + ridge * 0.06
        return (RGBA(r: r, g: g, b: b), ridge * 0.75 + fine * 0.25, 0.88, 0.0, 0.45 + ridge * 0.55)
    }

    // 14. Couro curtido medieval para botas, cintos e luvas (leather_brown - 512x512)
    try bakePBRSet(name: "leather_brown", size: smallSize, outDir: texDir, normalStrength: 3.5) { u, v in
        let grain = TileNoise.fbm(u: u, v: v, basePeriod: 20, octaves: 4, seed: 1011)
        let wear = TileNoise.fbm(u: u, v: v, basePeriod: 6, octaves: 2, seed: 1024)
        let r = 0.24 + wear * 0.10 + (grain - 0.5) * 0.06
        let g = 0.15 + wear * 0.07 + (grain - 0.5) * 0.04
        let b = 0.10 + wear * 0.04 + (grain - 0.5) * 0.03
        return (RGBA(r: r, g: g, b: b), 0.4 + grain * 0.35 + wear * 0.2, 0.68 + grain * 0.18, 0.04, 0.85)
    }

    // 15. Folhagem de pinheiro alpino (pine_needle - 512x512)
    try bakePBRSet(name: "pine_needle", size: smallSize, outDir: texDir, normalStrength: 5.5) { u, v in
        let n1 = TileNoise.fbm(u: u * 2.0, v: v * 2.0, basePeriod: 14, octaves: 4, seed: 1041)
        let r = 0.09 + n1 * 0.10
        let g = 0.23 + n1 * 0.18
        let b = 0.12 + n1 * 0.08
        return (RGBA(r: r, g: g, b: b), n1, 0.82, 0.0, 0.5 + n1 * 0.5)
    }
}

// MARK: - Lightweight Multi-Part USDA 3D Mesh Builder (Original Sculpted Geometry)

struct MeshPart {
    var name: String
    var material: String
    var vertices: [SIMD3<Float>] = []
    var uvs: [SIMD2<Float>] = []
    var faceCounts: [Int] = []
    var faceIndices: [Int] = []

    mutating func addQuad(_ p0: SIMD3<Float>, _ p1: SIMD3<Float>, _ p2: SIMD3<Float>, _ p3: SIMD3<Float>, uvScale: SIMD2<Float> = [1, 1]) {
        let base = vertices.count
        vertices.append(contentsOf: [p0, p1, p2, p3])
        uvs.append(contentsOf: [
            SIMD2(0, 0),
            SIMD2(uvScale.x, 0),
            SIMD2(uvScale.x, uvScale.y),
            SIMD2(0, uvScale.y)
        ])
        faceCounts.append(4)
        faceIndices.append(contentsOf: [base, base + 1, base + 2, base + 3])
    }

    mutating func addTriangle(_ p0: SIMD3<Float>, _ p1: SIMD3<Float>, _ p2: SIMD3<Float>) {
        let base = vertices.count
        vertices.append(contentsOf: [p0, p1, p2])
        uvs.append(contentsOf: [SIMD2(0, 0), SIMD2(1, 0), SIMD2(0.5, 1)])
        faceCounts.append(3)
        faceIndices.append(contentsOf: [base, base + 1, base + 2])
    }

    mutating func addBox(center: SIMD3<Float>, size: SIMD3<Float>, uvTile: Float = 0.5) {
        let hx = size.x * 0.5, hy = size.y * 0.5, hz = size.z * 0.5
        let c = center
        let v000 = c + [-hx, -hy, -hz], v100 = c + [hx, -hy, -hz]
        let v110 = c + [hx,  hy, -hz], v010 = c + [-hx,  hy, -hz]
        let v001 = c + [-hx, -hy,  hz], v101 = c + [hx, -hy,  hz]
        let v111 = c + [hx,  hy,  hz], v011 = c + [-hx,  hy,  hz]

        addQuad(v001, v101, v111, v011, uvScale: [size.x * uvTile, size.y * uvTile]) // +Z
        addQuad(v100, v000, v010, v110, uvScale: [size.x * uvTile, size.y * uvTile]) // -Z
        addQuad(v101, v100, v110, v111, uvScale: [size.z * uvTile, size.y * uvTile]) // +X
        addQuad(v000, v001, v011, v010, uvScale: [size.z * uvTile, size.y * uvTile]) // -X
        addQuad(v011, v111, v110, v010, uvScale: [size.x * uvTile, size.z * uvTile]) // +Y
        addQuad(v000, v100, v101, v001, uvScale: [size.x * uvTile, size.z * uvTile]) // -Y
    }

    /// Adiciona prisma cônico/cilíndrico com perfil variável (para barris, colunas, troncos, copas, taças de braseiro).
    mutating func addLathe(rings: [(y: Float, radius: Float)], segments: Int = 12, centerXZ: SIMD2<Float> = .zero, uvTileV: Float = 1.0) {
        guard rings.count >= 2 else { return }
        for rIdx in 0..<(rings.count - 1) {
            let r0 = rings[rIdx]
            let r1 = rings[rIdx + 1]
            for s in 0..<segments {
                let a0 = Float(s) / Float(segments) * Float.pi * 2.0
                let a1 = Float(s + 1) / Float(segments) * Float.pi * 2.0
                let p0 = SIMD3<Float>(centerXZ.x + cos(a0) * r0.radius, r0.y, centerXZ.y + sin(a0) * r0.radius)
                let p1 = SIMD3<Float>(centerXZ.x + cos(a1) * r0.radius, r0.y, centerXZ.y + sin(a1) * r0.radius)
                let p2 = SIMD3<Float>(centerXZ.x + cos(a1) * r1.radius, r1.y, centerXZ.y + sin(a1) * r1.radius)
                let p3 = SIMD3<Float>(centerXZ.x + cos(a0) * r1.radius, r1.y, centerXZ.y + sin(a0) * r1.radius)
                addQuad(p0, p1, p2, p3, uvScale: [1.0 / Float(segments), uvTileV / Float(rings.count - 1)])
            }
        }
        // Tampas superior e inferior quando raio > 0
        if let first = rings.first, first.radius > 0.001 {
            let c = SIMD3<Float>(centerXZ.x, first.y, centerXZ.y)
            for s in 0..<segments {
                let a0 = Float(s) / Float(segments) * Float.pi * 2.0
                let a1 = Float(s + 1) / Float(segments) * Float.pi * 2.0
                addTriangle(c, SIMD3(centerXZ.x + cos(a1) * first.radius, first.y, centerXZ.y + sin(a1) * first.radius), SIMD3(centerXZ.x + cos(a0) * first.radius, first.y, centerXZ.y + sin(a0) * first.radius))
            }
        }
        if let last = rings.last, last.radius > 0.001 {
            let c = SIMD3<Float>(centerXZ.x, last.y, centerXZ.y)
            for s in 0..<segments {
                let a0 = Float(s) / Float(segments) * Float.pi * 2.0
                let a1 = Float(s + 1) / Float(segments) * Float.pi * 2.0
                addTriangle(c, SIMD3(centerXZ.x + cos(a0) * last.radius, last.y, centerXZ.y + sin(a0) * last.radius), SIMD3(centerXZ.x + cos(a1) * last.radius, last.y, centerXZ.y + sin(a1) * last.radius))
            }
        }
    }

    /// Telhado medieval de duas águas com beiral sobressalente.
    mutating func addGableRoof(center: SIMD3<Float>, width: Float, height: Float, depth: Float) {
        let hw = width * 0.5, hh = height * 0.5, hd = depth * 0.5
        let p0 = center + [-hw, -hh,  hd]
        let p1 = center + [ hw, -hh,  hd]
        let p2 = center + [ hw, -hh, -hd]
        let p3 = center + [-hw, -hh, -hd]
        let r0 = center + [-hw,  hh,   0]
        let r1 = center + [ hw,  hh,   0]

        addQuad(p0, p1, r1, r0, uvScale: [width * 0.5, depth * 0.4])
        addQuad(p2, p3, r0, r1, uvScale: [width * 0.5, depth * 0.4])
        addTriangle(p3, p0, r0)
        addTriangle(p1, p2, r1)
        addQuad(p3, p2, p1, p0, uvScale: [1, 1])
    }
}

struct USDMaterialDef {
    let name: String
    let diffuse: SIMD3<Float>
    let roughness: Float
    let metallic: Float
    let emissive: SIMD3<Float>?
}

func writeUSDA(assetName: String, parts: [MeshPart], materials: [USDMaterialDef], to url: URL) throws {
    var s = """
    #usda 1.0
    (
        defaultPrim = "\(assetName)"
        metersPerUnit = 1
        upAxis = "Y"
    )

    def Xform "\(assetName)"
    {

    """

    for part in parts {
        let pts = part.vertices.map { String(format: "(%.4f, %.4f, %.4f)", $0.x, $0.y, $0.z) }.joined(separator: ", ")
        let uvs = part.uvs.map { String(format: "(%.4f, %.4f)", $0.x, $0.y) }.joined(separator: ", ")
        let counts = part.faceCounts.map(String.init).joined(separator: ", ")
        let indices = part.faceIndices.map(String.init).joined(separator: ", ")

        s += """
            def Mesh "\(part.name)"
            {
                uniform token subdivisionScheme = "none"
                bool doubleSided = 1
                int[] faceVertexCounts = [\(counts)]
                int[] faceVertexIndices = [\(indices)]
                point3f[] points = [\(pts)]
                texCoord2f[] primvars:st = [\(uvs)] (
                    interpolation = "vertex"
                )
                rel material:binding = </\(assetName)/Materials/\(part.material)>
            }

        """
    }

    s += "    def Scope \"Materials\"\n    {\n"
    for mat in materials {
        let emLine = mat.emissive.map { String(format: "\n                    color3f inputs:emissiveColor = (%.3f, %.3f, %.3f)", $0.x, $0.y, $0.z) } ?? ""
        s += """
                def Material "\(mat.name)"
                {
                    token outputs:surface.connect = </\(assetName)/Materials/\(mat.name)/PBRShader.outputs:surface>
                    def Shader "PBRShader"
                    {
                        uniform token info:id = "UsdPreviewSurface"
                        color3f inputs:diffuseColor = (\(String(format: "%.3f, %.3f, %.3f", mat.diffuse.x, mat.diffuse.y, mat.diffuse.z)))
                        float inputs:roughness = \(String(format: "%.2f", mat.roughness))
                        float inputs:metallic = \(String(format: "%.2f", mat.metallic))\(emLine)
                        token outputs:surface
                    }
                }

        """
    }
    s += "    }\n}\n"

    try s.write(to: url, atomically: true, encoding: .utf8)
}

func bakeAllUSDModels(rootAssets: URL) throws {
    let models = rootAssets.appendingPathComponent("Models")

    // 1. Casa medieval em enxaimel detalhada (edificação modular)
    do {
        var stoneBase = MeshPart(name: "StoneFoundation", material: "CastleStone")
        stoneBase.addBox(center: [0, 0.45, 0], size: [5.2, 0.9, 4.6], uvTile: 0.4)
        stoneBase.addBox(center: [1.6, 4.2, -1.2], size: [0.85, 3.6, 0.85], uvTile: 0.6) // Chaminé de pedra

        var walls = MeshPart(name: "PlasterWalls", material: "PlasterTimber")
        walls.addBox(center: [0, 2.2, 0], size: [5.05, 2.6, 4.45], uvTile: 0.35)

        var timber = MeshPart(name: "TimberFraming", material: "DarkWood")
        // Pilares de canto + vigas horizontais + molduras de porta e janelas
        for sx in [-2.52, 0.0, 2.52] as [Float] {
            for sz in [-2.22, 2.22] as [Float] {
                timber.addBox(center: [sx, 2.2, sz], size: [0.22, 2.75, 0.22])
            }
        }
        timber.addBox(center: [0, 0.95, 2.25], size: [5.25, 0.22, 0.18])
        timber.addBox(center: [0, 3.45, 2.25], size: [5.35, 0.24, 0.22])
        timber.addBox(center: [-1.1, 1.05, 2.26], size: [1.15, 2.1, 0.16]) // Porta medieval
        timber.addBox(center: [1.1, 2.25, 2.27], size: [1.35, 1.15, 0.14]) // Moldura janela frontal

        var windows = MeshPart(name: "WarmWindows", material: "WindowGlow")
        windows.addBox(center: [1.1, 2.25, 2.31], size: [1.05, 0.88, 0.06])
        windows.addBox(center: [2.56, 2.25, 0.0], size: [0.06, 0.95, 1.15])

        var roof = MeshPart(name: "TiledRoof", material: "SlateRoof")
        roof.addGableRoof(center: [0, 4.65, 0], width: 5.95, height: 2.35, depth: 5.35)
        roof.addBox(center: [0, 5.82, 0], size: [6.05, 0.18, 0.22]) // Cumeeira

        try writeUSDA(
            assetName: "ValdrenTimberHouse",
            parts: [stoneBase, walls, timber, windows, roof],
            materials: [
                USDMaterialDef(name: "CastleStone", diffuse: [0.42, 0.43, 0.46], roughness: 0.84, metallic: 0.02, emissive: nil),
                USDMaterialDef(name: "PlasterTimber", diffuse: [0.80, 0.75, 0.66], roughness: 0.86, metallic: 0.0, emissive: nil),
                USDMaterialDef(name: "DarkWood", diffuse: [0.24, 0.16, 0.10], roughness: 0.80, metallic: 0.02, emissive: nil),
                USDMaterialDef(name: "SlateRoof", diffuse: [0.22, 0.24, 0.28], roughness: 0.68, metallic: 0.05, emissive: nil),
                USDMaterialDef(name: "WindowGlow", diffuse: [1.0, 0.78, 0.42], roughness: 0.20, metallic: 0.0, emissive: [0.95, 0.65, 0.22])
            ],
            to: models.appendingPathComponent("Buildings/valdren_timber_house.usda")
        )
    }

    // 2. Portão monumental de Valdren com torres, ameias e grade de ferro
    do {
        var masonry = MeshPart(name: "GateMasonry", material: "CastleStone")
        // Torres esquerda e direita
        masonry.addBox(center: [-3.7, 3.8, 0], size: [3.3, 7.6, 3.0], uvTile: 0.35)
        masonry.addBox(center: [ 3.7, 3.8, 0], size: [3.3, 7.6, 3.0], uvTile: 0.35)
        // Pórtico superior conectando as torres
        masonry.addBox(center: [0, 5.8, 0], size: [4.4, 2.8, 2.7], uvTile: 0.35)
        // Ameias / merlões no topo
        for bx in stride(from: -5.0 as Float, through: 5.0, by: 1.25) {
            masonry.addBox(center: [bx, 7.95, 1.25], size: [0.75, 0.85, 0.55])
            masonry.addBox(center: [bx, 7.95, -1.25], size: [0.75, 0.85, 0.55])
        }
        // Adorno em arco (degraus de pedra formando arco gótico/medieval)
        masonry.addBox(center: [-1.85, 4.15, 0], size: [0.6, 0.8, 2.8])
        masonry.addBox(center: [ 1.85, 4.15, 0], size: [0.6, 0.8, 2.8])
        masonry.addBox(center: [-1.45, 4.55, 0], size: [0.6, 0.5, 2.8])
        masonry.addBox(center: [ 1.45, 4.55, 0], size: [0.6, 0.5, 2.8])

        var iron = MeshPart(name: "PortcullisIron", material: "ForgedIron")
        for px in stride(from: -1.75 as Float, through: 1.75, by: 0.5) {
            iron.addBox(center: [px, 2.3, -0.3], size: [0.11, 4.6, 0.11])
        }
        for py in [0.8, 1.8, 2.8, 3.8] as [Float] {
            iron.addBox(center: [0, py, -0.3], size: [4.0, 0.12, 0.14])
        }

        try writeUSDA(
            assetName: "ValdrenGatehouse",
            parts: [masonry, iron],
            materials: [
                USDMaterialDef(name: "CastleStone", diffuse: [0.40, 0.42, 0.45], roughness: 0.82, metallic: 0.03, emissive: nil),
                USDMaterialDef(name: "ForgedIron", diffuse: [0.15, 0.17, 0.20], roughness: 0.42, metallic: 0.80, emissive: nil)
            ],
            to: models.appendingPathComponent("Environment/valdren_gatehouse.usda")
        )
    }

    // 3. Barril cooperado com aros de ferro (prop)
    do {
        var wood = MeshPart(name: "BarrelStaves", material: "DarkWood")
        wood.addLathe(rings: [
            (0.0, 0.28), (0.18, 0.34), (0.45, 0.37), (0.72, 0.34), (0.90, 0.28)
        ], segments: 14)

        var iron = MeshPart(name: "BarrelHoops", material: "ForgedIron")
        for hy in [0.16, 0.74] as [Float] {
            iron.addLathe(rings: [(hy - 0.03, 0.355), (hy + 0.03, 0.355)], segments: 14)
        }

        try writeUSDA(
            assetName: "ValdrenBarrel",
            parts: [wood, iron],
            materials: [
                USDMaterialDef(name: "DarkWood", diffuse: [0.34, 0.22, 0.13], roughness: 0.78, metallic: 0.02, emissive: nil),
                USDMaterialDef(name: "ForgedIron", diffuse: [0.18, 0.20, 0.23], roughness: 0.40, metallic: 0.82, emissive: nil)
            ],
            to: models.appendingPathComponent("Props/valdren_barrel.usda")
        )
    }

    // 4. Carroça medieval de madeira com rodas raiadas (prop)
    do {
        var wood = MeshPart(name: "CartBody", material: "DarkWood")
        wood.addBox(center: [0, 0.65, 0], size: [1.9, 0.14, 1.15]) // Assoalho
        wood.addBox(center: [0, 1.0,  0.55], size: [1.9, 0.62, 0.08]) // Lateral +Z
        wood.addBox(center: [0, 1.0, -0.55], size: [1.9, 0.62, 0.08]) // Lateral -Z
        wood.addBox(center: [-0.92, 1.0, 0], size: [0.08, 0.62, 1.15]) // Traseira
        // Varais de tração
        wood.addBox(center: [1.45, 0.58,  0.34], size: [1.2, 0.09, 0.09])
        wood.addBox(center: [1.45, 0.58, -0.34], size: [1.2, 0.09, 0.09])

        var wheels = MeshPart(name: "CartWheels", material: "ForgedIron")
        for wz in [-0.66, 0.66] as [Float] {
            // Aros octogonais de roda
            for i in 0..<8 {
                let a = Float(i) * Float.pi / 4.0
                let cx = cos(a) * 0.44
                let cy = 0.48 + sin(a) * 0.44
                wheels.addBox(center: [cx, cy, wz], size: [0.16, 0.16, 0.10])
            }
            wheels.addBox(center: [0, 0.48, wz], size: [0.16, 0.16, 0.16])
        }

        try writeUSDA(
            assetName: "ValdrenCart",
            parts: [wood, wheels],
            materials: [
                USDMaterialDef(name: "DarkWood", diffuse: [0.36, 0.24, 0.14], roughness: 0.80, metallic: 0.02, emissive: nil),
                USDMaterialDef(name: "ForgedIron", diffuse: [0.22, 0.19, 0.17], roughness: 0.52, metallic: 0.60, emissive: nil)
            ],
            to: models.appendingPathComponent("Props/valdren_cart.usda")
        )
    }

    // 5. Banco medieval de praça (prop)
    do {
        var wood = MeshPart(name: "BenchPlanks", material: "DarkWood")
        wood.addBox(center: [0, 0.48, 0], size: [1.75, 0.09, 0.48])
        wood.addBox(center: [0, 0.84, -0.20], size: [1.75, 0.24, 0.07])

        var iron = MeshPart(name: "BenchLegs", material: "ForgedIron")
        for lx in [-0.68, 0.68] as [Float] {
            iron.addBox(center: [lx, 0.24, 0], size: [0.10, 0.48, 0.44])
            iron.addBox(center: [lx, 0.68, -0.20], size: [0.08, 0.46, 0.08])
        }

        try writeUSDA(
            assetName: "ValdrenBench",
            parts: [wood, iron],
            materials: [
                USDMaterialDef(name: "DarkWood", diffuse: [0.32, 0.21, 0.12], roughness: 0.78, metallic: 0.02, emissive: nil),
                USDMaterialDef(name: "ForgedIron", diffuse: [0.16, 0.18, 0.21], roughness: 0.45, metallic: 0.80, emissive: nil)
            ],
            to: models.appendingPathComponent("Props/valdren_bench.usda")
        )
    }

    // 6. Braseiro medieval forjado com brasas (prop)
    do {
        var iron = MeshPart(name: "BrazierBowl", material: "ForgedIron")
        iron.addLathe(rings: [
            (0.0, 0.42), (0.14, 0.34), (0.85, 0.22), (1.05, 0.52), (1.32, 0.58), (1.28, 0.48)
        ], segments: 12)

        var embers = MeshPart(name: "BrazierEmbers", material: "BrazierFire")
        embers.addLathe(rings: [
            (1.16, 0.44), (1.38, 0.36), (1.62, 0.16), (1.76, 0.02)
        ], segments: 10)

        try writeUSDA(
            assetName: "ValdrenBrazier",
            parts: [iron, embers],
            materials: [
                USDMaterialDef(name: "ForgedIron", diffuse: [0.15, 0.17, 0.20], roughness: 0.42, metallic: 0.84, emissive: nil),
                USDMaterialDef(name: "BrazierFire", diffuse: [1.0, 0.55, 0.14], roughness: 0.20, metallic: 0.0, emissive: [1.0, 0.48, 0.08])
            ],
            to: models.appendingPathComponent("Props/valdren_brazier.usda")
        )
    }

    // 7. Lanterna de Cristal de Éter em pedestal de pedra (prop)
    do {
        var stone = MeshPart(name: "LanternPedestal", material: "CastleStone")
        stone.addBox(center: [0, 0.18, 0], size: [0.96, 0.36, 0.96])
        stone.addBox(center: [0, 1.15, 0], size: [0.62, 1.65, 0.62])
        stone.addBox(center: [0, 2.08, 0], size: [0.84, 0.24, 0.84])

        var iron = MeshPart(name: "LanternCage", material: "ForgedIron")
        for sx in [-0.24, 0.24] as [Float] {
            for sz in [-0.24, 0.24] as [Float] {
                iron.addBox(center: [sx, 2.65, sz], size: [0.05, 0.92, 0.05])
            }
        }
        iron.addLathe(rings: [(3.10, 0.38), (3.38, 0.12), (3.50, 0.01)], segments: 8)

        var crystal = MeshPart(name: "EtherCrystal", material: "EtherCrystal")
        crystal.addLathe(rings: [
            (2.26, 0.02), (2.64, 0.21), (3.02, 0.02)
        ], segments: 6)

        try writeUSDA(
            assetName: "ValdrenEtherLantern",
            parts: [stone, iron, crystal],
            materials: [
                USDMaterialDef(name: "CastleStone", diffuse: [0.52, 0.54, 0.55], roughness: 0.76, metallic: 0.02, emissive: nil),
                USDMaterialDef(name: "ForgedIron", diffuse: [0.16, 0.18, 0.21], roughness: 0.40, metallic: 0.82, emissive: nil),
                USDMaterialDef(name: "EtherCrystal", diffuse: [0.08, 0.82, 0.88], roughness: 0.14, metallic: 0.10, emissive: [0.08, 0.88, 0.94])
            ],
            to: models.appendingPathComponent("Props/valdren_ether_lantern.usda")
        )
    }

    // 8. Árvore medieval com tronco afunilado, galhos e copa em múltiplos clusters (environment)
    do {
        var trunk = MeshPart(name: "TreeTrunk", material: "DarkWood")
        trunk.addLathe(rings: [
            (0.0, 0.44), (0.35, 0.32), (1.4, 0.24), (2.6, 0.18), (3.3, 0.11)
        ], segments: 10)
        // Galhos laterais
        trunk.addBox(center: [ 0.55, 2.45,  0.25], size: [1.1, 0.16, 0.16])
        trunk.addBox(center: [-0.52, 2.65, -0.22], size: [1.0, 0.15, 0.15])

        var foliage = MeshPart(name: "TreeCanopy", material: "FoliageLeaf")
        let clusters: [(SIMD2<Float>, Float, Float)] = [
            ([0.0, 0.0], 3.1, 1.45),
            ([0.95, 0.45], 2.75, 1.05),
            ([-0.90, -0.40], 2.95, 1.12),
            ([0.35, -0.88], 2.85, 0.98),
            ([-0.45, 0.82], 2.70, 0.96),
            ([0.05, 0.10], 4.10, 1.05)
        ]
        for (xz, baseY, rad) in clusters {
            foliage.addLathe(rings: [
                (baseY - rad * 0.55, rad * 0.45),
                (baseY - rad * 0.15, rad),
                (baseY + rad * 0.35, rad * 0.82),
                (baseY + rad * 0.72, rad * 0.25)
            ], segments: 9, centerXZ: xz)
        }

        try writeUSDA(
            assetName: "ValdrenTree",
            parts: [trunk, foliage],
            materials: [
                USDMaterialDef(name: "DarkWood", diffuse: [0.25, 0.17, 0.11], roughness: 0.86, metallic: 0.0, emissive: nil),
                USDMaterialDef(name: "FoliageLeaf", diffuse: [0.20, 0.39, 0.18], roughness: 0.84, metallic: 0.0, emissive: nil)
            ],
            to: models.appendingPathComponent("Environment/valdren_tree.usda")
        )
    }

    // 9. Espada longa de aço do Guardião (weapon — separável)
    do {
        var blade = MeshPart(name: "SwordBlade", material: "ForgedSteel")
        // Lâmina afunilada com ponta chanfrada ao longo de +Z
        let b0 = SIMD3<Float>(-0.042, 0.0, 0.06), b1 = SIMD3<Float>(0.042, 0.0, 0.06)
        let b2 = SIMD3<Float>( 0.0,  0.022, 0.06), b3 = SIMD3<Float>(0.0, -0.022, 0.06)
        let m0 = SIMD3<Float>(-0.032, 0.0, 0.84), m1 = SIMD3<Float>(0.032, 0.0, 0.84)
        let m2 = SIMD3<Float>( 0.0,  0.016, 0.84), m3 = SIMD3<Float>(0.0, -0.016, 0.84)
        let tip = SIMD3<Float>(0.0, 0.0, 1.04)
        blade.addQuad(b0, m0, m2, b2)
        blade.addQuad(b2, m2, m1, b1)
        blade.addQuad(b1, m1, m3, b3)
        blade.addQuad(b3, m3, m0, b0)
        blade.addTriangle(m0, tip, m2)
        blade.addTriangle(m2, tip, m1)
        blade.addTriangle(m1, tip, m3)
        blade.addTriangle(m3, tip, m0)

        var hilt = MeshPart(name: "SwordHilt", material: "GoldTrim")
        hilt.addBox(center: [0, 0, 0.04], size: [0.28, 0.042, 0.045]) // Guarda cruzada
        hilt.addBox(center: [0, 0, -0.22], size: [0.065, 0.065, 0.065]) // Pomo

        var grip = MeshPart(name: "SwordGrip", material: "DarkLeather")
        grip.addBox(center: [0, 0, -0.09], size: [0.038, 0.044, 0.22])

        try writeUSDA(
            assetName: "GuardianSword",
            parts: [blade, hilt, grip],
            materials: [
                USDMaterialDef(name: "ForgedSteel", diffuse: [0.78, 0.81, 0.85], roughness: 0.22, metallic: 0.92, emissive: nil),
                USDMaterialDef(name: "GoldTrim", diffuse: [0.80, 0.65, 0.30], roughness: 0.32, metallic: 0.85, emissive: nil),
                USDMaterialDef(name: "DarkLeather", diffuse: [0.16, 0.12, 0.10], roughness: 0.82, metallic: 0.04, emissive: nil)
            ],
            to: models.appendingPathComponent("Weapons/guardian_sword.usda")
        )
    }

    // 10. Escudo medieval de Valdren (weapon — separável)
    do {
        var rim = MeshPart(name: "ShieldRim", material: "ForgedSteel")
        rim.addBox(center: [0, 0.16, 0], size: [0.56, 0.44, 0.06])
        rim.addBox(center: [0, -0.18, 0], size: [0.44, 0.28, 0.06])
        rim.addBox(center: [0, -0.38, 0], size: [0.26, 0.18, 0.06])

        var face = MeshPart(name: "ShieldFace", material: "EtherFace")
        face.addBox(center: [0, 0.16, 0.02], size: [0.46, 0.36, 0.04])
        face.addBox(center: [0, -0.16, 0.02], size: [0.34, 0.24, 0.04])

        var boss = MeshPart(name: "ShieldEmblem", material: "GoldTrim")
        boss.addBox(center: [0, 0.08, 0.048], size: [0.14, 0.14, 0.04])
        boss.addBox(center: [0, 0.08, 0.045], size: [0.34, 0.05, 0.03])
        boss.addBox(center: [0, 0.08, 0.045], size: [0.05, 0.38, 0.03])

        try writeUSDA(
            assetName: "GuardianShield",
            parts: [rim, face, boss],
            materials: [
                USDMaterialDef(name: "ForgedSteel", diffuse: [0.72, 0.76, 0.80], roughness: 0.28, metallic: 0.88, emissive: nil),
                USDMaterialDef(name: "EtherFace", diffuse: [0.03, 0.44, 0.47], roughness: 0.48, metallic: 0.25, emissive: nil),
                USDMaterialDef(name: "GoldTrim", diffuse: [0.82, 0.67, 0.31], roughness: 0.30, metallic: 0.85, emissive: nil)
            ],
            to: models.appendingPathComponent("Weapons/guardian_shield.usda")
        )
    }
}

// MARK: - Main Entrypoint

let rootAssets = URL(fileURLWithPath: "/Volumes/Apps/Aetheryon/Assets")
let texDir = rootAssets.appendingPathComponent("Textures")
let matDir = rootAssets.appendingPathComponent("Materials")

do {
    let t0 = Date()
    try FileManager.default.createDirectory(at: texDir, withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: matDir, withIntermediateDirectories: true)

    print("==> Baking 11 PBR texture sets (Albedo, Normal, Roughness, Metallic, AO)...")
    try bakeAllTextures(into: texDir)
    print("==> Baking 10 original sculpted multi-part USDA 3D models...")
    try bakeAllUSDModels(rootAssets: rootAssets)

    let catalog = """
    {
      "version": "0.2.0",
      "generator": "Tools/AssetBaker/main.swift (Original Aetheryon Asset Pipeline)",
      "license": "Original © 2026 Thiago Malcher — Zero third-party assets",
      "supportedRuntimeFormats": ["usdz", "usda", "usdc"],
      "plannedConversionFormats": ["glb", "gltf"],
      "pbrTextureSets": [
        "cobblestone", "castle_stone", "plaster_timber", "slate_roof",
        "dark_wood", "forged_steel", "banner_ether", "awning_ivory",
        "awning_burgundy", "foliage_leaf", "river_water", "compass_rose"
      ],
      "usdaModels": [
        "Models/Buildings/valdren_timber_house.usda",
        "Models/Environment/valdren_gatehouse.usda",
        "Models/Environment/valdren_tree.usda",
        "Models/Props/valdren_barrel.usda",
        "Models/Props/valdren_cart.usda",
        "Models/Props/valdren_bench.usda",
        "Models/Props/valdren_brazier.usda",
        "Models/Props/valdren_ether_lantern.usda",
        "Models/Weapons/guardian_sword.usda",
        "Models/Weapons/guardian_shield.usda"
      ]
    }
    """
    try catalog.write(to: matDir.appendingPathComponent("pbr_catalog.json"), atomically: true, encoding: .utf8)

    let dt = Date().timeIntervalSince(t0)
    print(String(format: "ASSET_BAKER_DONE: elapsed=%.2fs", dt))
} catch {
    fputs("ASSET_BAKER_ERROR: \(error)\n", stderr)
    exit(1)
}
