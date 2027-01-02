import Foundation
import CoreGraphics

enum GameMode: String, CaseIterable, Identifiable, Codable {
    case monument
    case daily
    case rush
    case timeattack
    case level
    case pure
    case zen

    var id: String { rawValue }

    var label: String {
        switch self {
        case .monument:   return "Monument"
        case .daily:      return "Daily"
        case .rush:       return "Rush 25"
        case .timeattack: return "Sprint"
        case .level:      return "Blueprint"
        case .pure:       return "Pure"
        case .zen:        return "Zen"
        }
    }

    var ctaLabel: String {
        switch self {
        case .monument:   return "Build"
        case .daily:      return "Play Daily"
        case .rush:       return "Start Rush"
        case .timeattack: return "Start Sprint"
        case .level:      return "Build Level"
        case .pure:       return "Play Pure"
        case .zen:        return "Enter Zen"
        }
    }

    var symbolName: String {
        switch self {
        case .monument:   return "building.columns.fill"
        case .daily:      return "sun.max.fill"
        case .rush:       return "hourglass"
        case .timeattack: return "stopwatch.fill"
        case .level:      return "square.grid.2x2.fill"
        case .pure:       return "scope"
        case .zen:        return "leaf.circle.fill"
        }
    }

    var subtitle: String {
        switch self {
        case .monument:   return "Tap to stack, overhang pale arches for balconies"
        case .daily:      return "Today’s shared tower, same for everyone"
        case .rush:       return "25s sprint with ×3 Frenzy & Time Freeze"
        case .timeattack: return "Race 20 stories on the clock — Keystones trim −0.15s"
        case .level:      return "Handcrafted architectural courtyard challenges"
        case .pure:       return "Precision stacking with rising Perfect streaks"
        case .zen:        return "No-fail calm flow, pause anytime to save"
        }
    }

    var baseSpeed: CGFloat {
        switch self {
        case .monument:   return 166
        case .daily:      return 162
        case .rush:       return 290
        case .timeattack: return 226
        case .level:      return 164
        case .pure:       return 164
        case .zen:        return 124
        }
    }

    var maxSpeed: CGFloat {
        switch self {
        case .monument:   return 306
        case .daily:      return 308
        case .rush:       return 455
        case .timeattack: return 395
        case .level:      return 290
        case .pure:       return 325
        case .zen:        return 174
        }
    }

    var tau: CGFloat {
        switch self {
        case .monument:   return 34
        case .daily:      return 34
        case .rush:       return 12
        case .timeattack: return 18
        case .level:      return 30
        case .pure:       return 29
        case .zen:        return 50
        }
    }

    var perfectRatio: CGFloat {
        switch self {
        case .monument, .daily, .level: return 0.052
        case .rush:                     return 0.062
        case .timeattack:               return 0.058
        case .pure:                     return 0.048
        case .zen:                      return 0.072
        }
    }

    var perfectSeconds: CGFloat {
        switch self {
        case .monument, .daily, .level: return 0.032
        case .rush:                     return 0.042
        case .timeattack:               return 0.036
        case .pure:                     return 0.030
        case .zen:                      return 0.044
        }
    }

    var expandStreak: Int {
        switch self {
        case .rush:       return 3
        case .timeattack: return 4
        case .zen:        return 4
        default:          return 5
        }
    }
    var expandGain: CGFloat {
        switch self {
        case .rush:       return 16
        case .timeattack: return 14
        case .pure:       return 10
        default:          return 12
        }
    }
    var hasArches: Bool { self != .pure && self != .rush && self != .timeattack }
    var hasStreakBonus: Bool { self == .pure || self == .rush }
    var hasHotDrop: Bool { self != .zen }
    var holdBraceEnabled: Bool { self != .rush && self != .timeattack }
    var rushSeconds: Double { self == .rush ? 25 : 0 }
    var overtimeSeconds: Double { self == .rush ? 8 : 0 }
    var minFloor: CGFloat {
        switch self {
        case .zen:        return 42
        case .rush:       return 24
        case .timeattack: return 14
        default:          return 7
        }
    }

    var leaderboardID: String? {
        guard self != .zen && self != .level else { return nil }
        return "io.github.tafokints.terrace.lb.\(rawValue)"
    }

    static let pillarCases: [GameMode] = [.monument, .daily, .rush, .timeattack]
}

