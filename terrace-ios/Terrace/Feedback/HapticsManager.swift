import CoreHaptics
import UIKit

/// Native Core Haptics & Taptic Engine manager with full gameplay + tactile UI choreography.
@MainActor
final class HapticsManager {
    static let shared = HapticsManager()

    private var engine: CHHapticEngine?
    private var engineNeedsStart = true
    private let hardwareSupportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    private let softImpact = UIImpactFeedbackGenerator(style: .soft)
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let selectionGen = UISelectionFeedbackGenerator()
    private let notifyGen = UINotificationFeedbackGenerator()

    private init() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleForeground),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        prepare()
    }

    @objc nonisolated private func handleForeground() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.engineNeedsStart = true
            guard PersistenceManager.shared.hapticsEnabled else { return }
            if self.engine == nil {
                self.prepare()
                return
            }
            self.softImpact.prepare()
            self.lightImpact.prepare()
            self.mediumImpact.prepare()
            self.rigidImpact.prepare()
            self.selectionGen.prepare()
            self.notifyGen.prepare()
            self.ensureEngineRunning()
        }
    }

    var supportsHaptics: Bool { hardwareSupportsHaptics }

    func prepare() {
        guard PersistenceManager.shared.hapticsEnabled else { return }
        softImpact.prepare()
        lightImpact.prepare()
        mediumImpact.prepare()
        rigidImpact.prepare()
        selectionGen.prepare()
        notifyGen.prepare()

        guard supportsHaptics else { return }
        if engine == nil {
            do {
                let eng = try CHHapticEngine()
                eng.playsHapticsOnly = true
                eng.isAutoShutdownEnabled = true
                eng.resetHandler = { [weak self] in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        self.engineNeedsStart = true
                        guard PersistenceManager.shared.hapticsEnabled,
                              UIApplication.shared.applicationState == .active else { return }
                        self.ensureEngineRunning()
                    }
                }
                eng.stoppedHandler = { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.engineNeedsStart = true
                    }
                }
                self.engine = eng
            } catch {
                self.engine = nil
            }
        }
        ensureEngineRunning()
    }

    private func ensureEngineRunning() {
        guard engineNeedsStart, let engine else { return }
        do {
            try engine.start()
            engineNeedsStart = false
        } catch {
            engineNeedsStart = true
        }
    }

    // MARK: - Gameplay Haptics

    func playShear(cutRatio: CGFloat) {
        guard PersistenceManager.shared.hapticsEnabled else { return }
        let intensity = Float(min(0.85, max(0.32, 0.36 + cutRatio * 0.44)))
        playTransient(intensity: intensity, sharpness: 0.38, fallback: lightImpact)
    }

    func playPerfect(streak: Int, bloom: Bool) {
        guard PersistenceManager.shared.hapticsEnabled else { return }
        if bloom {
            playPattern([
                (time: 0.0, intensity: 0.65, sharpness: 0.72),
                (time: 0.062, intensity: 0.85, sharpness: 0.88)
            ], fallback: rigidImpact)
        } else {
            let sharpness = Float(min(0.95, 0.58 + Double(streak) * 0.04))
            playTransient(intensity: 0.72, sharpness: sharpness, fallback: mediumImpact)
        }
    }

    func playBalcony(bold: Bool) {
        guard PersistenceManager.shared.hapticsEnabled else { return }
        playPattern([
            (time: 0.0, intensity: 0.60, sharpness: 0.48),
            (time: 0.055, intensity: bold ? 0.88 : 0.70, sharpness: 0.74)
        ], fallback: mediumImpact)
    }

    private var canFireHaptics: Bool {
        PersistenceManager.shared.hapticsEnabled && UIApplication.shared.applicationState == .active
    }

    func playKeystone() {
        guard canFireHaptics else { return }
        playPattern([
            (time: 0.0, intensity: 0.70, sharpness: 0.60),
            (time: 0.055, intensity: 0.82, sharpness: 0.78),
            (time: 0.11, intensity: 0.92, sharpness: 0.92)
        ], fallback: rigidImpact)
    }

    func playGentleBounce() {
        guard canFireHaptics else { return }
        softImpact.impactOccurred(intensity: 0.48)
        softImpact.prepare()
    }

    func playCountdownTick() {
        guard canFireHaptics else { return }
        lightImpact.impactOccurred(intensity: 0.32)
        lightImpact.prepare()
    }

    func playWhiff() {
        guard canFireHaptics else { return }
        notifyGen.notificationOccurred(.warning)
        notifyGen.prepare()
    }

    func playNewBest() {
        guard canFireHaptics else { return }
        notifyGen.notificationOccurred(.success)
        notifyGen.prepare()
    }

    func playGameOver() {
        guard canFireHaptics else { return }
        playPattern([
            (time: 0.0, intensity: 0.55, sharpness: 0.28),
            (time: 0.09, intensity: 0.36, sharpness: 0.18)
        ], fallback: softImpact)
    }

    // MARK: - Emotion-in-the-Controls Haptics

    func playWeightedThud(weightRatio: CGFloat) {
        guard canFireHaptics else { return }
        let w = Float(min(1.4, max(0.2, weightRatio)))
        let intensity = min(0.92, max(0.32, 0.35 + w * 0.42))
        let sharpness = max(0.14, 0.36 - w * 0.14)
        playTransient(intensity: intensity, sharpness: sharpness, fallback: mediumImpact)
    }

    func playCenterPulse(isMist: Bool) {
        guard canFireHaptics else { return }
        if isMist {
            playTransient(intensity: 0.44, sharpness: 0.62, fallback: lightImpact)
        } else {
            selectionGen.selectionChanged()
            selectionGen.prepare()
        }
    }

    func playFocusInhale() {
        guard canFireHaptics else { return }
        playTransient(intensity: 0.38, sharpness: 0.26, fallback: softImpact)
    }

    func playSplitTick(ahead: Bool) {
        guard canFireHaptics else { return }
        if ahead {
            playPattern([
                (time: 0.0, intensity: 0.48, sharpness: 0.68),
                (time: 0.055, intensity: 0.64, sharpness: 0.84)
            ], fallback: lightImpact)
        } else {
            playTransient(intensity: 0.42, sharpness: 0.35, fallback: softImpact)
        }
    }

    func playBlueprintVictory(stars: Int) {
        guard canFireHaptics else { return }
        var pattern: [(time: TimeInterval, intensity: Float, sharpness: Float)] = [
            (time: 0.0, intensity: 0.62, sharpness: 0.65),
            (time: 0.08, intensity: 0.78, sharpness: 0.80)
        ]
        if stars >= 2 {
            pattern.append((time: 0.16, intensity: 0.90, sharpness: 0.92))
        }
        playPattern(pattern, fallback: rigidImpact)
    }

    // MARK: - Tactile UI Click Haptics

    func playUiTab() {
        guard canFireHaptics else { return }
        selectionGen.selectionChanged()
        selectionGen.prepare()
    }

    func playUiStamp() {
        guard canFireHaptics else { return }
        mediumImpact.impactOccurred(intensity: 0.72)
        mediumImpact.prepare()
    }

    func playUiTick() {
        guard canFireHaptics else { return }
        lightImpact.impactOccurred(intensity: 0.52)
        lightImpact.prepare()
    }

    func playUiConfirm() {
        guard canFireHaptics else { return }
        notifyGen.notificationOccurred(.success)
        notifyGen.prepare()
    }

    // MARK: - Core Haptics Helpers

    private func playTransient(intensity: Float, sharpness: Float, fallback: UIImpactFeedbackGenerator) {
        guard canFireHaptics else { return }
        guard let engine, hardwareSupportsHaptics else {
            fallback.impactOccurred(intensity: CGFloat(intensity))
            fallback.prepare()
            return
        }
        ensureEngineRunning()
        guard !engineNeedsStart else {
            fallback.impactOccurred(intensity: CGFloat(intensity))
            fallback.prepare()
            return
        }
        let event = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
            ],
            relativeTime: 0
        )
        do {
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            engineNeedsStart = true
            fallback.impactOccurred(intensity: CGFloat(intensity))
            fallback.prepare()
        }
    }

    private func playPattern(_ taps: [(time: TimeInterval, intensity: Float, sharpness: Float)], fallback: UIImpactFeedbackGenerator) {
        guard canFireHaptics else { return }
        guard let engine, hardwareSupportsHaptics else {
            fallback.impactOccurred()
            fallback.prepare()
            return
        }
        ensureEngineRunning()
        guard !engineNeedsStart else {
            fallback.impactOccurred()
            fallback.prepare()
            return
        }
        let events = taps.map { tap in
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: tap.intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: tap.sharpness)
                ],
                relativeTime: tap.time
            )
        }
        do {
            let pattern = try CHHapticPattern(events: [CHHapticEvent](events), parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            engineNeedsStart = true
            fallback.impactOccurred()
            fallback.prepare()
        }
    }
}
