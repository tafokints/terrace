import Foundation
import UIKit
#if canImport(DeclaredAgeRange)
@preconcurrency import DeclaredAgeRange
#endif

/// Handles 2027 regional age-assurance signal requests (e.g. California AB 1043,
/// Texas SB 2420, Brazil) via Apple's `DeclaredAgeRange` framework on iOS 26.2+.
///
/// TERRACE is a 4+ general-audience game with zero accounts, zero ads, zero chat,
/// and zero third-party analytics. Age brackets are kept strictly in memory for
/// the current session, never written to disk or iCloud, never transmitted off
/// device, and never block 4+ gameplay when declined or unavailable.
@MainActor
final class AgeAssuranceManager {
    static let shared = AgeAssuranceManager()

    enum Status: Equatable, Sendable {
        case unchecked
        case notRequiredInRegion
        case shared(lowerBound: Int?, upperBound: Int?)
        case declined
        case unavailable
    }

    private(set) var status: Status = .unchecked
    private var isChecking: Bool = false
    private var checkTask: Task<Void, Never>?

    /// Matches `GameCenterManager.shared.isPlayingProvider` so age-range sheets
    /// never interrupt an active stacking run, pause screen, or open Folio.
    var isPlayingProvider: (() -> Bool)?

    private init() {}

    /// Checks regional eligibility once per launch session and, when required by
    /// regional law (`isEligibleForAgeFeatures == true`), requests the statutory
    /// age brackets (`<13`, `13–15`, `16–17`, `18+`) via `DeclaredAgeRange`.
    func checkComplianceIfNeeded() {
        guard status == .unchecked, !isChecking else { return }
        if isPlayingProvider?() == true { return }

        #if canImport(DeclaredAgeRange)
        guard #available(iOS 26.2, *) else {
            status = .unavailable
            return
        }
        isChecking = true
        checkTask?.cancel()
        checkTask = Task { @MainActor [weak self] in
            // Allow SwiftUI WindowGroup to attach its root UIViewController on cold start.
            try? await Task.sleep(for: .milliseconds(450))
            guard let self, !Task.isCancelled else { return }
            defer { self.isChecking = false }
            guard self.status == .unchecked, self.isPlayingProvider?() != true else { return }

            do {
                let isEligible = try await AgeRangeService.shared.isEligibleForAgeFeatures
                guard !Task.isCancelled else { return }
                guard isEligible else {
                    self.status = .notRequiredInRegion
                    return
                }
                guard self.isPlayingProvider?() != true else { return }
                guard let presenter = Self.topViewController() else {
                    // Window not ready yet; remain `.unchecked` so next foreground retries.
                    return
                }
                let response = try await AgeRangeService.shared.requestAgeRange(
                    ageGates: 13, 16, 18,
                    in: presenter
                )
                switch response {
                case let .sharing(ageRange):
                    self.status = .shared(
                        lowerBound: ageRange.lowerBound,
                        upperBound: ageRange.upperBound
                    )
                case .declinedSharing:
                    self.status = .declined
                @unknown default:
                    self.status = .unavailable
                }
            } catch {
                // Gracefully degrade on `.notAvailable`, `.invalidRequest`, declined
                // onboarding, or missing sandbox state — 4+ gameplay is never gated.
                self.status = .unavailable
            }
        }
        #else
        status = .unavailable
        #endif
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
        let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow)
            ?? scenes.flatMap(\.windows).first
        var top = window?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}