enum GamePhase {
    case menu
    case playing
    case paused
    case gameover
}

enum SlabKind: Int, Codable {
    case stone = 0
    case arch = 1
    case keystone = 2
    case fiesta = 3
    case freeze = 4
}

enum BalconySide: String, Codable {
    case posX = "+x"
    case negX = "-x"
    case posZ = "+z"
    case negZ = "-z"
}

enum RunMark: String {
    case keystone = "🟨"
    case balcony  = "🟩"
    case hotDrop  = "🔥"
    case perfect  = "⬜"
    case stone    = "🟫"
    case fiesta   = "🎉"
    case freeze   = "❄️"
}

struct DailyCadenceConfig {
    let archPeriod: Int
    let archOffset: Int
    let keystonePeriod: Int

    var oliveThreshold: Int {
        42 + (5 - archPeriod) * 2
    }

    static func forDate(_ dateKey: String) -> DailyCadenceConfig {
        let h = DailyRNG.fnv1a("DAILY_CAD_" + dateKey)
        return DailyCadenceConfig(
            archPeriod: 4 + Int(h % 3),
            archOffset: 3 + Int((h >> 3) % 2),
            keystonePeriod: 9 + Int((h >> 6) % 3)
        )
    }

    static func today() -> DailyCadenceConfig {
        forDate(DailyRNG.dateKey())
    }
}

struct SlabRecord {
    var x: CGFloat
    var y: CGFloat
    var z: CGFloat
    var w: CGFloat
    var d: CGFloat
    var prevW: CGFloat
    var prevD: CGFloat
    var level: Int
    var kind: SlabKind
    var balcony: Bool = false
    var balconySide: BalconySide? = nil
    var overhangAmt: CGFloat = 0
    var garden: Bool = false
    var settle: CGFloat = 0
    var flash: CGFloat = 0
    var widenAnim: CGFloat = 0
    var snapX: CGFloat = 0
    var snapZ: CGFloat = 0
    var snapAnim: CGFloat = 0
    var squashAmp: CGFloat = 0.13
    var corniceAccent: String? = nil
    var sunSpanLanternSide: BalconySide? = nil
}

struct HorizonRibbonGoal: Equatable {
    let kind: String // "rival" | "best" | "tier"
    let storyLevel: Int
    let label: String
    let scoreTarget: Int
}

struct SkylineSlab: Codable {
    let x: Int
    let z: Int
    let w: Int
    let d: Int
    let tag: Int
}

struct SkylineEntry: Codable {
    let date: String
    let score: Int
    let stories: Int
    let slabs: [SkylineSlab]
}

struct RushBonusItem: Identifiable, Equatable {
    let id: String
    let label: String
    let pts: Int
}

struct ArchitecturalStyle: Identifiable {
    let id: String
    let name: String
    let hint: String
    let stops: [(h: CGFloat, s: CGFloat, l: CGFloat)]

    static let all: [ArchitecturalStyle] = [
        ArchitecturalStyle(
            id: "amalfi", name: "Amalfi Terracotta", hint: "Default",
            stops: [
                (16, 58, 58), (32, 64, 61), (42, 46, 66),
                (112, 30, 52), (186, 40, 50), (266, 26, 58), (348, 50, 60)
            ]
        ),
        ArchitecturalStyle(
            id: "santorini", name: "Santorini Cobalt", hint: "10 stories or 1 Laurel",
            stops: [
                (42, 22, 74), (208, 58, 52), (192, 48, 56),
                (38, 36, 68), (220, 48, 48), (342, 54, 60), (198, 36, 64)
            ]
        ),
        ArchitecturalStyle(
            id: "provence", name: "Provence Lavender", hint: "2 Laurels or 3 Balconies",
            stops: [
                (38, 52, 64), (268, 34, 60), (108, 26, 54),
                (46, 54, 66), (282, 28, 56), (24, 48, 58), (146, 24, 54)
            ]
        ),
        ArchitecturalStyle(
            id: "kyoto", name: "Kyoto Cedar", hint: "Rush Bronze, Zen 15, or 4 Laurels",
            stops: [
                (34, 42, 62), (22, 38, 48), (92, 28, 48),
                (44, 34, 70), (8, 62, 52), (162, 26, 48), (28, 46, 56)
            ]
        ),
        ArchitecturalStyle(
            id: "citrus", name: "Cinque Terre Citrus", hint: "Belltower (20) or 6 Laurels",
            stops: [
                (48, 70, 62), (14, 68, 60), (104, 36, 56),
                (34, 66, 62), (176, 44, 54), (354, 58, 62), (44, 52, 68)
            ]
        ),
        ArchitecturalStyle(
            id: "marrakech", name: "Marrakech Riad", hint: "Spire (30) or 9 Laurels",
            stops: [
                (12, 56, 56), (158, 48, 44), (38, 70, 56),
                (214, 54, 44), (22, 58, 54), (44, 42, 66), (346, 52, 54)
            ]
        )
    ]

