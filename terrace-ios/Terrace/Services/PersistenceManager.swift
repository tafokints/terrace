import Foundation

/// Persists per-mode high scores, Daily streaks, and 7-day skyline silhouettes across UserDefaults + iCloud KVS.
@MainActor
final class PersistenceManager {
    static let shared = PersistenceManager()
    nonisolated static let cloudDidSyncNotification = Notification.Name("TerraceCloudDidSync")

    private let defaults = UserDefaults.standard
    private let cloud = NSUbiquitousKeyValueStore.default

    private init() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleCloudExternalChange(_:)),
            name: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud
        )
        if iCloudSyncEnabled {
            cloud.synchronize()
            pullCloudIntoLocalCache()
            pruneExpiredDailyCloudKeys()
        }
    }

    @objc nonisolated private func handleCloudExternalChange(_ notification: Notification) {
        let reason = (notification.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int) ?? -1
        let changedKeys = (notification.userInfo?[NSUbiquitousKeyValueStoreChangedKeysKey] as? [String]) ?? []
        Task { @MainActor [weak self] in
            guard let self, self.iCloudSyncEnabled else { return }
            if reason == NSUbiquitousKeyValueStoreQuotaViolationChange {
                self.pruneExpiredDailyCloudKeys()
            }
            if reason == NSUbiquitousKeyValueStoreServerChange
                || reason == NSUbiquitousKeyValueStoreInitialSyncChange
                || reason == NSUbiquitousKeyValueStoreAccountChange {
                self.pullCloudIntoLocalCache()
                if changedKeys.contains("terrace_style_active"),
                   let remoteActive = self.cloud.string(forKey: "terrace_style_active"),
                   self.unlockedStyleIds.contains(remoteActive) {
                    self.defaults.set(remoteActive, forKey: "terrace_style_active")
                }
            }
            NotificationCenter.default.post(name: Self.cloudDidSyncNotification, object: nil)
        }
    }

    /// Snapshots merged iCloud KVS values into UserDefaults so toggling iCloud Sync OFF never wipes synced progress.
    private func pullCloudIntoLocalCache() {
        guard iCloudSyncEnabled else { return }
        var wroteCloud = false
        let nonDailyModes = GameMode.allCases.filter { $0 != .daily }
        let intKeys = [
            "terrace_laurels_total", "terrace_max_stories", "terrace_max_balconies", "terrace_zen_max_stories"
        ] + nonDailyModes.flatMap { ["terrace_best_\($0.rawValue)", "terrace_best_stories_\($0.rawValue)", "terrace_laurel_mode_\($0.rawValue)"] }
        for k in intKeys {
            let localVal = defaults.integer(forKey: k)
            let remoteVal = Int(cloud.longLong(forKey: k))
            let merged = max(localVal, remoteVal)
            if merged > localVal { defaults.set(merged, forKey: k) }
            if merged > remoteVal { cloud.set(Int64(merged), forKey: k); wroteCloud = true }
        }
        let dailyPrefixes = ["terrace_daily_", "terrace_daily_att_", "terrace_daily_stories_", "terrace_laurel_daily_"]
        var dailyKeysToPull: Set<String> = []
        for dk in [DailyRNG.dateKey(), DailyRNG.dateKey(offsetDays: -1)] {
            for p in dailyPrefixes { dailyKeysToPull.insert("\(p)\(dk)") }
        }
        for k in cloud.dictionaryRepresentation.keys {
            for p in dailyPrefixes where k.hasPrefix(p) {
                let suffix = String(k.dropFirst(p.count))
                if DailyRNG.isValidDateKey(suffix) { dailyKeysToPull.insert(k) }
            }
        }
        for k in dailyKeysToPull {
            let localVal = defaults.integer(forKey: k)
            let remoteVal = Int(cloud.longLong(forKey: k))
            let merged = max(localVal, remoteVal)
            if merged > localVal { defaults.set(merged, forKey: k) }
            if merged > remoteVal { cloud.set(Int64(merged), forKey: k); wroteCloud = true }
        }
        let pair = effectiveDailyStreakPair()
        if !pair.lastDate.isEmpty {
            defaults.set(pair.lastDate, forKey: "terrace_daily_last")
            defaults.set(pair.streak, forKey: "terrace_daily_streak")
            let cLast = cloud.string(forKey: "terrace_daily_last") ?? ""
            let cStreak = Int(cloud.longLong(forKey: "terrace_daily_streak"))
            if pair.lastDate > cLast || (pair.lastDate == cLast && pair.streak > cStreak) {
                cloud.set(pair.lastDate, forKey: "terrace_daily_last")
                cloud.set(Int64(pair.streak), forKey: "terrace_daily_streak")
                wroteCloud = true
            }
        }
        let latestGrace = latestDateKey(forKey: "terrace_daily_grace")
        if !latestGrace.isEmpty {
            defaults.set(latestGrace, forKey: "terrace_daily_grace")
            if latestGrace > (cloud.string(forKey: "terrace_daily_grace") ?? "") {
                cloud.set(latestGrace, forKey: "terrace_daily_grace")
                wroteCloud = true
            }
        }

        let mergedStyles = unlockedStyleIds
        defaults.set(mergedStyles, forKey: "terrace_styles_unlocked")
        let remoteStyles = Set(cloud.array(forKey: "terrace_styles_unlocked") as? [String] ?? [])
        if Set(mergedStyles) != remoteStyles {
            cloud.set(mergedStyles, forKey: "terrace_styles_unlocked")
            wroteCloud = true
        }
        if defaults.string(forKey: "terrace_style_active") == nil,
           let remoteActive = cloud.string(forKey: "terrace_style_active"),
           mergedStyles.contains(remoteActive) {
            defaults.set(remoteActive, forKey: "terrace_style_active")
        }
        let mergedSkyline = loadSkyline()
        if !mergedSkyline.isEmpty, let encoded = try? JSONEncoder().encode(mergedSkyline) {
            defaults.set(encoded, forKey: "terrace_skyline_v1")
            if cloud.data(forKey: "terrace_skyline_v1") != encoded {
                cloud.set(encoded, forKey: "terrace_skyline_v1")
                wroteCloud = true
            }
        }
        if wroteCloud { cloud.synchronize() }
        recomputeTotalLaurels()
    }

    /// Recomputes total laurels from merged per-mode and per-day keys so concurrent offline earnings across devices never undercount.
    private func recomputeTotalLaurels() {
        var computed = 0
        for mode in GameMode.allCases where mode != .daily && mode != .zen {
            computed += max(0, defaults.integer(forKey: "terrace_laurel_mode_\(mode.rawValue)"))
        }
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("terrace_laurel_daily_") {
            let suffix = String(key.dropFirst("terrace_laurel_daily_".count))
            if DailyRNG.isValidDateKey(suffix) {
                computed += max(0, defaults.integer(forKey: key))
            }
        }
        let storedTotal = max(defaults.integer(forKey: "terrace_laurels_total"), cloudInt(forKey: "terrace_laurels_total"))
        let merged = max(computed, storedTotal)
        if merged > defaults.integer(forKey: "terrace_laurels_total") {
            defaults.set(merged, forKey: "terrace_laurels_total")
        }
        if iCloudSyncEnabled && merged > Int(cloud.longLong(forKey: "terrace_laurels_total")) {
            cloud.set(Int64(merged), forKey: "terrace_laurels_total")
            cloud.synchronize()
        }
        recomputeUnlockedStyles()
    }

    private func recomputeUnlockedStyles() {
        let maxStories = max(defaults.integer(forKey: "terrace_max_stories"), cloudInt(forKey: "terrace_max_stories"))
        let maxBalconies = max(defaults.integer(forKey: "terrace_max_balconies"), cloudInt(forKey: "terrace_max_balconies"))
        let zenMaxStories = max(defaults.integer(forKey: "terrace_zen_max_stories"), cloudInt(forKey: "terrace_zen_max_stories"))
        let laurels = totalLaurels
        let rushBest = bestScore(for: .rush)
        var unlocked = unlockedStyleIds
        var added = false
        func ensure(_ id: String, _ cond: Bool) {
            if cond && !unlocked.contains(id) {
                unlocked.append(id)
                added = true
            }
        }
        ensure("santorini", maxStories >= 10 || laurels >= 1)
        ensure("provence", laurels >= 2 || maxBalconies >= 3)
        ensure("kyoto", rushBest >= 80 || laurels >= 4 || zenMaxStories >= 15)
        ensure("citrus", maxStories >= 20 || laurels >= 6)
        ensure("marrakech", maxStories >= 30 || laurels >= 9)
        if added {
            unlockedStyleIds = unlocked
        }
    }

    /// Pushes local UserDefaults progress up to iCloud KVS when the user re-enables iCloud Sync.
    private func pushLocalProgressToCloud() {
        guard iCloudSyncEnabled else { return }
        recomputeTotalLaurels()
        let nonDailyModes = GameMode.allCases.filter { $0 != .daily }
        let intKeys = [
            "terrace_laurels_total", "terrace_max_stories", "terrace_max_balconies", "terrace_zen_max_stories"
        ] + nonDailyModes.flatMap { ["terrace_best_\($0.rawValue)", "terrace_best_stories_\($0.rawValue)", "terrace_laurel_mode_\($0.rawValue)"] }
        for k in intKeys {
            let merged = max(defaults.integer(forKey: k), Int(cloud.longLong(forKey: k)))
            if merged > 0 { cloud.set(Int64(merged), forKey: k) }
        }
        let cutoffDate = DailyRNG.dateKey(offsetDays: -14)
        let dailyPrefixes = ["terrace_daily_", "terrace_daily_att_", "terrace_daily_stories_", "terrace_laurel_daily_"]
        for k in defaults.dictionaryRepresentation().keys {
            for p in dailyPrefixes where k.hasPrefix(p) {
                let suffix = String(k.dropFirst(p.count))
                if DailyRNG.isValidDateKey(suffix) && suffix >= cutoffDate {
                    let merged = max(defaults.integer(forKey: k), Int(cloud.longLong(forKey: k)))
                    if merged > 0 { cloud.set(Int64(merged), forKey: k) }
                }
            }
        }
        let pair = effectiveDailyStreakPair()
        if !pair.lastDate.isEmpty {
            cloud.set(pair.lastDate, forKey: "terrace_daily_last")
            cloud.set(Int64(pair.streak), forKey: "terrace_daily_streak")
        }
        let latestGrace = latestDateKey(forKey: "terrace_daily_grace")
        if !latestGrace.isEmpty { cloud.set(latestGrace, forKey: "terrace_daily_grace") }
        cloud.set(unlockedStyleIds, forKey: "terrace_styles_unlocked")
        cloud.set(activeStyleId, forKey: "terrace_style_active")
        let mergedSkyline = loadSkyline()
        if !mergedSkyline.isEmpty, let encoded = try? JSONEncoder().encode(mergedSkyline) {
            cloud.set(encoded, forKey: "terrace_skyline_v1")
        }
        cloud.synchronize()
    }

    private func pruneExpiredDailyCloudKeys() {
        guard iCloudSyncEnabled else { return }
        let cutoffDate = DailyRNG.dateKey(offsetDays: -14)
        let prefixes = ["terrace_daily_", "terrace_daily_att_", "terrace_daily_stories_", "terrace_laurel_daily_"]
        var removedAny = false
        for key in cloud.dictionaryRepresentation.keys {
            for prefix in prefixes where key.hasPrefix(prefix) {
                let suffix = String(key.dropFirst(prefix.count))
                if DailyRNG.isValidDateKey(suffix) && suffix < cutoffDate {
                    cloud.removeObject(forKey: key)
                    removedAny = true
                }
            }
        }
        if removedAny {
            cloud.synchronize()
        }
    }

    private func latestDateKey(forKey key: String) -> String {
        let rawLocal = defaults.string(forKey: key) ?? ""
        let local = DailyRNG.isValidDateKey(rawLocal) ? rawLocal : ""
        guard iCloudSyncEnabled else { return local }
        let rawRemote = cloud.string(forKey: key) ?? ""
        let remote = DailyRNG.isValidDateKey(rawRemote) ? rawRemote : ""
        return max(local, remote)
    }

    private func cloudInt(forKey key: String) -> Int {
        guard iCloudSyncEnabled else { return 0 }
        return Int(cloud.longLong(forKey: key))
    }

    var iCloudSyncEnabled: Bool {
        get { defaults.object(forKey: "terrace_icloud_sync") as? Bool ?? true }
        set {
            if !newValue && iCloudSyncEnabled {
                // Preserve already-synced cloud progress locally before pausing sync
                pullCloudIntoLocalCache()
            }
            defaults.set(newValue, forKey: "terrace_icloud_sync")
            if newValue {
                cloud.synchronize()
                pullCloudIntoLocalCache()
                pushLocalProgressToCloud()
                pruneExpiredDailyCloudKeys()
            }
        }
    }

    var isMuted: Bool {
        get { defaults.bool(forKey: "terrace_muted") }
        set { defaults.set(newValue, forKey: "terrace_muted") }
    }

    var selectedMode: GameMode {
        get {
            let raw = defaults.string(forKey: "terrace_mode") ?? ""
            let parsed = GameMode(rawValue: raw) ?? .monument
            return parsed == .level ? .monument : parsed
        }
        set {
            guard newValue != .level else { return }
            defaults.set(newValue.rawValue, forKey: "terrace_mode")
        }
    }

    var monumentZenEnabled: Bool {
        get { defaults.bool(forKey: "terrace_monument_zen") }
        set { defaults.set(newValue, forKey: "terrace_monument_zen") }
    }

    var monumentPureEnabled: Bool {
        get { defaults.bool(forKey: "terrace_monument_pure") }
        set { defaults.set(newValue, forKey: "terrace_monument_pure") }
    }

    var ambienceEnabled: Bool {
        get { defaults.object(forKey: "terrace_pref_pad") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "terrace_pref_pad") }
    }

    var hapticsEnabled: Bool {
        get { defaults.object(forKey: "terrace_pref_haptics") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "terrace_pref_haptics") }
    }

    var shapesEnabled: Bool {
        get { defaults.object(forKey: "terrace_pref_shapes") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "terrace_pref_shapes") }
    }

    var playerNickname: String {
        get { defaults.string(forKey: "terrace_player_name") ?? "" }
        set {
            let filtered = String(newValue.precomposedStringWithCanonicalMapping.filter { ch in
                ch.unicodeScalars.count == 1 && (ch.isLetter || ch.isNumber || ch == " " || ch == "_" || ch == "-" || ch == ".")
            }.prefix(14))
            defaults.set(filtered.trimmingCharacters(in: .whitespaces), forKey: "terrace_player_name")
        }
    }

    /// "" = follow system, "light" = Morning, "dark" = Dusk
    var themePreference: String {
        get { defaults.string(forKey: "terrace_theme_pref") ?? "" }
        set { defaults.set(newValue, forKey: "terrace_theme_pref") }
    }

    var hasSeenTapHint: Bool {
        get { defaults.bool(forKey: "terrace_seen_tap") }
        set { defaults.set(newValue, forKey: "terrace_seen_tap") }
    }

    var hasSeenArchHint: Bool {
        get { defaults.bool(forKey: "terrace_seen_arch") }
        set { defaults.set(newValue, forKey: "terrace_seen_arch") }
    }

    var hasSeenHotHint: Bool {
        get { defaults.bool(forKey: "terrace_seen_hot") }
        set { defaults.set(newValue, forKey: "terrace_seen_hot") }
    }

    var hasSeenRushHint: Bool {
        get { defaults.bool(forKey: "terrace_seen_rush") }
        set { defaults.set(newValue, forKey: "terrace_seen_rush") }
    }

    // MARK: - Architectural Styles & Courtyard Laurels (Synced with iCloud KVS)

    private static let validStyleIds: Set<String> = Set(ArchitecturalStyle.all.map(\.id))

    var unlockedStyleIds: [String] {
        get {
            let local = defaults.stringArray(forKey: "terrace_styles_unlocked") ?? ["amalfi"]
            let remote = iCloudSyncEnabled ? ((cloud.array(forKey: "terrace_styles_unlocked") as? [String]) ?? []) : []
            var merged = ["amalfi"]
            for id in local + remote where Self.validStyleIds.contains(id) && !merged.contains(id) {
                merged.append(id)
            }
            return merged
        }
        set {
            var cleaned = ["amalfi"]
            for id in newValue where Self.validStyleIds.contains(id) && !cleaned.contains(id) {
                cleaned.append(id)
            }
            defaults.set(cleaned, forKey: "terrace_styles_unlocked")
            if iCloudSyncEnabled {
                cloud.set(cleaned, forKey: "terrace_styles_unlocked")
                cloud.synchronize()
            }
        }
    }

    var activeStyleId: String {
        get {
            let id = defaults.string(forKey: "terrace_style_active")
                ?? (iCloudSyncEnabled ? cloud.string(forKey: "terrace_style_active") : nil)
                ?? "amalfi"
            return unlockedStyleIds.contains(id) ? id : "amalfi"
        }
        set {
            guard unlockedStyleIds.contains(newValue) else { return }
            defaults.set(newValue, forKey: "terrace_style_active")
            if iCloudSyncEnabled {
                cloud.set(newValue, forKey: "terrace_style_active")
                cloud.synchronize()
            }
        }
    }

    var unseenStyleUnlock: Bool {
        get { defaults.bool(forKey: "terrace_style_unseen") }
        set { defaults.set(newValue, forKey: "terrace_style_unseen") }
    }

    var totalLaurels: Int {
        get { max(defaults.integer(forKey: "terrace_laurels_total"), cloudInt(forKey: "terrace_laurels_total")) }
        set {
            defaults.set(newValue, forKey: "terrace_laurels_total")
            if iCloudSyncEnabled {
                cloud.set(Int64(newValue), forKey: "terrace_laurels_total")
            }
        }
    }

    var isSiestaGraceArmedToday: Bool {
        isSiestaGraceArmed(for: DailyRNG.dateKey())
    }

    func isSiestaGraceArmed(for dateKey: String) -> Bool {
        guard DailyRNG.isDailyStreakDate(dateKey) else { return false }
        return latestDateKey(forKey: "terrace_daily_grace") == dateKey
    }

    // MARK: - Mid-Run Tower Persistence (Continue Tower)

    private func parseSavedRun(forKey key: String, matchingDailyDate: String?) -> SavedRunSnapshot? {
        guard let data = defaults.data(forKey: key),
              let snap = try? JSONDecoder().decode(SavedRunSnapshot.self, from: data),
              snap.slabs.count >= 2,
              snap.slabs.count <= 2_500,
              snap.stories >= 1,
              snap.stories < snap.slabs.count,
              snap.score >= 0,
              snap.score <= 9_999_999,
              snap.perfects >= 0 && snap.perfects <= snap.stories,
              snap.balconies >= 0 && snap.balconies <= snap.stories,
              snap.streak >= 0 && snap.streak <= snap.stories,
              snap.maxStreak >= 0 && snap.maxStreak <= snap.stories,
              snap.hotDrops >= 0 && snap.hotDrops <= snap.stories,
              snap.runStartBest >= 0 && snap.runStartBest <= 9_999_999,
              snap.counterbalanceChain >= 0 && snap.counterbalanceChain <= snap.stories,
              snap.pendingCantileverLevel.map({ $0 >= 0 && $0 < 5_000 }) ?? true,
              snap.paletteOffset >= 0,
              snap.paletteOffset < 10_000,
              snap.hotChain >= 0,
              snap.hotChain <= 20,
              snap.mode.rushSeconds <= 0 else {
            return nil
        }
        let expectedDailyDate = (matchingDailyDate.flatMap { DailyRNG.isValidDateKey($0) ? $0 : nil }) ?? DailyRNG.dateKey()
        if snap.mode == .daily {
            let matchesExpected = snap.dailyDateKey == expectedDailyDate
            let matchesGrace = expectedDailyDate == DailyRNG.dateKey() && DailyRNG.isDailyStreakDate(snap.dailyDateKey)
            if !matchesExpected && !matchesGrace {
                return nil
            }
        }
        let validSlabs = snap.slabs.allSatisfy {
            $0.level >= 0 && $0.level < 5_000 &&
            $0.x.isFinite && abs($0.x) <= 5_000 &&
            $0.y.isFinite && abs($0.y) <= 500_000 &&
            $0.z.isFinite && abs($0.z) <= 5_000 &&
            $0.w.isFinite && $0.d.isFinite &&
            $0.overhangAmt.isFinite && $0.overhangAmt >= 0 && $0.overhangAmt <= 220 &&
            $0.w >= 4 && $0.d >= 4 && $0.w <= 220 && $0.d <= 220
        }
        guard validSlabs else { return nil }
        return snap
    }

    private func savedRunKey(for mode: GameMode) -> String? {
        switch mode {
        case .monument:                 return "terrace_saved_run_v1"
        case .daily:                    return "terrace_saved_daily_v1"
        case .pure:                     return "terrace_saved_pure_v1"
        case .zen:                      return "terrace_saved_zen_v1"
        case .rush, .timeattack, .level: return nil
        }
    }

    func migrateLegacySavedRuns() {
        guard let data = defaults.data(forKey: "terrace_saved_run_v1"),
              let snap = try? JSONDecoder().decode(SavedRunSnapshot.self, from: data),
              snap.mode != .monument else { return }
        if let destKey = savedRunKey(for: snap.mode), defaults.data(forKey: destKey) == nil {
            defaults.set(data, forKey: destKey)
        }
        defaults.removeObject(forKey: "terrace_saved_run_v1")
    }

    func loadSavedRun(matchingDailyDate: String? = nil, preferredMode: GameMode? = nil) -> SavedRunSnapshot? {
        migrateLegacySavedRuns()
        guard let targetMode = preferredMode else {
            return parseSavedRun(forKey: "terrace_saved_run_v1", matchingDailyDate: matchingDailyDate)
        }
        guard let key = savedRunKey(for: targetMode),
              let snap = parseSavedRun(forKey: key, matchingDailyDate: matchingDailyDate),
              snap.mode == targetMode else { return nil }
        return snap
    }

    @discardableResult
    func saveActiveRun(_ snap: SavedRunSnapshot) -> Bool {
        guard snap.mode.rushSeconds <= 0, snap.stories >= 1,
              let targetKey = savedRunKey(for: snap.mode) else { return false }
        migrateLegacySavedRuns()
        let todayKey = DailyRNG.dateKey()
        if snap.mode == .daily {
            guard DailyRNG.isDailyStreakDate(snap.dailyDateKey) else { return false }
            if snap.dailyDateKey != todayKey,
               let existingData = defaults.data(forKey: targetKey),
               let existing = try? JSONDecoder().decode(SavedRunSnapshot.self, from: existingData),
               existing.mode == .daily && existing.dailyDateKey == todayKey {
                return false
            }
        }
        if let encoded = try? JSONEncoder().encode(snap) {
            defaults.set(encoded, forKey: targetKey)
            return true
        }
        return false
    }

    func clearSavedRun(forKey key: String = "terrace_saved_run_v1") {
        defaults.removeObject(forKey: key)
    }

    @discardableResult
    func purgeExpiredDailySavedRun() -> Bool {
        migrateLegacySavedRuns()
        let key = "terrace_saved_daily_v1"
        guard let data = defaults.data(forKey: key) else { return false }
        guard let snap = try? JSONDecoder().decode(SavedRunSnapshot.self, from: data) else {
            clearSavedRun(forKey: key)
            return true
        }
        if snap.mode != .daily || !DailyRNG.isDailyStreakDate(snap.dailyDateKey) {
            clearSavedRun(forKey: key)
            return true
        }
        return false
    }

    func clearSavedRunIfMatching(mode: GameMode, dailyDateKey: String? = nil) {
        migrateLegacySavedRuns()
        guard let key = savedRunKey(for: mode),
              let data = defaults.data(forKey: key) else { return }
        guard let snap = try? JSONDecoder().decode(SavedRunSnapshot.self, from: data) else {
            clearSavedRun(forKey: key)
            return
        }
        if snap.mode == mode {
            if mode == .daily, let dk = dailyDateKey, !dk.isEmpty, snap.dailyDateKey != dk, DailyRNG.isDailyStreakDate(snap.dailyDateKey) {
                return
            }
            clearSavedRun(forKey: key)
        }
    }

    func resetAllLocalData() {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("terrace_") {
            defaults.removeObject(forKey: key)
        }
        // Pause iCloud Sync after local wipe so cloud scores/laurels never immediately resurrect!
        defaults.set(false, forKey: "terrace_icloud_sync")
    }

    @discardableResult
    func recordLaurelAndUnlocks(
        mode: GameMode,
        score: Int,
        stories: Int,
        balconies: Int,
        cadence: DailyCadenceConfig?,
        dateKey: String? = nil
    ) -> (rank: Int, earnedNewLaurel: Bool, newlyUnlocked: [String]) {
        if mode == .timeattack || mode == .level {
            return (0, false, [])
        }
        let targetDate = (dateKey.flatMap { DailyRNG.isValidDateKey($0) ? $0 : nil }) ?? DailyRNG.dateKey()
        let rank = LaurelRank.compute(mode: mode, score: score, cadence: cadence)
        var earnedNewLaurel = false
        if rank > 0 {
            let key = mode == .daily
                ? "terrace_laurel_daily_\(targetDate)"
                : "terrace_laurel_mode_\(mode.rawValue)"
            let prev = max(defaults.integer(forKey: key), cloudInt(forKey: key))
            if rank > prev {
                defaults.set(rank, forKey: key)
                if iCloudSyncEnabled { cloud.set(Int64(rank), forKey: key) }
                totalLaurels += (rank - prev)
                earnedNewLaurel = true
            }
        }
        var maxStories = max(defaults.integer(forKey: "terrace_max_stories"), cloudInt(forKey: "terrace_max_stories"))
        var maxBalconies = max(defaults.integer(forKey: "terrace_max_balconies"), cloudInt(forKey: "terrace_max_balconies"))
        var zenMaxStories = max(defaults.integer(forKey: "terrace_zen_max_stories"), cloudInt(forKey: "terrace_zen_max_stories"))
        if mode == .zen {
            zenMaxStories = max(zenMaxStories, stories)
            maxBalconies = max(maxBalconies, balconies)
            defaults.set(zenMaxStories, forKey: "terrace_zen_max_stories")
            defaults.set(maxBalconies, forKey: "terrace_max_balconies")
            if iCloudSyncEnabled {
                cloud.set(Int64(zenMaxStories), forKey: "terrace_zen_max_stories")
                cloud.set(Int64(maxBalconies), forKey: "terrace_max_balconies")
            }
        } else if mode != .rush {
            // Rush 25 unlocks Kyoto via its own medal; preserve Monument/Daily/Pure Spire story thresholds
            maxStories = max(maxStories, stories)
            maxBalconies = max(maxBalconies, balconies)
            defaults.set(maxStories, forKey: "terrace_max_stories")
            defaults.set(maxBalconies, forKey: "terrace_max_balconies")
            if iCloudSyncEnabled {
                cloud.set(Int64(maxStories), forKey: "terrace_max_stories")
                cloud.set(Int64(maxBalconies), forKey: "terrace_max_balconies")
            }
        }

        var unlocked = unlockedStyleIds
        var newlyUnlocked: [String] = []
        func tryUnlock(_ id: String, _ cond: Bool) {
            if cond && !unlocked.contains(id) {
                unlocked.append(id)
                newlyUnlocked.append(id)
            }
        }
        tryUnlock("santorini", maxStories >= 10 || totalLaurels >= 1)
        tryUnlock("provence", totalLaurels >= 2 || maxBalconies >= 3)
        tryUnlock("kyoto", bestScore(for: .rush) >= 80 || totalLaurels >= 4 || zenMaxStories >= 15)
        tryUnlock("citrus", maxStories >= 20 || totalLaurels >= 6)
        tryUnlock("marrakech", maxStories >= 30 || totalLaurels >= 9)

        if !newlyUnlocked.isEmpty {
            unlockedStyleIds = unlocked
            unseenStyleUnlock = true
        }
        if iCloudSyncEnabled { cloud.synchronize() }
        return (rank, earnedNewLaurel, newlyUnlocked)
    }

    func bestScore(for mode: GameMode, dateKey: String? = nil) -> Int {
        if mode == .daily {
            let dk = (dateKey.flatMap { DailyRNG.isValidDateKey($0) ? $0 : nil }) ?? DailyRNG.dateKey()
            let key = "terrace_daily_\(dk)"
            return max(defaults.integer(forKey: key), cloudInt(forKey: key))
        }
        let key = "terrace_best_\(mode.rawValue)"
        return max(defaults.integer(forKey: key), cloudInt(forKey: key))
    }

    func bestStories(for mode: GameMode, dateKey: String? = nil) -> Int {
        let dk = (dateKey.flatMap { DailyRNG.isValidDateKey($0) ? $0 : nil }) ?? DailyRNG.dateKey()
        let key = mode == .daily
            ? "terrace_daily_stories_\(dk)"
            : "terrace_best_stories_\(mode.rawValue)"
        return max(defaults.integer(forKey: key), cloudInt(forKey: key))
    }

    @discardableResult
    func recordScore(_ score: Int, stories: Int = 1, for mode: GameMode, dateKey: String? = nil) -> Bool {
        if mode == .daily {
            return recordDailyScore(score, stories: stories, dateKey: dateKey)
        }
        if stories > bestStories(for: mode) {
            let sKey = "terrace_best_stories_\(mode.rawValue)"
            defaults.set(stories, forKey: sKey)
            if iCloudSyncEnabled { cloud.set(Int64(stories), forKey: sKey) }
        }
        let prev = bestScore(for: mode)
        guard score > prev else {
            if iCloudSyncEnabled { cloud.synchronize() }
            return false
        }
        let key = "terrace_best_\(mode.rawValue)"
        defaults.set(score, forKey: key)
        if iCloudSyncEnabled {
            cloud.set(Int64(score), forKey: key)
            cloud.synchronize()
        }
        return true
    }

    /// Pairs (lastDate, streak) per store so a newer reset streak on Device A is never overwritten by a stale higher streak on Device B.
    private func effectiveDailyStreakPair() -> (lastDate: String, streak: Int) {
        let rawLocal = defaults.string(forKey: "terrace_daily_last") ?? ""
        let localDate = DailyRNG.isValidDateKey(rawLocal) ? rawLocal : ""
        let localStreak = localDate.isEmpty ? 0 : max(0, defaults.integer(forKey: "terrace_daily_streak"))
        guard iCloudSyncEnabled else { return (localDate, localStreak) }
        let rawRemote = cloud.string(forKey: "terrace_daily_last") ?? ""
        let remoteDate = DailyRNG.isValidDateKey(rawRemote) ? rawRemote : ""
        let remoteStreak = remoteDate.isEmpty ? 0 : max(0, Int(cloud.longLong(forKey: "terrace_daily_streak")))
        if remoteDate > localDate {
            return (remoteDate, remoteStreak)
        } else if localDate > remoteDate {
            return (localDate, localStreak)
        } else {
            return (localDate, max(localStreak, remoteStreak))
        }
    }

    var dailyStreak: Int {
        let today = DailyRNG.dateKey()
        let yesterday = DailyRNG.dateKey(offsetDays: -1)
        let twoDaysAgo = DailyRNG.dateKey(offsetDays: -2)
        let pair = effectiveDailyStreakPair()
        let lastDate = pair.lastDate
        let graceDate = latestDateKey(forKey: "terrace_daily_grace")
        let graceValid = lastDate == twoDaysAgo && graceDate == twoDaysAgo
        guard lastDate == today || lastDate == yesterday || graceValid else { return 0 }
        return pair.streak
    }

    func dailyAttempts(for dateKey: String) -> Int {
        let key = "terrace_daily_att_\(dateKey)"
        return max(defaults.integer(forKey: key), cloudInt(forKey: key))
    }

    private func recordDailyScore(_ score: Int, stories: Int, dateKey: String? = nil) -> Bool {
        guard stories >= 1 else { return false }
        let withinMidnightGrace = DailyRNG.isWithinUtcMidnightGrace()

        let today = DailyRNG.dateKey()
        let targetDate = (dateKey.flatMap { DailyRNG.isValidDateKey($0) ? $0 : nil }) ?? today
        let yesterday = DailyRNG.dateKey(offsetDays: -1)
        let pair = effectiveDailyStreakPair()
        let lastDate = pair.lastDate
        let graceDate = latestDateKey(forKey: "terrace_daily_grace")

        let eligibleForStreak = targetDate == today || (targetDate == yesterday && withinMidnightGrace)
        if eligibleForStreak && lastDate != targetDate && lastDate != today {
            let prevDay = targetDate == yesterday ? DailyRNG.dateKey(offsetDays: -2) : yesterday
            let twoDaysPrior = targetDate == yesterday ? DailyRNG.dateKey(offsetDays: -3) : DailyRNG.dateKey(offsetDays: -2)
            let hadSiestaGrace = lastDate == twoDaysPrior && graceDate == twoDaysPrior
            let nextStreak = (lastDate == prevDay || hadSiestaGrace) ? pair.streak + 1 : 1
            defaults.set(nextStreak, forKey: "terrace_daily_streak")
            defaults.set(targetDate, forKey: "terrace_daily_last")
            if iCloudSyncEnabled {
                cloud.set(Int64(nextStreak), forKey: "terrace_daily_streak")
                cloud.set(targetDate, forKey: "terrace_daily_last")
            }
        }

        // Grant 1-day Siesta Grace when player earns Olive Laurel+ on today's Daily (never clobbering a newer graceDate)
        let oliveMin = DailyCadenceConfig.forDate(targetDate).oliveThreshold
        if eligibleForStreak && score >= oliveMin && (graceDate.isEmpty || targetDate >= graceDate) {
            defaults.set(targetDate, forKey: "terrace_daily_grace")
            if iCloudSyncEnabled { cloud.set(targetDate, forKey: "terrace_daily_grace") }
        }

        let attKey = "terrace_daily_att_\(targetDate)"
        let nextAtt = dailyAttempts(for: targetDate) + 1
        defaults.set(nextAtt, forKey: attKey)
        if iCloudSyncEnabled { cloud.set(Int64(nextAtt), forKey: attKey) }

        if stories > bestStories(for: .daily, dateKey: targetDate) {
            let sKey = "terrace_daily_stories_\(targetDate)"
            defaults.set(stories, forKey: sKey)
            if iCloudSyncEnabled { cloud.set(Int64(stories), forKey: sKey) }
        }

        let key = "terrace_daily_\(targetDate)"
        let prev = bestScore(for: .daily, dateKey: targetDate)
        let isNew = score > prev
        if isNew {
            defaults.set(score, forKey: key)
            if iCloudSyncEnabled { cloud.set(Int64(score), forKey: key) }
        }
        if iCloudSyncEnabled {
            cloud.synchronize()
            pruneExpiredDailyCloudKeys()
        }
        return isNew
    }

    func loadSkyline() -> [SkylineEntry] {
        let localList: [SkylineEntry] = defaults.data(forKey: "terrace_skyline_v1")
            .flatMap { try? JSONDecoder().decode([SkylineEntry].self, from: $0) } ?? []
        let cloudList: [SkylineEntry] = iCloudSyncEnabled
            ? (cloud.data(forKey: "terrace_skyline_v1").flatMap { try? JSONDecoder().decode([SkylineEntry].self, from: $0) } ?? [])
            : []
        var byDate: [String: SkylineEntry] = [:]
        for rawEntry in localList + cloudList {
            guard DailyRNG.isValidDateKey(rawEntry.date),
                  rawEntry.score >= 0 && rawEntry.score <= 9_999_999,
                  rawEntry.stories >= 0 && rawEntry.stories <= 5_000,
                  !rawEntry.slabs.isEmpty else { continue }
            let cleanSlabs = rawEntry.slabs.prefix(48).map { sl in
                SkylineSlab(
                    x: max(-5_000, min(5_000, sl.x)),
                    z: max(-5_000, min(5_000, sl.z)),
                    w: max(4, min(220, sl.w)),
                    d: max(4, min(220, sl.d)),
                    tag: max(0, min(2, sl.tag))
                )
            }
            let entry = SkylineEntry(date: rawEntry.date, score: rawEntry.score, stories: rawEntry.stories, slabs: cleanSlabs)
            if let existing = byDate[entry.date] {
                if entry.stories > existing.stories || (entry.stories == existing.stories && entry.score > existing.score) {
                    byDate[entry.date] = entry
                }
            } else {
                byDate[entry.date] = entry
            }
        }
        let merged = byDate.values.sorted { $0.date < $1.date }
        return Array(merged.suffix(7))
    }

    func saveTodaySkyline(score: Int, stories: Int, tower: [SlabRecord], dateKey: String? = nil) {
        guard stories >= 4 else { return }
        let targetDate = (dateKey.flatMap { DailyRNG.isValidDateKey($0) ? $0 : nil }) ?? DailyRNG.dateKey()
        var list = loadSkyline()
        if let idx = list.firstIndex(where: { $0.date == targetDate }) {
            let cur = list[idx]
            if cur.stories > stories || (cur.stories == stories && cur.score >= score) {
                return
            }
        }

        var slabs: [SkylineSlab] = []
        if tower.count <= 48 {
            slabs.reserveCapacity(tower.count)
            for s in tower {
                let tag = s.kind == .keystone ? 2 : (s.balcony ? 1 : 0)
                slabs.append(SkylineSlab(x: Int(s.x.rounded()), z: Int(s.z.rounded()), w: Int(s.w.rounded()), d: Int(s.d.rounded()), tag: tag))
            }
        } else {
            slabs.reserveCapacity(48)
            let lastIdx = Double(tower.count - 1)
            for k in 0..<48 {
                let srcIdx = Int((Double(k) * lastIdx / 47.0).rounded())
                let s = tower[min(tower.count - 1, max(0, srcIdx))]
                let tag = s.kind == .keystone ? 2 : (s.balcony ? 1 : 0)
                slabs.append(SkylineSlab(x: Int(s.x.rounded()), z: Int(s.z.rounded()), w: Int(s.w.rounded()), d: Int(s.d.rounded()), tag: tag))
            }
        }

        let entry = SkylineEntry(date: targetDate, score: score, stories: stories, slabs: slabs)
        if let idx = list.firstIndex(where: { $0.date == targetDate }) {
            list[idx] = entry
        } else {
            list.append(entry)
        }

        list.sort { $0.date < $1.date }
        let trimmed = Array(list.suffix(7))
        if let encoded = try? JSONEncoder().encode(trimmed) {
            defaults.set(encoded, forKey: "terrace_skyline_v1")
            if iCloudSyncEnabled {
                cloud.set(encoded, forKey: "terrace_skyline_v1")
                cloud.synchronize()
            }
        }
    }

    // MARK: - Time Attack (Sprint) & Courtyard Blueprints Persistence

    var bestTimeAttack: Double {
        let local = defaults.double(forKey: "terrace_best_time_timeattack")
        let remote = iCloudSyncEnabled ? cloud.double(forKey: "terrace_best_time_timeattack") : 0
        let validLocal = local > 0 ? local : .infinity
        let validRemote = remote > 0 ? remote : .infinity
        let best = min(validLocal, validRemote)
        return best.isFinite ? best : 0
    }

    func setBestTimeAttack(_ seconds: Double) {
        guard seconds > 0 && seconds.isFinite else { return }
        let prev = bestTimeAttack
        guard prev <= 0 || seconds < prev else { return }
        defaults.set(seconds, forKey: "terrace_best_time_timeattack")
        if iCloudSyncEnabled {
            cloud.set(seconds, forKey: "terrace_best_time_timeattack")
            cloud.synchronize()
        }
    }

    var timeAttackSplits: [SprintSplit] {
        get {
            guard let data = defaults.data(forKey: "terrace_splits_timeattack"),
                  let arr = try? JSONDecoder().decode([SprintSplit].self, from: data) else { return [] }
            return arr
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: "terrace_splits_timeattack")
            }
        }
    }

    var blueprintProgress: [String: BlueprintProgressRecord] {
        let local: [String: BlueprintProgressRecord] = defaults.data(forKey: "terrace_blueprints_v1")
            .flatMap { try? JSONDecoder().decode([String: BlueprintProgressRecord].self, from: $0) } ?? [:]
        let remote: [String: BlueprintProgressRecord] = iCloudSyncEnabled
            ? (cloud.data(forKey: "terrace_blueprints_v1").flatMap { try? JSONDecoder().decode([String: BlueprintProgressRecord].self, from: $0) } ?? [:])
            : [:]
        var merged = local
        for (id, rRec) in remote {
            if let lRec = merged[id] {
                let bestT: Double
                if lRec.bestTime > 0 && rRec.bestTime > 0 { bestT = min(lRec.bestTime, rRec.bestTime) }
                else { bestT = max(lRec.bestTime, rRec.bestTime) }
                merged[id] = BlueprintProgressRecord(stars: max(lRec.stars, rRec.stars), bestTime: bestT)
            } else {
                merged[id] = rRec
            }
        }
        return merged
    }

    @discardableResult
    func recordBlueprintClear(levelId: String, stars: Int, elapsed: Double, hasTimeLimit: Bool) -> Bool {
        var map = blueprintProgress
        let prev = map[levelId] ?? BlueprintProgressRecord(stars: 0, bestTime: 0)
        let newStars = max(prev.stars, max(1, min(3, stars)))
        let newBestTime: Double
        if hasTimeLimit && elapsed > 0 {
            newBestTime = prev.bestTime > 0 ? min(prev.bestTime, elapsed) : elapsed
        } else {
            newBestTime = prev.bestTime
        }
        let improved = newStars > prev.stars || (hasTimeLimit && newBestTime > 0 && (prev.bestTime <= 0 || newBestTime < prev.bestTime)) || prev.stars == 0
        map[levelId] = BlueprintProgressRecord(stars: newStars, bestTime: newBestTime)
        if let data = try? JSONEncoder().encode(map) {
            defaults.set(data, forKey: "terrace_blueprints_v1")
            if iCloudSyncEnabled {
                cloud.set(data, forKey: "terrace_blueprints_v1")
                cloud.synchronize()
            }
        }
        return improved
    }

    func blueprintStatsSummary() -> (cleared: Int, stars: Int, total: Int) {
        let map = blueprintProgress
        var cleared = 0
        var stars = 0
        for bp in BlueprintLevel.all {
            if let rec = map[bp.id], rec.stars > 0 {
                cleared += 1
                stars += rec.stars
            }
        }
        return (cleared, stars, BlueprintLevel.all.count)
    }
}
