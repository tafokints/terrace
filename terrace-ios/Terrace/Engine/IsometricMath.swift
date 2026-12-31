import UIKit

struct SlabPalette {
    let top: UIColor
    let top2: UIColor
    let left: UIColor
    let right: UIColor
    let edge: UIColor
}

enum IsometricMath {
    static let baseSize: CGFloat = 180
    static let slabHeight: CGFloat = 27
    static let cos30: CGFloat = 0.8660254
    static let sin30: CGFloat = 0.5

    struct HSLStop {
        let h: CGFloat
        let s: CGFloat
        let l: CGFloat
    }

    static let colorStops: [HSLStop] = [
        HSLStop(h: 16,  s: 58, l: 58), // Sun-Baked Terracotta
        HSLStop(h: 32,  s: 64, l: 61), // Honey Apricot Plaster
        HSLStop(h: 42,  s: 46, l: 66), // Cream Travertine
        HSLStop(h: 112, s: 30, l: 52), // Sunlit Olive Sage
        HSLStop(h: 186, s: 40, l: 50), // Aegean Ceramic Teal
        HSLStop(h: 266, s: 26, l: 58), // Dusk Lavender Plaster
        HSLStop(h: 348, s: 50, l: 60)  // Bougainvillea Clay Rose
    ]

    static let skyDark: [(top: (CGFloat, CGFloat, CGFloat), bot: (CGFloat, CGFloat, CGFloat))] = [
        ((52, 46, 86),  (212, 146, 114)),
        ((40, 36, 74),  (164, 108, 108)),
        ((26, 26, 56),  (92, 68, 96)),
        ((16, 18, 38),  (46, 42, 72))
    ]

    static let skyLight: [(top: (CGFloat, CGFloat, CGFloat), bot: (CGFloat, CGFloat, CGFloat))] = [
        ((122, 168, 206), (248, 232, 204)),
        ((108, 158, 198), (246, 222, 186)),
        ((126, 164, 202), (246, 212, 184)),
        ((148, 174, 208), (244, 228, 206))
    ]

    static func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat {
        a + (b - a) * t
    }