    static func style(for id: String) -> ArchitecturalStyle {
        all.first(where: { $0.id == id }) ?? all[0]
    }
}

struct SavedSlabSnapshot: Codable {
    let x: Double
    let y: Double
    let z: Double
    let w: Double
    let d: Double
    let level: Int
    let kind: SlabKind
    let balcony: Bool
    let balconySide: BalconySide?
    let overhangAmt: Double
    let garden: Bool
    let corniceAccent: String?
    var sunSpanLanternSide: BalconySide? = nil
}

struct SavedRunSnapshot: Codable {
    let mode: GameMode
    let dailyDateKey: String
    let paletteOffset: Int
    let score: Int
    let stories: Int
    let perfects: Int
    let balconies: Int
    let streak: Int
    let maxStreak: Int
    let hotChain: Int
    let hotDrops: Int
    let runStartBest: Int
    let passedBest: Bool
    let lastTierName: String
    let counterbalanceChain: Int
    let pendingCantileverSide: BalconySide?
    let pendingCantileverLevel: Int?
    let marksRaw: [String]
    let slabs: [SavedSlabSnapshot]
}

struct RushMedal: Equatable {
    let min: Int
    let name: String
    let short: String
    let rank: Int

    static let all: [RushMedal] = [
        RushMedal(min: 0, name: "Terracotta", short: "", rank: 0),
        RushMedal(min: 80, name: "Bronze Laurel", short: "Bronze", rank: 1),
        RushMedal(min: 140, name: "Silver Laurel", short: "Silver", rank: 2),
        RushMedal(min: 220, name: "Gold Laurel", short: "Gold", rank: 3),
        RushMedal(min: 300, name: "Cypress Crown", short: "Crown", rank: 4)
    ]

    static func evaluate(score: Int) -> (current: RushMedal, next: RushMedal?) {
        var cur = all[0]
        for m in all where score >= m.min { cur = m }
        let nxt = all.first(where: { $0.min > score })
        return (cur, nxt)
    }
}

struct SprintSplit: Codable, Equatable, Identifiable {
    let story: Int
    let time: Double
    var id: Int { story }
}

struct TimeAttackMedal: Equatable {
    let maxSeconds: Double
    let name: String
    let short: String
    let rank: Int

    static let all: [TimeAttackMedal] = [
        TimeAttackMedal(maxSeconds: 12.5, name: "Cypress Crown", short: "Crown", rank: 4),
        TimeAttackMedal(maxSeconds: 15.0, name: "Gold Laurel", short: "Gold", rank: 3),
        TimeAttackMedal(maxSeconds: 19.0, name: "Silver Laurel", short: "Silver", rank: 2),
        TimeAttackMedal(maxSeconds: 25.0, name: "Bronze Laurel", short: "Bronze", rank: 1),
        TimeAttackMedal(maxSeconds: .infinity, name: "Terracotta", short: "", rank: 0)
    ]

    static func evaluate(seconds: Double) -> TimeAttackMedal {
        all.first(where: { seconds <= $0.maxSeconds }) ?? all.last!
    }

    static func nextFaster(than seconds: Double) -> TimeAttackMedal? {
        let faster = all.filter { $0.maxSeconds < seconds }
        return faster.last
    }
}

struct BlueprintProgressRecord: Codable, Equatable {
    var stars: Int
    var bestTime: Double
}

struct BlueprintLevel: Identifiable, Equatable {
    let id: String
    let num: String
    let name: String
    let desc: String
    let baseW: CGFloat
    let baseD: CGFloat
    let baseSpeed: CGFloat
    let maxSpeed: CGFloat
    let tau: CGFloat
    let perfectRatio: CGFloat
    let perfectSeconds: CGFloat
    let hasArches: Bool
    let archPeriod: Int
    let archOffset: Int
    let hasKeystones: Bool
    let keystonePeriod: Int
    let targetStories: Int
    let targetBalconies: Int
    let timeLimit: Double
    let speedWaveAmp: CGFloat
    let mistCue: Bool
    let flowMomentum: Bool
    let skyMood: String?
    let styleId: String
    let holdBrace: Bool
    let star2Hint: String
    let star3Hint: String
    let chips: [String]

