import Foundation
import CoreGraphics

enum GameMode: String, CaseIterable, Identifiable, Codable {
    case monument
    case daily
    case rush
    case pure
    case zen

    var id: String { rawValue }

    var label: String {
        switch self {
        case .monument: return "Monument"
        case .daily:    return "Daily"
        case .rush:     return "Rush 25"
        case .pure:     return "Pure"
        case .zen:      return "Zen"
        }
    }

    var ctaLabel: String {
        switch self {
        case .monument: return "Build"
        case .daily:    return "Play Daily"
        case .rush:     return "Start Rush"
        case .pure:     return "Play Pure"
        case .zen:      return "Enter Zen"
        }
    }

    var symbolName: String {
        switch self {
        case .monument: return "building.columns.fill"
        case .daily:    return "sun.max.fill"
        case .rush:     return "hourglass"
        case .pure:     return "scope"
        case .zen:      return "leaf.circle.fill"
        }
    }

    var subtitle: String {
        switch self {
        case .monument: return "Tap to stack, overhang pale arches for balconies"
        case .daily:    return "Today’s shared tower, same for everyone"
        case .rush:     return "25s sprint with ×3 Frenzy & Time Freeze"
        case .pure:     return "Precision stacking with rising Perfect streaks"
        case .zen:      return "No-fail calm flow, pause anytime to save"
        }
    }

    var baseSpeed: CGFloat {
        switch self {
        case .monument: return 166
        case .daily:    return 162
        case .rush:     return 290
        case .pure:     return 164
        case .zen:      return 124
        }
    }

    var maxSpeed: CGFloat {
        switch self {
        case .monument: return 306
        case .daily:    return 308
        case .rush:     return 455
        case .pure:     return 325
        case .zen:      return 174
        }
    }

    var tau: CGFloat {
        switch self {
        case .monument: return 34
        case .daily:    return 34
        case .rush:     return 12
        case .pure:     return 29
        case .zen:      return 50
        }
    }

    var perfectRatio: CGFloat {
        switch self {
        case .monument, .daily: return 0.052
        case .rush:             return 0.062
        case .pure:             return 0.048
        case .zen:              return 0.072
        }
    }

    var perfectSeconds: CGFloat {
        switch self {
        case .monument, .daily: return 0.032
        case .rush:             return 0.042
        case .pure:             return 0.030
        case .zen:              return 0.044
        }
    }

    var expandStreak: Int {
        switch self {
        case .rush: return 3
        case .zen:  return 4
        default:    return 5
        }
    }
    var expandGain: CGFloat {
        switch self {
        case .rush: return 16
        case .pure: return 10
        default:    return 12
        }
    }
    var hasArches: Bool { self != .pure && self != .rush }
    var hasStreakBonus: Bool { self == .pure || self == .rush }
    var hasHotDrop: Bool { self != .zen }
    var rushSeconds: Double { self == .rush ? 25 : 0 }
    var overtimeSeconds: Double { self == .rush ? 8 : 0 }
    var minFloor: CGFloat {
        switch self {
        case .zen:  return 42
        case .rush: return 24
        default:    return 7
        }
    }

    var leaderboardID: String? {
        guard self != .zen else { return nil }
        return "io.github.tafokints.terrace.lb.\(rawValue)"
    }

    static let pillarCases: [GameMode] = [.monument, .daily, .rush]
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

enum LaurelRank {
    static let names = ["", "Clay Laurel", "Olive Laurel", "Gilded Laurel", "Cypress Laurel"]

    static func compute(mode: GameMode, score: Int, cadence: DailyCadenceConfig? = nil) -> Int {
        if mode == .zen { return 0 }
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
