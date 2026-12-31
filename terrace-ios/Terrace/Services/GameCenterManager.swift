import GameKit
import SwiftUI
import UIKit

@MainActor
final class GameCenterManager: NSObject, ObservableObject {
    static let shared = GameCenterManager()

    @Published var isAuthenticated = false
    var isPlayingProvider: (@MainActor () -> Bool)?
    private var pendingAuthVC: UIViewController?
    private struct PendingEntry: Codable {
        let score: Int
        let dateKey: String?
    }

    private let pendingKey = "terrace_gc_pending_v1"
    private var pendingSubmissions: [GameMode: PendingEntry] = [:]

    override private init() {
        super.init()
        loadPendingSubmissions()
    }

    private func loadPendingSubmissions() {
        guard let data = UserDefaults.standard.data(forKey: pendingKey),
              let decoded = try? JSONDecoder().decode([String: PendingEntry].self, from: data) else { return }
        var restored: [GameMode: PendingEntry] = [:]
        for (raw, entry) in decoded {
            if let mode = GameMode(rawValue: raw), entry.score > 0 {
                restored[mode] = entry
            }
        }
        pendingSubmissions = restored
    }

    private func savePendingSubmissions() {
        if pendingSubmissions.isEmpty {
            UserDefaults.standard.removeObject(forKey: pendingKey)
            return
        }
        var rawMap: [String: PendingEntry] = [:]
        for (mode, entry) in pendingSubmissions {
            rawMap[mode.rawValue] = entry
        }
        if let data = try? JSONEncoder().encode(rawMap) {
            UserDefaults.standard.set(data, forKey: pendingKey)
        }
    }

    private var didConfigureAuth = false
    private var resetGeneration: UInt64 = 0

    func authenticate() {
        guard !didConfigureAuth else { return }
        didConfigureAuth = true
        GKLocalPlayer.local.authenticateHandler = { [weak self] vc, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let vc {
                    if self.isPlayingProvider?() == true {
                        self.pendingAuthVC = vc
                    } else if let root = Self.presentableRootViewController() {
                        root.present(vc, animated: true)
                        self.pendingAuthVC = nil
                    } else {
                        self.pendingAuthVC = vc
                    }
                } else {
                    self.pendingAuthVC = nil
                }
                let authed = GKLocalPlayer.local.isAuthenticated && error == nil
                self.isAuthenticated = authed
                if authed {
                    self.flushPendingSubmissions()
                }
            }
        }
    }

    func presentPendingAuthIfNeeded() {
        guard isPlayingProvider?() != true,
              let vc = pendingAuthVC,
              let root = Self.presentableRootViewController() else { return }
        pendingAuthVC = nil
        root.present(vc, animated: true)
    }

    private func enqueuePending(score: Int, for mode: GameMode, dateKey: String?) {
        if let existing = pendingSubmissions[mode] {
            if mode == .daily {
                let existingKey = existing.dateKey ?? ""
                let newKey = dateKey ?? ""
                if newKey > existingKey {
                    pendingSubmissions[mode] = PendingEntry(score: score, dateKey: dateKey)
                } else if newKey == existingKey {
                    pendingSubmissions[mode] = PendingEntry(score: max(existing.score, score), dateKey: dateKey)
                }
            } else {
                pendingSubmissions[mode] = PendingEntry(score: max(existing.score, score), dateKey: dateKey)
            }
        } else {
            pendingSubmissions[mode] = PendingEntry(score: score, dateKey: dateKey)
        }
        savePendingSubmissions()
    }

    func submit(score: Int, for mode: GameMode, dateKey: String? = nil) {
        guard let lbID = mode.leaderboardID, score > 0 else { return }
        let today = DailyRNG.dateKey()
        let effectiveDateKey: String? = (mode == .daily) ? (dateKey ?? today) : nil
        if mode == .daily, let dk = effectiveDateKey, dk != today {
            return
        }
        guard GKLocalPlayer.local.isAuthenticated else {
            enqueuePending(score: score, for: mode, dateKey: effectiveDateKey)
            return
        }
        // Merge any previously queued higher score for this mode and pop it before submitting
        var scoreToSubmit = score
        if let queued = pendingSubmissions.removeValue(forKey: mode) {
            if mode == .daily {
                if queued.dateKey == effectiveDateKey {
                    scoreToSubmit = max(scoreToSubmit, queued.score)
                }
            } else {
                scoreToSubmit = max(scoreToSubmit, queued.score)
            }
            savePendingSubmissions()
        }
        if !pendingSubmissions.isEmpty {
            flushPendingSubmissions(excluding: mode)
        }
        let gen = resetGeneration
        let capturedScore = scoreToSubmit
        GKLeaderboard.submitScore(
            capturedScore,
            context: 0,
            player: GKLocalPlayer.local,
            leaderboardIDs: [lbID]
        ) { [weak self] err in
            if err != nil {
                Task { @MainActor [weak self] in
                    guard let self, self.resetGeneration == gen else { return }
                    self.enqueuePending(score: capturedScore, for: mode, dateKey: effectiveDateKey)
                }
            }
        }
    }

    func clearPendingSubmissions() {
        resetGeneration &+= 1
        pendingSubmissions.removeAll()
        UserDefaults.standard.removeObject(forKey: pendingKey)
    }

    func flushPendingSubmissions(excluding skippedMode: GameMode? = nil) {
        guard GKLocalPlayer.local.isAuthenticated, !pendingSubmissions.isEmpty else { return }
        let queued = pendingSubmissions
        let today = DailyRNG.dateKey()
        let gen = resetGeneration
        var mutated = false
        for (mode, entry) in queued {
            if mode == skippedMode { continue }
            pendingSubmissions.removeValue(forKey: mode)
            mutated = true
            if mode == .daily && entry.dateKey != today {
                continue
            }
            guard let lbID = mode.leaderboardID, entry.score > 0 else { continue }
            GKLeaderboard.submitScore(
                entry.score,
                context: 0,
                player: GKLocalPlayer.local,
                leaderboardIDs: [lbID]
            ) { [weak self] err in
                if err != nil {
                    Task { @MainActor [weak self] in
                        guard let self, self.resetGeneration == gen else { return }
                        self.enqueuePending(score: entry.score, for: mode, dateKey: entry.dateKey)
                    }
                }
            }
        }
        if mutated { savePendingSubmissions() }
    }

    func presentLeaderboard(for mode: GameMode) {
        guard let lbID = mode.leaderboardID,
              GKLocalPlayer.local.isAuthenticated,
              let root = Self.presentableRootViewController() else { return }
        flushPendingSubmissions()
        let gcVC = GKGameCenterViewController(
            leaderboardID: lbID,
            playerScope: .global,
            timeScope: mode == .daily ? .today : .allTime
        )
        gcVC.gameCenterDelegate = self
        root.present(gcVC, animated: true)
    }

    /// Returns the foreground-active key window's root VC only when no modal/sheet/popover is currently presented or dismissing.
    static func presentableRootViewController() -> UIViewController? {
        let activeScenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
        guard let root = activeScenes
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)?
            .rootViewController,
              root.presentedViewController == nil,
              !root.isBeingDismissed else {
            return nil
        }
        return root
    }
}

extension GameCenterManager: GKGameCenterControllerDelegate {
    nonisolated func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
        Task { @MainActor in
            gameCenterViewController.dismiss(animated: true)
        }
    }
}