    func evaluateStars(perfects: Int, balconies: Int, elapsed: Double, minEndDim: CGFloat) -> Int {
        switch id {
        case "cloister":      return perfects >= 6 ? 3 : (perfects >= 4 ? 2 : 1)
        case "venetian":      return minEndDim >= 84 ? 3 : (perfects >= 5 ? 2 : 1)
        case "loggia":        return perfects >= 7 ? 3 : (perfects >= 5 ? 2 : 1)
        case "gardens":       return balconies >= 6 ? 3 : (balconies >= 5 ? 2 : 1)
        case "sirocco":       return elapsed <= 12.0 ? 3 : (elapsed <= 14.5 ? 2 : 1)
        case "twilight_mist": return perfects >= 7 ? 3 : (perfects >= 5 ? 2 : 1)
        case "citadel":       return perfects >= 10 ? 3 : (perfects >= 7 ? 2 : 1)
        case "pantheon":      return perfects >= 12 ? 3 : (perfects >= 9 ? 2 : 1)
        default:              return 1
        }
    }

    static let all: [BlueprintLevel] = [
        BlueprintLevel(
            id: "cloister", num: "I", name: "Sunlit Cloister",
            desc: "Wide travertine foundation & unhurried rhythm.",
            baseW: 210, baseD: 210, baseSpeed: 146, maxSpeed: 224, tau: 34,
            perfectRatio: 0.062, perfectSeconds: 0.038,
            hasArches: true, archPeriod: 5, archOffset: 3, hasKeystones: true, keystonePeriod: 10,
            targetStories: 10, targetBalconies: 0, timeLimit: 0, speedWaveAmp: 0,
            mistCue: false, flowMomentum: false, skyMood: nil, styleId: "amalfi", holdBrace: true,
            star2Hint: "4+ Perfects", star3Hint: "6+ Perfects",
            chips: ["210×210", "10 Stories"]
        ),
        BlueprintLevel(
            id: "venetian", num: "II", name: "Venetian Spire",
            desc: "Slender 128×128 column — every drop matters.",
            baseW: 128, baseD: 128, baseSpeed: 162, maxSpeed: 268, tau: 28,
            perfectRatio: 0.056, perfectSeconds: 0.034,
            hasArches: true, archPeriod: 5, archOffset: 4, hasKeystones: true, keystonePeriod: 6,
            targetStories: 12, targetBalconies: 0, timeLimit: 0, speedWaveAmp: 0,
            mistCue: false, flowMomentum: false, skyMood: nil, styleId: "santorini", holdBrace: true,
            star2Hint: "5+ Perfects", star3Hint: "End width ≥ 84",
            chips: ["128×128", "12 Stories"]
        ),
        BlueprintLevel(
            id: "loggia", num: "III", name: "Asymmetric Loggia",
            desc: "Rectangular 218×122 palazzo — alternating rhythm.",
            baseW: 218, baseD: 122, baseSpeed: 168, maxSpeed: 278, tau: 28,
            perfectRatio: 0.054, perfectSeconds: 0.034,
            hasArches: true, archPeriod: 4, archOffset: 3, hasKeystones: true, keystonePeriod: 10,
            targetStories: 12, targetBalconies: 0, timeLimit: 0, speedWaveAmp: 0,
            mistCue: false, flowMomentum: false, skyMood: nil, styleId: "provence", holdBrace: true,
            star2Hint: "5+ Perfects", star3Hint: "7+ Perfects",
            chips: ["218×122", "12 Stories", "Asymmetric"]
        ),
        BlueprintLevel(
            id: "gardens", num: "IV", name: "Hanging Gardens",
            desc: "Pale arches every 3rd story — grow 4 sky balconies.",
            baseW: 178, baseD: 178, baseSpeed: 162, maxSpeed: 266, tau: 30,
            perfectRatio: 0.052, perfectSeconds: 0.032,
            hasArches: true, archPeriod: 3, archOffset: 2, hasKeystones: true, keystonePeriod: 9,
            targetStories: 12, targetBalconies: 4, timeLimit: 0, speedWaveAmp: 0,
            mistCue: false, flowMomentum: false, skyMood: nil, styleId: "kyoto", holdBrace: true,
            star2Hint: "5+ Balconies", star3Hint: "6+ Balconies",
            chips: ["178×178", "12F · 4 Balconies", "Arches"]
        ),
        BlueprintLevel(
            id: "sirocco", num: "V", name: "Sirocco Sprint",
            desc: "Warm sea gusts pulse slab speed — finish under 18s.",
            baseW: 174, baseD: 174, baseSpeed: 214, maxSpeed: 342, tau: 16,
            perfectRatio: 0.058, perfectSeconds: 0.036,
            hasArches: false, archPeriod: 5, archOffset: 3, hasKeystones: true, keystonePeriod: 6,
            targetStories: 12, targetBalconies: 0, timeLimit: 18.0, speedWaveAmp: 0.16,
            mistCue: false, flowMomentum: true, skyMood: nil, styleId: "citrus", holdBrace: false,
            star2Hint: "Under 14.5s", star3Hint: "Under 12.0s",
            chips: ["174×174", "12F ≤ 18s", "Sirocco Wind"]
        ),
        BlueprintLevel(
            id: "twilight_mist", num: "VI", name: "Twilight Mist",
            desc: "Clouds veil the center ledge — feel & hear the pulse.",
            baseW: 166, baseD: 166, baseSpeed: 158, maxSpeed: 254, tau: 30,
            perfectRatio: 0.058, perfectSeconds: 0.036,
            hasArches: true, archPeriod: 4, archOffset: 3, hasKeystones: true, keystonePeriod: 8,
            targetStories: 12, targetBalconies: 0, timeLimit: 0, speedWaveAmp: 0,
            mistCue: true, flowMomentum: false, skyMood: "dark", styleId: "santorini", holdBrace: true,
            star2Hint: "5+ Perfects", star3Hint: "7+ Perfects",
            chips: ["166×166", "12 Stories", "Mist Pulse"]
        ),
        BlueprintLevel(
            id: "citadel", num: "VII", name: "Keystone Citadel",
            desc: "Razor tolerance — gilded keystones every 5 stories.",
            baseW: 152, baseD: 152, baseSpeed: 174, maxSpeed: 302, tau: 24,
            perfectRatio: 0.044, perfectSeconds: 0.028,
            hasArches: false, archPeriod: 5, archOffset: 3, hasKeystones: true, keystonePeriod: 5,
            targetStories: 15, targetBalconies: 0, timeLimit: 0, speedWaveAmp: 0,
            mistCue: false, flowMomentum: false, skyMood: nil, styleId: "marrakech", holdBrace: true,
            star2Hint: "7+ Perfects", star3Hint: "10+ Perfects",
            chips: ["152×152", "15 Stories", "Tight Window"]
        ),
        BlueprintLevel(
            id: "pantheon", num: "VIII", name: "Grand Pantheon",
            desc: "Narrow travertine mastery climb to The Belltower.",
            baseW: 138, baseD: 138, baseSpeed: 184, maxSpeed: 334, tau: 22,
            perfectRatio: 0.048, perfectSeconds: 0.030,
            hasArches: true, archPeriod: 5, archOffset: 3, hasKeystones: true, keystonePeriod: 10,
            targetStories: 20, targetBalconies: 2, timeLimit: 0, speedWaveAmp: 0,
            mistCue: false, flowMomentum: false, skyMood: nil, styleId: "amalfi", holdBrace: true,
            star2Hint: "9+ Perfects", star3Hint: "12+ Perfects",
            chips: ["138×138", "20F · 2 Balconies", "Mastery"]
        )
    ]
}

