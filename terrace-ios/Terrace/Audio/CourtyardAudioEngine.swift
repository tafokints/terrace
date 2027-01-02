import AVFoundation
import CoreGraphics
import Foundation

/// Procedural courtyard audio synthesizer using AVAudioEngine.
/// Configured with `.ambient` AVAudioSession + 5ms low-latency IO buffer so it respects the iPhone hardware mute switch and responds instantaneously.
@MainActor
final class CourtyardAudioEngine {
    static let shared = CourtyardAudioEngine()
    static private(set) var hasInitialized = false

    private var engine = AVAudioEngine()
    private var playerPool: [AVAudioPlayerNode]
    private var uiPool: [AVAudioPlayerNode]
    private var busMixer = AVAudioMixerNode()
    private var uiMixer = AVAudioMixerNode()
    private var ambientPlayer = AVAudioPlayerNode()
    private var ambientMixer = AVAudioMixerNode()
    private var reverbNode = AVAudioUnitReverb()
    private var delayNode = AVAudioUnitDelay()
    private var eqNode = AVAudioUnitEQ(numberOfBands: 1)
    private var poolIndex = 0
    private var uiPoolIndex = 0
    private let sampleRate: Double = 44_100
    private let monoFormat: AVAudioFormat
    private let stereoFormat: AVAudioFormat
    private var ambientBuffer: AVAudioPCMBuffer?
    private var ambientDesired = false
    private var ambientStories = 0
    private var ambientZenBoost = false
    private var freezeDucked = false

    // Warm C-major pentatonic capped at C6 (1046.5 Hz) to prevent shrill ear fatigue
    private let pentatonicScale: [Double] = [
        261.63, 293.66, 329.63, 392.00, 440.00,
        523.25, 587.33, 659.25, 783.99, 880.00,
        1046.50
    ]

    // Post-streak-11 sunlit C-Lydian cycle (includes F#4 / F#5, capped <= A5)
    private let lydianCycle: [Double] = [
        329.63, 369.99, 392.00, 440.00, 493.88,
        523.25, 587.33, 659.25, 739.99, 783.99, 880.00
    ]

    var isMuted: Bool {
        didSet {
            PersistenceManager.shared.isMuted = isMuted
            engine.mainMixerNode.outputVolume = isMuted ? 0 : 0.72
            if isMuted {
                idlePauseTask?.cancel()
                idlePauseTask = nil
                ambientRampGen &+= 1
                ambientMixer.outputVolume = 0
                if engine.isRunning {
                    engine.pause()
                }
            } else {
                pausedForRouteUnplug = false
                ensureRunning()
                setAmbientActive(ambientDesired, stories: ambientStories, zenBoost: ambientZenBoost)
            }
        }
    }

    private let synthQueue = DispatchQueue(label: "com.terracegame.audio.synth", qos: .userInitiated)
    private var isBackgrounded = false
    private var isInterrupted = false
    private var pausedForRouteUnplug = false
    private var isPrepared = false
    private var ambientRampGen: UInt64 = 0
    private var idlePauseTask: Task<Void, Never>?
    private var configChangeTask: Task<Void, Never>?
    private var hasConfigChangeObserver = false
    private var bufferCache: [String: AVAudioPCMBuffer] = [:]
    private var bufferCacheOrder: [String] = []
    private let maxCachedBuffers = 180

    nonisolated static let routeUnavailableNotification = Notification.Name("TerraceAudioRouteUnavailable")

    private init() {
        Self.hasInitialized = true
        self.isMuted = PersistenceManager.shared.isMuted
        self.monoFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        self.stereoFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2)!
        self.playerPool = (0..<24).map { _ in AVAudioPlayerNode() }
        self.uiPool = (0..<12).map { _ in AVAudioPlayerNode() }