    static func clamp(_ v: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat {
        max(lo, min(hi, v))
    }

    private struct OKLabStop {
        let L: CGFloat
        let a: CGFloat
        let b: CGFloat
    }

    private static let okLabCache: [String: [OKLabStop]] = {
        var map: [String: [OKLabStop]] = [:]
        for style in ArchitecturalStyle.all {
            map[style.id] = style.stops.map { st in
                let lab = hslToOKLab(h: st.h, s: st.s, l: st.l)
                return OKLabStop(L: lab.L, a: lab.a, b: lab.b)
            }
        }
        return map
    }()

    private static func hslToSRGB(h: CGFloat, s: CGFloat, l: CGFloat) -> (CGFloat, CGFloat, CGFloat) {
        let hWrapped = ((h.truncatingRemainder(dividingBy: 360)) + 360).truncatingRemainder(dividingBy: 360)
        let sNorm = clamp(s / 100, 0, 1)
        let lNorm = clamp(l / 100, 0, 1)
        let c = (1 - abs(2 * lNorm - 1)) * sNorm
        let x = c * (1 - abs(((hWrapped / 60).truncatingRemainder(dividingBy: 2)) - 1))
        let m = lNorm - c / 2
        let (r1, g1, b1): (CGFloat, CGFloat, CGFloat)
        switch hWrapped {
        case 0..<60:    (r1, g1, b1) = (c, x, 0)
        case 60..<120:  (r1, g1, b1) = (x, c, 0)
        case 120..<180: (r1, g1, b1) = (0, c, x)
        case 180..<240: (r1, g1, b1) = (0, x, c)
        case 240..<300: (r1, g1, b1) = (x, 0, c)
        default:        (r1, g1, b1) = (c, 0, x)
        }
        return (r1 + m, g1 + m, b1 + m)
    }

    private static func srgbToLinear(_ c: CGFloat) -> CGFloat {
        c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
    }

    private static func linearToSRGB(_ c: CGFloat) -> CGFloat {
        let v = clamp(c, 0, 1)
        return v <= 0.0031308 ? 12.92 * v : 1.055 * pow(v, 1.0 / 2.4) - 0.055
    }

    private static func hslToOKLab(h: CGFloat, s: CGFloat, l: CGFloat) -> (L: CGFloat, a: CGFloat, b: CGFloat) {
        let (sr, sg, sb) = hslToSRGB(h: h, s: s, l: l)
        let r = srgbToLinear(sr)
        let g = srgbToLinear(sg)
        let b = srgbToLinear(sb)
        let ll = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
        let mm = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
        let ss = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
        return (
            0.2104542553 * ll + 0.7936177850 * mm - 0.0040720468 * ss,
            1.9779984951 * ll - 2.4285922050 * mm + 0.4505937099 * ss,
            0.0259040371 * ll + 0.7827717662 * mm - 0.8086757660 * ss
        )
    }

    private static func oklabToUIColor(L: CGFloat, a: CGFloat, b: CGFloat, alpha: CGFloat = 1) -> UIColor {
        let ll = L + 0.3963377774 * a + 0.2158037573 * b
        let mm = L - 0.1055613458 * a - 0.0638541728 * b
        let ss = L - 0.0894841775 * a - 1.2914855480 * b
        let l3 = ll * ll * ll
        let m3 = mm * mm * mm
        let s3 = ss * ss * ss
        let r = linearToSRGB(4.0767416621 * l3 - 3.3077115913 * m3 + 0.2309699292 * s3)
        let g = linearToSRGB(-1.2684380046 * l3 + 2.6097574011 * m3 - 0.3413193965 * s3)
        let bl = linearToSRGB(-0.0041960863 * l3 - 0.7034186147 * m3 + 1.7076147010 * s3)
        return UIColor(red: r, green: g, blue: bl, alpha: alpha)
    }

    static func skyColors(stories: Int, isLight: Bool) -> (top: UIColor, bot: UIColor) {
        let keys = isLight ? skyLight : skyDark
        let alt = clamp(CGFloat(stories) / 55.0, 0, 1) * CGFloat(keys.count - 1)
        let i0 = Int(floor(alt))
        let i1 = min(keys.count - 1, i0 + 1)
        let f = alt - CGFloat(i0)

        let top = UIColor(
            red: lerp(keys[i0].top.0, keys[i1].top.0, f) / 255,
            green: lerp(keys[i0].top.1, keys[i1].top.1, f) / 255,
            blue: lerp(keys[i0].top.2, keys[i1].top.2, f) / 255,
            alpha: 1
        )
        let bot = UIColor(
            red: lerp(keys[i0].bot.0, keys[i1].bot.0, f) / 255,
            green: lerp(keys[i0].bot.1, keys[i1].bot.1, f) / 255,
            blue: lerp(keys[i0].bot.2, keys[i1].bot.2, f) / 255,
            alpha: 1
        )
        return (top, bot)
    }

    @MainActor static var previewStyleId: String? = nil

    @MainActor static func slabPalette(level: Int, kind: SlabKind, paletteOffset: Int, isLight: Bool, styleId: String? = nil) -> SlabPalette {
        switch kind {
        case .keystone:
            return SlabPalette(
                top: isLight ? UIColor(hex: 0xE4C270) : UIColor(hex: 0xE6C577),
                top2: isLight ? UIColor(hex: 0xD1A850) : UIColor(hex: 0xD2AB58),
                left: isLight ? UIColor(hex: 0xBA8F38) : UIColor(hex: 0xB48A37),
                right: isLight ? UIColor(hex: 0x8D6822) : UIColor(hex: 0x856220),
                edge: isLight ? UIColor(hex: 0xFFFAEB, alpha: 0.74) : UIColor(hex: 0xFFF4D2, alpha: 0.52)
            )
        case .fiesta:
            return SlabPalette(
                top: isLight ? UIColor(hex: 0xFF9468) : UIColor(hex: 0xFF9A6E),
                top2: isLight ? UIColor(hex: 0xF27048) : UIColor(hex: 0xEE734A),
                left: isLight ? UIColor(hex: 0xE05832) : UIColor(hex: 0xD95430),
                right: isLight ? UIColor(hex: 0xB53C1E) : UIColor(hex: 0xA8361C),
                edge: isLight ? UIColor(hex: 0xFFF8DA, alpha: 0.82) : UIColor(hex: 0xFFEEBA, alpha: 0.72)
            )
        case .freeze:
            return SlabPalette(
                top: isLight ? UIColor(hex: 0x86E6F4) : UIColor(hex: 0x8CE9F7),
                top2: isLight ? UIColor(hex: 0x62D1E4) : UIColor(hex: 0x65D4E8),
                left: isLight ? UIColor(hex: 0x42B3CA) : UIColor(hex: 0x43B6CE),
                right: isLight ? UIColor(hex: 0x28859C) : UIColor(hex: 0x26849C),
                edge: isLight ? UIColor(white: 1, alpha: 0.88) : UIColor(hex: 0xDEFCFF, alpha: 0.76)
            )
        case .arch:
            return SlabPalette(
                top: isLight ? UIColor(hex: 0xE6DFD1) : UIColor(hex: 0xDFD8CB),
                top2: isLight ? UIColor(hex: 0xD6CDBD) : UIColor(hex: 0xCCC3B4),
                left: isLight ? UIColor(hex: 0xC2B8A6) : UIColor(hex: 0xB2A898),
                right: isLight ? UIColor(hex: 0x9D9281) : UIColor(hex: 0x8D8374),
                edge: UIColor(white: 1, alpha: isLight ? 0.72 : 0.40)
            )
        case .stone:
            let resolvedStyleId = styleId ?? previewStyleId ?? PersistenceManager.shared.activeStyleId
            let style = ArchitecturalStyle.style(for: resolvedStyleId)
            let labs = okLabCache[style.id] ?? style.stops.map { st in
                let l = hslToOKLab(h: st.h, s: st.s, l: st.l)
                return OKLabStop(L: l.L, a: l.a, b: l.b)
            }
            let stepsPerStop: CGFloat = 7
            let rawPos = CGFloat(level + paletteOffset) / stepsPerStop
            let pos = ((rawPos.truncatingRemainder(dividingBy: CGFloat(labs.count))) + CGFloat(labs.count)).truncatingRemainder(dividingBy: CGFloat(labs.count))
            let i0 = Int(floor(pos)) % labs.count
            let i1 = (i0 + 1) % labs.count
            let frac = pos - floor(pos)
            let lab0 = labs[i0]
            let lab1 = labs[i1]

            // Perceptual OKLab interpolation prevents green/magenta hue detours between complementary mineral stops
            let baseL = lerp(lab0.L, lab1.L, frac) + (isLight ? 0.018 : -0.015)
            let a = lerp(lab0.a, lab1.a, frac)
            let b = lerp(lab0.b, lab1.b, frac)
            let topL = clamp(baseL + 0.085, 0.36, 0.84)
            let coolShift: CGFloat = isLight ? -0.014 : -0.018

            return SlabPalette(
                top: oklabToUIColor(L: topL, a: a * 0.96, b: b * 0.96),
                top2: oklabToUIColor(L: max(0.28, topL - 0.052), a: a, b: b),
                left: oklabToUIColor(L: max(0.24, baseL - 0.045), a: a * 1.03, b: b * 1.03),
                right: oklabToUIColor(L: max(0.18, baseL - (isLight ? 0.17 : 0.15)), a: a * 0.94, b: b * 0.92 + coolShift),
                edge: UIColor(white: 1, alpha: isLight ? 0.56 : 0.30)
            )
        }
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255
        let g = CGFloat((hex >> 8) & 0xFF) / 255
        let b = CGFloat(hex & 0xFF) / 255
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}