struct RunConfig: Equatable {
    let mode: GameMode
    let blueprint: BlueprintLevel?
    let baseW: CGFloat
    let baseD: CGFloat
    let baseSpeed: CGFloat
    let maxSpeed: CGFloat
    let tau: CGFloat
    let perfectRatio: CGFloat
    let perfectSeconds: CGFloat
    let expandStreak: Int
    let expandGain: CGFloat
    let hasArches: Bool
    let archPeriod: Int
    let archOffset: Int
    let hasKeystones: Bool
    let keystonePeriod: Int
    let hasStreakBonus: Bool
    let hasHotDrop: Bool
    let rushSeconds: Double
    let overtimeSeconds: Double
    let targetStories: Int
    let targetBalconies: Int
    let timeLimit: Double
    let speedWaveAmp: CGFloat
    let mistCue: Bool
    let flowMomentum: Bool
    let holdBrace: Bool
    let minFloor: CGFloat

    var isLevel: Bool { blueprint != nil }
    var isSprint: Bool { mode == .timeattack }
    var label: String {
        if let bp = blueprint { return "\(bp.num). \(bp.name)" }
        return mode.label
    }

    static func resolve(mode: GameMode, blueprintIndex: Int) -> RunConfig {
        if mode == .level {
            let idx = max(0, min(BlueprintLevel.all.count - 1, blueprintIndex))
            let bp = BlueprintLevel.all[idx]
            return RunConfig(
                mode: .level,
                blueprint: bp,
                baseW: bp.baseW,
                baseD: bp.baseD,
                baseSpeed: bp.baseSpeed,
                maxSpeed: bp.maxSpeed,
                tau: bp.tau,
                perfectRatio: bp.perfectRatio,
                perfectSeconds: bp.perfectSeconds,
                expandStreak: 5,
                expandGain: 12,
                hasArches: bp.hasArches,
                archPeriod: bp.archPeriod,
                archOffset: bp.archOffset,
                hasKeystones: bp.hasKeystones,
                keystonePeriod: bp.keystonePeriod,
                hasStreakBonus: false,
                hasHotDrop: true,
                rushSeconds: 0,
                overtimeSeconds: 0,
                targetStories: bp.targetStories,
                targetBalconies: bp.targetBalconies,
                timeLimit: bp.timeLimit,
                speedWaveAmp: bp.speedWaveAmp,
                mistCue: bp.mistCue,
                flowMomentum: bp.flowMomentum,
                holdBrace: bp.holdBrace,
                minFloor: 7
            )
        }
        return RunConfig(
            mode: mode,
            blueprint: nil,
            baseW: 180,
            baseD: 180,
            baseSpeed: mode.baseSpeed,
            maxSpeed: mode.maxSpeed,
            tau: mode.tau,
            perfectRatio: mode.perfectRatio,
            perfectSeconds: mode.perfectSeconds,
            expandStreak: mode.expandStreak,
            expandGain: mode.expandGain,
            hasArches: mode.hasArches,
            archPeriod: 5,
            archOffset: 3,
            hasKeystones: true,
            keystonePeriod: mode == .timeattack ? 8 : 10,
            hasStreakBonus: mode.hasStreakBonus,
            hasHotDrop: mode.hasHotDrop,
            rushSeconds: mode.rushSeconds,
            overtimeSeconds: mode.overtimeSeconds,
            targetStories: mode == .timeattack ? 20 : 0,
            targetBalconies: 0,
            timeLimit: 0,
            speedWaveAmp: 0,
            mistCue: false,
            flowMomentum: mode == .timeattack,
            holdBrace: mode.holdBraceEnabled,
            minFloor: mode.minFloor
        )
    }
}