        // Always configure .ambient + .mixWithOthers even when launched muted so background music/podcasts stay untouched
        configureSession(activate: false)
        buildGraph()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRouteChange(_:)),
            name: AVAudioSession.routeChangeNotification,
            object: nil
        )
        registerEngineConfigObserver()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleMediaServicesReset(_:)),
            name: AVAudioSession.mediaServicesWereResetNotification,
            object: nil
        )
    }

    private func registerEngineConfigObserver() {
        if hasConfigChangeObserver {
            NotificationCenter.default.removeObserver(self, name: .AVAudioEngineConfigurationChange, object: nil)
        }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleConfigurationChange(_:)),
            name: .AVAudioEngineConfigurationChange,
            object: engine
        )
        hasConfigChangeObserver = true
    }

    private func configureSession(activate: Bool = true) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default)
        try? session.setPreferredIOBufferDuration(0.005)
        if activate {
            try? session.setActive(true)
        }
    }

    private func buildGraph() {
        reverbNode.loadFactoryPreset(.mediumHall)
        reverbNode.wetDryMix = 18

        delayNode.delayTime = 0.132
        delayNode.feedback = 16
        delayNode.lowPassCutoff = 2100
        delayNode.wetDryMix = 14

        let band = eqNode.bands[0]
        band.filterType = .lowPass
        band.frequency = freezeDucked
            ? 1650
            : (ambientDesired ? Float(min(3600, max(2600, 2600 + ambientStories * 22))) : 3200)
        band.bypass = false

        engine.attach(busMixer)
        engine.attach(uiMixer)
        engine.attach(reverbNode)
        engine.attach(delayNode)
        engine.attach(eqNode)
        engine.attach(ambientPlayer)
        engine.attach(ambientMixer)

        // Mix all 24 gameplay voices + ambient pad into busMixer BEFORE single-bus reverbNode!
        for node in playerPool {
            engine.attach(node)
            engine.connect(node, to: busMixer, format: monoFormat)
        }
        engine.connect(ambientPlayer, to: ambientMixer, format: monoFormat)
        engine.connect(ambientMixer, to: busMixer, format: stereoFormat)

        engine.connect(busMixer, to: reverbNode, format: stereoFormat)
        engine.connect(reverbNode, to: delayNode, format: stereoFormat)
        engine.connect(delayNode, to: eqNode, format: stereoFormat)
        engine.connect(eqNode, to: engine.mainMixerNode, format: stereoFormat)

        // Dedicated dry bus for <40ms tactile UI clicks & Rush pulses (12 nodes prevent Overtime voice-stealing!)
        for node in uiPool {
            engine.attach(node)
            engine.connect(node, to: uiMixer, format: monoFormat)
        }
        engine.connect(uiMixer, to: engine.mainMixerNode, format: stereoFormat)

        busMixer.outputVolume = 0.84
        uiMixer.outputVolume = 0.86
        ambientMixer.outputVolume = 0
        engine.mainMixerNode.outputVolume = isMuted ? 0 : 0.72
        isPrepared = false

        // Synthesize seamless 6s ambient pad off the main thread once so cold launch stays 120Hz smooth
        if ambientBuffer == nil {
            let sr = sampleRate
            synthQueue.async { [weak self] in
                let samples = Self.synthesizeAmbientPadSamples(sampleRate: sr)
                Task { @MainActor [weak self] in
                    guard let self, let padBuf = self.buildMonoBuffer(from: samples) else { return }
                    self.ambientBuffer = padBuf
                    if self.ambientDesired && !self.isMuted && !self.isBackgrounded && !self.isInterrupted && !self.pausedForRouteUnplug && PersistenceManager.shared.ambienceEnabled {
                        self.ensureRunning()
                    }
                }
            }
        }
    }

    private var isGameplayActive = false

    func setGameplayActive(_ active: Bool) {
        isGameplayActive = active
        if active {
            idlePauseTask?.cancel()
            idlePauseTask = nil
        } else if !ambientDesired || !PersistenceManager.shared.ambienceEnabled {
            pauseWhenIdle(after: 1.8)
        }
    }

    func ensureRunning(clearRouteGuard: Bool = false) {
        guard !isMuted, !isBackgrounded, !isInterrupted else { return }
        if clearRouteGuard {
            pausedForRouteUnplug = false
        } else if pausedForRouteUnplug {
            return
        }
        idlePauseTask?.cancel()
        idlePauseTask = nil
        if !engine.isRunning {
            configureSession(activate: true)
            if !isPrepared {
                engine.prepare()
                isPrepared = true
            }
            try? engine.start()
        }
        if engine.isRunning, ambientDesired, PersistenceManager.shared.ambienceEnabled {
            if !ambientPlayer.isPlaying, let buf = ambientBuffer {
                ambientPlayer.stop()
                ambientPlayer.scheduleBuffer(buf, at: nil, options: .loops, completionHandler: nil)
                ambientPlayer.play()
            }
            if ambientPlayer.isPlaying, ambientMixer.outputVolume < 0.005 {
                rampAmbientVolume(to: ambientZenBoost ? 0.10 : 0.055)
            }
        } else if engine.isRunning && !isGameplayActive && (!ambientDesired || !PersistenceManager.shared.ambienceEnabled) {
            // Re-arm idle pause after UI/Game Over SFX (never during active gameplay) so AVAudioEngine never spins indefinitely when silent
            pauseWhenIdle(after: 1.8)
        }
    }

    func pauseWhenIdle(after delay: TimeInterval = 1.8) {
        idlePauseTask?.cancel()
        idlePauseTask = nil
        guard !isGameplayActive, (!ambientDesired || !PersistenceManager.shared.ambienceEnabled), engine.isRunning else { return }
        let delayMs = Int((delay * 1000).rounded())
        idlePauseTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(delayMs))
            guard !Task.isCancelled, let self, !self.isGameplayActive, (!self.ambientDesired || !PersistenceManager.shared.ambienceEnabled), self.engine.isRunning else { return }
            self.idlePauseTask = nil
            self.ambientRampGen &+= 1
            self.ambientMixer.outputVolume = 0
            if self.ambientPlayer.isPlaying { self.ambientPlayer.stop() }
            self.engine.pause()
        }
    }

    func setAmbientActive(_ active: Bool, stories: Int = 0, zenBoost: Bool = false) {
        ambientDesired = active
        ambientStories = stories
        ambientZenBoost = zenBoost
        let allowPad = active && !isMuted && !isBackgrounded && !isInterrupted && !pausedForRouteUnplug && PersistenceManager.shared.ambienceEnabled
        if allowPad {
            let targetVol: Float = zenBoost ? 0.10 : 0.055
            let wasSilent = ambientMixer.outputVolume < 0.005
            ensureRunning()
            if ambientPlayer.isPlaying && !wasSilent && abs(ambientMixer.outputVolume - targetVol) >= 0.002 {
                rampAmbientVolume(to: targetVol)
            }
            if !freezeDucked {
                eqNode.bands[0].frequency = Float(min(3600, max(2600, 2600 + stories * 22)))
            }
        } else {
            rampAmbientVolume(to: 0)
            if ambientPlayer.isPlaying {
                let stopGen = ambientRampGen
                Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(210))
                    guard let self, self.ambientRampGen == stopGen, (!self.ambientDesired || !PersistenceManager.shared.ambienceEnabled), self.ambientPlayer.isPlaying else { return }
                    self.ambientPlayer.stop()
                }
            }
            if !isGameplayActive && (!active || !PersistenceManager.shared.ambienceEnabled) {
                pauseWhenIdle(after: 1.8)
            }
        }
    }

    private func rampAmbientVolume(to target: Float) {
        ambientRampGen &+= 1
        let gen = ambientRampGen
        let start = ambientMixer.outputVolume
        if abs(target - start) < 0.002 {
            ambientMixer.outputVolume = target
            return
        }
        let steps = 12
        Task { @MainActor [weak self] in
            for i in 1...steps {
                try? await Task.sleep(for: .milliseconds(16))
                guard let self, self.ambientRampGen == gen else { return }
                let frac = Float(i) / Float(steps)
                let allowed = self.ambientDesired && !self.isMuted && !self.isBackgrounded && !self.isInterrupted && !self.pausedForRouteUnplug && PersistenceManager.shared.ambienceEnabled
                let finalTarget: Float = allowed ? (self.ambientZenBoost ? 0.10 : 0.055) : 0
                if abs(finalTarget - target) < 0.005 {
                    self.ambientMixer.outputVolume = start + (target - start) * frac
                }
            }
        }
    }

    func duckForFreeze(_ active: Bool) {
        freezeDucked = active
        if active {
            eqNode.bands[0].frequency = 1650
        } else {
            eqNode.bands[0].frequency = ambientDesired
                ? Float(min(3600, max(2600, 2600 + ambientStories * 22)))
                : 3200
        }
    }

    func pauseForBackground() {
        isBackgrounded = true
        idlePauseTask?.cancel()
        idlePauseTask = nil
        configChangeTask?.cancel()
        configChangeTask = nil
        ambientRampGen &+= 1
        ambientMixer.outputVolume = 0
        if engine.isRunning {
            engine.pause()
        }
    }

    func resumeFromForeground() {
        isBackgrounded = false
        isInterrupted = false
        guard !isMuted, !pausedForRouteUnplug else { return }
        let wantPad = ambientDesired && PersistenceManager.shared.ambienceEnabled
        if isGameplayActive || wantPad {
            ensureRunning(clearRouteGuard: false)
            if wantPad && !freezeDucked {
                eqNode.bands[0].frequency = Float(min(3600, max(2600, 2600 + ambientStories * 22)))
            }
        }
    }

    @objc nonisolated private func handleInterruption(_ notification: Notification) {
        guard let info = notification.userInfo,
              let raw = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
        let optRaw = info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
        Task { @MainActor [weak self] in
            guard let self else { return }
            if type == .began {
                self.isInterrupted = true
                self.idlePauseTask?.cancel()
                self.idlePauseTask = nil
                self.configChangeTask?.cancel()
                self.configChangeTask = nil
                self.ambientRampGen &+= 1
                self.ambientMixer.outputVolume = 0
                if self.engine.isRunning { self.engine.pause() }
            } else if type == .ended {
                self.isInterrupted = false
                let opts = AVAudioSession.InterruptionOptions(rawValue: optRaw)
                if !self.isBackgrounded && !self.isMuted && !self.pausedForRouteUnplug && opts.contains(.shouldResume) {
                    let wantPad = self.ambientDesired && PersistenceManager.shared.ambienceEnabled
                    if self.isGameplayActive || wantPad {
                        self.ensureRunning(clearRouteGuard: false)
                    }
                }
            }
        }
    }

    @objc nonisolated private func handleRouteChange(_ notification: Notification) {
        guard let info = notification.userInfo,
              let raw = info[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: raw) else { return }
        if reason == .oldDeviceUnavailable {
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.pausedForRouteUnplug = true
                self.idlePauseTask?.cancel()
                self.idlePauseTask = nil
                self.configChangeTask?.cancel()
                self.configChangeTask = nil
                self.ambientRampGen &+= 1
                self.ambientMixer.outputVolume = 0
                if self.engine.isRunning { self.engine.pause() }
                NotificationCenter.default.post(name: Self.routeUnavailableNotification, object: nil)
            }
        }
    }

    @objc nonisolated private func handleConfigurationChange(_ notification: Notification) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isPrepared = false
            self.configChangeTask?.cancel()
            self.configChangeTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(60))
                guard !Task.isCancelled, let self, !self.isMuted, !self.isBackgrounded, !self.isInterrupted, !self.pausedForRouteUnplug else { return }
                self.configChangeTask = nil
                let wantPad = self.ambientDesired && PersistenceManager.shared.ambienceEnabled
                if self.isGameplayActive || wantPad {
                    self.engine.prepare()
                    self.isPrepared = true
                    self.ensureRunning(clearRouteGuard: false)
                }
            }
        }
    }

    @objc nonisolated private func handleMediaServicesReset(_ notification: Notification) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.idlePauseTask?.cancel()
            self.idlePauseTask = nil
            self.configChangeTask?.cancel()
            self.configChangeTask = nil
            self.isInterrupted = false
            self.isPrepared = false
            self.ambientRampGen &+= 1
            self.ambientMixer.outputVolume = 0
            self.engine.stop()

            // Per Apple's mediaServicesWereResetNotification contract, dispose orphaned nodes and rebuild AVAudioEngine from scratch
            self.engine = AVAudioEngine()
            self.playerPool = (0..<24).map { _ in AVAudioPlayerNode() }
            self.uiPool = (0..<12).map { _ in AVAudioPlayerNode() }
            self.busMixer = AVAudioMixerNode()
            self.uiMixer = AVAudioMixerNode()
            self.ambientPlayer = AVAudioPlayerNode()
            self.ambientMixer = AVAudioMixerNode()
            self.reverbNode = AVAudioUnitReverb()
            self.delayNode = AVAudioUnitDelay()
            self.eqNode = AVAudioUnitEQ(numberOfBands: 1)
            self.poolIndex = 0
            self.uiPoolIndex = 0

            self.configureSession(activate: false)
            self.buildGraph()
            self.registerEngineConfigObserver()
            if !self.isMuted && !self.isBackgrounded && !self.pausedForRouteUnplug {
                let wantPad = self.ambientDesired && PersistenceManager.shared.ambienceEnabled
                if self.isGameplayActive || wantPad {
                    self.ensureRunning(clearRouteGuard: false)
                }
            }
        }
    }

    // MARK: - Gameplay Audio Events

    func playStartPlink() {
        guard !isMuted else { return }
        ensureRunning(clearRouteGuard: true)
        scheduleBuffer(makeMarimbaBuffer(freq: 261.63, duration: 0.30, gain: 0.20, woody: true))
        scheduleBuffer(makeMarimbaBuffer(freq: 392.00, duration: 0.34, gain: 0.11, woody: false), delay: 0.045)
    }

    func playPerfect(streak: Int, bloom: Bool, hotChain: Int = 0, isFrenzy: Bool = false, isRush: Bool = false, isZen: Bool = false) {
        guard !isMuted else { return }
        ensureRunning()
        let inScale = streak <= pentatonicScale.count
        let idx = inScale
            ? max(0, streak - 1)
            : (streak - pentatonicScale.count - 1) % lydianCycle.count
        let freq = inScale ? pentatonicScale[idx] : lydianCycle[idx]

        let fatigueSteps = Double(max(0, streak - 8))
        let gainAtten = pow(10.0, -min(3.8, fatigueSteps * 0.35) / 20.0) * (isZen ? 0.74 : 1.0)
        let partialScale = max(0.06, 0.20 - fatigueSteps * 0.018)
        let baseDur = isRush ? 0.26 : 0.44
        let atk = isZen ? 0.012 : 0.005

        scheduleBuffer(makeMarimbaBuffer(freq: freq, duration: baseDur, gain: 0.24 * gainAtten, woody: true, partialGain: partialScale, attackTime: atk))
        if hotChain == 1 || hotChain == 2 {
            scheduleBuffer(makeClickBuffer(freq: hotChain == 2 ? 2500 : 2050, duration: 0.014, gain: 0.09), dry: true)
        }

        // Consonant scale-degree / octave-folded harmonies (zero unison C6 spikes or clashes!)
        let fifth = freq * 1.5 <= 1046.5 ? freq * 1.5 : (freq * 0.75)
        let third: Double = inScale
            ? (idx + 2 < pentatonicScale.count ? pentatonicScale[idx + 2] : pentatonicScale[max(0, idx - 2)])
            : lydianCycle[(idx + 2) % lydianCycle.count]
        let sparkle = freq * 2.0 <= 1046.5 ? freq * 2.0 : (freq * 0.5)

        if streak >= 3 {
            scheduleBuffer(makeMarimbaBuffer(freq: fifth, duration: baseDur * 0.90, gain: 0.10 * gainAtten, woody: false, attackTime: atk), delay: 0.028)
        }
        if bloom || streak >= 5 {
            scheduleBuffer(makeMarimbaBuffer(freq: third, duration: baseDur * 1.12, gain: 0.10 * gainAtten, woody: false, attackTime: atk), delay: 0.058)
        }
        if isFrenzy {
            scheduleBuffer(makeMarimbaBuffer(freq: sparkle, duration: 0.22, gain: 0.08 * gainAtten, woody: false, attackTime: atk), delay: 0.042)
        }
    }

    func playZenSoftPlacement() {
        guard !isMuted else { return }
        ensureRunning()
        scheduleBuffer(makeMarimbaBuffer(freq: 261.63, duration: 0.34, gain: 0.11, woody: true, attackTime: 0.012))
    }

    func playBalcony(streak: Int, bold: Bool, isZen: Bool = false) {
        guard !isMuted else { return }
        ensureRunning()
        let scale: Double = isZen ? 0.74 : 1.0
        let atk: Double = isZen ? 0.011 : 0.004
        scheduleBuffer(makeClickBuffer(freq: 2600, duration: 0.065, gain: (bold ? 0.08 : 0.055) * scale), dry: true)
        let idx = min(pentatonicScale.count - 4, max(1, streak))
        scheduleBuffer(makeMarimbaBuffer(freq: pentatonicScale[idx], duration: 0.42, gain: 0.22 * scale, woody: true, attackTime: atk))
        scheduleBuffer(makeMarimbaBuffer(freq: pentatonicScale[idx + 2], duration: 0.48, gain: 0.14 * scale, woody: false, attackTime: atk), delay: 0.042)
        scheduleBuffer(makeMarimbaBuffer(freq: pentatonicScale[idx + 3], duration: 0.52, gain: (bold ? 0.14 : 0.10) * scale, woody: false, attackTime: atk), delay: 0.082)
    }

    func playKeystonePerfect(isZen: Bool = false) {
        guard !isMuted else { return }
        ensureRunning()
        let scale: Double = isZen ? 0.74 : 1.0
        let atk: Double = isZen ? 0.011 : 0.004
        scheduleBuffer(makeSubDropBuffer(startFreq: 112, endFreq: 56, duration: 0.16, gain: 0.22 * scale))
        for (i, freq) in [261.63, 392.00, 493.88, 587.33, 659.25].enumerated() {
            scheduleBuffer(makeMarimbaBuffer(freq: freq, duration: 0.52, gain: 0.13 * scale, woody: i == 0, attackTime: atk), delay: Double(i) * 0.032)
        }
    }

    func playKeystoneSheared(cutRatio: CGFloat, isZen: Bool = false) {
        playShear(cutRatio: cutRatio, isZen: isZen)
        guard !isMuted else { return }
        scheduleBuffer(makeMarimbaBuffer(freq: 196.0, duration: 0.20, gain: isZen ? 0.08 : 0.11, woody: false), delay: 0.015)
    }

    func playGentleBounce() {
        guard !isMuted else { return }
        ensureRunning()
        scheduleBuffer(makeMarimbaBuffer(freq: 329.63, duration: 0.36, gain: 0.11, woody: false, attackTime: 0.012))
        scheduleBuffer(makeMarimbaBuffer(freq: 392.00, duration: 0.40, gain: 0.095, woody: false, attackTime: 0.012), delay: 0.07)
    }

    func playShear(cutRatio: CGFloat, isZen: Bool = false) {
        guard !isMuted else { return }
        ensureRunning()
        scheduleBuffer(makeShearBuffer(cutRatio: Double(cutRatio), gainScale: isZen ? 0.72 : 1.0))
    }

    func playCountdownTick(sec: Int, halfBeat: Bool = false) {
        guard !isMuted else { return }
        ensureRunning()
        let freq = halfBeat ? 392.0 : (sec <= 3 ? 523.25 : 440.0)
        let gain = halfBeat ? 0.085 : (sec <= 3 ? 0.14 : 0.11)
        scheduleBuffer(makeMarimbaBuffer(freq: freq, duration: 0.068, gain: gain, woody: true), dry: true)
        if sec <= 4 {
            scheduleBuffer(makeSubDropBuffer(startFreq: 98, endFreq: 58, duration: 0.085, gain: halfBeat ? 0.09 : 0.14), dry: true)
        }
    }

    func playFrenzyIgnite() {
        guard !isMuted else { return }
        ensureRunning()
        scheduleBuffer(makeClickBuffer(freq: 2350, duration: 0.014, gain: 0.12), dry: true)
        scheduleBuffer(makeClickBuffer(freq: 2600, duration: 0.014, gain: 0.12), delay: 0.044, dry: true)
        let notes: [Double] = [523.25, 659.25, 783.99, 1046.50]
        for (i, f) in notes.enumerated() {
            scheduleBuffer(makeMarimbaBuffer(freq: f, duration: 0.28, gain: 0.14, woody: i < 2), delay: Double(i) * 0.036)
        }
    }

    func playFrenzyEnd() {
        guard !isMuted else { return }
        ensureRunning()
        scheduleBuffer(makeMarimbaBuffer(freq: 392.00, duration: 0.22, gain: 0.10, woody: false))
        scheduleBuffer(makeMarimbaBuffer(freq: 293.66, duration: 0.26, gain: 0.09, woody: false), delay: 0.06)
    }

    func playFreezeChime() {
        duckForFreeze(true)
        guard !isMuted else { return }
        ensureRunning()
        let notes: [Double] = [587.33, 783.99, 880.00, 1046.50]
        for (i, f) in notes.enumerated() {
            scheduleBuffer(makeMarimbaBuffer(freq: f, duration: 0.48, gain: 0.11, woody: false), delay: Double(i) * 0.044)
        }
    }

    func playFreezeThaw() {
        duckForFreeze(false)
        guard !isMuted else { return }
        ensureRunning()
        scheduleBuffer(makeMarimbaBuffer(freq: 659.25, duration: 0.18, gain: 0.095, woody: false))
        scheduleBuffer(makeMarimbaBuffer(freq: 880.00, duration: 0.22, gain: 0.085, woody: false), delay: 0.04)
    }

    func playOvertimeDrop() {
        guard !isMuted else { return }
        ensureRunning()
        scheduleBuffer(makeSubDropBuffer(startFreq: 102, endFreq: 62, duration: 0.15, gain: 0.18))
        for (i, f) in [329.63, 493.88, 659.25].enumerated() {
            scheduleBuffer(makeMarimbaBuffer(freq: f, duration: 0.26, gain: 0.14, woody: i == 0), delay: Double(i) * 0.04)
        }
    }

    func playWhiffPenalty() {
        guard !isMuted else { return }
        ensureRunning()
        // Hollow terracotta clunk matching PWA (zero harsh buzz or double-shear snick)
        scheduleBuffer(makeSubDropBuffer(startFreq: 192, endFreq: 86, duration: 0.13, gain: 0.22), dry: true)
        scheduleBuffer(makeClickBuffer(freq: 620, duration: 0.045, gain: 0.08), delay: 0.008, dry: true)
    }

    func playTierCrossing() {
        guard !isMuted else { return }
        ensureRunning()
        scheduleBuffer(makeMarimbaBuffer(freq: 523.25, duration: 0.38, gain: 0.13, woody: false))
        scheduleBuffer(makeMarimbaBuffer(freq: 659.25, duration: 0.44, gain: 0.14, woody: false), delay: 0.06)
    }

    func playNewBestChime() {
        guard !isMuted else { return }
        ensureRunning()
        scheduleBuffer(makeMarimbaBuffer(freq: 659.25, duration: 0.24, gain: 0.14, woody: true))
        scheduleBuffer(makeMarimbaBuffer(freq: 880.00, duration: 0.32, gain: 0.15, woody: false), delay: 0.055)
    }

    func playSolarFeverIgnite() {
        guard !isMuted else { return }
        ensureRunning()
        scheduleBuffer(makeClickBuffer(freq: 2600, duration: 0.036, gain: 0.11), dry: true)
        // Radiant C-Lydian shimmer (C5 -> E5 -> F#5 -> G5 -> B5) distinct from Frenzy
        let notes: [Double] = [523.25, 659.25, 739.99, 783.99, 987.77]
        for (i, f) in notes.enumerated() {
            scheduleBuffer(makeMarimbaBuffer(freq: f, duration: 0.44, gain: 0.14, woody: i < 2), delay: Double(i) * 0.038)
        }
    }

    func playBuzzerBell() {
        guard !isMuted else { return }
        ensureRunning()
        // Authentic minor-3rd bronze courtyard bell (F4 prime, Ab4 tierce, F5 nominal, 2.76x overtone) matching PWA
        scheduleBuffer(makeClickBuffer(freq: 1420, duration: 0.040, gain: 0.11), dry: true)
        scheduleBuffer(makeMarimbaBuffer(freq: 349.23, duration: 0.86, gain: 0.19, woody: true))
        scheduleBuffer(makeMarimbaBuffer(freq: 415.30, duration: 0.68, gain: 0.11, woody: false), delay: 0.008)
        scheduleBuffer(makeMarimbaBuffer(freq: 698.46, duration: 0.52, gain: 0.10, woody: false), delay: 0.010)
        scheduleBuffer(makeMarimbaBuffer(freq: 963.88, duration: 0.36, gain: 0.068, woody: false), delay: 0.006)
    }

    func playChallengeBeat() {
        guard !isMuted else { return }
        ensureRunning()
        // Crisp 5th-to-octave triumph fanfare (G4 -> C5 -> E5 -> G5 -> C6)
        scheduleBuffer(makeClickBuffer(freq: 2300, duration: 0.032, gain: 0.10), dry: true)
        let notes: [Double] = [392.00, 523.25, 659.25, 783.99, 1046.50]
        for (i, f) in notes.enumerated() {
            scheduleBuffer(makeMarimbaBuffer(freq: f, duration: 0.36, gain: 0.14, woody: i == 0 || i == 4), delay: Double(i) * 0.046)
        }
    }

    func playFrenzyPulse(solar: Bool, accent: Bool) {
        guard !isMuted else { return }
        ensureRunning()
        // Warm dry low-mid woodblock/cajon pulse sitting cleanly beneath the marimba register (matching PWA 155–240 Hz)
        let startF: Double = solar ? (accent ? 240.0 : 196.0) : (accent ? 196.0 : 155.0)
        let endF: Double = startF * 0.68
        let gain: Double = accent ? 0.12 : 0.075
        scheduleBuffer(makeSubDropBuffer(startFreq: startF, endFreq: endF, duration: 0.042, gain: gain), dry: true)
        if accent {
            scheduleBuffer(makeClickBuffer(freq: solar ? 1750 : 1450, duration: 0.012, gain: 0.032), dry: true)
        }
    }

    func playGameOver(isNewBest: Bool) {
        guard !isMuted else { return }
        ensureRunning()
        if isNewBest {
            let notes: [Double] = [349.23, 440.00, 523.25, 659.25, 783.99]
            for (i, freq) in notes.enumerated() {
                scheduleBuffer(makeMarimbaBuffer(freq: freq, duration: 0.58, gain: 0.13, woody: i == 0), delay: Double(i) * 0.068)
            }
        } else {
            let notes: [Double] = [329.63, 293.66, 261.63, 196.00]
            for (i, freq) in notes.enumerated() {
                scheduleBuffer(makeMarimbaBuffer(freq: freq, duration: 0.48, gain: 0.11, woody: false, attackTime: 0.012), delay: Double(i) * 0.072)
            }
        }
    }

    // MARK: - Emotion-in-the-Controls, Sprint & Blueprint Audio

    func playWeightedThud(weightRatio: CGFloat) {
        guard !isMuted else { return }
        ensureRunning()
        let w = Double(min(1.4, max(0.2, weightRatio)))
        let startF = 116.0 - (w - 0.5) * 32.0
        let endF = max(44.0, startF * 0.54)
        let gain = min(0.22, max(0.06, 0.08 + w * 0.095))
        scheduleBuffer(makeSubDropBuffer(startFreq: startF, endFreq: endF, duration: 0.125, gain: gain), dry: true)
    }

    func playCenterPulse(isMist: Bool, level: Int) {
        guard !isMuted else { return }
        ensureRunning()
        let idx = max(0, level) % 5
        let baseFreq = pentatonicScale[idx]
        let freq = isMist ? min(880.0, baseFreq * 1.5) : baseFreq
        let gain = isMist ? 0.105 : 0.028
        let dur = isMist ? 0.14 : 0.065
        scheduleBuffer(makeMarimbaBuffer(freq: freq, duration: dur, gain: gain, woody: false, attackTime: 0.008), dry: !isMist)
    }

    func playFocusInhale() {
        guard !isMuted else { return }
        ensureRunning()
        scheduleBuffer(makeMarimbaBuffer(freq: 329.63, duration: 0.22, gain: 0.075, woody: false, attackTime: 0.020))
        scheduleBuffer(makeMarimbaBuffer(freq: 493.88, duration: 0.26, gain: 0.060, woody: false, attackTime: 0.024), delay: 0.04)
    }

    func playSplitTick(ahead: Bool) {
        guard !isMuted else { return }
        ensureRunning()
        if ahead {
            scheduleBuffer(makeMarimbaBuffer(freq: 587.33, duration: 0.16, gain: 0.11, woody: false), dry: true)
            scheduleBuffer(makeMarimbaBuffer(freq: 880.00, duration: 0.22, gain: 0.12, woody: false), delay: 0.048, dry: true)
        } else {
            scheduleBuffer(makeMarimbaBuffer(freq: 440.00, duration: 0.14, gain: 0.095, woody: false), dry: true)
            scheduleBuffer(makeMarimbaBuffer(freq: 392.00, duration: 0.18, gain: 0.085, woody: false), delay: 0.05, dry: true)
        }
    }

    func playBlueprintVictory(stars: Int) {
        guard !isMuted else { return }
        ensureRunning()
        let notes: [Double] = stars >= 3
            ? [261.63, 329.63, 392.00, 523.25, 659.25, 783.99]
            : [261.63, 329.63, 392.00, 523.25]
        for (i, f) in notes.enumerated() {
            scheduleBuffer(makeMarimbaBuffer(freq: f, duration: 0.56, gain: 0.14, woody: i == 0 || i == notes.count - 1), delay: Double(i) * 0.058)
        }
    }

    // MARK: - Quiet Dry Tactile UI Click Foley (< 40ms, zero reverb/delay tail)

    func playUiStamp(semitone: Int = 0, userInitiated: Bool = true) {
        guard !isMuted else { return }
        ensureRunning(clearRouteGuard: userInitiated)
        let clamped = max(-6, min(12, semitone))
        let mult = pow(2.0, Double(clamped) / 12.0)
        scheduleBuffer(makeSubDropBuffer(startFreq: min(1046.5, 210 * mult), endFreq: min(1046.5, 118 * mult), duration: 0.038, gain: 0.16), dry: true)
        scheduleBuffer(makeClickBuffer(freq: min(2600, 1600 * mult), duration: 0.014, gain: 0.055), dry: true)
    }

    func playUiTab(index: Int) {
        guard !isMuted else { return }
        ensureRunning(clearRouteGuard: true)
        let pitches: [Double] = [440.0, 493.88, 523.25, 587.33, 659.25]
        let f = pitches[max(0, index) % pitches.count]
        scheduleBuffer(makeSubDropBuffer(startFreq: f, endFreq: f * 0.88, duration: 0.030, gain: 0.11), dry: true)
    }

    func playUiTick() {
        guard !isMuted else { return }
        ensureRunning(clearRouteGuard: true)
        scheduleBuffer(makeSubDropBuffer(startFreq: 640, endFreq: 410, duration: 0.024, gain: 0.11), dry: true)
    }

    func playUiConfirm() {
        guard !isMuted else { return }
        ensureRunning(clearRouteGuard: true)
        playUiTick()
        scheduleBuffer(makeMarimbaBuffer(freq: 659.25, duration: 0.14, gain: 0.10, woody: false), delay: 0.035)
        scheduleBuffer(makeMarimbaBuffer(freq: 880.00, duration: 0.18, gain: 0.10, woody: false), delay: 0.078)
    }

    // MARK: - Buffer Scheduling & Procedural Synthesis

    private func playScheduledBuffer(_ buffer: AVAudioPCMBuffer, dry: Bool) {
        guard engine.isRunning, !isMuted else { return }
        let node: AVAudioPlayerNode
        if dry {
            node = uiPool[uiPoolIndex]
            uiPoolIndex = (uiPoolIndex + 1) % uiPool.count
        } else {
            node = playerPool[poolIndex]
            poolIndex = (poolIndex + 1) % playerPool.count
        }
        node.stop()
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        node.play()
    }

    private func scheduleBuffer(_ buffer: AVAudioPCMBuffer?, delay: TimeInterval = 0, dry: Bool = false) {
        guard let buffer, engine.isRunning, !isMuted else { return }
        if delay > 0 {
            let delayMs = Int((delay * 1000).rounded())
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(delayMs))
                self?.playScheduledBuffer(buffer, dry: dry)
            }
        } else {
            playScheduledBuffer(buffer, dry: dry)
        }
    }

    private func applyEndRamp(ch: UnsafeMutablePointer<Float>, count: Int) {
        let rampSamples = min(count / 4, Int(sampleRate * 0.004))
        guard rampSamples > 0 else { return }
        for k in 0..<rampSamples {
            let idx = count - 1 - k
            let scale = Float(k) / Float(rampSamples)
            ch[idx] *= scale
        }
    }

    nonisolated private static func synthesizeAmbientPadSamples(sampleRate: Double) -> [Float] {
        // Seamless loop-quantized 6.0s breathing C-maj9 chord (exact integer cycles per 6s -> zero seam or volume dip!)
        let duration = 6.0
        let count = Int(sampleRate * duration)
        var samples = [Float](repeating: 0, count: count)
        let twoPi = 2.0 * Double.pi
        // Quantize each tone to exact integer cycles over 6.0s (< 0.1 Hz drift, mathematically seamless!)
        let fC3 = round(130.81 * duration) / duration
        let fG3 = round(196.00 * duration) / duration
        let fB3 = round(246.94 * duration) / duration
        let fD4 = round(293.66 * duration) / duration
        for i in 0..<count {
            let t = Double(i) / sampleRate
            let breath = 0.78 + 0.22 * sin(twoPi * (1.0 / duration) * t)
            let s = 0.44 * sin(twoPi * fC3 * t)
                + 0.30 * sin(twoPi * fG3 * t)
                + 0.13 * sin(twoPi * fB3 * t)
                + 0.12 * sin(twoPi * fD4 * t)
            samples[i] = Float(s * 0.24 * breath)
        }
        return samples
    }

    private func buildMonoBuffer(from samples: [Float]) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(samples.count)
        guard let buf = AVAudioPCMBuffer(pcmFormat: monoFormat, frameCapacity: frameCount),
              let ch = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = frameCount
        samples.withUnsafeBufferPointer { ptr in
            if let base = ptr.baseAddress {
                ch.update(from: base, count: samples.count)
            }
        }
        return buf
    }

    private func cachedBuffer(forKey key: String) -> AVAudioPCMBuffer? {
        guard let cached = bufferCache[key] else { return nil }
        if let idx = bufferCacheOrder.firstIndex(of: key), idx < bufferCacheOrder.count - 1 {
            bufferCacheOrder.remove(at: idx)
            bufferCacheOrder.append(key)
        }
        return cached
    }

    private func storeCachedBuffer(_ buf: AVAudioPCMBuffer, forKey key: String) {
        if let idx = bufferCacheOrder.firstIndex(of: key) {
            bufferCacheOrder.remove(at: idx)
        }
        bufferCacheOrder.append(key)
        if bufferCacheOrder.count > maxCachedBuffers {
            let oldest = bufferCacheOrder.removeFirst()
            bufferCache.removeValue(forKey: oldest)
        }
        bufferCache[key] = buf
    }

    private func makeMarimbaBuffer(
        freq: Double,
        duration: Double,
        gain: Double,
        woody: Bool,
        partialGain: Double = 0.18,
        attackTime: Double = 0.005
    ) -> AVAudioPCMBuffer? {
        let cacheKey = String(format: "m_%.1f_%.2f_%.2f_%d_%.2f_%.3f", freq, duration, gain, woody ? 1 : 0, partialGain, attackTime)
        if let cached = cachedBuffer(forKey: cacheKey) {
            return cached
        }
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buf = AVAudioPCMBuffer(pcmFormat: monoFormat, frameCapacity: frameCount),
              let ch = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = frameCount

        let f = min(1320.0, freq)
        let twoPi = 2.0 * Double.pi
        var malletLp = 0.0

        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let attack = min(1.0, t / max(0.002, attackTime))
            let env = attack * exp(-t / (duration * 0.28))
            var sample = sin(twoPi * f * t) * env
            if woody {
                // Warm marimba bar 2.76x overtone (capped <= 2.35kHz, no harsh 3.98x partial)
                let partFreq = min(2350.0, f * 2.76)
                let partEnv = min(1.0, t / 0.0025) * exp(-t / 0.020)
                sample += sin(twoPi * partFreq * t) * partEnv * partialGain
                // 8ms felt mallet thud
                if t < 0.009 {
                    let white = Double.random(in: -1.0...1.0)
                    malletLp = malletLp * 0.80 + white * 0.20
                    sample += malletLp * exp(-t / 0.003) * 0.24
                }
            }
            ch[i] = Float(tanh(sample * gain))
        }
        applyEndRamp(ch: ch, count: Int(frameCount))
        storeCachedBuffer(buf, forKey: cacheKey)
        return buf
    }

    private func makeSubDropBuffer(startFreq: Double, endFreq: Double, duration: Double, gain: Double) -> AVAudioPCMBuffer? {
        let cacheKey = String(format: "s_%.0f_%.0f_%.3f_%.2f", startFreq, endFreq, duration, gain)
        if let cached = cachedBuffer(forKey: cacheKey) { return cached }
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buf = AVAudioPCMBuffer(pcmFormat: monoFormat, frameCapacity: frameCount),
              let ch = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = frameCount

        var phase = 0.0
        let twoPi = 2.0 * Double.pi
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let p = t / max(0.001, duration)
            let f = startFreq * pow(max(0.05, endFreq / startFreq), p)
            phase += twoPi * f / sampleRate
            let attack = min(1.0, t / 0.003)
            let env = attack * exp(-t / (duration * 0.34))
            ch[i] = Float(tanh(sin(phase) * env * gain))
        }
        applyEndRamp(ch: ch, count: Int(frameCount))
        storeCachedBuffer(buf, forKey: cacheKey)
        return buf
    }

    private func makeClickBuffer(freq: Double, duration: Double, gain: Double) -> AVAudioPCMBuffer? {
        let cacheKey = String(format: "c_%.0f_%.3f_%.2f", freq, duration, gain)
        if let cached = cachedBuffer(forKey: cacheKey) { return cached }
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buf = AVAudioPCMBuffer(pcmFormat: monoFormat, frameCapacity: frameCount),
              let ch = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = frameCount

        let twoPi = 2.0 * Double.pi
        var lp = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let env = min(1.0, t / 0.0015) * exp(-t / (duration * 0.28))
            let white = Double.random(in: -1.0...1.0)
            lp = lp * 0.55 + white * 0.45
            let tone = sin(twoPi * freq * t) * 0.55 + lp * 0.45
            ch[i] = Float(tanh(tone * env * gain))
        }
        applyEndRamp(ch: ch, count: Int(frameCount))
        storeCachedBuffer(buf, forKey: cacheKey)
        return buf
    }

    private func makeShearBuffer(cutRatio: Double, gainScale: Double = 1.0) -> AVAudioPCMBuffer? {
        let qRatio = (min(1.0, max(0.0, cutRatio)) * 20.0).rounded() / 20.0
        let cacheKey = String(format: "sh_%.2f_%.2f", qRatio, gainScale)
        if let cached = cachedBuffer(forKey: cacheKey) { return cached }
        let duration = 0.14
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buf = AVAudioPCMBuffer(pcmFormat: monoFormat, frameCapacity: frameCount),
              let ch = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = frameCount

        let clamped = qRatio
        let bodyStart = 152.0 - clamped * 44.0
        let bodyEnd = 74.0 - clamped * 20.0
        var phase = 0.0
        var lp = 0.0
        let twoPi = 2.0 * Double.pi
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let p = t / duration
            let f = bodyStart * pow(bodyEnd / bodyStart, p)
            phase += twoPi * f / sampleRate
            let bodyEnv = min(1.0, t / 0.004) * exp(-t / 0.044)
            let body = sin(phase) * bodyEnv * (0.18 + clamped * 0.07)

            let white = Double.random(in: -1.0...1.0)
            lp = lp * 0.62 + white * 0.38
            let snickEnv = t < 0.022 ? min(1.0, t / 0.0015) * exp(-t / 0.007) : 0.0
            let snick = (white - lp) * snickEnv * (0.09 + clamped * 0.05)

            let brushEnv = t > 0.012 ? exp(-(t - 0.012) / (0.032 + clamped * 0.03)) : 0.0
            let brush = lp * brushEnv * (0.045 + clamped * 0.055)

            ch[i] = Float(tanh((body + snick + brush) * gainScale))
        }
        applyEndRamp(ch: ch, count: Int(frameCount))
        storeCachedBuffer(buf, forKey: cacheKey)
        return buf
    }
}