enum LaurelRank {
    static let names = ["", "Clay Laurel", "Olive Laurel", "Gilded Laurel", "Cypress Laurel"]

    static func compute(mode: GameMode, score: Int, cadence: DailyCadenceConfig? = nil) -> Int {
        if mode == .zen || mode == .timeattack || mode == .level { return 0 }
        if mode == .rush { return RushMedal.evaluate(score: score).current.rank }
        if mode == .daily {
            let shift = cadence.map { (5 - $0.archPeriod) * 2 } ?? 0
            if score >= 115 + shift { return 4 }
            if score >= 75 + shift { return 3 }
            if score >= 42 + shift { return 2 }
            if score >= 22 + shift { return 1 }
            return 0
        }
        if score >= 135 { return 4 }
        if score >= 85 { return 3 }
        if score >= 50 { return 2 }
        if score >= 25 { return 1 }
        return 0
    }
}

enum MonumentTier {
    static let all: [(min: Int, name: String)] = [
        (0, "Courtyard"), (5, "Loggia"), (10, "Pavilion"), (20, "Belltower"),
        (30, "Spire"), (45, "Skybridge"), (60, "Citadel"), (80, "Zenith")
    ]

    static func name(for stories: Int) -> String {
        var result = "Courtyard"
        for t in all where stories >= t.min { result = t.name }
        return result
    }

    static func next(for stories: Int) -> (remaining: Int, name: String)? {
        for t in all where t.min > stories {
            return (t.min - stories, t.name)
        }
        return nil
    }
}

/// Deterministic Mulberry32 PRNG matching the web PWA Daily Tower seed.
struct DailyRNG {
    private var state: UInt32

    init(seedString: String) {
        self.state = Self.fnv1a(seedString)
    }

    mutating func nextUnit() -> CGFloat {
        state = state &+ 0x6D2B79F5
        var t = (state ^ (state >> 15)) &* (state | 1)
        t ^= t &+ ((t ^ (t >> 7)) &* (t | 61))
        let value = t ^ (t >> 14)
        return CGFloat(value) / 4_294_967_296.0
    }

    static func fnv1a(_ str: String) -> UInt32 {
        var h: UInt32 = 2_166_136_261
        for byte in str.utf8 {
            h ^= UInt32(byte)
            h = h &* 16_777_619
        }
        return h
    }

    private static let utcMonthNames: [String] = [
        "JAN", "FEB", "MAR", "APR", "MAY", "JUN",
        "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"
    ]

    static func isValidDateKey(_ s: String) -> Bool {
        guard s.count == 10 else { return false }
        let parts = s.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]),
              (1...12).contains(m), (1...31).contains(d) else { return false }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        guard let dt = cal.date(from: DateComponents(year: y, month: m, day: d)) else { return false }
        let check = cal.dateComponents([.year, .month, .day], from: dt)
        guard check.year == y && check.month == m && check.day == d else { return false }
        return s >= "2026-12-01" && s <= dateKey()
    }

    static func isWithinUtcMidnightGrace() -> Bool {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let comps = cal.dateComponents([.hour, .minute], from: Date())
        return (comps.hour ?? 1) == 0 && (comps.minute ?? 60) < 15
    }

    static func isDailyStreakDate(_ dk: String) -> Bool {
        let today = dateKey()
        if dk == today { return true }
        return dk == dateKey(offsetDays: -1) && isWithinUtcMidnightGrace()
    }

    static func date(from dateKey: String) -> Date? {
        guard isValidDateKey(dateKey) else { return nil }
        let parts = dateKey.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return cal.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    static func dateKey(offsetDays: Int = 0) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let date = cal.date(byAdding: .day, value: offsetDays, to: Date()) ?? Date()
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    static func puzzleNumber(for dateKey: String? = nil) -> Int {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let epoch = cal.date(from: DateComponents(year: 2026, month: 12, day: 1)) ?? Date()
        let target = dateKey.flatMap(date(from:)) ?? cal.startOfDay(for: Date())
        let days = cal.dateComponents([.day], from: epoch, to: target).day ?? 0
        return max(1, days + 1)
    }

    static func niceDate(for dateKey: String? = nil) -> String {
        let dt = dateKey.flatMap(date(from:)) ?? Date()
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let comps = cal.dateComponents([.year, .month, .day], from: dt)
        let monthIdx = max(1, min(12, comps.month ?? 1)) - 1
        return "\(utcMonthNames[monthIdx]) \(comps.day ?? 1), \(comps.year ?? 2026)"
    }
}

enum ResultCardBuilder {
    static func plural(_ n: Int, _ singular: String, _ pluralWord: String) -> String {
        "\(n) \(n == 1 ? singular : pluralWord)"
    }

    static func verticalSilhouette(from tower: [SlabRecord]) -> String {
        let slabs = Array(tower.dropFirst())
        guard !slabs.isEmpty else { return "🟫" }
        let rowCount = min(5, slabs.count)
        var rows: [String] = []
        for r in stride(from: rowCount - 1, through: 0, by: -1) {
            let start = (r * slabs.count) / rowCount
            let end = max(start + 1, ((r + 1) * slabs.count) / rowCount)
            let slice = slabs[start..<end]
            var avgRatio: CGFloat = 0
            var hasBalcony = false
            var repKind: SlabKind = .stone
            for sl in slice {
                avgRatio += ((sl.w + sl.d) * 0.5) / 180.0
                if sl.balcony { hasBalcony = true }
                if sl.kind == .keystone { repKind = .keystone }
                else if sl.kind == .fiesta && repKind == .stone { repKind = .fiesta }
                else if sl.kind == .freeze && repKind == .stone { repKind = .freeze }
                else if sl.kind == .arch && repKind == .stone { repKind = .arch }
            }
            avgRatio /= CGFloat(max(1, slice.count))
            let cols = max(1, min(5, Int(round(avgRatio * 5.0))))
            let block: String
            switch repKind {
            case .keystone: block = "🟨"
            case .arch:     block = "🟩"
            case .fiesta:   block = "🟧"
            case .freeze:   block = "🟦"
            case .stone:    block = "🟫"
            }
            rows.append(String(repeating: block, count: cols) + (hasBalcony ? "🌿" : ""))
        }
        return rows.joined(separator: "\n")
    }

    static func build(
        mode: GameMode,
        score: Int,
        stories: Int,
        perfects: Int,
        balconies: Int,
        hotDrops: Int = 0,
        maxStreak: Int = 0,
        dailyStreak: Int,
        dailyAttempt: Int = 1,
        dailyDateKey: String? = nil,
        marks: [RunMark],
        tower: [SlabRecord] = [],
        laurelRank: Int = 0,
        beatTarget: Int = 0,
        beatBy: String = "",
        playerName: String = ""
    ) -> String {
        let isRush = mode == .rush
        let activeDailyDate = (dailyDateKey.flatMap { DailyRNG.isValidDateKey($0) ? $0 : nil }) ?? DailyRNG.dateKey()
        let rushMedal = isRush ? RushMedal.evaluate(score: score).current : nil
        let laurelLabel = !isRush && laurelRank > 0 && laurelRank < LaurelRank.names.count ? LaurelRank.names[laurelRank] : ""
        let trySuffix = dailyAttempt > 1 ? " (Try #\(dailyAttempt))" : ""
        var header = mode == .daily
            ? "TERRACE — Daily #\(DailyRNG.puzzleNumber(for: activeDailyDate))\(trySuffix)"
            : "TERRACE — \(mode.label)"
        if !laurelLabel.isEmpty { header += " (\(laurelLabel))" }

        let rivalLine: String
        if mode != .zen && beatTarget > 0 && score > beatTarget {
            let who = beatBy.isEmpty ? "\(beatTarget)" : "\(beatBy)'s \(beatTarget)"
            rivalLine = "Beat \(who) with \(score) \(score == 1 ? "pt" : "pts")!\n"
        } else {
            rivalLine = ""
        }

        let titleLabel = isRush ? (rushMedal?.name ?? "Rush 25") : "The \(MonumentTier.name(for: stories))"
        let silhouette = tower.count > 1 ? verticalSilhouette(from: tower) : (marks.isEmpty ? "🟫" : marks.suffix(12).map(\.rawValue).joined())

        var stats = ["\(titleLabel) — \(score) \(score == 1 ? "pt" : "pts")", plural(stories, "story", "stories"), "\(perfects) perfect"]
        if hotDrops > 0 { stats.append(plural(hotDrops, "hot drop", "hot drops")) }
        if mode.hasArches && balconies > 0 { stats.append(plural(balconies, "balcony", "balconies")) }
        if mode == .pure && maxStreak > 0 { stats.append("\(maxStreak) max streak") }
        if mode == .daily && DailyRNG.isDailyStreakDate(activeDailyDate) && dailyStreak > 0 { stats.append("\(dailyStreak)d streak") }

        if mode == .zen || score <= 0 {
            return "\(header)\n\(rivalLine)\(stats.joined(separator: " / "))\n\(silhouette)"
        }

        var comps = URLComponents(string: "https://tafokints.github.io/terrace/")!
        var items: [URLQueryItem] = [
            URLQueryItem(name: "mode", value: mode.rawValue),
            URLQueryItem(name: "beat", value: "\(score)"),
            URLQueryItem(name: "h", value: "\(stories)")
        ]
        if mode == .daily {
            items.append(URLQueryItem(name: "d", value: activeDailyDate))
        }
        let cleanName = playerName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanName.isEmpty {
            items.append(URLQueryItem(name: "by", value: cleanName))
        }
        comps.queryItems = items
        let link = comps.url?.absoluteString ?? "https://tafokints.github.io/terrace/?mode=\(mode.rawValue)&beat=\(score)&h=\(stories)"

        return "\(header)\n\(rivalLine)\(stats.joined(separator: " / "))\n\(silhouette)\nCan you beat \(score)?\n\(link)"
    }
}
