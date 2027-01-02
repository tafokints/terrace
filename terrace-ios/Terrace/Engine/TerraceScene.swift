import SpriteKit
import UIKit

/// 120Hz ProMotion GPU-backed SpriteKit scene for TERRACE.
/// Zero per-frame bitmap allocations: sky is a cached 1D GPU gradient texture,
/// placed slabs are built once as vector SKNodes, and active motion/camera/debris run purely on GPU transforms.
final class TerraceScene: SKScene {
    weak var coordinator: GameCoordinator?

    // Layered GPU Scene Graph
    private let skySprite = SKSpriteNode()
    private let starLayer = SKNode()
    private let skylineLayer = SKNode()
    private let worldNode = SKNode()
    private let behindDebrisLayer = SKNode()
    private let pedestalLayer = SKNode()
    private let towerLayer = SKNode()
    private let horizonMarkerLayer = SKNode()
    private let activeLayer = SKNode()
    private let frontDebrisLayer = SKNode()
    private let fxLayer = SKNode()

    private var starNodes: [(node: SKShapeNode, phase: CGFloat, speed: CGFloat)] = []
    private var slabNodes: [SKNode] = []
    private var activeVisualNode: SKNode?
    private var guideShapeNode = SKShapeNode()
    private var guideHaloNode = SKShapeNode()
    private var previewFillNode = SKShapeNode()
    private var secondaryFillNode = SKShapeNode()
    private var previewHaloNode = SKShapeNode()
    private var previewShapeNode = SKShapeNode()
    private var secondaryPreviewNode = SKShapeNode()
    private var archAccentNode = SKShapeNode()
    private var hotGlintNode = SKShapeNode()
    private var mistOverlayNode = SKNode()
    private var centerRippleNode = SKShapeNode()
    private var focusHaloNode = SKShapeNode()
    private var missGhostHaloNode = SKShapeNode()
    private var missGhostNode = SKShapeNode()

    private var lastSkyBucket: Int = -1
    private var lastSkyLight: Bool = false
    private var lastUpdateTime: TimeInterval = 0
    private var time: CGFloat = 0

    // Simulation State
    private var mode: GameMode = .monument
    private var phase: GamePhase = .menu
    private(set) var activeBlueprintIndex: Int = 0
    var activeRunConfig: RunConfig { RunConfig.resolve(mode: mode, blueprintIndex: activeBlueprintIndex) }
    var runBaseW: CGFloat { activeRunConfig.baseW }
    var runBaseD: CGFloat { activeRunConfig.baseD }
    private var savedStyleBeforeLevel: String?? = nil
    private var dailyRNG: DailyRNG?
    private var dailyCadence: DailyCadenceConfig = .today()
    private var paletteOffset: Int = 0
    private var isLightTheme: Bool = false
    private var cachedShapesEnabled: Bool = PersistenceManager.shared.shapesEnabled

    private(set) var tower: [SlabRecord] = []
    private var runMarks: [RunMark] = []
    private var skylineHistory: [SkylineEntry] = []

    private struct ActiveSlab {
        var x: CGFloat
        var y: CGFloat
        var z: CGFloat
        var w: CGFloat
        var d: CGFloat
        var level: Int
        var axisX: Bool
        var dir: CGFloat
        var speed: CGFloat
        var bounces: Int
        var minPos: CGFloat
        var maxPos: CGFloat
        var dropAnim: CGFloat
        var kind: SlabKind
        var isFirstEverArch: Bool = false
    }

    private struct DebrisItem {
        let node: SKNode
        var x, y, z, vx, vy, vz, rot, vrot, age, alpha: CGFloat
    }

    private struct RingItem {
        let node: SKShapeNode
        var x, y, z, w, d, progress: CGFloat
        let gold: Bool
    }

    private struct ParticleItem {
        let node: SKShapeNode
        var x, y, z, vx, vy, vz, life, maxLife: CGFloat
    }

    private struct TapRingItem {
        let node: SKShapeNode
        var progress: CGFloat
    }

    private let tapRingLayer = SKNode()
    private var active: ActiveSlab?
    private var debris: [DebrisItem] = []
    private var rings: [RingItem] = []
    private var particles: [ParticleItem] = []
    private var tapRings: [TapRingItem] = []

    // Telemetry
    private(set) var score: Int = 0
    private(set) var stories: Int = 0
    private(set) var perfects: Int = 0
    private(set) var balconies: Int = 0
    private(set) var streak: Int = 0
    private(set) var maxStreak: Int = 0
    private(set) var hotChain: Int = 0
    private(set) var hotDrops: Int = 0
    private var pendingCantilever: (side: BalconySide, level: Int)? = nil
    private var counterbalanceChain: Int = 0
    private var whiffStreak: Int = 0
    private var totalWhiffs: Int = 0
    private var frenzyCount: Int = 0
    private var freezesTriggered: Int = 0
    private var solarFever: Bool = false
    private var solarFeverCount: Int = 0
    private var solarRefundUsed: Double = 0
    private var debrisZCounter: CGFloat = 0
    private var rushResumeHold: Bool = false
    private var rushAwaitFirstDrop: Bool = false
    private(set) var sprintElapsed: Double = 0
    private var sprintAwaitFirstDrop: Bool = false
    private(set) var sprintSplits: [SprintSplit] = []
    private(set) var sprintCompleted: Bool = false
    private var sprintSplitFlashText: String? = nil
    private var sprintSplitFlashAhead: Bool = true
    private var sprintSplitFlashUntil: TimeInterval = 0
    private(set) var levelWon: Bool = false
    private(set) var levelStars: Int = 0
    private(set) var levelFailReason: String? = nil
    private(set) var focusCharge: CGFloat = 1.0
    private(set) var focusBracing: Bool = false
    private(set) var tension: CGFloat = 0
    private var centerRipple: CGFloat = 0
    private var lastSprintPublishTime: TimeInterval = 0
    private var frenzyPulseTimer: Double = 0
    private var frenzyPulseStep: Int = 0
    private var buzzerActive: Bool = false
    private var buzzerTriggered: Bool = false
    private var buzzerLeft: Double = 0
    private var buzzerBouncesStart: Int = 0
    private var buzzerAwarded: Bool = false
    private var beatTarget: Int = 0
    private var beatMode: GameMode? = nil
    private var beatStories: Int = 0
    private var beatBy: String = ""
    private var challengeDate: String = ""
    private var passedBeat: Bool = false
    private var dailyDateKey: String = DailyRNG.dateKey()
    private var lastSkyAspect: CGFloat = 0
    private static var propTextureCache: [String: SKTexture] = [:]
    private static var materialTextureCache: [String: SKTexture] = [:]
    private(set) var lastPauseDidSave: Bool = false

    var activeDailyDateKey: String {
        (mode == .daily && DailyRNG.isValidDateKey(challengeDate)) ? challengeDate : DailyRNG.dateKey()
    }
    var currentDailyDateKey: String { dailyDateKey }
    private var ribbonGoalKey: String = ""
    private var rushBonuses: [RushBonusItem] = []
    private(set) var timeLeft: Double = 0
    private var frenzyLeft: Double = 0
    private var frenzyMax: Double = 5.0
    private var freezeLeft: Double = 0
    private var freezeThawPlayed: Bool = false
    private var overtimeTriggered: Bool = false
    private var runStartBest: Int = 0
    private var runStartBestStories: Int = 0
    private var passedBest: Bool = false
    private var bestDirty: Bool = false
    private var lastTierName: String = "Courtyard"
    private(set) var runLaurelRank: Int = 0
    private var runUnlockedStyles: [String] = []
    private var lastTickSec: Int = 11
    private var lastTickHalf: Int = 11
    private var lastTimerPublishTenth: Int = -1
    private var lastTimerPublishTime: TimeInterval = 0
    private var whisperFlashText: String? = nil
    private var whisperFlashUntil: TimeInterval = 0

    // Camera & Feel
    private var camX: CGFloat = 0
    private var targetCamX: CGFloat = 0
    private var camY: CGFloat = 0
    private var targetCamY: CGFloat = 0
    private var zoom: CGFloat = 1
    private var targetZoom: CGFloat = 1
    private var originYFactor: CGFloat = 0.43
    private var targetOriginYFactor: CGFloat = 0.43
    private var bounceOffset: CGFloat = 0
    private var bounceVel: CGFloat = 0
    private var camKickX: CGFloat = 0
    private var camKickVelX: CGFloat = 0
    private var zoomImpulse: CGFloat = 0
    private var shake: CGFloat = 0
    private var shakeTime: CGFloat = 0
    private var hitstopLeft: CGFloat = 0
    private var resumeRamp: CGFloat = 1
    private var lastDropTime: TimeInterval = 0
    private var gameOverTime: TimeInterval = 0
    private var lastGameOverWallTime: TimeInterval = 0
    private var pendingGameOverTask: Task<Void, Never>?
    private var pendingCamHoldTask: Task<Void, Never>?
    private let skyRenderQueue = DispatchQueue(label: "com.terracegame.skyrender", qos: .userInitiated)
    private var skyRenderGen: Int = 0

    override func didMove(to view: SKView) {
        view.preferredFramesPerSecond = 120
        view.ignoresSiblingOrder = true
        scaleMode = .resizeFill
        backgroundColor = .clear

        setupSceneGraph()
        HapticsManager.shared.prepare()
        skylineHistory = PersistenceManager.shared.loadSkyline()
        paletteOffset = 0
        refreshSkyTexture(force: true)
        rebuildSkylineLayer()
        rebuildPedestal()
        let savedMode = PersistenceManager.shared.selectedMode
        let startMode: GameMode
        if savedMode == .monument {
            if PersistenceManager.shared.monumentZenEnabled { startMode = .zen }
            else if PersistenceManager.shared.monumentPureEnabled { startMode = .pure }
            else { startMode = .monument }
        } else {
            startMode = savedMode
        }
        showMenu(mode: startMode)
    }

    private func setupSceneGraph() {
        guard skySprite.parent == nil else { return }
        // Space layers by 10_000 so global zPosition summation under ignoresSiblingOrder=true never overlaps across tall towers
        skySprite.zPosition = -1_000
        starLayer.zPosition = -900
        skylineLayer.zPosition = -800
        worldNode.zPosition = 0
        horizonMarkerLayer.zPosition = 80_000
        tapRingLayer.zPosition = 90_000

        behindDebrisLayer.zPosition = 1_000
        pedestalLayer.zPosition = 2_000
        towerLayer.zPosition = 10_000
        activeLayer.zPosition = 50_000
        frontDebrisLayer.zPosition = 60_000
        fxLayer.zPosition = 70_000

        addChild(skySprite)
        addChild(starLayer)
        addChild(skylineLayer)
        addChild(worldNode)
        addChild(horizonMarkerLayer)
        addChild(tapRingLayer)

        worldNode.addChild(behindDebrisLayer)
        worldNode.addChild(pedestalLayer)
        worldNode.addChild(towerLayer)
        worldNode.addChild(activeLayer)
        worldNode.addChild(frontDebrisLayer)
        worldNode.addChild(fxLayer)

        guideShapeNode.lineJoin = .round
        guideShapeNode.lineCap = .round
        guideShapeNode.zPosition = 20
        guideHaloNode.lineJoin = .round
        guideHaloNode.lineCap = .round
        guideHaloNode.fillColor = .clear
        guideHaloNode.zPosition = 19
        secondaryFillNode.strokeColor = .clear
        secondaryFillNode.zPosition = 7.3
        previewFillNode.strokeColor = .clear
        previewFillNode.zPosition = 7.4
        secondaryPreviewNode.lineJoin = .round
        secondaryPreviewNode.lineCap = .butt
        secondaryPreviewNode.fillColor = .clear
        secondaryPreviewNode.zPosition = 7.6
        previewHaloNode.lineJoin = .round
        previewHaloNode.lineCap = .butt
        previewHaloNode.fillColor = .clear
        previewHaloNode.zPosition = 7.8
        previewShapeNode.lineJoin = .round
        previewShapeNode.lineCap = .butt
        previewShapeNode.fillColor = .clear
        previewShapeNode.zPosition = 8
        archAccentNode.lineJoin = .round
        archAccentNode.lineCap = .round
        archAccentNode.fillColor = .clear
        archAccentNode.zPosition = 9
        hotGlintNode.lineCap = .round
        hotGlintNode.zPosition = 25
        mistOverlayNode.zPosition = 22
        centerRippleNode.fillColor = .clear
        centerRippleNode.zPosition = 23
        focusHaloNode.fillColor = .clear
        focusHaloNode.lineJoin = .round
        focusHaloNode.zPosition = 24
        missGhostHaloNode.lineJoin = .round
        missGhostHaloNode.zPosition = 74_999
        missGhostHaloNode.fillColor = .clear
        missGhostNode.lineJoin = .round
        missGhostNode.zPosition = 75_000
        missGhostNode.fillColor = .clear
        activeLayer.addChild(secondaryFillNode)
        activeLayer.addChild(previewFillNode)
        activeLayer.addChild(secondaryPreviewNode)
        activeLayer.addChild(previewHaloNode)
        activeLayer.addChild(previewShapeNode)
        activeLayer.addChild(archAccentNode)
        activeLayer.addChild(guideHaloNode)
        activeLayer.addChild(guideShapeNode)
        activeLayer.addChild(mistOverlayNode)
        activeLayer.addChild(centerRippleNode)
        activeLayer.addChild(focusHaloNode)
        activeLayer.addChild(hotGlintNode)
        worldNode.addChild(missGhostHaloNode)
        worldNode.addChild(missGhostNode)

        var seed: UInt32 = 42197
        func nextRnd() -> CGFloat {
            seed = seed &* 1_664_525 &+ 1_013_904_223
            return CGFloat(seed) / 4_294_967_296.0
        }
        starNodes.removeAll()
        for _ in 0..<36 {
            let r = 0.9 + nextRnd() * 1.4
            let dot = SKShapeNode(circleOfRadius: r)
            dot.fillColor = UIColor(red: 0.99, green: 0.96, blue: 0.88, alpha: 1)
            dot.strokeColor = .clear
            dot.userData = ["nx": nextRnd(), "ny": 0.38 + nextRnd() * 0.60]
            dot.alpha = 0
            starLayer.addChild(dot)
            starNodes.append((dot, nextRnd() * .pi * 2, 1.2 + nextRnd() * 1.8))
        }
        layoutBackgroundNodes()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        layoutBackgroundNodes()
        let newAspect = size.width / max(1, size.height)
        if abs(newAspect - lastSkyAspect) > 0.04 {
            refreshSkyTexture(force: true)
        }
        rebuildSkylineLayer()
        if phase == .playing || phase == .paused {
            targetZoom = computeBaseZoom()
            targetOriginYFactor = size.width < 480 ? 0.43 : 0.41
            if phase == .paused || UIAccessibility.isReduceMotionEnabled {
                zoom = targetZoom
                originYFactor = targetOriginYFactor
                applyWorldTransform()
                updateHorizonRibbonNode()
            }
        } else if phase == .menu {
            targetZoom = computeBaseZoom() * 0.96
            zoom = targetZoom
            targetOriginYFactor = size.height <= 700 ? 0.49 : 0.46
            originYFactor = targetOriginYFactor
            applyWorldTransform()
        } else if phase == .gameover {
            computeGameOverCamera()
            if UIAccessibility.isReduceMotionEnabled {
                camX = targetCamX
                camY = targetCamY
                zoom = targetZoom
                originYFactor = targetOriginYFactor
                applyWorldTransform()
            }
        }
    }

    private func layoutBackgroundNodes() {
        skySprite.size = size
        skySprite.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        for item in starNodes {
            let nx = (item.node.userData?["nx"] as? CGFloat) ?? 0.5
            let ny = (item.node.userData?["ny"] as? CGFloat) ?? 0.7
            item.node.position = CGPoint(x: nx * size.width, y: ny * size.height)
        }
    }

    private func refreshStarNodesAlpha(reduceMotion: Bool = UIAccessibility.isReduceMotionEnabled) {
        let showStars = !isLightTheme && stories >= 15
        starLayer.isHidden = !showStars
        guard showStars else { return }
        let starVis = IsometricMath.clamp(CGFloat(stories - 14) / 20.0, 0, 1)
        for item in starNodes {
            item.node.alpha = starVis * (reduceMotion ? 0.72 : (0.45 + 0.55 * sin(time * item.speed + item.phase)) * 0.72)
        }
    }

    func setLightTheme(_ light: Bool) {
        guard light != isLightTheme else { return }
        isLightTheme = light
        refreshSkyTexture(force: true)
        refreshStarNodesAlpha()
        rebuildSkylineLayer()
        rebuildPedestal()
        rebuildTowerNodes()
        rebuildActiveVisual()
        if let a = active, let below = tower.last {
            updateActiveGuides(active: a, below: below)
        }
        updateHorizonRibbonNode()
    }

    func refreshActiveStyle() {
        rebuildTowerNodes()
        rebuildActiveVisual()
        if let a = active, let below = tower.last {
            updateActiveGuides(active: a, below: below)
        }
        updateHorizonRibbonNode()
    }

    func setShapesEnabled(_ enabled: Bool) {
        cachedShapesEnabled = enabled
        rebuildTowerNodes()
        rebuildActiveVisual()
        if let a = active, let below = tower.last {
            updateActiveGuides(active: a, below: below)
        }
        updateHorizonRibbonNode()
    }

    func selectMode(_ newMode: GameMode) {
        mode = newMode
        PersistenceManager.shared.selectedMode = mode
        if phase == .menu {
            buildMenuTower()
        }
    }

    func setChallenge(mode targetMode: GameMode, beat: Int, stories: Int, by: String, dateKey: String = "") {
        beatMode = targetMode
        beatTarget = max(0, beat)
        beatStories = max(0, stories)
        beatBy = by
        challengeDate = (targetMode == .daily && DailyRNG.isValidDateKey(dateKey)) ? dateKey : ""
        passedBeat = false
        ribbonGoalKey = ""
        if phase == .menu {
            selectMode(targetMode)
        }
    }

    func clearChallenge() {
        beatMode = nil
        beatTarget = 0
        beatStories = 0
        beatBy = ""
        challengeDate = ""
        passedBeat = false
        ribbonGoalKey = ""
        if phase == .menu {
            showMenu(mode: mode)
        } else {
            updateHorizonRibbonNode()
        }
    }

    private func cancelPendingGameOver() {
        pendingGameOverTask?.cancel()
        pendingGameOverTask = nil
        pendingCamHoldTask?.cancel()
        pendingCamHoldTask = nil
        coordinator?.isFinishingRun = false
    }

    private func computeRushBonuses() -> [RushBonusItem] {
        guard mode.rushSeconds > 0 else { return [] }
        var items: [RushBonusItem] = []
        if buzzerAwarded {
            items.append(RushBonusItem(id: "buzzer", label: "Buzzer Beater", pts: 8))
        }
        if stories >= 5 {
            if stories >= 18 && totalWhiffs == 0 {
                items.append(RushBonusItem(id: "clean", label: "Clean Courtyard", pts: 8))
            }
            if solarFeverCount >= 1 {
                items.append(RushBonusItem(id: "solar", label: "Solar Master", pts: 7))
            } else if frenzyCount >= 2 || hotDrops >= 6 {
                items.append(RushBonusItem(id: "frenzy", label: "Frenzy Master", pts: 5))
            }
            if freezesTriggered >= 2 {
                items.append(RushBonusItem(id: "freeze", label: "Time Bender", pts: 6))
            } else if freezesTriggered == 1 {
                items.append(RushBonusItem(id: "freeze", label: "Time Bender", pts: 4))
            }
            if maxStreak >= 5 {
                items.append(RushBonusItem(id: "wave", label: "Perfect Wave", pts: 5))
            }
        }
        return items
    }

    func finalizePendingGameOverSilently() {
        guard phase == .playing, pendingGameOverTask != nil else { return }
        cancelPendingGameOver()
        flushPendingBest()
        lastGameOverWallTime = CACurrentMediaTime()
        if mode.rushSeconds > 0 {
            PersistenceManager.shared.hasSeenRushHint = true
        }
        PersistenceManager.shared.clearSavedRunIfMatching(mode: mode, dailyDateKey: mode == .daily ? dailyDateKey : nil)
        let bonuses = computeRushBonuses()
        if !bonuses.isEmpty {
            score += bonuses.reduce(0) { $0 + $1.pts }
        }
        let cfg = activeRunConfig
        if cfg.isSprint {
            if sprintCompleted && sprintElapsed > 0 {
                let prevBest = PersistenceManager.shared.bestTimeAttack
                if prevBest <= 0 || sprintElapsed < prevBest {
                    PersistenceManager.shared.setBestTimeAttack(sprintElapsed)
                    PersistenceManager.shared.timeAttackSplits = sprintSplits
                }
            }
            return
        }
        if cfg.isLevel, let bp = cfg.blueprint {
            if levelWon && levelStars > 0 {
                PersistenceManager.shared.recordBlueprintClear(
                    levelId: bp.id,
                    stars: levelStars,
                    elapsed: sprintElapsed,
                    hasTimeLimit: cfg.timeLimit > 0
                )
            }
            return
        }
        if mode == .daily {
            _ = PersistenceManager.shared.recordScore(score, stories: stories, for: .daily, dateKey: dailyDateKey)
        } else {
            _ = PersistenceManager.shared.recordScore(score, stories: stories, for: mode)
        }
        _ = PersistenceManager.shared.recordLaurelAndUnlocks(
            mode: mode,
            score: score,
            stories: stories,
            balconies: balconies,
            cadence: mode == .daily ? dailyCadence : nil,
            dateKey: mode == .daily ? dailyDateKey : nil
        )
        PersistenceManager.shared.saveTodaySkyline(score: score, stories: stories, tower: tower, dateKey: mode == .daily ? dailyDateKey : nil)
        skylineHistory = PersistenceManager.shared.loadSkyline()
        rebuildSkylineLayer()
        if mode != .daily || dailyDateKey == DailyRNG.dateKey() {
            GameCenterManager.shared.submit(score: score, for: mode, dateKey: mode == .daily ? dailyDateKey : nil)
        }
    }

    private func flushPendingBest() {
        guard bestDirty else { return }
        bestDirty = false
        if mode != .daily && score > PersistenceManager.shared.bestScore(for: mode) {
            PersistenceManager.shared.recordScore(score, stories: stories, for: mode)
        }
    }

    private func activeRibbonGoal() -> HorizonRibbonGoal? {
        if mode == .zen { return nil }
        let cfg = activeRunConfig
        if cfg.targetStories > 0 {
            let label = cfg.isSprint ? "FINISH — \(cfg.targetStories)F" : "GOAL — \(cfg.targetStories)F"
            return HorizonRibbonGoal(kind: "best", storyLevel: cfg.targetStories, label: label, scoreTarget: cfg.targetStories)
        }
        let isRush = mode.rushSeconds > 0
        if beatTarget > 0 && beatMode == mode && !passedBeat {
            let estStory = beatStories > 0
                ? beatStories
                : max(4, Int(round(Double(beatTarget) / (isRush ? 4.2 : 1.75))))
            let proximityLock = (beatTarget - score) <= 4 || stories >= estStory
            let storyLevel = proximityLock ? max(estStory, stories + 1) : estStory
            let who = beatBy.isEmpty ? "RIVAL — " : "\(beatBy.uppercased()) — "
            return HorizonRibbonGoal(kind: "rival", storyLevel: storyLevel, label: "\(who)\(beatTarget) PTS", scoreTarget: beatTarget)
        }
        if mode != .zen && runStartBest > 0 && !passedBest {
            let estBest = runStartBestStories > 0
                ? runStartBestStories
                : max(4, Int(round(Double(runStartBest) / (isRush ? 4.2 : 1.75))))
            let proximityLock = (runStartBest - score) <= 4 || stories >= estBest
            let storyLevel = proximityLock ? max(estBest, stories + 1) : estBest
            let label = (mode == .daily && dailyDateKey == DailyRNG.dateKey()) ? "TODAY BEST — \(runStartBest)" : "BEST — \(runStartBest)"
            return HorizonRibbonGoal(kind: "best", storyLevel: storyLevel, label: label, scoreTarget: runStartBest)
        }
        if isRush, let nextMedal = RushMedal.all.first(where: { $0.min > score && $0.min > 0 }) {
            let estStory = max(stories + 1, Int(round(Double(nextMedal.min) / 4.2)))
            let tag = (nextMedal.short.isEmpty ? nextMedal.name : nextMedal.short).uppercased()
            return HorizonRibbonGoal(kind: "tier", storyLevel: estStory, label: "\(tag) — \(nextMedal.min)", scoreTarget: nextMedal.min)
        }
        if !isRush, let nextT = MonumentTier.all.first(where: { $0.min > stories && $0.min >= 5 }) {
            return HorizonRibbonGoal(kind: "tier", storyLevel: nextT.min, label: "THE \(nextT.name.uppercased()) — \(nextT.min)", scoreTarget: 0)
        }
        return nil
    }

    private func updateHorizonRibbonNode() {
        guard (phase == .playing || phase == .gameover), let goal = activeRibbonGoal() else {
            if !horizonMarkerLayer.children.isEmpty {
                horizonMarkerLayer.removeAllChildren()
                ribbonGoalKey = ""
            }
            horizonMarkerLayer.isHidden = true
            return
        }
        let top = tower.last
        let wx = top?.x ?? 0
        let wz = top?.z ?? 0
        let wy = CGFloat(goal.storyLevel) * IsometricMath.slabHeight + IsometricMath.slabHeight * 0.65
        let ptWorld = worldPoint(wx, wy, wz)
        let ptScreen = convert(ptWorld, from: worldNode)
        let safeTop = view?.safeAreaInsets.top ?? 0
        let isCompactLandscape = size.height <= 460
        let topClearance: CGFloat = phase == .playing
            ? (isCompactLandscape
                ? max(96, safeTop + 72)
                : (mode.rushSeconds > 0 ? max(280, safeTop + 236) : max(230, safeTop + 185)))
            : max(78, safeTop + 66)
        let bottomClearance: CGFloat = phase == .gameover
            ? (isCompactLandscape
                ? (size.height * 0.68 + 16)
                : (min(size.height * 0.62, size.height <= 670 ? 430 : 520) + 52))
            : 70
        guard ptScreen.y > bottomClearance && ptScreen.y < size.height - topClearance else {
            horizonMarkerLayer.isHidden = true
            return
        }

        let isRival = goal.kind == "rival"
        let isBest = goal.kind == "best"
        let shapesOn = cachedShapesEnabled
        let distStories = max(0, goal.storyLevel - stories)
        let proximityAlpha = IsometricMath.clamp(1.0 - CGFloat(max(0, distStories - 7)) * 0.08, 0.44, 0.96)
        let safeLeft = max(16, (view?.safeAreaInsets.left ?? 0) + 12)
        let safeRight = max(16, (view?.safeAreaInsets.right ?? 0) + 12)
        let key = "\(goal.kind)|\(goal.label)|\(isLightTheme ? 1 : 0)|\(shapesOn ? 1 : 0)|\(Int(size.width))|\(Int(safeLeft))|\(Int(safeRight))"
        if key != ribbonGoalKey || horizonMarkerLayer.children.isEmpty {
            ribbonGoalKey = key
            horizonMarkerLayer.removeAllChildren()

            let leftX = safeLeft
            let rightX = size.width - safeRight
            let cordPath = CGMutablePath()
            cordPath.move(to: CGPoint(x: leftX, y: 0))
            cordPath.addQuadCurve(to: CGPoint(x: rightX, y: 0), control: CGPoint(x: size.width * 0.5, y: -7))
            let dashed = cordPath.copy(dashingWithPhase: 0, lengths: [7, 6])
            let cordGroup = SKNode()
            cordGroup.name = "ribbonCord"
            if !isLightTheme {
                let halo = SKShapeNode(path: dashed)
                halo.strokeColor = UIColor(red: 0.08, green: 0.05, blue: 0.09, alpha: 0.58)
                halo.lineWidth = isRival ? 3.8 : 3.2
                halo.zPosition = 1
                cordGroup.addChild(halo)
            }
            let cord = SKShapeNode(path: dashed)
            cord.strokeColor = isRival
                ? (isLightTheme ? UIColor(hex: 0xBA3E22, alpha: 0.78) : UIColor(hex: 0xF67C54, alpha: 0.86))
                : (isBest
                    ? (isLightTheme ? UIColor(hex: 0xB06C16, alpha: 0.74) : UIColor(hex: 0xF7D57E, alpha: 0.82))
                    : (isLightTheme ? UIColor(hex: 0x685848, alpha: 0.48) : UIColor(hex: 0xF0E2CE, alpha: 0.54)))
            cord.lineWidth = isRival ? 1.9 : (isBest ? 1.6 : 1.4)
            cord.zPosition = 2
            cordGroup.addChild(cord)
            horizonMarkerLayer.addChild(cordGroup)

            let pillGroup = SKNode()
            pillGroup.name = "ribbonPill"
            let prefix = shapesOn ? (isRival ? "⚑ " : (isBest ? "★ " : "◆ ")) : ""
            let lbl = SKLabelNode(text: "\(prefix)\(goal.label)")
            lbl.fontName = "Figtree-Bold"
            lbl.fontSize = 12.0
            lbl.fontColor = (isRival || isBest) ? UIColor(hex: 0xFFF8EE) : (isLightTheme ? UIColor(hex: 0x3F2E22) : UIColor(hex: 0xF7ECDC))
            lbl.verticalAlignmentMode = .center
            lbl.horizontalAlignmentMode = .center

            let pillW = max(78, lbl.frame.width + 20)
            let pillH: CGFloat = 24
            let pillRect = CGRect(x: rightX - pillW, y: -pillH * 0.5, width: pillW, height: pillH)
            let pill = SKShapeNode(rect: pillRect, cornerRadius: 7)
            pill.fillColor = isRival
                ? UIColor(hex: 0xB84222)
                : (isBest
                    ? (isLightTheme ? UIColor(hex: 0x9A6214) : UIColor(hex: 0x3A2C24))
                    : (isLightTheme ? UIColor(hex: 0xFBF3E2, alpha: 0.94) : UIColor(hex: 0x221822, alpha: 0.92)))
            pill.strokeColor = isRival
                ? UIColor(hex: 0xFFF2E2, alpha: 0.55)
                : (isBest ? UIColor(hex: 0xF7D57E, alpha: 0.72) : (isLightTheme ? UIColor(hex: 0x6E5238, alpha: 0.32) : UIColor(hex: 0xFDF6E7, alpha: 0.32)))
            pill.lineWidth = 1.1
            pill.zPosition = 3
            pillGroup.addChild(pill)

            lbl.position = CGPoint(x: pillRect.midX, y: pillRect.midY)
            lbl.zPosition = 4
            pillGroup.addChild(lbl)
            horizonMarkerLayer.addChild(pillGroup)
        }

        let sway: CGFloat = UIAccessibility.isReduceMotionEnabled ? 0 : sin(time * 1.9) * 1.6
        horizonMarkerLayer.isHidden = false
        horizonMarkerLayer.alpha = 1.0
        horizonMarkerLayer.childNode(withName: "ribbonCord")?.alpha = proximityAlpha
        horizonMarkerLayer.childNode(withName: "ribbonPill")?.alpha = max(0.92, proximityAlpha)
        horizonMarkerLayer.position = CGPoint(x: 0, y: ptScreen.y + sway)
    }

    func startBlueprint(index: Int) {
        activeBlueprintIndex = max(0, min(BlueprintLevel.all.count - 1, index))
        mode = .level
        startGame()
    }

    func setFocusBracing(_ active: Bool) {
        let cfg = activeRunConfig
        if active {
            guard phase == .playing, cfg.holdBrace, focusCharge > 0.04 else { return }
            if !focusBracing {
                focusBracing = true
                CourtyardAudioEngine.shared.playFocusInhale()
                HapticsManager.shared.playFocusInhale()
                publishSprintAndControls()
            }
        } else if focusBracing {
            focusBracing = false
            publishSprintAndControls()
        }
    }

    private func currentSplitFlash() -> (text: String, ahead: Bool)? {
        guard let txt = sprintSplitFlashText, CACurrentMediaTime() < sprintSplitFlashUntil else { return nil }
        return (txt, sprintSplitFlashAhead)
    }

    private func publishSprintAndControls() {
        coordinator?.syncSprintAndControls(
            sprintElapsed: sprintElapsed,
            sprintSplits: sprintSplits,
            sprintSplitFlash: currentSplitFlash(),
            focusCharge: Double(focusCharge),
            focusBracing: focusBracing,
            tension: Double(tension),
            levelWon: levelWon,
            levelStars: levelStars,
            levelFailReason: levelFailReason,
            sprintCompleted: sprintCompleted
        )
    }

    private func restoreLevelStyleOverride() {
        if let saved = savedStyleBeforeLevel {
            IsometricMath.previewStyleId = saved
            savedStyleBeforeLevel = nil
        }
    }

    func showMenu(mode newMode: GameMode) {
        self.isPaused = false
        cancelPendingGameOver()
        flushPendingBest()
        let wasMenu = (phase == .menu)
        mode = newMode == .level ? PersistenceManager.shared.selectedMode : newMode
        restoreLevelStyleOverride()
        phase = .menu
        active = nil
        rushResumeHold = false
        rushAwaitFirstDrop = false
        sprintElapsed = 0
        sprintAwaitFirstDrop = false
        sprintSplits = []
        sprintCompleted = false
        sprintSplitFlashText = nil
        sprintSplitFlashUntil = 0
        levelWon = false
        levelStars = 0
        levelFailReason = nil
        focusCharge = 1.0
        focusBracing = false
        tension = 0
        centerRipple = 0
        activeVisualNode?.removeFromParent()
        activeVisualNode = nil
        guideShapeNode.path = nil
        guideHaloNode.path = nil
        previewFillNode.path = nil
        secondaryFillNode.path = nil
        previewHaloNode.path = nil
        previewShapeNode.path = nil
        secondaryPreviewNode.path = nil
        archAccentNode.path = nil
        mistOverlayNode.removeAllChildren()
        centerRippleNode.path = nil
        focusHaloNode.path = nil
        hotGlintNode.path = nil
        missGhostHaloNode.removeAllActions()
        missGhostHaloNode.alpha = 1
        missGhostHaloNode.path = nil
        missGhostNode.removeAllActions()
        missGhostNode.alpha = 1
        missGhostNode.path = nil
        horizonMarkerLayer.removeAllChildren()
        ribbonGoalKey = ""
        score = 0
        stories = 0
        perfects = 0
        balconies = 0
        streak = 0
        maxStreak = 0
        hotChain = 0
        hotDrops = 0
        pendingCantilever = nil
        counterbalanceChain = 0
        whiffStreak = 0
        totalWhiffs = 0
        frenzyCount = 0
        freezesTriggered = 0
        solarFever = false
        solarFeverCount = 0
        solarRefundUsed = 0
        buzzerActive = false
        buzzerTriggered = false
        buzzerLeft = 0
        buzzerBouncesStart = 0
        buzzerAwarded = false
        rushBonuses = []
        timeLeft = 0
        frenzyLeft = 0
        frenzyMax = 5.0
        freezeLeft = 0
        freezeThawPlayed = false
        overtimeTriggered = false
        runStartBest = 0
        runStartBestStories = 0
        passedBest = false
        bestDirty = false
        lastTierName = "Courtyard"
        runLaurelRank = 0
        runUnlockedStyles = []
        lastTimerPublishTime = 0
        shake = 0
        shakeTime = 0
        camKickX = 0
        camKickVelX = 0
        bounceOffset = 0
        bounceVel = 0
        zoomImpulse = 0
        hitstopLeft = 0
        whisperFlashText = nil
        whisperFlashUntil = 0
        clearTransientFX()

        skylineHistory = PersistenceManager.shared.loadSkyline()
        rebuildSkylineLayer()
        rebuildPedestal()
        buildMenuTower()
        refreshSkyTexture(force: true)

        targetCamX = 0
        targetCamY = IsometricMath.slabHeight * 1.4
        targetZoom = computeBaseZoom() * 0.96
        targetOriginYFactor = size.height <= 700 ? 0.49 : 0.46
        if UIAccessibility.isReduceMotionEnabled {
            camX = targetCamX
            camY = targetCamY
            zoom = targetZoom
            originYFactor = targetOriginYFactor
            applyWorldTransform()
        }
        lastUpdateTime = 0
        if !wasMenu {
            CourtyardAudioEngine.shared.setGameplayActive(false)
            CourtyardAudioEngine.shared.duckForFreeze(false)
            CourtyardAudioEngine.shared.setAmbientActive(false)
        }
        coordinator?.syncFromScene(phase: phase, score: 0, stories: 0, perfects: 0, balconies: 0, hotDrops: 0, hotChain: 0, maxStreak: 0, timeLeft: 0, frenzyLeft: 0, frenzyMax: 5.0, freezeLeft: 0, solarFever: false, buzzerActive: false, runStartBest: 0, whisper: nil, isNewBest: false, marks: [], rushBonuses: [], baseScore: 0, laurelRank: 0, unlockedStyles: [])
        publishSprintAndControls()
    }

    func startGame(silent: Bool = false, sync: Bool = true) {
        self.isPaused = false
        cancelPendingGameOver()
        flushPendingBest()
        let cfg = activeRunConfig
        if let bp = cfg.blueprint {
            if savedStyleBeforeLevel == nil { savedStyleBeforeLevel = IsometricMath.previewStyleId }
            IsometricMath.previewStyleId = bp.styleId
        } else {
            restoreLevelStyleOverride()
        }
        dailyDateKey = activeDailyDateKey
        PersistenceManager.shared.clearSavedRunIfMatching(mode: mode, dailyDateKey: mode == .daily ? dailyDateKey : nil)
        CourtyardAudioEngine.shared.setGameplayActive(true)
        CourtyardAudioEngine.shared.ensureRunning(clearRouteGuard: true)
        CourtyardAudioEngine.shared.duckForFreeze(false)
        CourtyardAudioEngine.shared.setAmbientActive(cfg.rushSeconds <= 0 && !cfg.isSprint, stories: 0, zenBoost: mode == .zen)
        if !silent {
            CourtyardAudioEngine.shared.playStartPlink()
            HapticsManager.shared.prepare()
            HapticsManager.shared.playUiStamp()
        }
        phase = .playing
        lastUpdateTime = 0
        dailyCadence = .forDate(dailyDateKey)
        dailyRNG = mode == .daily ? DailyRNG(seedString: "TERRACE_DAILY_" + dailyDateKey) : nil
        paletteOffset = cfg.isLevel ? 0 : (mode == .daily
            ? Int(DailyRNG.fnv1a("DAILY_PAL_" + dailyDateKey) % UInt32(IsometricMath.colorStops.count)) * 7
            : 0)
        score = 0
        stories = 0
        perfects = 0
        balconies = 0
        streak = 0
        maxStreak = 0
        hotChain = 0
        hotDrops = 0
        pendingCantilever = nil
        counterbalanceChain = 0
        whiffStreak = 0
        totalWhiffs = 0
        frenzyCount = 0
        freezesTriggered = 0
        solarFever = false
        solarFeverCount = 0
        solarRefundUsed = 0
        rushResumeHold = false
        rushAwaitFirstDrop = cfg.rushSeconds > 0
        sprintElapsed = 0
        sprintAwaitFirstDrop = cfg.isSprint || (cfg.isLevel && cfg.timeLimit > 0)
        sprintSplits = []
        sprintCompleted = false
        sprintSplitFlashText = nil
        sprintSplitFlashUntil = 0
        levelWon = false
        levelStars = 0
        levelFailReason = nil
        focusCharge = 1.0
        focusBracing = false
        tension = 0
        centerRipple = 0
        lastSprintPublishTime = 0
        frenzyPulseTimer = 0
        frenzyPulseStep = 0
        buzzerActive = false
        buzzerTriggered = false
        buzzerLeft = 0
        buzzerBouncesStart = 0
        buzzerAwarded = false
        passedBeat = false
        ribbonGoalKey = ""
        rushBonuses = []
        timeLeft = cfg.rushSeconds
        frenzyLeft = 0
        frenzyMax = 5.0
        freezeLeft = 0
        freezeThawPlayed = false
        overtimeTriggered = false
        runStartBest = PersistenceManager.shared.bestScore(for: mode, dateKey: mode == .daily ? dailyDateKey : nil)
        runStartBestStories = PersistenceManager.shared.bestStories(for: mode, dateKey: mode == .daily ? dailyDateKey : nil)
        passedBest = false
        bestDirty = false
        lastTierName = "Courtyard"
        runLaurelRank = 0
        runUnlockedStyles = []
        lastTickSec = Int(cfg.overtimeSeconds > 0 ? cfg.overtimeSeconds : 8) + 1
        lastTickHalf = 9
        lastTimerPublishTenth = Int(cfg.rushSeconds * 10)
        lastTimerPublishTime = 0
        whisperFlashText = nil
        whisperFlashUntil = 0
        guideShapeNode.path = nil
        guideHaloNode.path = nil
        previewFillNode.path = nil
        secondaryFillNode.path = nil
        previewHaloNode.path = nil
        previewShapeNode.path = nil
        secondaryPreviewNode.path = nil
        archAccentNode.path = nil
        mistOverlayNode.removeAllChildren()
        centerRippleNode.path = nil
        focusHaloNode.path = nil
        hotGlintNode.path = nil
        missGhostHaloNode.removeAllActions()
        missGhostHaloNode.alpha = 1
        missGhostHaloNode.path = nil
        missGhostNode.removeAllActions()
        missGhostNode.alpha = 1
        missGhostNode.path = nil
        runMarks.removeAll()
        clearTransientFX()
        bounceOffset = 0
        bounceVel = 0
        camKickX = 0
        camKickVelX = 0
        zoomImpulse = 0
        shake = 0
        shakeTime = 0
        hitstopLeft = 0
        resumeRamp = 1
        lastDropTime = CACurrentMediaTime() + ((cfg.rushSeconds > 0 || cfg.isSprint) ? 0.05 : 0.09) - 0.085

        let bw = runBaseW
        let bd = runBaseD
        tower = [
            SlabRecord(
                x: 0, y: 0, z: 0,
                w: bw, d: bd,
                prevW: bw, prevD: bd,
                level: 0, kind: .stone
            )
        ]
        if sync {
            rebuildPedestal()
            rebuildTowerNodes()
            refreshSkyTexture(force: true)
            spawnActiveSlab()
            camX = targetCamX
            camY = targetCamY
            zoom = targetZoom
            originYFactor = targetOriginYFactor
            applyWorldTransform()
            updateHorizonRibbonNode()
            coordinator?.syncFromScene(phase: phase, score: 0, stories: 0, perfects: 0, balconies: 0, hotDrops: 0, hotChain: 0, maxStreak: 0, timeLeft: timeLeft, frenzyLeft: 0, frenzyMax: 5.0, freezeLeft: 0, solarFever: false, buzzerActive: false, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: [], rushBonuses: [], baseScore: 0, laurelRank: 0, unlockedStyles: [])
            publishSprintAndControls()
        }
    }

    @discardableResult
    func saveActiveRunSnapshotIfEligible() -> Bool {
        guard (phase == .playing || phase == .paused), pendingGameOverTask == nil, active != nil, mode.rushSeconds <= 0, mode != .timeattack, mode != .level, stories >= 1, tower.count >= 2 else { return false }
        let snap = SavedRunSnapshot(
            mode: mode,
            dailyDateKey: dailyDateKey,
            paletteOffset: paletteOffset,
            score: score,
            stories: stories,
            perfects: perfects,
            balconies: balconies,
            streak: streak,
            maxStreak: maxStreak,
            hotChain: hotChain,
            hotDrops: hotDrops,
            runStartBest: runStartBest,
            passedBest: passedBest,
            lastTierName: lastTierName,
            counterbalanceChain: counterbalanceChain,
            pendingCantileverSide: pendingCantilever?.side,
            pendingCantileverLevel: pendingCantilever?.level,
            marksRaw: runMarks.suffix(30).map(\.rawValue),
            slabs: tower.map {
                SavedSlabSnapshot(
                    x: Double($0.x), y: Double($0.y), z: Double($0.z),
                    w: Double($0.w), d: Double($0.d),
                    level: $0.level, kind: $0.kind,
                    balcony: $0.balcony, balconySide: $0.balconySide,
                    overhangAmt: Double($0.overhangAmt), garden: $0.garden,
                    corniceAccent: $0.corniceAccent,
                    sunSpanLanternSide: $0.sunSpanLanternSide
                )
            }
        )
        return PersistenceManager.shared.saveActiveRun(snap)
    }

    func restoreSavedRun(_ snap: SavedRunSnapshot) {
        mode = snap.mode
        PersistenceManager.shared.selectedMode = snap.mode
        startGame(silent: true, sync: false)
        dailyDateKey = snap.dailyDateKey
        dailyCadence = .forDate(dailyDateKey)
        paletteOffset = snap.paletteOffset
        if mode == .daily {
            var rng = DailyRNG(seedString: "TERRACE_DAILY_" + dailyDateKey)
            for _ in 0..<max(0, snap.slabs.count - 1) {
                _ = rng.nextUnit()
                _ = rng.nextUnit()
            }
            dailyRNG = rng
        }
        score = snap.score
        stories = snap.stories
        perfects = snap.perfects
        balconies = snap.balconies
        streak = snap.streak
        maxStreak = snap.maxStreak
        hotChain = snap.hotChain
        hotDrops = snap.hotDrops
        runStartBest = snap.runStartBest
        if mode == .daily {
            runStartBestStories = PersistenceManager.shared.bestStories(for: .daily, dateKey: dailyDateKey)
        }
        passedBest = snap.passedBest
        bestDirty = (mode != .daily && score > PersistenceManager.shared.bestScore(for: mode))
        passedBeat = (mode != .zen && beatTarget > 0 && beatMode == mode && score > beatTarget)
        lastTierName = snap.lastTierName
        counterbalanceChain = snap.counterbalanceChain
        if let pSide = snap.pendingCantileverSide, let pLevel = snap.pendingCantileverLevel {
            pendingCantilever = (pSide, pLevel)
        } else {
            pendingCantilever = nil
        }
        runMarks = snap.marksRaw.compactMap { RunMark(rawValue: $0) }
        tower = snap.slabs.map {
            SlabRecord(
                x: CGFloat($0.x), y: CGFloat($0.y), z: CGFloat($0.z),
                w: CGFloat($0.w), d: CGFloat($0.d),
                prevW: CGFloat($0.w), prevD: CGFloat($0.d),
                level: $0.level, kind: $0.kind,
                balcony: $0.balcony, balconySide: $0.balconySide,
                overhangAmt: CGFloat($0.overhangAmt), garden: $0.garden,
                corniceAccent: $0.corniceAccent,
                sunSpanLanternSide: $0.sunSpanLanternSide
            )
        }
        rebuildTowerNodes()
        refreshSkyTexture(force: true)
        spawnActiveSlab()
        camX = targetCamX
        camY = targetCamY
        zoom = targetZoom
        originYFactor = targetOriginYFactor
        if mode == .zen {
            rushResumeHold = false
            resumeRamp = 0.25
        } else {
            rushResumeHold = true
            resumeRamp = 1
            flashWhisper("Tap to resume!", duration: 2.5)
        }
        applyWorldTransform()
        updateHorizonRibbonNode()
        CourtyardAudioEngine.shared.setAmbientActive(true, stories: stories, zenBoost: mode == .zen)
        saveActiveRunSnapshotIfEligible()
        coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: 0, frenzyMax: 5.0, freezeLeft: 0, solarFever: false, buzzerActive: false, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
    }

    func pauseGame(backgrounding: Bool = false) {
        guard phase == .playing else { return }
        if pendingGameOverTask != nil || active == nil {
            triggerGameOver(voluntary: false, silentAudioHaptics: backgrounding)
            return
        }
        focusBracing = false
        hitstopLeft = 0
        flushPendingBest()
        lastPauseDidSave = saveActiveRunSnapshotIfEligible()
        phase = .paused
        updateHorizonRibbonNode()
        if CourtyardAudioEngine.hasInitialized {
            CourtyardAudioEngine.shared.setGameplayActive(false)
            CourtyardAudioEngine.shared.setAmbientActive(false)
        }
        coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: buzzerActive, runStartBest: runStartBest, whisper: nil, isNewBest: false, marks: runMarks)
        publishSprintAndControls()
    }

    func resumeGame() {
        guard phase == .paused else { return }
        self.isPaused = false
        CourtyardAudioEngine.shared.setGameplayActive(true)
        CourtyardAudioEngine.shared.ensureRunning(clearRouteGuard: true)
        let cfg = activeRunConfig
        let isRush = cfg.rushSeconds > 0
        CourtyardAudioEngine.shared.setAmbientActive(!isRush && !cfg.isSprint, stories: stories, zenBoost: mode == .zen)
        phase = .playing
        if mode == .zen {
            rushResumeHold = false
            resumeRamp = 0.25
        } else {
            rushResumeHold = true
            resumeRamp = 1
            flashWhisper(isRush ? "Tap to resume Rush!" : "Tap to resume!", duration: 2.5)
        }
        lastDropTime = CACurrentMediaTime() + ((isRush || cfg.isSprint) ? 0.06 : 0.10) - 0.085
        lastUpdateTime = 0
        coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: buzzerActive, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
    }

    func finishVoluntarily() {
        guard phase == .paused || phase == .playing else { return }
        cancelPendingGameOver()
        triggerGameOver(voluntary: true)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard coordinator?.showGuide != true, coordinator?.showLevels != true else { return }
        switch phase {
        case .playing:
            guard active != nil else { return }
            let now = CACurrentMediaTime()
            guard now - lastDropTime >= 0.085 else { return }
            if rushResumeHold {
                rushResumeHold = false
                whisperFlashText = nil
                whisperFlashUntil = 0
                lastDropTime = now - 0.055
                CourtyardAudioEngine.shared.playUiTick()
                HapticsManager.shared.playUiTick()
                coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: buzzerActive, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
                return
            }
            if hitstopLeft > 0 { return }
            if let touch = touches.first {
                spawnTapRing(at: touch.location(in: self))
            }
            dropSlab()
        case .menu:
            if let coordinator {
                coordinator.startGame()
            } else {
                startGame()
            }
        case .gameover:
            if CACurrentMediaTime() - gameOverTime >= 0.45 {
                if let coordinator {
                    coordinator.startGame()
                } else {
                    startGame()
                }
            }
        case .paused:
            break
        }
    }

    // MARK: - Core 1-Tap Drop Logic

    private func nextRandom() -> CGFloat {
        if var rng = dailyRNG {
            let v = rng.nextUnit()
            dailyRNG = rng
            return v
        }
        return CGFloat.random(in: 0..<1)
    }

    private func slabKind(for level: Int) -> SlabKind {
        let cfg = activeRunConfig
        if cfg.rushSeconds > 0 {
            if cfg.hasKeystones && level > 0 && level % 10 == 0 { return .keystone }
            if level >= 6 && level % 9 == 6 { return .fiesta }
            if level >= 8 && level % 9 == 8 { return .freeze }
            return .stone
        }
        if mode == .daily {
            if cfg.hasKeystones && level > 0 && level % dailyCadence.keystonePeriod == 0 { return .keystone }
            if cfg.hasArches && level >= dailyCadence.archOffset && (level - dailyCadence.archOffset) % dailyCadence.archPeriod == 0 {
                return .arch
            }
            return .stone
        }
        let kp = max(1, cfg.keystonePeriod)
        if cfg.hasKeystones && level > 0 && level % kp == 0 { return .keystone }
        if cfg.isLevel {
            let ap = max(1, cfg.archPeriod)
            let ao = cfg.archOffset
            if cfg.hasArches && level >= ao && (level - ao) % ap == 0 { return .arch }
            return .stone
        }
        if cfg.hasArches && (level == 3 || (level >= 8 && level % 5 == 3) || (level >= 14 && level % 10 == 4)) {
            return .arch
        }
        return .stone
    }

    private func archMaxOverhang(level: Int) -> CGFloat {
        if mode == .zen { return 0.48 }
        let tighten = IsometricMath.clamp(CGFloat(level - 20) / 40.0, 0, 1) * 0.12
        return 0.48 - tighten
    }

    private func perfectThreshold(prevSize: CGFloat, speed: CGFloat, kind: SlabKind = .stone) -> CGFloat {
        let cfg = activeRunConfig
        let isRush = cfg.rushSeconds > 0
        let inFrenzy = isRush && frenzyLeft > 0
        let frenzyBoost: CGFloat = inFrenzy ? 1.10 : 1.0
        let specialBoost: CGFloat = (isRush && (kind == .fiesta || kind == .freeze)) ? 1.14 : 1.0
        let totalBoost = frenzyBoost * specialBoost
        var effPerfectSec = cfg.perfectSeconds
        var effPerfectRatio = cfg.perfectRatio
        if mode == .pure && stories >= 25 {
            let decay = IsometricMath.clamp(CGFloat(stories - 25) / 35.0, 0, 1)
            effPerfectSec = IsometricMath.lerp(cfg.perfectSeconds, 0.018, decay)
            effPerfectRatio = IsometricMath.lerp(cfg.perfectRatio, 0.026, decay)
        }
        let baseCapRatio: CGFloat = (isRush && prevSize < 46)
            ? IsometricMath.lerp(0.48, 0.35, IsometricMath.clamp((prevSize - 38.0) / 8.0, 0, 1))
            : 0.35
        let frenzyCapRatio: CGFloat = (isRush && prevSize < 46)
            ? IsometricMath.lerp(0.48, 0.36, IsometricMath.clamp((prevSize - 38.0) / 8.0, 0, 1))
            : 0.36
        let minFloorPx: CGFloat = (isRush && prevSize <= 38) ? 6.2 : 0.0
        let baseRaw = min(prevSize * baseCapRatio, max(minFloorPx, max(prevSize * effPerfectRatio, speed * effPerfectSec)) * specialBoost)
        let frenzyRaw = min(prevSize * frenzyCapRatio, max(minFloorPx, max(prevSize * effPerfectRatio, speed * effPerfectSec)) * totalBoost)
        return inFrenzy ? max(baseRaw, min(26, frenzyRaw)) : baseRaw
    }

    private static let rushCadence: [CGFloat] = [1.00, 1.03, 1.06, 0.95, 1.07]
    private static let rushSpanBeat: [CGFloat] = [0.355, 0.345, 0.335, 0.375, 0.330]

    private func spawnActiveSlab() {
        guard let top = tower.last else { return }
        let level = tower.count
        let axisX = (level % 2 == 1)
        let cfg = activeRunConfig
        let isRush = cfg.rushSeconds > 0
        let isSprint = cfg.isSprint
        let kind = slabKind(for: level)
        let isFirstEverArch = kind == .arch && !PersistenceManager.shared.hasSeenArchHint && level <= 4 && !cfg.isLevel
        // Always consume RNG unit before first-Arch override so Daily seed stays identical for all players!
        let randDirUnit = nextRandom()
        let dir: CGFloat = (isFirstEverArch || ((isRush || isSprint) && level == 1)) ? 1 : (randDirUnit < 0.5 ? 1 : -1)
        let isOvertime = isRush && (overtimeTriggered || timeLeft <= cfg.overtimeSeconds || buzzerActive)

        var speed = cfg.baseSpeed + (cfg.maxSpeed - cfg.baseSpeed) * (1 - exp(-CGFloat(level - 1) / cfg.tau))
        if mode == .daily {
            speed *= 0.94 + nextRandom() * 0.12
        } else if !isRush && !isSprint && level > 20 && mode != .zen {
            speed *= axisX ? 1.04 : 0.97
        }
        if cfg.flowMomentum && hotChain > 0 {
            speed *= 1 + CGFloat(min(4, hotChain)) * 0.07
        } else if cfg.hasHotDrop && hotChain > 0 {
            speed *= 1 + (isRush ? CGFloat(min(6, hotChain)) * 0.045 : CGFloat(hotChain) * 0.04)
        }
        if isRush && frenzyLeft > 0 {
            speed *= solarFever ? 1.12 : 1.08
        }
        if isOvertime {
            speed *= 1.18
        }
        if kind == .keystone { speed *= (isRush || isSprint) ? 0.94 : 0.90 }
        if kind == .arch { speed *= isFirstEverArch ? 0.82 : 0.88 }
        if isRush {
            if level == 1 { speed *= 0.86 }
            speed = min(565, speed) * Self.rushCadence[(level - 1) % Self.rushCadence.count]
            speed = min(595, speed)
        } else if isSprint {
            speed = min(540, speed)
        }

        let axisSize = axisX ? top.w : top.d
        var span: CGFloat
        if isRush {
            let beatSec = Self.rushSpanBeat[(level - 1) % Self.rushSpanBeat.count] * (isOvertime ? 0.87 : 1.0)
            let minSpan = max(axisSize * 0.42 + 44, speed * (isOvertime ? 0.26 : 0.30))
            span = IsometricMath.clamp(max(minSpan, speed * beatSec), 98, 174)
        } else if isSprint || cfg.timeLimit > 0 {
            span = IsometricMath.clamp(axisSize * 0.48 + 70, 96, 172)
        } else {
            span = IsometricMath.clamp(axisSize * 0.54 + 90, 102, 198)
        }
        let quickRematch = lastGameOverWallTime > 0 && (CACurrentMediaTime() - lastGameOverWallTime) < 5.0
        if quickRematch && level >= 2 && level <= 4 {
            span *= 0.85
        }
        let startSpan = level == 1 ? ((isRush || isSprint) ? span * 0.82 : span * 0.58) : span
        let ref = axisX ? top.x : top.z

        active = ActiveSlab(
            x: axisX ? ref - dir * startSpan : top.x,
            y: CGFloat(level) * IsometricMath.slabHeight,
            z: axisX ? top.z : ref - dir * startSpan,
            w: top.w,
            d: top.d,
            level: level,
            axisX: axisX,
            dir: dir,
            speed: speed,
            bounces: 0,
            minPos: ref - span,
            maxPos: ref + span,
            dropAnim: 1,
            kind: kind,
            isFirstEverArch: isFirstEverArch
        )

        targetCamY = (CGFloat(level) - 2.3) * IsometricMath.slabHeight - (top.x + top.z) * IsometricMath.sin30
        targetCamX = (top.x - top.z) * IsometricMath.cos30
        targetZoom = computeBaseZoom()
        targetOriginYFactor = size.width < 480 ? 0.43 : 0.41
        rebuildActiveVisual()
    }

    private func flashWhisper(_ text: String, duration: TimeInterval = 0.95) {
        whisperFlashText = text
        whisperFlashUntil = CACurrentMediaTime() + duration
    }

    private func currentWhisper() -> String? {
        let cfg = activeRunConfig
        if rushResumeHold {
            return cfg.rushSeconds > 0 ? "Tap to resume Rush!" : "Tap to resume!"
        }
        if buzzerActive && active != nil {
            return "Final Bell — Last Drop!"
        }
        if mode != .zen, let a = active, a.kind == .arch, a.bounces == 0, let pc = pendingCantilever, pc.level == a.level - 1 {
            return "Double-Loggia: Hot Drop opposite flank!"
        }
        if mode != .zen, let a = active, a.kind == .arch, (a.isFirstEverArch || (a.bounces == 0 && cfg.rushSeconds <= 0)) {
            return "Arch: tap off-center for balcony"
        }
        if let flash = whisperFlashText, CACurrentMediaTime() < whisperFlashUntil {
            return flash
        }
        guard let a = active else { return nil }
        let isRush = cfg.rushSeconds > 0
        let inOvertime = isRush && (overtimeTriggered || (timeLeft > 0 && timeLeft <= cfg.overtimeSeconds))
        let freezeCapped = freezesTriggered >= 3
        let nextFreezeStr = freezesTriggered == 0 ? "2.4s" : (freezesTriggered == 1 ? "1.6s" : "1.0s")
        if stories == 0 && cfg.isSprint {
            return "20 Stories — First drop starts clock (Keystone −0.15s)"
        }
        if stories == 0 && cfg.isLevel, let bp = cfg.blueprint {
            if cfg.mistCue { return "Mist veils center — feel & hear the pulse" }
            if cfg.speedWaveAmp > 0 { return "Sirocco gusts pulse speed — finish under 18s" }
            return bp.desc
        }
        if stories == 0 && isRush && !PersistenceManager.shared.hasSeenRushHint {
            return "3 First-Pass Perfects = ×3 Frenzy!"
        }
        if stories == 0 && !isRush && runStartBest == 0 && !PersistenceManager.shared.hasSeenTapHint {
            return "Tap anywhere to drop"
        }
        if cfg.isSprint && a.kind == .keystone {
            return "Gilded Keystone: center for −0.15s & widen!"
        }
        if cfg.isSprint && hotChain >= 2 {
            return "Flow Momentum +\(min(28, hotChain * 7))%"
        }
        if cfg.isLevel && cfg.targetBalconies > 0 && balconies < cfg.targetBalconies {
            let remB = cfg.targetBalconies - balconies
            return "\(remB) more \(remB == 1 ? "balcony" : "balconies") needed (\(stories)/\(cfg.targetStories)F)"
        }
        if isRush && solarFever {
            return inOvertime
                ? "Solar Fever ×8 Final 8s!"
                : (solarRefundUsed < 2.999 ? "Solar Fever ×4 (+0.3s Hot Drops!)" : "Solar Fever ×4 Blitz!")
        }
        switch a.kind {
        case .fiesta:
            return frenzyLeft > 0 ? "Coral Fiesta: center for Solar Fever!" : "Coral Fiesta Tile: center for ×3 Frenzy!"
        case .freeze:
            return freezeCapped
                ? "Aegean Surge: center for +12 & widen!"
                : (frenzyLeft > 0 ? "Aegean Freeze: center for Solar Fever!" : "Aegean Freeze: center to halt clock \(nextFreezeStr)!")
        case .keystone:
            return isRush ? (frenzyLeft > 0 ? "Keystone: Wide Bloom & +1.8s Frenzy" : (a.bounces == 0 ? "Keystone: Wide Bloom & +2 Frenzy" : "Keystone: center for Wide Bloom")) : "Gilded Keystone: center to widen"
        case .arch:
            return "Arch: tap off-center for balcony"
        case .stone:
            if mode == .zen { return nil }
            if isRush && freezeLeft > 0 {
                return String(format: "Time Freeze — %.1fs", freezeLeft)
            }
            if inOvertime {
                return frenzyLeft > 0 ? "Final 8s Fiesta (×6)" : "Final 8s (2× Perfects)"
            }
            if !isRush && pendingCantilever != nil {
                return "Anchor cleanly for Sun-Span widen!"
            }
            if !isRush && mode.hasHotDrop && hotChain >= 6 {
                return "Golden Hour ×4 (Chain \(hotChain))"
            }
            if !isRush && mode.hasHotDrop && hotChain >= 3 {
                return "Sunlit Rhythm ×3 (Chain \(hotChain))"
            }
            if mode.hasHotDrop && hotChain >= 2 {
                return "Hot Drop ×2 (Chain \(hotChain))"
            }
            return streak >= 2 ? "Perfect ×\(streak)" : nil
        }
    }

    private func scheduleFatalGameOver(missCur: ActiveSlab? = nil, hairClose: Bool = false) {
        cancelPendingGameOver()
        PersistenceManager.shared.clearSavedRunIfMatching(mode: mode, dailyDateKey: mode == .daily ? dailyDateKey : nil)
        // Chisel Freeze-Frame chalk outline on hairline miss
        if let m = missCur, !UIAccessibility.isReduceMotionEnabled {
            let hw = m.w * 0.5, hd = m.d * 0.5
            let y = m.y + IsometricMath.slabHeight * 0.95
            let p = CGMutablePath()
            p.addLines(between: [
                worldPoint(m.x - hw, y, m.z - hd),
                worldPoint(m.x + hw, y, m.z - hd),
                worldPoint(m.x + hw, y, m.z + hd),
                worldPoint(m.x - hw, y, m.z + hd)
            ])
            p.closeSubpath()
            let dashed = p.copy(dashingWithPhase: 0, lengths: [5, 4])
            missGhostHaloNode.removeAllActions()
            if isLightTheme {
                missGhostHaloNode.path = dashed
                missGhostHaloNode.strokeColor = UIColor(red: 0.14, green: 0.08, blue: 0.05, alpha: 0.48)
                missGhostHaloNode.lineWidth = 4.6
                missGhostHaloNode.alpha = 1.0
                missGhostHaloNode.run(SKAction.fadeOut(withDuration: 0.45))
            } else {
                missGhostHaloNode.path = nil
            }
            missGhostNode.removeAllActions()
            missGhostNode.path = dashed
            missGhostNode.strokeColor = hairClose
                ? (isLightTheme ? UIColor(hex: 0xC84E1A, alpha: 0.96) : UIColor(hex: 0xF49856, alpha: 0.88))
                : UIColor(hex: 0xFFF8EC, alpha: isLightTheme ? 0.92 : 0.68)
            missGhostNode.lineWidth = 2.0
            missGhostNode.alpha = 1.0
            missGhostNode.run(SKAction.fadeOut(withDuration: 0.45))
            if hairClose {
                let badge = SKNode()
                badge.position = worldPoint(m.x, m.y + IsometricMath.slabHeight * 1.4, m.z)
                badge.zPosition = 500
                let lbl = SKLabelNode(text: "Missed by a hair")
                lbl.fontName = "Figtree-Bold"
                lbl.fontSize = 13.0
                lbl.fontColor = UIColor(hex: 0xFFF8EE)
                lbl.verticalAlignmentMode = .center
                lbl.horizontalAlignmentMode = .center
                let padW = lbl.frame.width + 20
                let padH: CGFloat = 24
                let pill = SKShapeNode(rectOf: CGSize(width: padW, height: padH), cornerRadius: 8)
                pill.fillColor = isLightTheme ? UIColor(hex: 0xA63B1C, alpha: 0.94) : UIColor(hex: 0x2B1B20, alpha: 0.92)
                pill.strokeColor = UIColor(hex: 0xFFD2A6, alpha: 0.55)
                pill.lineWidth = 1.1
                pill.zPosition = 1
                lbl.zPosition = 2
                badge.addChild(pill)
                badge.addChild(lbl)
                fxLayer.addChild(badge)
                let rise = SKAction.moveBy(x: 0, y: 24, duration: 0.68)
                rise.timingMode = .easeOut
                let fade = SKAction.sequence([
                    SKAction.wait(forDuration: 0.24),
                    SKAction.fadeOut(withDuration: 0.44)
                ])
                badge.run(SKAction.sequence([SKAction.group([rise, fade]), SKAction.removeFromParent()]))
            }
        }
        active = nil
        activeVisualNode?.removeFromParent()
        activeVisualNode = nil
        guideShapeNode.path = nil
        guideHaloNode.path = nil
        previewFillNode.path = nil
        secondaryFillNode.path = nil
        previewHaloNode.path = nil
        previewShapeNode.path = nil
        secondaryPreviewNode.path = nil
        archAccentNode.path = nil
        hotGlintNode.path = nil
        coordinator?.isFinishingRun = true
        if hairClose {
            flashWhisper("Missed by a hair", duration: 0.65)
            coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: buzzerActive, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
        }
        if UIAccessibility.isReduceMotionEnabled {
            pendingGameOverTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(220))
                guard !Task.isCancelled, let self, self.phase == .playing else { return }
                self.pendingGameOverTask = nil
                self.triggerGameOver(voluntary: false)
            }
            return
        }
        pendingCamHoldTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled, let self, self.phase == .playing else { return }
            self.computeGameOverCamera()
        }

        pendingGameOverTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(290))
            guard !Task.isCancelled, let self, self.phase == .playing else { return }
            self.pendingGameOverTask = nil
            self.triggerGameOver(voluntary: false)
        }
    }

    func triggerDrop() {
        guard phase == .playing, active != nil else { return }
        let now = CACurrentMediaTime()
        guard now - lastDropTime >= 0.085 else { return }
        if rushResumeHold {
            rushResumeHold = false
            whisperFlashText = nil
            whisperFlashUntil = 0
            lastDropTime = now - 0.055
            CourtyardAudioEngine.shared.playUiTick()
            HapticsManager.shared.playUiTick()
            coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: buzzerActive, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
            return
        }
        if hitstopLeft > 0 { return }
        dropSlab()
    }

    private func dropSlab() {
        guard phase == .playing, var cur = active, let prev = tower.last else { return }
        let now = CACurrentMediaTime()
        guard now - lastDropTime >= 0.085 else { return }
        lastDropTime = now
        if rushAwaitFirstDrop {
            rushAwaitFirstDrop = false
        }
        if sprintAwaitFirstDrop {
            sprintAwaitFirstDrop = false
        }
        if !PersistenceManager.shared.hasSeenTapHint {
            PersistenceManager.shared.hasSeenTapHint = true
        }

        let cfg = activeRunConfig
        let isRush = cfg.rushSeconds > 0
        let isSprint = cfg.isSprint
        let isLevel = cfg.isLevel
        let isZen = mode == .zen
        let curCenter = cur.axisX ? cur.x : cur.z
        let prevCenter = cur.axisX ? prev.x : prev.z
        let prevSize = cur.axisX ? prev.w : prev.d

        var speedScale: CGFloat
        if buzzerActive {
            speedScale = 0.72
        } else if isRush && freezeLeft > 0 {
            speedScale = freezeLeft < 0.45 ? IsometricMath.lerp(1.0, 0.76, CGFloat(freezeLeft / 0.45)) : 0.76
        } else {
            speedScale = 1.0
        }
        if focusBracing && cfg.holdBrace && focusCharge > 0 {
            speedScale *= 0.58
        }
        let archMin: CGFloat = cur.isFirstEverArch ? 0.10 : 0.12
        let maxArch = archMaxOverhang(level: cur.level)
        let rawDelta = curCenter - prevCenter
        let rawRatio = abs(rawDelta) / max(1, prevSize)
        let coyoteShift = cur.dir * cur.speed * 0.014 * speedScale * resumeRamp
        let coyoteDelta = (curCenter - coyoteShift) - prevCenter
        // Only apply center-pulling coyote on non-arches or before entering the intentional Arch balcony zone
        let allowCoyote = cur.kind != .arch || rawRatio < archMin || rawRatio > maxArch
        let delta = (allowCoyote && abs(coyoteDelta) < abs(rawDelta)) ? coyoteDelta : rawDelta
        let absDelta = abs(delta)

        let pThresh = perfectThreshold(prevSize: prevSize, speed: cur.speed, kind: cur.kind)
        let overhangRatio = absDelta / max(1, prevSize)
        let curPalette = IsometricMath.slabPalette(level: cur.level, kind: cur.kind, paletteOffset: paletteOffset, isLight: isLightTheme)
        let isSpecialFruit = isRush && (cur.kind == .fiesta || cur.kind == .freeze)
        let isPerfect = absDelta <= pThresh || (isSpecialFruit && overhangRatio <= 0.16)
        let isBalcony = !isPerfect && cur.kind == .arch && overhangRatio >= archMin && overhangRatio <= maxArch
        let reduceMotion = UIAccessibility.isReduceMotionEnabled

        if absDelta >= prevSize ||
            (!isPerfect && !isBalcony && isRush && prevSize - absDelta < cfg.minFloor) ||
            (!isPerfect && !isBalcony && !isRush && prevSize - absDelta < cfg.minFloor && cfg.minFloor < 10) {
            if isZen {
                cur.bounces += 1
                cur.dir = delta > 0 ? -1 : 1
                cur.dropAnim = 0.65
                if cur.axisX { cur.x = prev.x - cur.dir * min(72, prev.w * 0.45) }
                else { cur.z = prev.z - cur.dir * min(72, prev.d * 0.45) }
                active = cur
                CourtyardAudioEngine.shared.playGentleBounce()
                HapticsManager.shared.playGentleBounce()
                flashWhisper("Gentle bounce — try again", duration: 0.9)
                coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: buzzerActive, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
                return
            }

            let sign: CGFloat = delta >= 0 ? 1 : -1
            spawnDebrisNode(
                x: cur.x, y: cur.y, z: cur.z, w: cur.w, d: cur.d,
                palette: curPalette, kind: cur.kind,
                vx: cur.axisX ? sign * 96 : 0,
                vy: 38,
                vz: cur.axisX ? 0 : sign * 96,
                vrot: (cur.axisX ? 1 : -1) * sign * 2.5,
                behind: sign < 0
            )
            if isRush {
                streak = 0
                hotChain = 0
                whiffStreak += 1
                totalWhiffs += 1
                CourtyardAudioEngine.shared.playWhiffPenalty()
                HapticsManager.shared.playWhiff()
                if buzzerActive {
                    buzzerActive = false
                    coordinator?.isFinishingRun = true
                    active = nil
                    activeVisualNode?.removeFromParent()
                    activeVisualNode = nil
                    guideShapeNode.path = nil
                    guideHaloNode.path = nil
                    previewFillNode.path = nil
                    secondaryFillNode.path = nil
                    previewHaloNode.path = nil
                    previewShapeNode.path = nil
                    secondaryPreviewNode.path = nil
                    archAccentNode.path = nil
                    hotGlintNode.path = nil
                    coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: false, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
                    cancelPendingGameOver()
                    coordinator?.isFinishingRun = true
                    pendingGameOverTask = Task { @MainActor [weak self] in
                        try? await Task.sleep(for: .milliseconds(220))
                        guard !Task.isCancelled, let self, self.phase == .playing else { return }
                        self.pendingGameOverTask = nil
                        self.triggerGameOver(voluntary: true)
                    }
                    return
                }
                let clockFrozen = freezeLeft > 0
                if !clockFrozen {
                    timeLeft = max(0, timeLeft - 2.0)
                    coordinator?.triggerWhiffFlash()
                }
                if !reduceMotion {
                    shake = 6.2
                    shakeTime = 0
                }
                var mercyTriggered = false
                if whiffStreak >= 2, var topSlab = tower.last, (topSlab.w <= 38 || topSlab.d <= 38) {
                    if topSlab.w <= 38 { topSlab.prevW = topSlab.w; topSlab.w = min(56, topSlab.w + 18); mercyTriggered = true }
                    if topSlab.d <= 38 { topSlab.prevD = topSlab.d; topSlab.d = min(56, topSlab.d + 18); mercyTriggered = true }
                    if mercyTriggered {
                        topSlab.widenAnim = 1
                    }
                    tower[tower.count - 1] = topSlab
                    rebuildTowerNodes()
                }
                let missText = clockFrozen
                    ? (mercyTriggered ? "Miss (Frozen) — Sliver widened" : "Miss — Clock Frozen")
                    : (mercyTriggered ? "Miss (-2.0s) — Sliver widened" : "Miss (-2.0s)")
                flashWhisper(missText, duration: 0.95)
                if timeLeft <= 0 {
                    coordinator?.isFinishingRun = true
                    active = nil
                    activeVisualNode?.removeFromParent()
                    activeVisualNode = nil
                    guideShapeNode.path = nil
                    guideHaloNode.path = nil
                    previewFillNode.path = nil
                    secondaryFillNode.path = nil
                    previewHaloNode.path = nil
                    previewShapeNode.path = nil
                    secondaryPreviewNode.path = nil
                    archAccentNode.path = nil
                    hotGlintNode.path = nil
                    coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: 0, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: buzzerActive, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
                    cancelPendingGameOver()
                    coordinator?.isFinishingRun = true
                    pendingGameOverTask = Task { @MainActor [weak self] in
                        try? await Task.sleep(for: .milliseconds(220))
                        guard !Task.isCancelled, let self, self.phase == .playing else { return }
                        self.pendingGameOverTask = nil
                        self.triggerGameOver(voluntary: true)
                    }
                } else {
                    spawnActiveSlab()
                    coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: buzzerActive, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
                }
                return
            }
            CourtyardAudioEngine.shared.playShear(cutRatio: 0.92)
            HapticsManager.shared.playWhiff()
            scheduleFatalGameOver(missCur: cur, hairClose: (absDelta - prevSize) <= 14)
            return
        }

        whiffStreak = 0
        let isHotDrop = cfg.hasHotDrop && cur.bounces == 0
        let wasFrenzy = isRush && frenzyLeft > 0
        let wasSolar = isRush && solarFever
        let isOvertime = isRush && (overtimeTriggered || timeLeft <= cfg.overtimeSeconds || buzzerActive)
        let maxHotChain = isRush ? 10 : 8
        let pendingCant = pendingCantilever
        let canCounterbalance = !isRush && pendingCant != nil && pendingCant?.level == cur.level - 1
        var sunSpanTriggered = false
        var sunSpanFlatBonus = 0
        var pts = 1
        var placed: SlabRecord
        var hitstopDuration: CGFloat = 0

        if isPerfect {
            streak += 1
            perfects += 1
            maxStreak = max(maxStreak, streak)
            if cfg.holdBrace {
                focusCharge = min(1.0, focusCharge + 0.35)
            }
            var newW = prev.w
            var newD = prev.d
            var bloom = false
            var sprintKeystoneTrim = false

            if cfg.hasStreakBonus {
                pts = isRush ? (1 + min(2, streak / 4)) : (1 + streak / 5)
            }

            var ignitedFrenzy = false
            var ignitedSolar = false
            var triggeredFreeze = false
            var triggeredFreezeSurge = false
            var freezeGain: Double = 2.4

            if cur.kind == .keystone {
                let kGain: CGFloat = isRush ? 22 : 18
                newW = min(runBaseW, newW + kGain)
                newD = min(runBaseD, newD + kGain)
                pts += 2
                bloom = true
                if isSprint {
                    sprintElapsed = max(0, sprintElapsed - 0.15)
                    sprintKeystoneTrim = true
                }
                if isRush && wasFrenzy {
                    frenzyLeft = min(7.5, frenzyLeft + 1.8)
                    frenzyMax = max(frenzyMax, frenzyLeft)
                }
                runMarks.append(.keystone)
            } else if cur.kind == .fiesta {
                newW = min(runBaseW, newW + 12)
                newD = min(runBaseD, newD + 12)
                pts += 2
                bloom = true
                if wasFrenzy || freezeLeft > 0 {
                    ignitedSolar = true
                    solarFever = true
                    solarFeverCount += 1
                    frenzyLeft = min(7.5, max(frenzyLeft + 3.2, 5.5))
                    frenzyMax = max(5.5, frenzyLeft)
                    frenzyCount += 1
                    hotChain = 0
                } else {
                    frenzyLeft = min(6.8, frenzyLeft + 5.0)
                    frenzyMax = max(5.0, frenzyLeft)
                    ignitedFrenzy = true
                    frenzyCount += 1
                    hotChain = 0
                }
                runMarks.append(.fiesta)
            } else if cur.kind == .freeze {
                if freezesTriggered < 3 {
                    pts += 2
                    triggeredFreeze = true
                    freezeGain = freezesTriggered == 0 ? 2.4 : (freezesTriggered == 1 ? 1.6 : 1.0)
                    freezeLeft = min(3.8, freezeLeft + freezeGain)
                    freezeThawPlayed = false
                    freezesTriggered += 1
                    if frenzyLeft > 0 {
                        ignitedSolar = true
                        solarFever = true
                        solarFeverCount += 1
                        frenzyLeft = min(7.5, frenzyLeft + 2.2)
                        frenzyMax = max(5.5, frenzyLeft)
                    }
                } else {
                    triggeredFreezeSurge = true
                    newW = min(runBaseW, newW + 12)
                    newD = min(runBaseD, newD + 12)
                    bloom = true
                    sunSpanFlatBonus += 12
                }
                runMarks.append(.freeze)
            } else if cur.kind == .arch {
                newW = min(runBaseW, newW + 10)
                newD = min(runBaseD, newD + 10)
                pts += 1
                bloom = true
                runMarks.append(isHotDrop ? .hotDrop : .perfect)
            } else {
                runMarks.append(isHotDrop ? .hotDrop : .perfect)
                if isRush && wasFrenzy {
                    if newW < runBaseW || newD < runBaseD {
                        newW = min(runBaseW, newW + 6)
                        newD = min(runBaseD, newD + 6)
                        bloom = true
                    }
                } else if streak >= cfg.expandStreak {
                    if newW <= newD && newW < runBaseW {
                        newW = min(runBaseW, newW + cfg.expandGain)
                        bloom = true
                    } else if newD < runBaseD {
                        newD = min(runBaseD, newD + cfg.expandGain)
                        bloom = true
                    }
                }
            }

            if canCounterbalance {
                sunSpanTriggered = true
                counterbalanceChain += 1
                newW = min(runBaseW, newW + 8)
                newD = min(runBaseD, newD + 8)
                sunSpanFlatBonus += isHotDrop ? 6 : 4
                bloom = true
            }
            pendingCantilever = nil

            var firstHotEver = false
            if isHotDrop {
                let chainStep = (isRush && cur.kind == .keystone) ? 2 : 1
                hotDrops += 1
                if !isRush && !isSprint && !isLevel && !PersistenceManager.shared.hasSeenHotHint {
                    PersistenceManager.shared.hasSeenHotHint = true
                    firstHotEver = true
                }
                if !ignitedFrenzy && !ignitedSolar && frenzyLeft <= 0 {
                    hotChain = min(maxHotChain, hotChain + chainStep)
                    if isRush && !wasFrenzy && hotChain >= 3 {
                        if freezeLeft > 0 {
                            ignitedSolar = true
                            solarFever = true
                            solarFeverCount += 1
                            frenzyLeft = min(7.5, max(frenzyLeft, 5.5))
                            frenzyMax = max(5.5, frenzyLeft)
                        } else {
                            ignitedFrenzy = true
                            frenzyLeft = min(6.8, max(frenzyLeft, 5.0))
                            frenzyMax = max(5.0, frenzyLeft)
                        }
                        frenzyCount += 1
                        hotChain = 0
                    }
                }
                if isRush {
                    let mult = (wasSolar || ignitedSolar) ? 4 : ((wasFrenzy || ignitedFrenzy) ? 3 : 2)
                    pts *= mult
                    // Per-run +3.0s Solar refund cap prevents infinite-clock loops
                    if (wasSolar || ignitedSolar) && !buzzerActive && solarRefundUsed < 2.999 {
                        let prevTime = timeLeft
                        let refund = min(0.30, 3.0 - solarRefundUsed)
                        timeLeft = min(cfg.rushSeconds, timeLeft + refund)
                        solarRefundUsed += max(0, timeLeft - prevTime)
                    }
                } else {
                    let mult = hotChain >= 6 ? 4 : (hotChain >= 3 ? 3 : 2)
                    pts *= mult
                }
            } else {
                if isRush && (wasSolar || ignitedSolar) { pts *= 4 }
                else if isRush && (wasFrenzy || ignitedFrenzy) { pts *= 3 }
                if frenzyLeft <= 0 { hotChain = 0 }
            }
            if sunSpanFlatBonus > 0 {
                pts += sunSpanFlatBonus
            }
            if isOvertime {
                pts *= 2
            }

            let activeSolar = isRush && (wasSolar || ignitedSolar || solarFever)
            let activeFrenzy = isRush && frenzyLeft > 0
            let didWiden = newW > prev.w || newD > prev.d

            if sprintKeystoneTrim {
                flashWhisper("Keystone −0.15s & Widen!", duration: 1.05)
            } else if ignitedSolar {
                flashWhisper(isOvertime ? "Solar Fever ×8 Final 8s!" : (solarRefundUsed < 2.999 ? "Solar Fever ×4 (+0.3s Hot Drops!)" : "Solar Fever ×4 Blitz!"), duration: 1.2)
            } else if triggeredFreeze {
                flashWhisper(String(format: "Time Freeze — Clock Halted %.1fs", freezeGain), duration: 1.1)
            } else if triggeredFreezeSurge {
                flashWhisper("Aegean Surge +12 & Widen!", duration: 1.05)
            } else if ignitedFrenzy {
                flashWhisper(isOvertime ? "Fiesta Frenzy ×6 Blitz!" : "Fiesta Frenzy — 5s ×3!", duration: 1.05)
            } else if sunSpanTriggered && !isZen {
                flashWhisper(didWiden ? "Sun-Span Terrace (+8 Wide!)" : "Sun-Span Terrace (+\(sunSpanFlatBonus)!)", duration: 1.1)
            } else if firstHotEver {
                flashWhisper("+\(pts) HOT DROP!", duration: 0.95)
            } else if !isRush && !isZen && isHotDrop && hotChain == 3 {
                flashWhisper("Sunlit Rhythm (×3 Hot Drops)", duration: 0.95)
            } else if !isRush && !isZen && isHotDrop && hotChain == 6 {
                flashWhisper("Golden Hour (×4 Hot Drops!)", duration: 1.05)
            } else if activeSolar {
                flashWhisper("Solar Fever (+\(pts))", duration: 0.85)
            } else if activeFrenzy && isOvertime {
                flashWhisper("Final 8s Fiesta (×6)", duration: 0.9)
            } else if isRush && isHotDrop && hotChain == 2 {
                flashWhisper("Hot 2/3 — Next = FRENZY!", duration: 0.9)
            } else if isHotDrop && isOvertime {
                flashWhisper("Final 8s Hot Drop ×4", duration: 0.9)
            } else if activeFrenzy {
                flashWhisper("Fiesta Combo ×\(streak) (×3)", duration: 0.85)
            } else if isHotDrop {
                flashWhisper("Hot Drop ×2", duration: 0.8)
            }

            let widenFlag: CGFloat = didWiden ? 1 : 0
            let cornice: String? = (streak >= 3 && streak % 2 == 1) ? (cur.level % 2 == 0 ? "lantern" : "flowers") : nil
            placed = SlabRecord(
                x: prev.x, y: cur.y, z: prev.z, w: newW, d: newD,
                prevW: prev.w, prevD: prev.d, level: cur.level, kind: cur.kind,
                settle: 1, flash: 1, widenAnim: widenFlag,
                snapX: cur.x - prev.x, snapZ: cur.z - prev.z, snapAnim: 1,
                squashAmp: bloom ? 0.17 : (isHotDrop || activeFrenzy ? 0.15 : 0.13),
                corniceAccent: cornice
            )
            spawnRing(slab: placed, gold: bloom || isHotDrop || activeFrenzy || streak >= 3)
            let burstCol = activeSolar ? UIColor(hex: 0xFFE38A) : ((triggeredFreeze || triggeredFreezeSurge) ? UIColor(hex: 0x8CE9F7) : (activeFrenzy ? UIColor(hex: 0xFF8B5A) : curPalette.top))
            spawnBurstParticles(slab: placed, count: (bloom || activeFrenzy || activeSolar || triggeredFreeze || triggeredFreezeSurge) ? 16 : (isHotDrop ? 10 : 7), color: burstCol)

            if !reduceMotion {
                bounceVel = bloom ? 96 : (isRush ? 84 : 74)
                let kickDir: CGFloat = (cur.axisX ? 1 : -1) * cur.dir
                camKickVelX += kickDir * (bloom ? 38 : (isHotDrop ? 28 : 18))
                if bloom || ignitedFrenzy || ignitedSolar || triggeredFreeze || triggeredFreezeSurge || sunSpanTriggered {
                    zoomImpulse = max(zoomImpulse, isRush ? 0.022 : 0.016)
                } else if isHotDrop || activeFrenzy {
                    zoomImpulse = max(zoomImpulse, 0.013)
                }
                if !isZen {
                    if ignitedSolar || ignitedFrenzy || triggeredFreeze || triggeredFreezeSurge || cur.kind == .keystone || sunSpanTriggered {
                        hitstopDuration = isRush ? 0.030 : 0.036
                    } else if bloom || isHotDrop {
                        hitstopDuration = isRush ? 0.020 : 0.024
                    } else if streak >= 3 {
                        hitstopDuration = 0.015
                    }
                }
            }

            if ignitedSolar {
                CourtyardAudioEngine.shared.playSolarFeverIgnite()
                if triggeredFreeze { CourtyardAudioEngine.shared.duckForFreeze(true) }
                HapticsManager.shared.playKeystone()
            } else if triggeredFreeze {
                CourtyardAudioEngine.shared.playFreezeChime()
                HapticsManager.shared.playKeystone()
            } else if ignitedFrenzy {
                CourtyardAudioEngine.shared.playFrenzyIgnite()
                HapticsManager.shared.playPerfect(streak: streak, bloom: true)
            } else if cur.kind == .keystone || sunSpanTriggered || triggeredFreezeSurge {
                CourtyardAudioEngine.shared.playKeystonePerfect(isZen: isZen)
                HapticsManager.shared.playKeystone()
            } else {
                CourtyardAudioEngine.shared.playPerfect(streak: streak, bloom: bloom || activeFrenzy, hotChain: isHotDrop ? hotChain : 0, isFrenzy: activeFrenzy, isRush: isRush, isZen: isZen)
                HapticsManager.shared.playPerfect(streak: streak, bloom: bloom || activeFrenzy)
            }
        } else if isBalcony {
            if !PersistenceManager.shared.hasSeenArchHint {
                PersistenceManager.shared.hasSeenArchHint = true
            }
            balconies += 1
            if cfg.holdBrace {
                focusCharge = min(1.0, focusCharge + 0.35)
            }
            let sign: CGFloat = delta >= 0 ? 1 : -1
            let side: BalconySide = cur.axisX ? (sign > 0 ? .posX : .negX) : (sign > 0 ? .posZ : .negZ)
            let bold = overhangRatio >= 0.30
            pts = bold ? 3 : 2
            var archW = cur.w
            var archD = cur.d

            let oppositeFlank = canCounterbalance && (
                (pendingCant?.side == .posX && side == .posZ) ||
                (pendingCant?.side == .posZ && side == .posX) ||
                (pendingCant?.side == .negX && side == .negZ) ||
                (pendingCant?.side == .negZ && side == .negX)
            )
            if oppositeFlank && isHotDrop {
                sunSpanTriggered = true
                counterbalanceChain += 1
                archW = min(runBaseW, archW + 8)
                archD = min(runBaseD, archD + 8)
                sunSpanFlatBonus = 4
            }

            if isHotDrop {
                hotDrops += 1
                hotChain = min(maxHotChain, hotChain + 1)
                let hMult = isRush ? (wasFrenzy ? 3 : 2) : (hotChain >= 6 ? 4 : (hotChain >= 3 ? 3 : 2))
                pts *= hMult
            } else {
                hotChain = 0
            }
            if sunSpanFlatBonus > 0 {
                pts += sunSpanFlatBonus
            }
            if isOvertime {
                pts *= 2
            }
            // Keep streak alive & arm Counterbalance for next slab!
            pendingCantilever = (side, cur.level)
            let nextIsDoubleLoggia = !isRush && !isZen && slabKind(for: cur.level + 1) == .arch
            if !isRush && !isZen && isHotDrop && hotChain == 6 {
                flashWhisper("Golden Hour (×4 Hot Drops!)", duration: 1.05)
            } else if !isRush && !isZen && isHotDrop && hotChain == 3 {
                flashWhisper("Sunlit Rhythm (×3 Hot Drops)", duration: 0.95)
            } else if !isZen && !nextIsDoubleLoggia {
                flashWhisper(sunSpanTriggered ? "+\(pts) Sun-Span Balcony!" : (bold ? "+\(pts) Bold Balcony" : "+\(pts) Balcony"), duration: 0.95)
            } else {
                whisperFlashText = nil
                whisperFlashUntil = 0
            }
            runMarks.append(.balcony)

            placed = SlabRecord(
                x: cur.x, y: cur.y, z: cur.z, w: archW, d: archD,
                prevW: cur.w, prevD: cur.d, level: cur.level, kind: .arch,
                balcony: true, balconySide: side, overhangAmt: absDelta, garden: true,
                settle: 1, flash: 0.65, widenAnim: (archW > cur.w || archD > cur.d) ? 1 : 0,
                squashAmp: bold ? 0.16 : 0.14
            )
            spawnRing(slab: placed, gold: true)
            spawnBurstParticles(slab: placed, count: (bold || sunSpanTriggered) ? 12 : 8, color: UIColor(hex: 0x6CA873))
            if !reduceMotion {
                bounceVel = bold ? 86 : 74
                let kickDir: CGFloat = (cur.axisX ? 1 : -1) * sign
                camKickVelX += kickDir * (bold ? 34 : 24)
                zoomImpulse = max(zoomImpulse, bold ? 0.015 : 0.010)
                if !isZen { hitstopDuration = bold ? 0.026 : 0.018 }
            }
            CourtyardAudioEngine.shared.playBalcony(streak: streak, bold: bold || sunSpanTriggered, isZen: isZen)
            HapticsManager.shared.playBalcony(bold: bold || sunSpanTriggered)
        } else {
            streak = 0
            pendingCantilever = nil
            if isRush && cur.bounces == 0 && overhangRatio <= 0.16 && frenzyLeft <= 0 {
                hotChain = max(0, hotChain - 1)
            } else if frenzyLeft <= 0 {
                hotChain = 0
            }
            if let wf = whisperFlashText, wf.contains("Hot") || wf.contains("Frenzy") || wf.contains("Solar") {
                whisperFlashText = nil
                whisperFlashUntil = 0
            }
            runMarks.append(.stone)

            let sign: CGFloat = delta >= 0 ? 1 : -1
            let rawOverlap = prevSize - absDelta
            let clampedFloor = min(prevSize, cfg.minFloor)
            let overlap = max(clampedFloor, rawOverlap)
            let actualTrim = max(0, prevSize - overlap)
            let clampedDelta = sign * min(absDelta, prevSize - overlap)
            let newCenter = prevCenter + clampedDelta * 0.5

            placed = SlabRecord(
                x: cur.axisX ? newCenter : cur.x,
                y: cur.y,
                z: cur.axisX ? cur.z : newCenter,
                w: cur.axisX ? overlap : cur.w,
                d: cur.axisX ? cur.d : overlap,
                prevW: cur.axisX ? overlap : cur.w,
                prevD: cur.axisX ? cur.d : overlap,
                level: cur.level, kind: cur.kind, settle: 1, squashAmp: 0.10
            )

            if actualTrim >= 2 {
                let cutCenter = newCenter + sign * (overlap * 0.5 + actualTrim * 0.5)
                let massRatio = IsometricMath.clamp(actualTrim / max(1, prevSize), 0, 1)
                let kick = IsometricMath.clamp(68 + (1 - massRatio) * 75, 65, 145)
                spawnDebrisNode(
                    x: cur.axisX ? cutCenter : cur.x,
                    y: cur.y,
                    z: cur.axisX ? cur.z : cutCenter,
                    w: cur.axisX ? actualTrim : cur.w,
                    d: cur.axisX ? cur.d : actualTrim,
                    palette: curPalette,
                    kind: cur.kind,
                    vx: cur.axisX ? sign * kick : 0,
                    vy: actualTrim < 26 ? 92 : 42,
                    vz: cur.axisX ? 0 : sign * kick,
                    vrot: (cur.axisX ? 1 : -1) * sign * (actualTrim < 26 ? 3.2 : 2.2),
                    behind: sign < 0
                )
                spawnBurstParticles(slab: placed, count: 6, color: curPalette.left)
            }

            if !reduceMotion {
                bounceVel = 46
                let kickDir: CGFloat = (cur.axisX ? 1 : -1) * sign
                camKickVelX -= kickDir * 14
            }
            if isZen && actualTrim < 2 {
                CourtyardAudioEngine.shared.playZenSoftPlacement()
            } else if cur.kind == .keystone {
                CourtyardAudioEngine.shared.playKeystoneSheared(cutRatio: overhangRatio, isZen: isZen)
            } else {
                CourtyardAudioEngine.shared.playShear(cutRatio: overhangRatio, isZen: isZen)
            }
            if actualTrim >= 2 || !isZen {
                HapticsManager.shared.playShear(cutRatio: overhangRatio)
            }
        }

        // Weighted Stone Resonance — slab area modulates acoustic sub-thud, haptic body, and bounce inertia
        let slabWeight = IsometricMath.clamp((placed.w * placed.d) / max(1, runBaseW * runBaseD), 0.14, 1.0)
        CourtyardAudioEngine.shared.playWeightedThud(weightRatio: slabWeight)
        HapticsManager.shared.playWeightedThud(weightRatio: slabWeight)
        if !reduceMotion {
            bounceVel *= (0.78 + 0.34 * slabWeight)
        }

        if !tower.isEmpty {
            let supIdx = tower.count - 1
            tower[supIdx].settle = max(tower[supIdx].settle, 0.92)
            tower[supIdx].squashAmp = max(tower[supIdx].squashAmp * 0.36, 0.055)
        }

        tower.append(placed)
        if sunSpanTriggered, tower.count >= 2 {
            let support = tower[tower.count - 2]
            let pSide = pendingCant?.side ?? .posX
            let rightExp = (support.x + support.w * 0.5) - (placed.x + placed.w * 0.5)
            let leftExp = (placed.x - placed.w * 0.5) - (support.x - support.w * 0.5)
            let frontExp = (support.z + support.d * 0.5) - (placed.z + placed.d * 0.5)
            let backExp = (placed.z - placed.d * 0.5) - (support.z - support.d * 0.5)
            let candidates: [(BalconySide, CGFloat)] = [
                (.posX, rightExp), (.posZ, frontExp), (.negX, leftExp), (.negZ, backExp)
            ]
            if let preferred = candidates.first(where: { $0.0 == pSide && $0.1 >= 12 }) {
                tower[tower.count - 2].sunSpanLanternSide = preferred.0
                appendSlabNode(for: tower[tower.count - 1])
                attachSunSpanLantern(lower: tower[tower.count - 2], upper: tower[tower.count - 1], animate: !reduceMotion)
            } else if let widest = candidates.filter({ $0.1 >= 12 }).max(by: { $0.1 < $1.1 }) {
                tower[tower.count - 2].sunSpanLanternSide = widest.0
                appendSlabNode(for: tower[tower.count - 1])
                attachSunSpanLantern(lower: tower[tower.count - 2], upper: tower[tower.count - 1], animate: !reduceMotion)
            } else {
                // When Sun-Span +8 widens across the shelf, mount a cornice lantern directly on the placed slab
                tower[tower.count - 1].corniceAccent = "lantern"
                appendSlabNode(for: tower[tower.count - 1], attachProps: false)
            }
        } else {
            appendSlabNode(for: placed)
        }
        stories += 1
        score += pts
        if !isRush && !isSprint {
            CourtyardAudioEngine.shared.setAmbientActive(true, stories: stories, zenBoost: isZen)
        }
        if mode != .daily && !isSprint && !isLevel && score > PersistenceManager.shared.bestScore(for: mode) {
            bestDirty = true
        }

        // Sprint 5/10/15/20 split tracking & PB delta flash
        if isSprint && (stories == 5 || stories == 10 || stories == 15 || stories == 20) {
            let split = SprintSplit(story: stories, time: sprintElapsed)
            sprintSplits.append(split)
            let pbSplits = PersistenceManager.shared.timeAttackSplits
            if let pbMatch = pbSplits.first(where: { $0.story == stories }) {
                let diff = sprintElapsed - pbMatch.time
                let ahead = diff <= 0.005
                sprintSplitFlashAhead = ahead
                sprintSplitFlashText = ahead
                    ? String(format: "%dF  %.2fs", stories, diff)
                    : String(format: "%dF +%.2fs", stories, diff)
                sprintSplitFlashUntil = CACurrentMediaTime() + 1.35
                CourtyardAudioEngine.shared.playSplitTick(ahead: ahead)
                HapticsManager.shared.playSplitTick(ahead: ahead)
            } else {
                sprintSplitFlashAhead = true
                sprintSplitFlashText = String(format: "%dF  %.2fs", stories, sprintElapsed)
                sprintSplitFlashUntil = CACurrentMediaTime() + 1.2
                CourtyardAudioEngine.shared.playSplitTick(ahead: true)
                HapticsManager.shared.playSplitTick(ahead: true)
            }
        }

        var tierCrossed: String? = nil
        let nextTier = MonumentTier.name(for: stories)
        if nextTier != lastTierName {
            lastTierName = nextTier
            if !isRush && !isZen && !isSprint && !isLevel {
                tierCrossed = nextTier
                CourtyardAudioEngine.shared.playTierCrossing()
            }
        }
        if isRush && buzzerActive {
            CourtyardAudioEngine.shared.duckForFreeze(false)
        }
        var justBeatRival = false
        if !isZen && !isSprint && !isLevel && beatTarget > 0 && beatMode == mode && !passedBeat && score > beatTarget {
            passedBeat = true
            justBeatRival = true
            spawnBurstParticles(slab: placed, count: 18, color: UIColor(hex: 0xFFE38A))
            CourtyardAudioEngine.shared.playChallengeBeat()
            HapticsManager.shared.playNewBest()
        }
        var justPassedBest = false
        if !isZen && !isSprint && !isLevel && !passedBest && runStartBest > 0 && score > runStartBest {
            passedBest = true
            justPassedBest = true
            if !justBeatRival {
                spawnBurstParticles(slab: placed, count: 14, color: UIColor(hex: 0xFFE38A))
                CourtyardAudioEngine.shared.playNewBestChime()
                HapticsManager.shared.playNewBest()
            }
        }
        if justBeatRival {
            let who = beatBy.isEmpty ? "\(beatTarget)" : beatBy
            flashWhisper("Ribbon Snapped — Beat \(who)!", duration: 1.3)
        } else if let tc = tierCrossed, justPassedBest {
            flashWhisper("The \(tc) — New Best!", duration: 1.25)
        } else if justPassedBest {
            flashWhisper("New Best!", duration: 1.05)
        } else if let tc = tierCrossed {
            flashWhisper("The \(tc)", duration: 1.15)
        }

        if hitstopDuration > 0 {
            hitstopLeft = max(hitstopLeft, hitstopDuration)
        }
        refreshSkyTexture(force: false)

        // Sprint 20F finish!
        if isSprint && cfg.targetStories > 0 && stories >= cfg.targetStories {
            sprintCompleted = true
            focusBracing = false
            spawnBurstParticles(slab: placed, count: 22, color: UIColor(hex: 0xFFE38A))
            flashWhisper(String(format: "20F Complete — %.2fs!", sprintElapsed), duration: 1.2)
            coordinator?.isFinishingRun = true
            active = nil
            activeVisualNode?.removeFromParent()
            activeVisualNode = nil
            guideShapeNode.path = nil
            guideHaloNode.path = nil
            previewFillNode.path = nil
            secondaryFillNode.path = nil
            previewHaloNode.path = nil
            previewShapeNode.path = nil
            secondaryPreviewNode.path = nil
            archAccentNode.path = nil
            mistOverlayNode.removeAllChildren()
            centerRippleNode.path = nil
            focusHaloNode.path = nil
            hotGlintNode.path = nil
            coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: false, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
            publishSprintAndControls()
            let delayMs = reduceMotion ? 180 : 340
            cancelPendingGameOver()
            coordinator?.isFinishingRun = true
            pendingGameOverTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(delayMs))
                guard !Task.isCancelled, let self, self.phase == .playing else { return }
                self.pendingGameOverTask = nil
                self.triggerGameOver(voluntary: true)
            }
            return
        }

        // Blueprint Level goal check!
        if isLevel && cfg.targetStories > 0 && stories >= cfg.targetStories, let bp = cfg.blueprint {
            focusBracing = false
            let metBalconies = balconies >= cfg.targetBalconies
            let metTime = cfg.timeLimit <= 0 || sprintElapsed <= cfg.timeLimit
            if metBalconies && metTime {
                levelWon = true
                let minEnd = min(placed.w, placed.d)
                levelStars = bp.evaluateStars(perfects: perfects, balconies: balconies, elapsed: sprintElapsed, minEndDim: minEnd)
                levelFailReason = nil
                spawnBurstParticles(slab: placed, count: 22, color: UIColor(hex: 0xFFE38A))
                flashWhisper("\(bp.name) Cleared — \(String(repeating: "★", count: levelStars))!", duration: 1.2)
            } else {
                levelWon = false
                levelStars = 0
                levelFailReason = !metBalconies
                    ? "Needed \(cfg.targetBalconies) balconies (built \(balconies))"
                    : String(format: "Needed under %.1fs (finished %.2fs)", cfg.timeLimit, sprintElapsed)
                flashWhisper(levelFailReason ?? "Blueprint incomplete", duration: 1.2)
            }
            coordinator?.isFinishingRun = true
            active = nil
            activeVisualNode?.removeFromParent()
            activeVisualNode = nil
            guideShapeNode.path = nil
            guideHaloNode.path = nil
            previewFillNode.path = nil
            secondaryFillNode.path = nil
            previewHaloNode.path = nil
            previewShapeNode.path = nil
            secondaryPreviewNode.path = nil
            archAccentNode.path = nil
            mistOverlayNode.removeAllChildren()
            centerRippleNode.path = nil
            focusHaloNode.path = nil
            hotGlintNode.path = nil
            coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: false, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
            publishSprintAndControls()
            let delayMs = reduceMotion ? 180 : 340
            cancelPendingGameOver()
            coordinator?.isFinishingRun = true
            pendingGameOverTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(delayMs))
                guard !Task.isCancelled, let self, self.phase == .playing else { return }
                self.pendingGameOverTask = nil
                self.triggerGameOver(voluntary: levelWon)
            }
            return
        }

        if isRush && buzzerActive {
            let earnedBuzzer = isPerfect
            if earnedBuzzer {
                buzzerAwarded = true
                spawnBurstParticles(slab: placed, count: 18, color: UIColor(hex: 0xFFE38A))
                if !justBeatRival && !justPassedBest {
                    CourtyardAudioEngine.shared.playChallengeBeat()
                }
                HapticsManager.shared.playKeystone()
                flashWhisper("Buzzer Beater (+8!)", duration: 1.0)
            }
            coordinator?.isFinishingRun = true
            active = nil
            activeVisualNode?.removeFromParent()
            activeVisualNode = nil
            guideShapeNode.path = nil
            guideHaloNode.path = nil
            previewFillNode.path = nil
            secondaryFillNode.path = nil
            previewHaloNode.path = nil
            previewShapeNode.path = nil
            secondaryPreviewNode.path = nil
            archAccentNode.path = nil
            hotGlintNode.path = nil
            coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: true, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
            let delayMs = reduceMotion ? 220 : 340
            cancelPendingGameOver()
            coordinator?.isFinishingRun = true
            pendingGameOverTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(delayMs))
                guard !Task.isCancelled, let self, self.phase == .playing else { return }
                self.pendingGameOverTask = nil
                self.triggerGameOver(voluntary: true)
            }
            return
        }

        spawnActiveSlab()
        if !isRush && !isSprint && !isLevel {
            saveActiveRunSnapshotIfEligible()
        }
        updateHorizonRibbonNode()
        coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: buzzerActive, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
        publishSprintAndControls()
    }

    private func triggerGameOver(voluntary: Bool, silentAudioHaptics: Bool = false) {
        guard phase != .gameover else { return }
        self.isPaused = false
        cancelPendingGameOver()
        flushPendingBest()
        PersistenceManager.shared.clearSavedRunIfMatching(mode: mode, dailyDateKey: mode == .daily ? dailyDateKey : nil)
        phase = .gameover
        active = nil
        rushResumeHold = false
        rushAwaitFirstDrop = false
        sprintAwaitFirstDrop = false
        focusBracing = false
        tension = 0
        centerRipple = 0
        buzzerActive = false
        solarFever = false
        activeVisualNode?.removeFromParent()
        activeVisualNode = nil
        guideShapeNode.path = nil
        guideHaloNode.path = nil
        previewFillNode.path = nil
        secondaryFillNode.path = nil
        previewHaloNode.path = nil
        previewShapeNode.path = nil
        secondaryPreviewNode.path = nil
        archAccentNode.path = nil
        mistOverlayNode.removeAllChildren()
        centerRippleNode.path = nil
        focusHaloNode.path = nil
        hotGlintNode.path = nil
        hitstopLeft = 0
        gameOverTime = CACurrentMediaTime()
        lastGameOverWallTime = gameOverTime
        lastUpdateTime = 0
        if !silentAudioHaptics || CourtyardAudioEngine.hasInitialized {
            CourtyardAudioEngine.shared.setGameplayActive(false)
            CourtyardAudioEngine.shared.duckForFreeze(false)
            CourtyardAudioEngine.shared.setAmbientActive(mode == .zen && voluntary && !silentAudioHaptics, stories: stories, zenBoost: true)
        }

        let cfg = activeRunConfig
        if mode.rushSeconds > 0 && !PersistenceManager.shared.hasSeenRushHint {
            PersistenceManager.shared.hasSeenRushHint = true
        }

        // Fruit-Rush End-of-Round Festival Bonuses (persisted immediately!)
        let baseScore = score
        rushBonuses = computeRushBonuses()
        if !rushBonuses.isEmpty {
            score += rushBonuses.reduce(0) { $0 + $1.pts }
        }

        if (stories >= 3 || (mode == .zen && stories >= 1)), let top = tower.last, min(top.w, top.d) >= 34 {
            let sc = IsometricMath.clamp(min(top.w, top.d) / 138, 0.38, 1.08)
            let pergola = makeBlenderPropNode(named: "prop-pergola", worldX: top.x, worldY: top.y + IsometricMath.slabHeight, worldZ: top.z, targetHeight: 92 * sc, animate: !UIAccessibility.isReduceMotionEnabled)
            pergola.zPosition = CGFloat(top.level) * 10.0 + 8.5
            towerLayer.addChild(pergola)
        }

        var isNewBest = false
        if cfg.isSprint {
            if sprintCompleted && sprintElapsed > 0 {
                let prevBest = PersistenceManager.shared.bestTimeAttack
                if prevBest <= 0 || sprintElapsed < prevBest {
                    isNewBest = true
                    PersistenceManager.shared.setBestTimeAttack(sprintElapsed)
                    PersistenceManager.shared.timeAttackSplits = sprintSplits
                }
            }
        } else if cfg.isLevel, let bp = cfg.blueprint {
            if levelWon && levelStars > 0 {
                let prevStars = PersistenceManager.shared.blueprintProgress[bp.id]?.stars ?? 0
                isNewBest = levelStars > prevStars
                PersistenceManager.shared.recordBlueprintClear(
                    levelId: bp.id,
                    stars: levelStars,
                    elapsed: sprintElapsed,
                    hasTimeLimit: cfg.timeLimit > 0
                )
            }
        } else if mode == .daily {
            isNewBest = PersistenceManager.shared.recordScore(score, stories: stories, for: .daily, dateKey: dailyDateKey)
        } else {
            PersistenceManager.shared.recordScore(score, stories: stories, for: mode)
            isNewBest = score > runStartBest && score > 0
        }

        let laurelRes = PersistenceManager.shared.recordLaurelAndUnlocks(
            mode: mode,
            score: score,
            stories: stories,
            balconies: balconies,
            cadence: mode == .daily ? dailyCadence : nil,
            dateKey: mode == .daily ? dailyDateKey : nil
        )
        runLaurelRank = laurelRes.rank
        runUnlockedStyles = laurelRes.newlyUnlocked

        if !cfg.isSprint && !cfg.isLevel {
            PersistenceManager.shared.saveTodaySkyline(score: score, stories: stories, tower: tower, dateKey: mode == .daily ? dailyDateKey : nil)
            skylineHistory = PersistenceManager.shared.loadSkyline()
            rebuildSkylineLayer()
            if mode != .daily || dailyDateKey == DailyRNG.dateKey() {
                GameCenterManager.shared.submit(score: score, for: mode, dateKey: mode == .daily ? dailyDateKey : nil)
            }
        }

        let rivalActive = mode != .zen && !cfg.isSprint && !cfg.isLevel && beatTarget > 0 && beatMode == mode
        let rivalBeaten = rivalActive && score > beatTarget
        let allowNewBest = isNewBest && !(rivalActive && !rivalBeaten) && mode != .zen
        let rushCleanFinish = mode.rushSeconds > 0 ? (stories >= 15 && !(rivalActive && !rivalBeaten)) : voluntary
        if !silentAudioHaptics {
            if cfg.isLevel && levelWon {
                CourtyardAudioEngine.shared.playBlueprintVictory(stars: levelStars)
                HapticsManager.shared.playBlueprintVictory(stars: levelStars)
            } else if cfg.isSprint && sprintCompleted {
                CourtyardAudioEngine.shared.playBlueprintVictory(stars: isNewBest ? 3 : 2)
                HapticsManager.shared.playBlueprintVictory(stars: isNewBest ? 3 : 2)
            } else {
                CourtyardAudioEngine.shared.playGameOver(isNewBest: allowNewBest || rivalBeaten || rushCleanFinish)
                if allowNewBest || rivalBeaten {
                    HapticsManager.shared.playNewBest()
                } else {
                    HapticsManager.shared.playGameOver()
                }
            }
        }
        computeGameOverCamera()
        if UIAccessibility.isReduceMotionEnabled || silentAudioHaptics {
            camX = targetCamX
            camY = targetCamY
            zoom = targetZoom
            originYFactor = targetOriginYFactor
            applyWorldTransform()
        }
        updateHorizonRibbonNode()
        coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: 0, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: 0, frenzyMax: frenzyMax, freezeLeft: 0, solarFever: false, buzzerActive: false, runStartBest: runStartBest, whisper: nil, isNewBest: isNewBest, marks: runMarks, rushBonuses: rushBonuses, baseScore: baseScore, laurelRank: runLaurelRank, earnedNewLaurel: laurelRes.earnedNewLaurel, unlockedStyles: runUnlockedStyles)
        publishSprintAndControls()
    }

    // MARK: - 120Hz Pure-GPU Update Loop

    private func computeElasticSquash(settle: CGFloat, amp: CGFloat) -> CGFloat {
        // Impact-first: compressed at frame 0 (settle == 1), rebounds slightly, settles cleanly to 1.0
        let t = IsometricMath.clamp(1.0 - settle, 0, 1)
        let damped = -0.65 * exp(-5.4 * t) * cos(t * .pi * 2.3)
        return 1.0 + damped * amp
    }

    override func update(_ currentTime: TimeInterval) {
        if phase == .paused { return }
        let dt = lastUpdateTime == 0 ? 0.008 : max(0, min(0.05, currentTime - lastUpdateTime))
        lastUpdateTime = currentTime
        let cdt = CGFloat(dt)
        time += cdt
        let cfg = activeRunConfig
        let isRush = cfg.rushSeconds > 0
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        if centerRipple > 0 {
            centerRipple = max(0, centerRipple - cdt * 3.4)
        }

        // Micro-hitstop pauses active glide & Rush clock briefly on landmark drops
        var frozenByHitstop = false
        if hitstopLeft > 0 {
            hitstopLeft = max(0, hitstopLeft - cdt)
            frozenByHitstop = hitstopLeft > 0
        }

        let camLerp = 1 - exp(-(isRush ? 15.0 : 6.5) * cdt)
        camX = IsometricMath.lerp(camX, targetCamX, camLerp)
        camY = IsometricMath.lerp(camY, targetCamY, camLerp)
        zoom = IsometricMath.lerp(zoom, targetZoom, 1 - exp(-4.6 * cdt))
        originYFactor = IsometricMath.lerp(originYFactor, targetOriginYFactor, 1 - exp(-5.0 * cdt))

        // Critically-damped vertical recoil (k=340, c=26), lateral recoil kick, & subtle zoom impulse
        if reduceMotion {
            bounceOffset = 0
            bounceVel = 0
            camKickX = 0
            camKickVelX = 0
            zoomImpulse = 0
            shake = 0
        } else {
            let subSteps = max(1, Int(ceil(cdt / 0.008)))
            let subDt = cdt / CGFloat(subSteps)
            for _ in 0..<subSteps {
                let accelY = -340 * bounceOffset - 26 * bounceVel
                bounceVel += accelY * subDt
                bounceOffset += bounceVel * subDt

                let accelX = -280 * camKickX - 24 * camKickVelX
                camKickVelX += accelX * subDt
                camKickX += camKickVelX * subDt
            }

            if zoomImpulse > 0 {
                zoomImpulse *= exp(-12.5 * cdt)
                if zoomImpulse < 0.0005 { zoomImpulse = 0 }
            }

            if shake > 0 {
                shakeTime += cdt
                shake *= exp(-14 * cdt)
                if shake < 0.08 { shake = 0 }
            }
        }

        if phase == .menu {
            targetCamY = IsometricMath.slabHeight * 1.4 + (reduceMotion ? 0 : sin(time * 1.25) * 5)
        }

        if phase == .playing && resumeRamp < 1 {
            resumeRamp = min(1, resumeRamp + cdt / 0.65)
        }

        if phase == .playing, whisperFlashText != nil, CACurrentMediaTime() >= whisperFlashUntil {
            whisperFlashText = nil
            coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: buzzerActive, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
        }

        if phase == .playing && isRush && !frozenByHitstop && !rushResumeHold && !rushAwaitFirstDrop && pendingGameOverTask == nil {
            if buzzerActive {
                buzzerLeft = max(0, buzzerLeft - dt)
                if currentTime - lastTimerPublishTime >= 0.055 {
                    lastTimerPublishTime = currentTime
                    coordinator?.syncTimer(0, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: true, buzzerLeft: buzzerLeft, whisper: currentWhisper())
                }
                if buzzerLeft <= 0 {
                    buzzerActive = false
                    triggerGameOver(voluntary: true)
                    return
                }
            } else {
                let otSec = mode.overtimeSeconds > 0 ? mode.overtimeSeconds : 8
                var stateBoundaryFlushed = false
                if freezeLeft > 0 {
                    // Freeze pauses both the round clock AND the Frenzy timer so Freeze + Frenzy synergies!
                    let prevFreeze = freezeLeft
                    freezeLeft = max(0, freezeLeft - dt)
                    if freezeLeft <= 0.45 && !freezeThawPlayed {
                        freezeThawPlayed = true
                        CourtyardAudioEngine.shared.playFreezeThaw()
                    }
                    if prevFreeze > 0 && freezeLeft <= 0 {
                        stateBoundaryFlushed = true
                        CourtyardAudioEngine.shared.duckForFreeze(false)
                        if frenzyLeft <= 0 { solarFever = false }
                    }
                } else {
                    if frenzyLeft > 0 {
                        let prevFrenzy = frenzyLeft
                        frenzyLeft = max(0, frenzyLeft - dt)
                        frenzyPulseTimer += dt
                        if frenzyPulseTimer >= 0.25 {
                            frenzyPulseTimer -= 0.25
                            frenzyPulseStep += 1
                            CourtyardAudioEngine.shared.playFrenzyPulse(solar: solarFever, accent: frenzyPulseStep % 2 == 0)
                        }
                        if prevFrenzy > 0 && frenzyLeft <= 0 {
                            stateBoundaryFlushed = true
                            frenzyMax = 5.0
                            solarFever = false
                            frenzyPulseTimer = 0
                            CourtyardAudioEngine.shared.playFrenzyEnd()
                        }
                    } else {
                        frenzyPulseTimer = 0
                    }
                    timeLeft = max(0, timeLeft - dt)
                }
                if timeLeft <= otSec && !overtimeTriggered && timeLeft > 0 {
                    overtimeTriggered = true
                    stateBoundaryFlushed = true
                    lastTickSec = Int(ceil(timeLeft))
                    CourtyardAudioEngine.shared.playOvertimeDrop()
                    flashWhisper("Final 8s (2× Perfects)", duration: 1.1)
                }
                if freezeLeft <= 0 {
                    let secCeil = Int(ceil(timeLeft))
                    if secCeil <= Int(otSec) && secCeil >= 1 && secCeil < lastTickSec {
                        lastTickSec = secCeil
                        CourtyardAudioEngine.shared.playCountdownTick(sec: secCeil, halfBeat: false)
                        if secCeil <= 5 {
                            HapticsManager.shared.playCountdownTick()
                        }
                    }
                    if timeLeft <= 4.0 && timeLeft > 0.1 {
                        let halfCeil = Int(ceil(timeLeft * 2))
                        if halfCeil < lastTickHalf {
                            lastTickHalf = halfCeil
                            if halfCeil % 2 == 1 {
                                CourtyardAudioEngine.shared.playCountdownTick(sec: Int(ceil(timeLeft)), halfBeat: true)
                            }
                        }
                    }
                }
                let tenth = Int(ceil(timeLeft * 10))
                if stateBoundaryFlushed || tenth != lastTimerPublishTenth || ((freezeLeft > 0 || frenzyLeft > 0) && currentTime - lastTimerPublishTime >= 0.065) {
                    lastTimerPublishTenth = tenth
                    lastTimerPublishTime = currentTime
                    coordinator?.syncTimer(timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: false, buzzerLeft: 0, whisper: currentWhisper())
                }
                if timeLeft <= 0 {
                    if let curActive = active, stories >= 1 && !buzzerTriggered {
                        buzzerTriggered = true
                        buzzerActive = true
                        buzzerLeft = 1.4
                        buzzerBouncesStart = curActive.bounces
                        CourtyardAudioEngine.shared.playBuzzerBell()
                        HapticsManager.shared.playKeystone()
                        flashWhisper("Final Bell — Last Drop!", duration: 1.4)
                        coordinator?.syncTimer(0, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: true, buzzerLeft: buzzerLeft, whisper: currentWhisper())
                    } else {
                        triggerGameOver(voluntary: true)
                        return
                    }
                }
            }
        }

        // Sprint & Timed Blueprint clock + Breath Focus + Narrow-Ledge Tension
        if phase == .playing && !frozenByHitstop && !rushResumeHold && pendingGameOverTask == nil {
            var needsSprintPublish = false
            if (cfg.isSprint || (cfg.isLevel && cfg.timeLimit > 0)) && !sprintAwaitFirstDrop {
                sprintElapsed += dt
                if cfg.isLevel && cfg.timeLimit > 0 && sprintElapsed >= cfg.timeLimit {
                    levelWon = false
                    levelStars = 0
                    levelFailReason = String(format: "Time expired (%.1fs limit)", cfg.timeLimit)
                    triggerGameOver(voluntary: false)
                    return
                }
                needsSprintPublish = true
            }
            if cfg.holdBrace {
                if focusBracing {
                    focusCharge = max(0, focusCharge - cdt / 0.85)
                    if focusCharge <= 0 {
                        focusBracing = false
                    }
                    needsSprintPublish = true
                } else if focusCharge < 1.0 {
                    focusCharge = min(1.0, focusCharge + cdt * 0.12)
                    needsSprintPublish = true
                }
            }
            var targetTension: CGFloat = 0
            if let top = tower.last {
                let narrow = min(top.w, top.d)
                if narrow <= 84 {
                    targetTension = max(targetTension, IsometricMath.clamp((84 - narrow) / 50, 0, 1))
                }
            }
            if cfg.targetStories > 0 && stories >= cfg.targetStories - 2 {
                targetTension = max(targetTension, 0.72)
            }
            let prevTension = tension
            tension = IsometricMath.lerp(tension, targetTension, 1 - exp(-5.0 * cdt))
            if abs(tension - prevTension) > 0.01 {
                needsSprintPublish = true
            }
            if sprintSplitFlashText != nil && CACurrentMediaTime() >= sprintSplitFlashUntil {
                sprintSplitFlashText = nil
                needsSprintPublish = true
            }
            if needsSprintPublish && (currentTime - lastSprintPublishTime >= 0.04) {
                lastSprintPublishTime = currentTime
                publishSprintAndControls()
            }
        }

        // Update twinkling stars in dark mode (threshold matches Postcard: stories >= 15)
        refreshStarNodesAlpha(reduceMotion: reduceMotion)

        // Impact-first elastic squash, volume-preserving bulge, backOut widenAnim, & 55ms magnetic snap
        for idx in max(0, tower.count - 5)..<tower.count where idx < slabNodes.count {
            let node = slabNodes[idx]
            var yS: CGFloat = 1
            var xS: CGFloat = 1
            if tower[idx].settle > 0 && !reduceMotion {
                tower[idx].settle = max(0, tower[idx].settle - cdt * (isRush ? 6.2 : 4.6))
                yS = computeElasticSquash(settle: tower[idx].settle, amp: tower[idx].squashAmp)
                xS = 1.0 + (1.0 - yS) * 0.48
            } else {
                tower[idx].settle = 0
            }
            if tower[idx].widenAnim > 0 && !reduceMotion {
                tower[idx].widenAnim = max(0, tower[idx].widenAnim - cdt * 4.2)
                let p = 1.0 - tower[idx].widenAnim
                let c1: CGFloat = 1.5
                let c3 = c1 + 1.0
                let backOut = 1.0 + c3 * pow(p - 1.0, 3) + c1 * pow(p - 1.0, 2)
                let widenScale = 0.88 + 0.12 * backOut
                xS *= widenScale
                yS *= 0.94 + 0.06 * backOut
            } else {
                tower[idx].widenAnim = 0
            }
            node.xScale = xS
            node.yScale = yS

            if tower[idx].snapAnim > 0 && !reduceMotion {
                tower[idx].snapAnim = max(0, tower[idx].snapAnim - cdt / 0.055)
                let ease = pow(tower[idx].snapAnim, 2)
                let s = tower[idx]
                node.position = worldPoint(s.x + s.snapX * ease, s.y, s.z + s.snapZ * ease)
            } else if tower[idx].snapAnim > 0 {
                tower[idx].snapAnim = 0
                let s = tower[idx]
                node.position = worldPoint(s.x, s.y, s.z)
            }
        }

        // Move active GPU slab node + update diegetic guides
        if phase == .playing, var a = active {
            if !frozenByHitstop && !rushResumeHold {
                let prevBounces = a.bounces
                let prevPos = a.axisX ? a.x : a.z
                a.dropAnim = max(0, a.dropAnim - cdt * (isRush ? 16.0 : 5.8))
                var pos = prevPos
                let mid = (a.minPos + a.maxPos) * 0.5
                let halfRange = max(1, (a.maxPos - a.minPos) * 0.5)
                let normDist = IsometricMath.clamp(abs(pos - mid) / halfRange, 0, 1)
                // Smooth outer 28% cosine rail cushion so bounces feel natural without altering center timing
                let edgeFrac = max(0, (normDist - 0.72) / 0.28)
                let railEase = 1.0 - (isRush ? 0.14 : 0.32) * (0.5 - 0.5 * cos(edgeFrac * .pi))
                let freezeMult: CGFloat
                if isRush && freezeLeft > 0 {
                    freezeMult = freezeLeft < 0.45 ? IsometricMath.lerp(1.0, 0.76, CGFloat(freezeLeft / 0.45)) : 0.76
                } else {
                    freezeMult = 1.0
                }
                let buzzerMult: CGFloat = (isRush && buzzerActive) ? 0.72 : 1.0
                let focusMult: CGFloat = (focusBracing && cfg.holdBrace && focusCharge > 0) ? 0.58 : 1.0
                let windMult: CGFloat = cfg.speedWaveAmp > 0 ? (1.0 + sin(time * 3.1) * cfg.speedWaveAmp) : 1.0
                pos += a.dir * a.speed * railEase * freezeMult * buzzerMult * focusMult * windMult * resumeRamp * cdt

                if pos > a.maxPos {
                    pos = 2 * a.maxPos - pos
                    a.dir = -1
                    if !rushAwaitFirstDrop && !sprintAwaitFirstDrop { a.bounces += 1 }
                } else if pos < a.minPos {
                    pos = 2 * a.minPos - pos
                    a.dir = 1
                    if !rushAwaitFirstDrop && !sprintAwaitFirstDrop { a.bounces += 1 }
                }

                // Harmonic Center-Crossing Heartbeat (subtle tone + selection haptic + golden ripple)
                if let below = tower.last {
                    let centerRef = a.axisX ? below.x : below.z
                    let prevD = prevPos - centerRef
                    let nextD = pos - centerRef
                    if (prevD < 0 && nextD >= 0) || (prevD > 0 && nextD <= 0) {
                        centerRipple = 1.0
                        CourtyardAudioEngine.shared.playCenterPulse(isMist: cfg.mistCue, level: a.level)
                        HapticsManager.shared.playCenterPulse(isMist: cfg.mistCue)
                    }
                }

                if a.axisX { a.x = pos } else { a.z = pos }
                active = a
                if prevBounces == 0 && a.bounces > 0 && (a.kind == .keystone || (a.kind == .arch && pendingCantilever?.level == a.level - 1)) {
                    coordinator?.syncFromScene(phase: phase, score: score, stories: stories, perfects: perfects, balconies: balconies, hotDrops: hotDrops, hotChain: hotChain, maxStreak: maxStreak, timeLeft: timeLeft, frenzyLeft: frenzyLeft, frenzyMax: frenzyMax, freezeLeft: freezeLeft, solarFever: solarFever, buzzerActive: buzzerActive, runStartBest: runStartBest, whisper: currentWhisper(), isNewBest: false, marks: runMarks)
                }
                // Final Bell allows 1 full return pass across center (2 bounces) before expiring
                if isRush && buzzerActive && a.bounces >= buzzerBouncesStart + 2 {
                    buzzerActive = false
                    triggerGameOver(voluntary: true)
                    return
                }
            }

            let baseLift = pow(a.dropAnim, 2.2) * (isRush ? 7 : 14)
            var sweetDip: CGFloat = 0
            if let below = tower.last {
                let prevC = a.axisX ? below.x : below.z
                let curC = a.axisX ? a.x : a.z
                let prevS = a.axisX ? below.w : below.d
                let pThresh = perfectThreshold(prevSize: prevS, speed: a.speed, kind: a.kind)
                let absD = abs(curC - prevC)
                let isSpecialFruit = isRush && (a.kind == .fiesta || a.kind == .freeze)
                let lockSpan = isSpecialFruit ? max(pThresh, prevS * 0.16) : pThresh
                if absD <= lockSpan && !reduceMotion {
                    let t = 1.0 - (absD / max(1, lockSpan))
                    sweetDip = -2.4 * t * t
                }
                updateActiveGuides(active: a, below: below, lift: baseLift + sweetDip)
            }
            activeVisualNode?.position = worldPoint(a.x, a.y + baseLift + sweetDip, a.z)
        }

        // Cleave-Hang-Tumble debris physics (75ms light-gravity hang + 45ms rotation lock, then crisp fall)
        for i in stride(from: debris.count - 1, through: 0, by: -1) {
            debris[i].age += cdt
            let gravity: CGFloat = debris[i].age < 0.075 ? 180 : 720
            debris[i].vy -= gravity * cdt
            debris[i].x += debris[i].vx * cdt
            debris[i].y += debris[i].vy * cdt
            debris[i].z += debris[i].vz * cdt
            if !reduceMotion && debris[i].age >= 0.045 {
                debris[i].rot += debris[i].vrot * cdt
            }
            if debris[i].age > 0.36 {
                debris[i].alpha -= cdt * 1.15
            }

            let d = debris[i]
            d.node.position = worldPoint(d.x, d.y, d.z)
            d.node.zRotation = -d.rot
            d.node.alpha = max(0, d.alpha)
            if d.alpha <= 0 {
                d.node.removeFromParent()
                debris.remove(at: i)
            }
        }

        // Particles
        for i in stride(from: particles.count - 1, through: 0, by: -1) {
            particles[i].life += cdt
            particles[i].vy -= 140 * cdt
            particles[i].x += particles[i].vx * cdt
            particles[i].y += particles[i].vy * cdt
            particles[i].z += particles[i].vz * cdt
            let p = particles[i]
            let t = p.life / p.maxLife
            p.node.position = worldPoint(p.x, p.y, p.z)
            p.node.alpha = max(0, 1 - t)
            p.node.setScale(max(0.1, 1 - t * 0.35))
            if p.life >= p.maxLife {
                p.node.removeFromParent()
                particles.remove(at: i)
            }
        }

        // Rings
        for i in stride(from: rings.count - 1, through: 0, by: -1) {
            rings[i].progress += cdt * (isRush ? 2.4 : 1.95)
            let r = rings[i]
            if r.progress >= 1 {
                r.node.removeFromParent()
                rings.remove(at: i)
            } else {
                let ease = 1 - pow(1 - r.progress, 3)
                r.node.setScale(1 + ease * 0.28)
                r.node.alpha = (1 - r.progress) * (r.gold ? 0.82 : 0.62)
            }
        }

        // Chalk touch rings (160ms)
        for i in stride(from: tapRings.count - 1, through: 0, by: -1) {
            tapRings[i].progress += cdt / 0.16
            let tr = tapRings[i]
            if tr.progress >= 1 {
                tr.node.removeFromParent()
                tapRings.remove(at: i)
            } else {
                let ease = 1 - pow(1 - tr.progress, 2)
                tr.node.setScale(0.55 + ease * 1.15)
                tr.node.alpha = (1 - tr.progress) * 0.42
            }
        }

        applyWorldTransform()
        if phase == .playing || phase == .gameover {
            updateHorizonRibbonNode()
        }
    }

    // MARK: - World Space Projection (SpriteKit Y-Up)

    private func worldPoint(_ wx: CGFloat, _ wy: CGFloat, _ wz: CGFloat) -> CGPoint {
        let isoX = (wx - wz) * IsometricMath.cos30
        let isoY = wy - (wx + wz) * IsometricMath.sin30 // +wy goes UP in SpriteKit!
        return CGPoint(x: isoX, y: isoY)
    }

    private func applyWorldTransform() {
        let effectiveZoom = zoom * (1.0 + zoomImpulse)
        worldNode.setScale(effectiveZoom)
        let originX = size.width * 0.5
        let originY = size.height * originYFactor
        // Horizontal-only damped head-shake strictly on Rush Whiff (never vertical buzz!)
        let sx: CGFloat = shake > 0.05 ? sin(shakeTime * 34.0) * shake : 0
        // Note: positive bounceOffset compresses tower downward in screen space (-y in SpriteKit)
        worldNode.position = CGPoint(
            x: originX + sx + camKickX - camX * effectiveZoom,
            y: originY - (camY + bounceOffset) * effectiveZoom
        )
    }

    // MARK: - GPU Node Builders (Built Once per Slab!)

    private func refreshSkyTexture(force: Bool) {
        let bucket = min(20, stories / 3)
        let aspect = size.width / max(1, size.height)
        guard force || bucket != lastSkyBucket || isLightTheme != lastSkyLight || abs(aspect - lastSkyAspect) > 0.04 else { return }
        lastSkyBucket = bucket
        lastSkyLight = isLightTheme
        lastSkyAspect = aspect
        skyRenderGen += 1
        let gen = skyRenderGen

        // Capture UIKit assets & colors strictly on the main thread before any background CoreGraphics work
        let cols = IsometricMath.skyColors(stories: stories, isLight: isLightTheme)
        let topCG = cols.top.cgColor
        let botCG = cols.bot.cgColor
        let isLight = isLightTheme
        let curStories = stories
        let targetSize = size
        let paintedCG = UIImage(named: isLight ? "sky-morning" : "sky-dusk")?.cgImage

        let renderSkyCG: @Sendable () -> CGImage? = {
            let width = 540
            let height = max(360, min(1200, Int(round(CGFloat(width) * targetSize.height / max(1, targetSize.width)))))
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            guard let cg = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return nil }

            let cw = CGFloat(width), ch = CGFloat(height)
            // CGContext origin is bottom-left: draw topCG at y=height down to botCG at y=0
            if let grad = CGGradient(colorsSpace: colorSpace, colors: [topCG, botCG] as CFArray, locations: [0, 1]) {
                cg.drawLinearGradient(grad, start: CGPoint(x: 0, y: ch), end: .zero, options: [])
            }
            if let paintedCG {
                let skyAlpha = IsometricMath.clamp(0.88 - CGFloat(max(0, curStories - 20)) * 0.009, 0.48, 0.88)
                let srcW = CGFloat(paintedCG.width), srcH = CGFloat(paintedCG.height)
                let scale = max(cw / max(1, srcW), ch / max(1, srcH))
                let drawW = srcW * scale
                let drawH = srcH * scale
                let drawRect = CGRect(x: (cw - drawW) * 0.5, y: (ch - drawH) * 0.5, width: drawW, height: drawH)
                cg.saveGState()
                cg.setAlpha(skyAlpha)
                cg.draw(paintedCG, in: drawRect)
                cg.restoreGState()
            }
            return cg.makeImage()
        }

        if force {
            if let cgImg = renderSkyCG() {
                skySprite.texture = SKTexture(cgImage: cgImg)
                skySprite.size = targetSize
            }
        } else {
            skyRenderQueue.async { [weak self] in
                guard let cgImg = renderSkyCG() else { return }
                Task { @MainActor [weak self] in
                    guard let self, self.skyRenderGen == gen, self.lastSkyBucket == bucket, self.isLightTheme == isLight else { return }
                    self.skySprite.texture = SKTexture(cgImage: cgImg)
                    self.skySprite.size = self.size
                }
            }
        }
    }

    func refreshCloudSkyline() {
        skylineHistory = PersistenceManager.shared.loadSkyline()
        rebuildSkylineLayer()
    }

    func rebuildSkylineLayer() {
        skylineLayer.removeAllChildren()
        guard !skylineHistory.isEmpty, size.width > 10 else { return }
        let horizonY = size.height * 0.12
        let slots: [CGFloat] = [0.10, 0.90, 0.21, 0.79, 0.04, 0.96, 0.29]
        for (idx, entry) in skylineHistory.enumerated() {
            let bx = slots[idx % slots.count] * size.width
            let tier = idx % 3
            let sc: CGFloat = 0.13 + CGFloat(tier) * 0.032
            let sh = max(2.6, IsometricMath.slabHeight * sc * 0.85)
            let alpha: CGFloat = isLightTheme ? (0.095 + CGFloat(tier) * 0.032) : (0.14 + CGFloat(tier) * 0.045)
            let col = isLightTheme
                ? UIColor(red: 0.46, green: 0.36, blue: 0.30, alpha: alpha)
                : UIColor(red: 0.21, green: 0.15, blue: 0.26, alpha: alpha)
            let path = CGMutablePath()
            if let first = entry.slabs.first {
                let fw = max(7, CGFloat(first.w + first.d) * 0.5 * sc)
                path.addRect(CGRect(x: bx - fw * 0.55, y: 0, width: fw * 1.1, height: horizonY + 1))
            }
            for (si, sl) in entry.slabs.enumerated() {
                let flare: CGFloat = sl.tag == 2 ? 3.2 : (sl.tag == 1 ? 2.2 : 0)
                let sw = max(6, CGFloat(sl.w + sl.d) * 0.5 * sc) + flare
                let ox = CGFloat(sl.x - sl.z) * 0.35 * sc
                path.addRect(CGRect(x: bx + ox - sw * 0.5, y: horizonY + CGFloat(si) * sh, width: sw, height: sh + 0.5))
            }
            let shape = SKShapeNode(path: path)
            shape.fillColor = col
            shape.strokeColor = .clear
            shape.zPosition = CGFloat(idx) * 0.01
            skylineLayer.addChild(shape)
        }
    }

    private func makeSoftMaterialTexture(named asset: String, strength: CGFloat) -> SKTexture? {
        let key = "\(asset)_\(Int(strength * 100))"
        if let cached = Self.materialTextureCache[key] { return cached }
        guard let src = UIImage(named: asset) else { return nil }
        let side: CGFloat = 128
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = true
        let img = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: fmt).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: side, height: side))
            src.draw(in: CGRect(x: 0, y: 0, width: side, height: side), blendMode: .multiply, alpha: strength)
        }
        let tex = SKTexture(image: img)
        Self.materialTextureCache[key] = tex
        return tex
    }

    private func makeBlenderPropNode(named asset: String, worldX: CGFloat, worldY: CGFloat, worldZ: CGFloat, targetHeight: CGFloat, animate: Bool) -> SKNode {
        let holder = SKNode()
        holder.position = worldPoint(worldX, worldY + 0.5, worldZ)

        let tex: SKTexture
        if let cached = Self.propTextureCache[asset] {
            tex = cached
        } else {
            guard let uiImg = UIImage(named: asset) else { return holder }
            let created = SKTexture(image: uiImg)
            Self.propTextureCache[asset] = created
            tex = created
        }
        let texSize = tex.size()
        let ratio = texSize.width / max(1, texSize.height)
        let drawW = targetHeight * ratio

        let shadow = SKShapeNode(ellipseOf: CGSize(width: drawW * 0.72, height: drawW * 0.32))
        shadow.fillColor = isLightTheme
            ? UIColor(red: 0.21, green: 0.14, blue: 0.09, alpha: 0.19)
            : UIColor(red: 0.07, green: 0.04, blue: 0.09, alpha: 0.30)
        shadow.strokeColor = .clear
        shadow.zPosition = 0.2
        holder.addChild(shadow)

        let sprite = SKSpriteNode(texture: tex)
        sprite.size = CGSize(width: drawW, height: targetHeight)
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0.10)
        sprite.zPosition = 0.4
        holder.addChild(sprite)

        if asset == "prop-lantern" {
            let glow = SKShapeNode(circleOfRadius: targetHeight * (isLightTheme ? 0.26 : 0.42))
            glow.position = CGPoint(x: 0, y: targetHeight * 0.55)
            glow.fillColor = UIColor(hex: 0xFFD97D, alpha: isLightTheme ? 0.16 : 0.32)
            glow.strokeColor = .clear
            glow.blendMode = .add
            glow.zPosition = 0.6
            holder.addChild(glow)
        }

        if animate {
            holder.setScale(0.05)
            holder.run(SKAction.sequence([
                SKAction.scale(to: 1.12, duration: 0.16),
                SKAction.scale(to: 1.0, duration: 0.12)
            ]))
        }
        return holder
    }

    private func rebuildPedestal() {
        pedestalLayer.removeAllChildren()
        let pedDepth: CGFloat = 96
        let bw: CGFloat = phase == .menu ? IsometricMath.baseSize : runBaseW
        let bd: CGFloat = phase == .menu ? IsometricMath.baseSize : runBaseD
        let pal = SlabPalette(
            top: isLightTheme ? UIColor(hex: 0xE4D7C3) : UIColor(hex: 0x6C5C5D),
            top2: isLightTheme ? UIColor(hex: 0xD7C7B0) : UIColor(hex: 0x594B4F),
            left: isLightTheme ? UIColor(hex: 0xC9B8A1) : UIColor(hex: 0x53454A),
            right: isLightTheme ? UIColor(hex: 0xAA9882) : UIColor(hex: 0x3A2F38),
            edge: UIColor(white: 1, alpha: isLightTheme ? 0.58 : 0.22)
        )

        let mistSpan = (bw + bd + 104) * 0.67
        let mist = SKShapeNode(ellipseOf: CGSize(width: mistSpan, height: max(58, mistSpan * 0.245)))
        mist.fillColor = isLightTheme ? UIColor(hex: 0x5C4434).withAlphaComponent(0.14) : UIColor(hex: 0x100A16).withAlphaComponent(0.32)
        mist.strokeColor = .clear
        mist.position = worldPoint(0, -pedDepth - 30, 0)
        mist.zPosition = -10
        pedestalLayer.addChild(mist)

        let lower = makeIsoBoxNode(w: bw + 28, h: pedDepth - 24, d: bd + 28, palette: pal, kind: .stone, balcony: false, garden: false, side: nil, overhang: 0, isPedestal: true)
        lower.position = worldPoint(0, -pedDepth, 0)
        lower.zPosition = 0
        pedestalLayer.addChild(lower)

        let apron = makeIsoBoxNode(w: bw + 52, h: 24, d: bd + 52, palette: pal, kind: .stone, balcony: false, garden: false, side: nil, overhang: 0, isPedestal: true)
        apron.position = worldPoint(0, -24, 0)
        apron.zPosition = 10
        pedestalLayer.addChild(apron)
    }

    private func attachBaseCourtyardProps() {
        // Grounded Blender 3D Mediterranean courtyard props on front stone apron:
        // Placed at zPosition 18.0..18.3 (above Slab 1's walls [10..15.4]) so tall front-apron lantern/olive finials never clip behind Slab 1
        let bw: CGFloat = tower.first?.w ?? runBaseW
        let bd: CGFloat = tower.first?.d ?? runBaseD
        let hx = bw * 0.5 + 14
        let hz = bd * 0.5 + 14
        let baseProps: [(String, CGFloat, CGFloat, CGFloat)] = [
            ("prop-olive",     -hx,  hz - 10, 55),
            ("prop-lantern",    hx, -(hz - 30), 52),
            ("prop-urn",        hx,  hz - 32, 39),
            ("prop-flowerbox",  -10, hz, 39)
        ]
        for (idx, (asset, px, pz, h)) in baseProps.enumerated() {
            let prop = makeBlenderPropNode(named: asset, worldX: px, worldY: 0, worldZ: pz, targetHeight: h, animate: false)
            prop.zPosition = 18.0 + CGFloat(idx) * 0.1
            towerLayer.addChild(prop)
        }
    }

    private func rebuildTowerNodes() {
        towerLayer.removeAllChildren()
        slabNodes.removeAll()
        for (i, s) in tower.enumerated() {
            appendSlabNode(for: s, attachProps: false)
            if i == 0 {
                attachBaseCourtyardProps()
            } else {
                attachLedgeProps(lower: tower[i - 1], upper: s, animate: false)
                if tower[i - 1].sunSpanLanternSide != nil {
                    attachSunSpanLantern(lower: tower[i - 1], upper: s, animate: false)
                }
            }
        }
        if (phase == .menu || (phase == .gameover && (stories >= 3 || (mode == .zen && stories >= 1)))), let top = tower.last, min(top.w, top.d) >= 34 {
            let sc = IsometricMath.clamp(min(top.w, top.d) / 138, 0.38, 1.08)
            let pergola = makeBlenderPropNode(named: "prop-pergola", worldX: top.x, worldY: top.y + IsometricMath.slabHeight, worldZ: top.z, targetHeight: 92 * sc, animate: false)
            pergola.zPosition = CGFloat(top.level) * 10.0 + 8.5
            towerLayer.addChild(pergola)
        }
    }

    private func attachSunSpanLantern(lower: SlabRecord, upper: SlabRecord, animate: Bool) {
        guard let side = lower.sunSpanLanternSide else { return }
        let rightExp = (lower.x + lower.w * 0.5) - (upper.x + upper.w * 0.5)
        let leftExp = (upper.x - upper.w * 0.5) - (lower.x - lower.w * 0.5)
        let frontExp = (lower.z + lower.d * 0.5) - (upper.z + upper.d * 0.5)
        let backExp = (upper.z - upper.d * 0.5) - (lower.z - lower.d * 0.5)
        let pos: (CGFloat, CGFloat, Bool)?
        switch side {
        case .posX where rightExp >= 12:
            pos = ((upper.x + upper.w * 0.5) + rightExp * 0.52, lower.z + lower.d * 0.16, true)
        case .posZ where frontExp >= 12:
            pos = (lower.x + lower.w * 0.16, (upper.z + upper.d * 0.5) + frontExp * 0.52, true)
        case .negX where leftExp >= 12:
            pos = ((upper.x - upper.w * 0.5) - leftExp * 0.52, lower.z + lower.d * 0.16, false)
        case .negZ where backExp >= 12:
            pos = (lower.x + lower.w * 0.16, (upper.z - upper.d * 0.5) - backExp * 0.52, false)
        default:
            pos = nil
        }
        guard let (px, pz, isFrontSide) = pos else { return }
        let heroProp = makeBlenderPropNode(named: "prop-lantern", worldX: px, worldY: lower.y + IsometricMath.slabHeight, worldZ: pz, targetHeight: 46, animate: animate)
        heroProp.zPosition = isFrontSide
            ? (CGFloat(upper.level) * 10.0 + 7.8)
            : (CGFloat(lower.level) * 10.0 + 6.8)
        towerLayer.addChild(heroProp)
    }

    private func attachLedgeProps(lower: SlabRecord, upper: SlabRecord, animate: Bool) {
        let slabSpan = min(lower.w, lower.d)
        guard slabSpan >= 44 else { return }
        let widthFactor = IsometricMath.clamp(slabSpan / 118, 0.58, 1.0)
        let pool = ["prop-olive", "prop-lantern", "prop-flowerbox", "prop-awning", "prop-urn"]
        let heights: [String: CGFloat] = [
            "prop-olive": 52, "prop-lantern": 50, "prop-flowerbox": 42, "prop-awning": 56, "prop-urn": 40
        ]
        let lMinX = lower.x - lower.w * 0.5, lMaxX = lower.x + lower.w * 0.5
        let lMinZ = lower.z - lower.d * 0.5, lMaxZ = lower.z + lower.d * 0.5
        let uMinX = upper.x - upper.w * 0.5, uMaxX = upper.x + upper.w * 0.5
        let uMinZ = upper.z - upper.d * 0.5, uMaxZ = upper.z + upper.d * 0.5

        var candidates: [(front: Bool, side: BalconySide, margin: CGFloat, x: CGFloat, z: CGFloat)] = []
        if lower.sunSpanLanternSide != .posX && lMaxX - uMaxX >= 22 {
            candidates.append((true, .posX, lMaxX - uMaxX, uMaxX + (lMaxX - uMaxX) * 0.52, IsometricMath.clamp(lower.z + lower.d * 0.14, lMinZ + 14, lMaxZ - 14)))
        }
        if lower.sunSpanLanternSide != .posZ && lMaxZ - uMaxZ >= 22 {
            candidates.append((true, .posZ, lMaxZ - uMaxZ, IsometricMath.clamp(lower.x + lower.w * 0.14, lMinX + 14, lMaxX - 14), uMaxZ + (lMaxZ - uMaxZ) * 0.52))
        }
        if lower.sunSpanLanternSide != .negX && uMinX - lMinX >= 24 {
            candidates.append((false, .negX, uMinX - lMinX, lMinX + (uMinX - lMinX) * 0.48, IsometricMath.clamp(lower.z + lower.d * 0.28, lMinZ + 14, lMaxZ - 14)))
        }
        if lower.sunSpanLanternSide != .negZ && uMinZ - lMinZ >= 24 {
            candidates.append((false, .negZ, uMinZ - lMinZ, IsometricMath.clamp(lower.x + lower.w * 0.28, lMinX + 14, lMaxX - 14), lMinZ + (uMinZ - lMinZ) * 0.48))
        }
        candidates.sort { $0.margin > $1.margin }
        let limit = (candidates.count >= 2 && candidates[1].margin >= 28) ? 2 : 1
        for i in 0..<min(limit, candidates.count) {
            let c = candidates[i]
            var asset = pool[(lower.level * 3 + i * 2 + (lower.balcony ? 1 : 0)) % pool.count]
            // Baked awning slopes toward +z (wall mount on -z); restrict strictly to +z ledges
            if asset == "prop-awning" && c.side != .posZ {
                asset = (lower.level + i) % 2 == 0 ? "prop-flowerbox" : "prop-urn"
            }
            if c.margin < 30 && (asset == "prop-awning" || asset == "prop-flowerbox") {
                asset = (lower.level + i) % 2 == 0 ? "prop-lantern" : "prop-olive"
            }
            let sc = IsometricMath.clamp(c.margin / 34, 0.68, 1.14) * widthFactor
            let node = makeBlenderPropNode(named: asset, worldX: c.x, worldY: lower.y + IsometricMath.slabHeight, worldZ: c.z, targetHeight: (heights[asset] ?? 48) * sc, animate: animate)
            // Back ledge props sit strictly above lower's topFace (+6.5) and behind upper's walls (upper*10 + 1.0);
            // Front ledge props sit strictly in front of upper's faces (upper*10 + 7.5)!
            node.zPosition = c.front
                ? (CGFloat(upper.level) * 10.0 + 7.5 + CGFloat(i) * 0.1)
                : (CGFloat(lower.level) * 10.0 + 6.5 + CGFloat(i) * 0.1)
            towerLayer.addChild(node)
        }
    }

    private func appendSlabNode(for s: SlabRecord, attachProps: Bool = true) {
        let effOffset = IsometricMath.previewStyleId != nil ? 0 : paletteOffset
        let pal = IsometricMath.slabPalette(level: s.level, kind: s.kind, paletteOffset: effOffset, isLight: isLightTheme)
        let node = makeIsoBoxNode(w: s.w, h: IsometricMath.slabHeight, d: s.d, palette: pal, kind: s.kind, balcony: s.balcony, garden: s.garden, side: s.balconySide, overhang: s.overhangAmt, level: s.level, corniceAccent: s.corniceAccent)
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        if s.snapAnim > 0 && !reduceMotion {
            node.position = worldPoint(s.x + s.snapX, s.y, s.z + s.snapZ)
        } else {
            node.position = worldPoint(s.x, s.y, s.z)
        }
        if s.settle > 0.9 && !reduceMotion {
            let yS = computeElasticSquash(settle: s.settle, amp: s.squashAmp)
            node.yScale = yS
            node.xScale = 1.0 + (1.0 - yS) * 0.48
        }
        // Stride slabs by 10.0 so internal children (0.5..5.4) NEVER interleave with Floor N+1 under ignoresSiblingOrder=true!
        node.zPosition = CGFloat(s.level) * 10.0
        towerLayer.addChild(node)
        slabNodes.append(node)
        if attachProps, tower.count >= 2, let last = tower.last, last.level == s.level, phase == .playing {
            attachLedgeProps(lower: tower[tower.count - 2], upper: s, animate: !reduceMotion)
        }
    }

    private func rebuildActiveVisual() {
        activeVisualNode?.removeFromParent()
        guard let a = active else { activeVisualNode = nil; return }
        let effOffset = IsometricMath.previewStyleId != nil ? 0 : paletteOffset
        let pal = IsometricMath.slabPalette(level: a.level, kind: a.kind, paletteOffset: effOffset, isLight: isLightTheme)
        let node = makeIsoBoxNode(w: a.w, h: IsometricMath.slabHeight, d: a.d, palette: pal, kind: a.kind, balcony: false, garden: false, side: nil, overhang: 0, level: a.level)
        let lift = pow(a.dropAnim, 2.2) * (mode.rushSeconds > 0 ? 7 : 14)
        node.position = worldPoint(a.x, a.y + lift, a.z)
        node.zPosition = 10
        activeLayer.addChild(node)
        activeVisualNode = node
    }

    private func makeIsoBoxNode(w: CGFloat, h: CGFloat, d: CGFloat, palette: SlabPalette, kind: SlabKind, balcony: Bool, garden: Bool, side: BalconySide?, overhang: CGFloat, level: Int = 0, corniceAccent: String? = nil, isPedestal: Bool = false) -> SKNode {
        let container = SKNode()
        let hw = w * 0.5, hd = d * 0.5

        let tBack = worldPoint(-hw, h, -hd)
        let tRight = worldPoint(hw, h, -hd)
        let tFront = worldPoint(hw, h, hd)
        let tLeft = worldPoint(-hw, h, hd)
        let bRight = worldPoint(hw, 0, -hd)
        let bFront = worldPoint(hw, 0, hd)
        let bLeft = worldPoint(-hw, 0, hd)

        if balcony && overhang > 8 {
            let dropY = -min(IsometricMath.slabHeight * 0.65, overhang * 0.55)
            let span = min(overhang * 0.88, ((side == .posX || side == .negX) ? hw : hd) * 0.9)
            let cPath = CGMutablePath()
            if side == .posX {
                cPath.addLines(between: [worldPoint(hw * 0.95, 0, -hd * 0.72), worldPoint(hw * 0.95, 0, hd * 0.72), worldPoint(hw - span, dropY, hd * 0.72), worldPoint(hw - span, dropY, -hd * 0.72)])
            } else if side == .posZ {
                cPath.addLines(between: [worldPoint(-hw * 0.72, 0, hd * 0.95), worldPoint(hw * 0.72, 0, hd * 0.95), worldPoint(hw * 0.72, dropY, hd - span), worldPoint(-hw * 0.72, dropY, hd - span)])
            } else if side == .negX {
                cPath.addLines(between: [worldPoint(-hw * 0.95, 0, hd * 0.72), worldPoint(-hw * 0.95, 0, hd * 0.96), worldPoint(-hw + span * 0.7, dropY, hd * 0.96)])
            } else if side == .negZ {
                cPath.addLines(between: [worldPoint(hw * 0.72, 0, -hd * 0.95), worldPoint(hw * 0.96, 0, -hd * 0.95), worldPoint(hw * 0.96, dropY, -hd + span * 0.7)])
            }
            cPath.closeSubpath()
            let corbel = SKShapeNode(path: cPath)
            corbel.fillColor = (side == .posZ || side == .negX) ? palette.left : palette.right
            corbel.strokeColor = .clear
            corbel.zPosition = 0.5
            container.addChild(corbel)
        }

        let plasterTex = makeSoftMaterialTexture(named: "tex-plaster", strength: 0.36)
        let stoneTex = makeSoftMaterialTexture(named: "tex-stone", strength: 0.22)

        let leftWall = makePoly([tLeft, tFront, bFront, bLeft], fill: palette.left)
        leftWall.fillTexture = plasterTex
        leftWall.zPosition = 1.0
        container.addChild(leftWall)
        let rightWall = makePoly([tFront, tRight, bRight, bFront], fill: palette.right)
        rightWall.fillTexture = plasterTex
        rightWall.zPosition = 1.0
        container.addChild(rightWall)

        if kind == .keystone {
            let f: CGFloat = 4.5
            let yHi = h * 0.63, yLo = h * 0.34
            let l1 = worldPoint(-hw - f, yHi, hd + f), l2 = worldPoint(hw + f, yHi, hd + f)
            let l3 = worldPoint(hw + f, yLo, hd + f), l4 = worldPoint(-hw - f, yLo, hd + f)
            let r2 = worldPoint(hw + f, yHi, -hd - f), r3 = worldPoint(hw + f, yLo, -hd - f)
            let inL = worldPoint(-hw, yHi, hd), inF = worldPoint(hw, yHi, hd), inR = worldPoint(hw, yHi, -hd)
            let k1 = makePoly([l1, l2, l3, l4], fill: isLightTheme ? UIColor(hex: 0xF3D584) : UIColor(hex: 0xF1D99D))
            let k2 = makePoly([l2, r2, r3, l3], fill: isLightTheme ? UIColor(hex: 0xC89C3C) : UIColor(hex: 0xC9AE68))
            let k3 = makePoly([l1, inL, inF, l2], fill: isLightTheme ? UIColor(hex: 0xFFF3CC) : UIColor(hex: 0xFFF0C4))
            let k4 = makePoly([l2, inF, inR, r2], fill: isLightTheme ? UIColor(hex: 0xE8C872) : UIColor(hex: 0xE4C77B))
            for k in [k1, k2, k3, k4] {
                k.zPosition = 2.0
                container.addChild(k)
            }
        }

        // Cozy candlelit Mediterranean arched windows (Arch gallery alcoves + alternating villa windows)
        func addWindow(_ p0: CGPoint, _ p1: CGPoint, _ pPeak: CGPoint, _ p2: CGPoint, _ p3: CGPoint, _ isRight: Bool) {
            let p = CGMutablePath()
            p.move(to: p0)
            p.addLine(to: p1)
            p.addQuadCurve(to: p2, control: pPeak)
            p.addLine(to: p3)
            p.closeSubpath()
            let win = SKShapeNode(path: p)
            win.fillColor = self.isLightTheme
                ? (isRight ? UIColor(hex: 0x6F5744) : UIColor(hex: 0x8F7156))
                : (isRight ? UIColor(hex: 0xE89B42) : UIColor(hex: 0xFFD478))
            win.strokeColor = self.isLightTheme ? UIColor(white: 1, alpha: 0.45) : UIColor(hex: 0xFFE6B8, alpha: 0.35)
            win.lineWidth = 0.8
            win.zPosition = 2.5
            container.addChild(win)
        }

        if kind == .arch {
            for off in [-0.42 as CGFloat, 0.42] {
                addWindow(
                    worldPoint(hw * off - hw * 0.14, h * 0.12, hd),
                    worldPoint(hw * off - hw * 0.14, h * 0.54, hd),
                    worldPoint(hw * off, h * 0.84, hd),
                    worldPoint(hw * off + hw * 0.14, h * 0.54, hd),
                    worldPoint(hw * off + hw * 0.14, h * 0.12, hd),
                    false
                )
                addWindow(
                    worldPoint(hw, h * 0.12, hd * off - hd * 0.14),
                    worldPoint(hw, h * 0.54, hd * off - hd * 0.14),
                    worldPoint(hw, h * 0.84, hd * off),
                    worldPoint(hw, h * 0.54, hd * off + hd * 0.14),
                    worldPoint(hw, h * 0.12, hd * off + hd * 0.14),
                    true
                )
            }
        } else if kind == .stone && level >= 1 && w >= 64 && d >= 64 && level % 2 == 1 {
            let leftSide = level % 4 == 1
            let winHalf = min(13, (leftSide ? hw : hd) * 0.20)
            let offShift = CGFloat((level % 3) - 1) * min(20, (leftSide ? hw : hd) * 0.26)
            if leftSide {
                addWindow(
                    worldPoint(offShift - winHalf, h * 0.14, hd),
                    worldPoint(offShift - winHalf, h * 0.54, hd),
                    worldPoint(offShift, h * 0.82, hd),
                    worldPoint(offShift + winHalf, h * 0.54, hd),
                    worldPoint(offShift + winHalf, h * 0.14, hd),
                    false
                )
            } else {
                addWindow(
                    worldPoint(hw, h * 0.14, offShift - winHalf),
                    worldPoint(hw, h * 0.54, offShift - winHalf),
                    worldPoint(hw, h * 0.82, offShift),
                    worldPoint(hw, h * 0.54, offShift + winHalf),
                    worldPoint(hw, h * 0.14, offShift + winHalf),
                    true
                )
            }
        }

        let topFace = makePoly([tBack, tRight, tFront, tLeft], fill: palette.top)
        topFace.fillTexture = isPedestal ? stoneTex : plasterTex
        topFace.zPosition = 3.0
        container.addChild(topFace)

        // Non-color architectural top emblems (Keystone diamond, Fiesta 4-point star, Freeze snowflake)
        if cachedShapesEnabled && (kind == .keystone || kind == .fiesta || kind == .freeze) {
            let emR = max(5.5, min(w, d) * 0.14)
            let cTop = worldPoint(0, h + 0.6, 0)
            let outlineCol = isLightTheme ? UIColor(red: 0.16, green: 0.11, blue: 0.07, alpha: 0.55) : UIColor(red: 0.07, green: 0.05, blue: 0.09, alpha: 0.72)
            let fillCol: UIColor = kind == .freeze ? UIColor(hex: 0xD6FAFF) : (kind == .fiesta ? UIColor(hex: 0xFFF3D6) : UIColor(hex: 0xFFF8DE))
            if kind == .keystone {
                let ep = CGMutablePath()
                ep.addLines(between: [
                    CGPoint(x: cTop.x, y: cTop.y + emR * 0.72),
                    CGPoint(x: cTop.x + emR * 1.05, y: cTop.y),
                    CGPoint(x: cTop.x, y: cTop.y - emR * 0.72),
                    CGPoint(x: cTop.x - emR * 1.05, y: cTop.y)
                ])
                ep.closeSubpath()
                let n = SKShapeNode(path: ep)
                n.fillColor = fillCol
                n.strokeColor = outlineCol
                n.lineWidth = 1.4
                n.zPosition = 3.5
                container.addChild(n)
            } else if kind == .fiesta {
                let ep = CGMutablePath()
                for k in 0..<8 {
                    let ang = (CGFloat.pi / 4.0) * CGFloat(k)
                    let rr = k % 2 == 0 ? emR * 1.1 : emR * 0.36
                    let pt = CGPoint(x: cTop.x + cos(ang) * rr, y: cTop.y + sin(ang) * rr * 0.68)
                    if k == 0 { ep.move(to: pt) } else { ep.addLine(to: pt) }
                }
                ep.closeSubpath()
                let n = SKShapeNode(path: ep)
                n.fillColor = fillCol
                n.strokeColor = outlineCol
                n.lineWidth = 1.3
                n.zPosition = 3.5
                container.addChild(n)
            } else if kind == .freeze {
                let ep = CGMutablePath()
                for k in 0..<3 {
                    let ang = (CGFloat.pi / 3.0) * CGFloat(k)
                    ep.move(to: CGPoint(x: cTop.x - cos(ang) * emR, y: cTop.y - sin(ang) * emR * 0.68))
                    ep.addLine(to: CGPoint(x: cTop.x + cos(ang) * emR, y: cTop.y + sin(ang) * emR * 0.68))
                }
                let bg = SKShapeNode(path: ep)
                bg.strokeColor = outlineCol
                bg.lineWidth = 3.2
                bg.lineCap = .round
                bg.zPosition = 3.5
                container.addChild(bg)
                let fg = SKShapeNode(path: ep)
                fg.strokeColor = fillCol
                fg.lineWidth = 1.5
                fg.lineCap = .round
                fg.zPosition = 3.6
                container.addChild(fg)
            }
        }

        if isLightTheme && kind == .arch {
            let backPath = CGMutablePath()
            backPath.addLines(between: [tLeft, tBack, tRight])
            let backEdge = SKShapeNode(path: backPath)
            backEdge.strokeColor = UIColor(red: 0.30, green: 0.26, blue: 0.22, alpha: 0.22)
            backEdge.lineWidth = 1.1
            backEdge.zPosition = 4.0
            container.addChild(backEdge)
        }
        let bevelPath = CGMutablePath()
        bevelPath.addLines(between: [tLeft, tFront, tRight])
        let bevel = SKShapeNode(path: bevelPath)
        bevel.strokeColor = palette.edge
        bevel.lineWidth = 1.2
        bevel.lineJoin = .round
        bevel.zPosition = 4.0
        container.addChild(bevel)

        // Outer-rim draped bougainvillea & ivy vines positioned between arch windows
        if garden {
            let leafDeep = isLightTheme ? UIColor(hex: 0x3B6D43) : UIColor(hex: 0x4E8A57)
            let leafMid = isLightTheme ? UIColor(hex: 0x548F5A) : UIColor(hex: 0x6DB075)
            let bloomA = UIColor(hex: 0xE43F7C)
            let bloomB = UIColor(hex: 0xF57662)
            let anchors: [(CGFloat, CGFloat)]
            switch side {
            case .posX:
                anchors = [(hw, -hd * 0.80), (hw, 0), (hw, hd * 0.80)]
            case .posZ:
                anchors = [(-hw * 0.80, hd), (0, hd), (hw * 0.80, hd)]
            case .negX:
                anchors = [(-hw * 0.92, hd), (-hw * 0.68, hd)]
            case .negZ, .none:
                anchors = [(hw, -hd * 0.92), (hw, -hd * 0.68)]
            }
            for (idx, (gx, gz)) in anchors.enumerated() {
                let tp = worldPoint(gx, h * 0.88, gz)
                let drop = CGFloat(24 + (idx % 2) * 8)
                let vp = CGMutablePath()
                vp.move(to: tp)
                vp.addQuadCurve(to: CGPoint(x: tp.x, y: tp.y - drop), control: CGPoint(x: tp.x + (idx % 2 == 0 ? 2.5 : -2.5), y: tp.y - drop * 0.55))
                let vine = SKShapeNode(path: vp)
                vine.strokeColor = leafDeep
                vine.lineWidth = 2.0
                vine.lineCap = .round
                vine.zPosition = 5.0
                container.addChild(vine)

                let leaf = SKShapeNode(circleOfRadius: 3.3 + CGFloat(idx % 2))
                leaf.position = tp
                leaf.fillColor = leafMid
                leaf.strokeColor = .clear
                leaf.zPosition = 5.2
                container.addChild(leaf)

                let bloom = SKShapeNode(circleOfRadius: 2.0)
                bloom.position = CGPoint(x: tp.x + 1.8, y: tp.y - drop * 0.55)
                bloom.fillColor = idx % 2 == 0 ? bloomA : bloomB
                bloom.strokeColor = .clear
                bloom.zPosition = 5.4
                container.addChild(bloom)
            }
        }
        if let accent = corniceAccent, (!garden || accent == "lantern") {
            let pt = worldPoint(hw, h * 0.72, hd)
            if accent == "lantern" {
                let halo = SKShapeNode(circleOfRadius: isLightTheme ? 6.5 : 9.0)
                halo.position = CGPoint(x: pt.x, y: pt.y - 4)
                halo.fillColor = UIColor(hex: 0xFFD97D, alpha: isLightTheme ? 0.28 : 0.42)
                halo.strokeColor = .clear
                halo.blendMode = .add
                halo.zPosition = 5.0
                container.addChild(halo)

                let body = SKShapeNode(rectOf: CGSize(width: 4.4, height: 6.2), cornerRadius: 1.5)
                body.position = CGPoint(x: pt.x, y: pt.y - 4.5)
                body.fillColor = UIColor(hex: 0xFFE39B)
                body.strokeColor = UIColor(hex: 0x6E4518, alpha: 0.72)
                body.lineWidth = 0.8
                body.zPosition = 5.2
                container.addChild(body)
            } else {
                let leaf = SKShapeNode(circleOfRadius: 3.6)
                leaf.position = CGPoint(x: pt.x, y: pt.y - 2)
                leaf.fillColor = isLightTheme ? UIColor(hex: 0x4E8654) : UIColor(hex: 0x67A86D)
                leaf.strokeColor = .clear
                leaf.zPosition = 5.2
                container.addChild(leaf)

                let bloomA = SKShapeNode(circleOfRadius: 2.2)
                bloomA.position = CGPoint(x: pt.x - 2.2, y: pt.y - 3.5)
                bloomA.fillColor = UIColor(hex: 0xE6467F)
                bloomA.strokeColor = .clear
                bloomA.zPosition = 5.4
                container.addChild(bloomA)

                let bloomB = SKShapeNode(circleOfRadius: 1.9)
                bloomB.position = CGPoint(x: pt.x + 2.4, y: pt.y - 5.2)
                bloomB.fillColor = UIColor(hex: 0xF58A52)
                bloomB.strokeColor = .clear
                bloomB.zPosition = 5.4
                container.addChild(bloomB)
            }
        }

        return container
    }

    private func makePoly(_ pts: [CGPoint], fill: UIColor) -> SKShapeNode {
        let p = CGMutablePath()
        p.addLines(between: pts)
        p.closeSubpath()
        let n = SKShapeNode(path: p)
        n.fillColor = fill
        n.strokeColor = .clear
        return n
    }

    private func updateActiveGuides(active a: ActiveSlab, below: SlabRecord, lift: CGFloat? = nil) {
        let delta = abs((a.axisX ? a.x : a.z) - (a.axisX ? below.x : below.z))
        let prevSize = a.axisX ? below.w : below.d
        let ratio = delta / max(1, prevSize)
        let isRush = mode.rushSeconds > 0
        let activeLift = lift ?? (pow(a.dropAnim, 2.2) * (isRush ? 7 : 14))
        let isSpecialFruit = isRush && (a.kind == .fiesta || a.kind == .freeze)
        let pThresh = perfectThreshold(prevSize: prevSize, speed: a.speed, kind: a.kind)
        let locked = delta <= pThresh || (isSpecialFruit && ratio <= 0.16)
        let archMin: CGFloat = a.isFirstEverArch ? 0.10 : 0.12
        let inArch = a.kind == .arch && !locked && ratio >= archMin && ratio <= archMaxOverhang(level: a.level)
        let y = below.y + IsometricMath.slabHeight + 0.6

        previewFillNode.path = nil
        secondaryFillNode.path = nil
        previewHaloNode.path = nil
        previewShapeNode.path = nil
        previewShapeNode.fillColor = .clear
        secondaryPreviewNode.path = nil
        secondaryPreviewNode.fillColor = .clear
        guideHaloNode.path = nil
        archAccentNode.path = nil

        // Breathing sage cantilevered terrace zones (both flanks) + crisp undashed 0.30 Bold ticks & chevrons on Arch slabs
        if a.kind == .arch {
            let maxArch = archMaxOverhang(level: a.level)
            let minOff = max(prevSize * archMin, pThresh)
            let hw = a.w * 0.5, hd = a.d * 0.5
            let breathe: CGFloat = UIAccessibility.isReduceMotionEnabled ? 0.78 : (0.62 + 0.30 * sin(time * 4.2))
            let fp = CGMutablePath()
            let sp = CGMutablePath()
            let ap = CGMutablePath()

            let doubleLoggiaTargetSign: CGFloat? = (mode != .zen && a.bounces == 0 && pendingCantilever?.level == a.level - 1)
                ? ((pendingCantilever?.side == .posX || pendingCantilever?.side == .posZ) ? 1.0 : -1.0)
                : nil
            let bandSigns: [CGFloat] = doubleLoggiaTargetSign.map { [$0] } ?? (a.isFirstEverArch ? [1.0] : [-1.0, 1.0])
            func appendFlank(_ path: CGMutablePath, sign: CGFloat, includeBoldTick: Bool) {
                let outerOff = prevSize * maxArch
                guard outerOff > minOff + 0.5 else { return }
                let innerEdge = (prevSize * 0.5 + minOff) * sign
                let outerEdge = (prevSize * 0.5 + outerOff) * sign
                let boldOff = prevSize * 0.30
                let boldEdge = (prevSize * 0.5 + boldOff) * sign
                let showBoldTick = includeBoldTick && boldOff > minOff && boldOff < outerOff
                if a.axisX {
                    let x0 = below.x + min(innerEdge, outerEdge)
                    let x1 = below.x + max(innerEdge, outerEdge)
                    path.addLines(between: [
                        worldPoint(x0, y, below.z - hd),
                        worldPoint(x1, y, below.z - hd),
                        worldPoint(x1, y, below.z + hd),
                        worldPoint(x0, y, below.z + hd)
                    ])
                    path.closeSubpath()
                    if showBoldTick {
                        ap.move(to: worldPoint(below.x + boldEdge, y, below.z - hd * 0.62))
                        ap.addLine(to: worldPoint(below.x + boldEdge, y, below.z + hd * 0.62))
                    }
                } else {
                    let z0 = below.z + min(innerEdge, outerEdge)
                    let z1 = below.z + max(innerEdge, outerEdge)
                    path.addLines(between: [
                        worldPoint(below.x - hw, y, z0),
                        worldPoint(below.x + hw, y, z0),
                        worldPoint(below.x + hw, y, z1),
                        worldPoint(below.x - hw, y, z1)
                    ])
                    path.closeSubpath()
                    if showBoldTick {
                        ap.move(to: worldPoint(below.x - hw * 0.62, y, below.z + boldEdge))
                        ap.addLine(to: worldPoint(below.x + hw * 0.62, y, below.z + boldEdge))
                    }
                }
            }
            for sign in bandSigns {
                appendFlank(fp, sign: sign, includeBoldTick: true)
            }
            if let targetSign = doubleLoggiaTargetSign {
                appendFlank(sp, sign: -targetSign, includeBoldTick: false)
                secondaryFillNode.path = sp
                secondaryFillNode.fillColor = isLightTheme
                    ? UIColor(hex: 0x2F7E44, alpha: 0.06 * breathe)
                    : UIColor(hex: 0x7EF29A, alpha: 0.05 * breathe)
                secondaryPreviewNode.path = sp.copy(dashingWithPhase: 0, lengths: [6, 5])
                secondaryPreviewNode.fillColor = .clear
                secondaryPreviewNode.strokeColor = isLightTheme
                    ? UIColor(hex: 0x1F6F36, alpha: 0.28 * breathe)
                    : UIColor(hex: 0x8CF2A3, alpha: 0.26 * breathe)
                secondaryPreviewNode.lineWidth = 1.2
            }

            if cachedShapesEnabled && (prevSize * maxArch) > (minOff + 0.5) {
                let outerOff = prevSize * maxArch
                let bandMid = (minOff + outerOff) * 0.5
                let halfLen = min(4.0, (outerOff - minOff) * 0.36)
                let crossHalf = min(8.0, (a.axisX ? hd : hw) * 0.42)
                for sgn in bandSigns {
                    let tipDist = (prevSize * 0.5 + bandMid + halfLen) * sgn
                    let baseDist = (prevSize * 0.5 + bandMid - halfLen) * sgn
                    if a.axisX {
                        let tip = worldPoint(below.x + tipDist, y, below.z)
                        let wingA = worldPoint(below.x + baseDist, y, below.z - crossHalf)
                        let wingB = worldPoint(below.x + baseDist, y, below.z + crossHalf)
                        ap.move(to: wingA); ap.addLine(to: tip); ap.addLine(to: wingB)
                    } else {
                        let tip = worldPoint(below.x, y, below.z + tipDist)
                        let wingA = worldPoint(below.x - crossHalf, y, below.z + baseDist)
                        let wingB = worldPoint(below.x + crossHalf, y, below.z + baseDist)
                        ap.move(to: wingA); ap.addLine(to: tip); ap.addLine(to: wingB)
                    }
                }
            }

            previewFillNode.path = fp
            previewFillNode.fillColor = isLightTheme
                ? UIColor(hex: 0x2F7E44, alpha: (inArch ? 0.22 : 0.12) * breathe)
                : UIColor(hex: 0x7EF29A, alpha: (inArch ? 0.19 : 0.10) * breathe)

            let dashedFlanks = fp.copy(dashingWithPhase: 0, lengths: [6, 5])
            if !isLightTheme {
                previewHaloNode.path = dashedFlanks
                previewHaloNode.strokeColor = UIColor(red: 0.08, green: 0.06, blue: 0.09, alpha: 0.58 * breathe)
                previewHaloNode.lineWidth = inArch ? 4.4 : 3.4
            }
            previewShapeNode.path = dashedFlanks
            previewShapeNode.fillColor = .clear
            previewShapeNode.strokeColor = isLightTheme
                ? UIColor(hex: 0x1F6F36, alpha: (inArch ? 0.88 : 0.56) * breathe)
                : UIColor(hex: 0x8CF2A3, alpha: (inArch ? 0.88 : 0.54) * breathe)
            previewShapeNode.lineWidth = inArch ? 2.2 : 1.5

            archAccentNode.path = ap
            archAccentNode.fillColor = .clear
            archAccentNode.strokeColor = isLightTheme
                ? UIColor(hex: 0x1F6F36, alpha: (inArch ? 0.94 : 0.72) * breathe)
                : UIColor(hex: 0x9EF7B2, alpha: (inArch ? 0.94 : 0.70) * breathe)
            archAccentNode.lineWidth = inArch ? 2.4 : 1.9
        }

        if locked {
            let hw = below.w * 0.5, hd = below.d * 0.5
            let p = CGMutablePath()
            p.addLines(between: [worldPoint(below.x - hw, y, below.z + hd), worldPoint(below.x + hw, y, below.z + hd), worldPoint(below.x + hw, y, below.z - hd)])
            guideHaloNode.lineCap = .round
            guideHaloNode.path = p
            guideHaloNode.strokeColor = UIColor(red: 0.08, green: 0.06, blue: 0.09, alpha: isLightTheme ? 0.34 : 0.68)
            guideHaloNode.lineWidth = 5.4
            guideShapeNode.lineCap = .round
            guideShapeNode.path = p
            guideShapeNode.strokeColor = a.kind == .keystone
                ? (isLightTheme ? UIColor(hex: 0xA36400) : UIColor(hex: 0xFFE28F))
                : (isLightTheme ? UIColor(hex: 0x9B4F1C) : UIColor(white: 1, alpha: 0.94))
            guideShapeNode.lineWidth = 2.5

            let cfg = activeRunConfig
            if a.kind == .keystone && (below.w < runBaseW || below.d < runBaseD) {
                let kGain: CGFloat = cfg.rushSeconds > 0 ? 22 : 18
                let ew = min(runBaseW, below.w + kGain) * 0.5
                let ed = min(runBaseD, below.d + kGain) * 0.5
                let gp = CGMutablePath()
                gp.addLines(between: [worldPoint(below.x - ew, y, below.z - ed), worldPoint(below.x + ew, y, below.z - ed), worldPoint(below.x + ew, y, below.z + ed), worldPoint(below.x - ew, y, below.z + ed)])
                gp.closeSubpath()
                previewShapeNode.path = gp
                previewShapeNode.fillColor = .clear
                previewShapeNode.strokeColor = isLightTheme ? UIColor(hex: 0xA36400, alpha: 0.58) : UIColor(hex: 0xFFE086, alpha: 0.62)
                previewShapeNode.lineWidth = 1.8
            }
        } else if inArch {
            let bold = ratio >= 0.30
            let hw = a.w * 0.5, hd = a.d * 0.5
            let ay = a.y + activeLift
            let p = CGMutablePath()
            p.addLines(between: [worldPoint(a.x - hw, ay, a.z + hd), worldPoint(a.x + hw, ay, a.z + hd), worldPoint(a.x + hw, ay, a.z - hd)])
            let activePath: CGPath = bold ? p.copy(dashingWithPhase: 0, lengths: [8, 7]) : p
            let cap: CGLineCap = bold ? .butt : .round
            guideHaloNode.lineCap = cap
            guideHaloNode.path = activePath
            guideHaloNode.strokeColor = UIColor(red: 0.08, green: 0.06, blue: 0.09, alpha: isLightTheme ? 0.34 : 0.68)
            guideHaloNode.lineWidth = bold ? 5.8 : 5.4
            guideShapeNode.lineCap = cap
            guideShapeNode.path = activePath
            guideShapeNode.strokeColor = bold
                ? (isLightTheme ? UIColor(hex: 0x0D6E7A) : UIColor(hex: 0x58F2E8))
                : (isLightTheme ? UIColor(hex: 0x2E7D3B) : UIColor(hex: 0x8EE09A))
            guideShapeNode.lineWidth = bold ? 3.4 : 2.8
        } else {
            guideShapeNode.path = nil
        }

        let cfg = activeRunConfig
        if cfg.hasHotDrop && a.bounces == 0 {
            let frenzy = isRush && frenzyLeft > 0
            let fever = isRush && solarFever && frenzy
            let otFrenzy = frenzy && (overtimeTriggered || timeLeft <= cfg.overtimeSeconds)
            let goldenHour = !isRush && hotChain >= 6
            let sunlitRhythm = !isRush && hotChain >= 3
            let hw = a.w * 0.5, hd = a.d * 0.5
            let yTop = a.y + activeLift + IsometricMath.slabHeight + 0.6
            let gp = CGMutablePath()
            if a.axisX {
                let lx = a.x + a.dir * hw
                gp.move(to: worldPoint(lx, yTop, a.z - hd))
                gp.addLine(to: worldPoint(lx, yTop, a.z + hd))
            } else {
                let lz = a.z + a.dir * hd
                gp.move(to: worldPoint(a.x - hw, yTop, lz))
                gp.addLine(to: worldPoint(a.x + hw, yTop, lz))
            }
            let shimmer: CGFloat = UIAccessibility.isReduceMotionEnabled ? 0.90 : (0.78 + 0.22 * sin(time * (fever ? 4.0 : (frenzy ? 3.2 : 2.6))))
            hotGlintNode.path = gp
            if fever {
                hotGlintNode.strokeColor = isLightTheme
                    ? UIColor(red: 0.88, green: 0.34, blue: 0.04, alpha: shimmer)
                    : UIColor(red: 1.0, green: 0.86, blue: 0.34, alpha: shimmer)
                hotGlintNode.lineWidth = 5.4
            } else if otFrenzy {
                hotGlintNode.strokeColor = isLightTheme
                    ? UIColor(red: 0.81, green: 0.13, blue: 0.07, alpha: shimmer)
                    : UIColor(red: 1.0, green: 0.34, blue: 0.20, alpha: shimmer)
                hotGlintNode.lineWidth = 5.0
            } else if frenzy || goldenHour {
                hotGlintNode.strokeColor = isLightTheme
                    ? UIColor(red: 0.85, green: 0.30, blue: 0.07, alpha: shimmer)
                    : UIColor(red: 1.0, green: 0.64, blue: 0.28, alpha: shimmer)
                hotGlintNode.lineWidth = 4.4
            } else if sunlitRhythm {
                hotGlintNode.strokeColor = isLightTheme
                    ? UIColor(red: 0.78, green: 0.44, blue: 0.05, alpha: shimmer)
                    : UIColor(red: 1.0, green: 0.82, blue: 0.38, alpha: shimmer)
                hotGlintNode.lineWidth = 3.8
            } else {
                hotGlintNode.strokeColor = isLightTheme
                    ? UIColor(red: 0.71, green: 0.40, blue: 0.03, alpha: shimmer)
                    : UIColor(red: 1.0, green: 0.86, blue: 0.45, alpha: shimmer)
                hotGlintNode.lineWidth = 3.4
            }
        } else {
            hotGlintNode.path = nil
        }

        // Twilight Mist — 3 feathery drifting luminous lavender-pearl cloud wisps veiling the center seam
        if cfg.mistCue {
            let centerPt = worldPoint(below.x, y + 8, below.z)
            let span = max(below.w, below.d) * 0.76
            if mistOverlayNode.children.count != 3 {
                mistOverlayNode.removeAllChildren()
                let specs: [(CGFloat, CGFloat, CGFloat)] = [
                    (0.68, 0.28, 0.24),
                    (0.56, 0.24, 0.30),
                    (0.46, 0.20, 0.22)
                ]
                for (i, spec) in specs.enumerated() {
                    let puff = SKShapeNode(ellipseOf: CGSize(width: span * spec.0 * 2.0, height: span * spec.1 * 2.0))
                    puff.fillColor = UIColor(red: 0.86, green: 0.83, blue: 0.96, alpha: spec.2)
                    puff.strokeColor = .clear
                    puff.name = "mistPuff_\(i)"
                    mistOverlayNode.addChild(puff)
                }
            }
            let drift: CGFloat = UIAccessibility.isReduceMotionEnabled ? 0 : sin(time * 0.95) * 9.0
            let driftB: CGFloat = UIAccessibility.isReduceMotionEnabled ? 0 : cos(time * 0.72) * 7.0
            let offsets: [CGPoint] = [
                CGPoint(x: centerPt.x - 16 + drift, y: centerPt.y + 5),
                CGPoint(x: centerPt.x + 14 - driftB, y: centerPt.y - 4),
                CGPoint(x: centerPt.x + drift * 0.5, y: centerPt.y + 10)
            ]
            for (i, child) in mistOverlayNode.children.enumerated() where i < offsets.count {
                child.position = offsets[i]
            }
        } else if !mistOverlayNode.children.isEmpty {
            mistOverlayNode.removeAllChildren()
        }

        // Harmonic Center-Crossing Ripple — soft golden halo expanding on center pass
        if centerRipple > 0.02 && !UIAccessibility.isReduceMotionEnabled {
            let t = 1.0 - centerRipple
            let cPt = worldPoint(below.x, y + 2, below.z)
            let rx = (18 + t * 44) * (cfg.mistCue ? 1.25 : 0.95)
            let ry = rx * 0.44
            let rect = CGRect(x: cPt.x - rx, y: cPt.y - ry, width: rx * 2, height: ry * 2)
            centerRippleNode.path = CGPath(ellipseIn: rect, transform: nil)
            centerRippleNode.fillColor = .clear
            let alpha = centerRipple * (cfg.mistCue ? 0.85 : 0.46)
            centerRippleNode.strokeColor = cfg.mistCue
                ? UIColor(hex: 0xFFE699, alpha: alpha)
                : (isLightTheme ? UIColor(hex: 0xB8621B, alpha: alpha) : UIColor(hex: 0xFFE296, alpha: alpha))
            centerRippleNode.lineWidth = cfg.mistCue ? 2.4 : 1.6
        } else {
            centerRippleNode.path = nil
        }

        // Breath Focus — warm golden outline around active slab while bracing
        if focusBracing && cfg.holdBrace {
            let hw = a.w * 0.5 + 3, hd = a.d * 0.5 + 3
            let ay = a.y + activeLift + IsometricMath.slabHeight + 1.0
            let fp = CGMutablePath()
            fp.addLines(between: [
                worldPoint(a.x - hw, ay, a.z - hd),
                worldPoint(a.x + hw, ay, a.z - hd),
                worldPoint(a.x + hw, ay, a.z + hd),
                worldPoint(a.x - hw, ay, a.z + hd)
            ])
            fp.closeSubpath()
            focusHaloNode.path = fp
            focusHaloNode.fillColor = .clear
            focusHaloNode.strokeColor = isLightTheme
                ? UIColor(hex: 0xC86B19, alpha: 0.78)
                : UIColor(hex: 0xFFE08C, alpha: 0.84)
            focusHaloNode.lineWidth = 2.4
        } else {
            focusHaloNode.path = nil
        }
    }

    private func spawnTapRing(at point: CGPoint) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let ring = SKShapeNode(circleOfRadius: 18)
        ring.fillColor = .clear
        ring.strokeColor = isLightTheme ? UIColor(hex: 0x6E4E34, alpha: 0.42) : UIColor(hex: 0xFDF6E7, alpha: 0.42)
        ring.lineWidth = 1.6
        ring.position = point
        ring.setScale(0.55)
        tapRingLayer.addChild(ring)
        tapRings.append(TapRingItem(node: ring, progress: 0))
    }

    private func spawnDebrisNode(x: CGFloat, y: CGFloat, z: CGFloat, w: CGFloat, d: CGFloat, palette: SlabPalette, kind: SlabKind = .stone, vx: CGFloat, vy: CGFloat, vz: CGFloat, vrot: CGFloat, behind: Bool) {
        let node = makeIsoBoxNode(w: w, h: IsometricMath.slabHeight, d: d, palette: palette, kind: kind, balcony: false, garden: false, side: nil, overhang: 0)
        node.position = worldPoint(x, y, z)
        // Stay strictly below pedestalLayer gap (1_000) so behind-tower debris never bleeds in front of the plinth
        debrisZCounter = debrisZCounter >= 880 ? 10 : debrisZCounter + 10
        node.zPosition = debrisZCounter
        (behind ? behindDebrisLayer : frontDebrisLayer).addChild(node)
        debris.append(DebrisItem(node: node, x: x, y: y, z: z, vx: vx, vy: vy, vz: vz, rot: 0, vrot: vrot, age: 0, alpha: 1))
    }

    private func spawnBurstParticles(slab: SlabRecord, count: Int, color: UIColor) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        for i in 0..<count {
            let ang = (CGFloat.pi * 2 * CGFloat(i)) / CGFloat(count) + CGFloat.random(in: 0...0.4)
            let px = slab.x + cos(ang) * slab.w * 0.48
            let py = slab.y + IsometricMath.slabHeight * 0.7
            let pz = slab.z + sin(ang) * slab.d * 0.48
            let dot = SKShapeNode(circleOfRadius: CGFloat.random(in: 2.0...4.0))
            dot.fillColor = color
            dot.strokeColor = .clear
            dot.position = worldPoint(px, py, pz)
            fxLayer.addChild(dot)
            particles.append(ParticleItem(node: dot, x: px, y: py, z: pz, vx: cos(ang) * CGFloat.random(in: 26...60), vy: CGFloat.random(in: 36...88), vz: sin(ang) * CGFloat.random(in: 26...60), life: 0, maxLife: CGFloat.random(in: 0.44...0.74)))
        }
    }

    private func spawnRing(slab: SlabRecord, gold: Bool) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let hw = slab.w * 0.5, hd = slab.d * 0.5
        let p = CGMutablePath()
        p.addLines(between: [worldPoint(-hw, 0, -hd), worldPoint(hw, 0, -hd), worldPoint(hw, 0, hd), worldPoint(-hw, 0, hd)])
        p.closeSubpath()
        let node = SKShapeNode(path: p)
        node.fillColor = .clear
        node.strokeColor = isLightTheme
            ? (gold ? UIColor(hex: 0x9B4F1C) : UIColor(red: 0.19, green: 0.24, blue: 0.30, alpha: 1))
            : (gold ? UIColor(hex: 0xFFE086) : .white)
        node.lineWidth = 2.6
        node.position = worldPoint(slab.x, slab.y + IsometricMath.slabHeight * 0.95, slab.z)
        fxLayer.addChild(node)
        rings.append(RingItem(node: node, x: slab.x, y: slab.y, z: slab.z, w: slab.w, d: slab.d, progress: 0, gold: gold))
    }

    private func clearTransientFX() {
        behindDebrisLayer.removeAllChildren()
        frontDebrisLayer.removeAllChildren()
        fxLayer.removeAllChildren()
        tapRingLayer.removeAllChildren()
        debrisZCounter = 0
        debris.removeAll()
        rings.removeAll()
        particles.removeAll()
        tapRings.removeAll()
    }

    private func computeBaseZoom() -> CGFloat {
        let w = max(320, size.width)
        let h = max(320, size.height)
        let refDim = phase == .menu ? IsometricMath.baseSize : max(IsometricMath.baseSize * 0.85, max(runBaseW, runBaseD))
        let fitW = (w * 0.90) / (refDim * 2.75 * IsometricMath.cos30)
        let fitH = (h * 0.60) / (IsometricMath.slabHeight * 14)
        return IsometricMath.clamp(min(fitW, fitH), 0.44, 1.14)
    }

    private func computeGameOverCamera() {
        let w = max(320, size.width)
        let h = max(320, size.height)
        let isCompactSE = h <= 670
        let estSheetH = min(h * 0.62, isCompactSE ? 430 : 520)
        let availH = max(80, h - estSheetH - 64)

        var minIX = CGFloat.infinity, maxIX = -CGFloat.infinity
        var minIY = CGFloat.infinity, maxIY = -CGFloat.infinity
        for s in tower {
            let ix = (s.x - s.z) * IsometricMath.cos30
            let hs = (s.w + s.d) * 0.5 * IsometricMath.cos30
            let iyTop = (s.y + IsometricMath.slabHeight) - (s.x + s.z) * IsometricMath.sin30
            let iyBot = s.y - (s.x + s.z) * IsometricMath.sin30 - (s.w + s.d) * 0.25
            minIX = min(minIX, ix - hs); maxIX = max(maxIX, ix + hs)
            minIY = min(minIY, iyBot);   maxIY = max(maxIY, iyTop)
        }
        // Include plinth base and rooftop pergola crown so the monument frames cleanly above the Game Over sheet
        minIY = min(minIY, -78)
        if (stories >= 3 || (mode == .zen && stories >= 1)), let top = tower.last {
            let crownIY = (top.y + IsometricMath.slabHeight + 68) - (top.x + top.z) * IsometricMath.sin30
            maxIY = max(maxIY, crownIY)
        }
        if let goal = activeRibbonGoal(), goal.storyLevel >= stories && goal.storyLevel <= stories + 4, let top = tower.last {
            let goalIY = CGFloat(goal.storyLevel) * IsometricMath.slabHeight + IsometricMath.slabHeight * 1.6 - (top.x + top.z) * IsometricMath.sin30
            maxIY = max(maxIY, goalIY)
        }
        let spanH = max(240, (maxIY - minIY) + 120)
        let spanW = max(max(runBaseW, runBaseD) * 1.8, maxIX - minIX + 48)
        targetZoom = IsometricMath.clamp(min(computeBaseZoom(), availH / spanH, (w * 0.88) / spanW), 0.14, 1.04)
        targetCamX = (minIX + maxIX) * 0.5
        targetCamY = (minIY + maxIY) * 0.5
        targetOriginYFactor = IsometricMath.clamp((estSheetH + availH * 0.48) / h, 0.56, 0.78)
    }

    private func buildMenuTower() {
        paletteOffset = mode == .daily
            ? Int(DailyRNG.fnv1a("DAILY_PAL_" + activeDailyDateKey) % UInt32(IsometricMath.colorStops.count)) * 7
            : 0
        let showArch = mode.hasArches
        tower = [
            SlabRecord(x: 0, y: 0, z: 0, w: 180, d: 180, prevW: 180, prevD: 180, level: 0, kind: .stone),
            SlabRecord(x: 0, y: 27, z: 0, w: 180, d: 180, prevW: 180, prevD: 180, level: 1, kind: .stone),
            SlabRecord(x: showArch ? 38 : 0, y: 54, z: 0, w: 176, d: 176, prevW: 176, prevD: 176, level: 2, kind: showArch ? .arch : .stone, balcony: showArch, balconySide: showArch ? .posX : nil, overhangAmt: showArch ? 38 : 0, garden: showArch),
            SlabRecord(x: showArch ? 38 : 0, y: 81, z: 0, w: 172, d: 172, prevW: 172, prevD: 172, level: 3, kind: .stone),
            SlabRecord(x: showArch ? 38 : 0, y: 108, z: 0, w: 172, d: 172, prevW: 172, prevD: 172, level: 4, kind: .keystone)
        ]
        rebuildTowerNodes()
    }

    // MARK: - On-Demand 1080×1920 Story Postcard Renderer (Instagram/TikTok Safe Zones)

    struct PostcardSnapshot {
        let tower: [SlabRecord]
        let stories: Int
        let score: Int
        let perfects: Int
        let balconies: Int
        let hotDrops: Int
        let maxStreak: Int
        let mode: GameMode
        let isLightTheme: Bool
        let activeStyleId: String
        let paletteOffset: Int
        let dailyDateKey: String
        let runLaurelRank: Int
        let beatTarget: Int
        let beatMode: GameMode?
        let beatBy: String
        let runMarks: [RunMark]
        let dailyStreak: Int
        let skylineHistory: [SkylineEntry]
    }

    func capturePostcardSnapshot() -> PostcardSnapshot {
        PostcardSnapshot(
            tower: tower,
            stories: stories,
            score: score,
            perfects: perfects,
            balconies: balconies,
            hotDrops: hotDrops,
            maxStreak: maxStreak,
            mode: mode,
            isLightTheme: isLightTheme,
            activeStyleId: PersistenceManager.shared.activeStyleId,
            paletteOffset: paletteOffset,
            dailyDateKey: dailyDateKey,
            runLaurelRank: runLaurelRank,
            beatTarget: beatTarget,
            beatMode: beatMode,
            beatBy: beatBy,
            runMarks: runMarks,
            dailyStreak: PersistenceManager.shared.dailyStreak,
            skylineHistory: skylineHistory
        )
    }

    func renderPostcardImage() -> UIImage {
        Self.renderPostcardImage(from: capturePostcardSnapshot())
    }

    static func renderPostcardImage(from snap: PostcardSnapshot) -> UIImage {
        let pSize = CGSize(width: 1080, height: 1920)
        let mat: CGFloat = 44
        let isLightTheme = snap.isLightTheme
        let stories = snap.stories
        let score = snap.score
        let tower = snap.tower
        let mode = snap.mode
        let paletteOffset = snap.paletteOffset
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: pSize, format: format).image { rc in
            let cg = rc.cgContext
            let cols = IsometricMath.skyColors(stories: stories, isLight: isLightTheme)
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [cols.top.cgColor, cols.bot.cgColor] as CFArray, locations: [0, 1]) {
                cg.drawLinearGradient(grad, start: .zero, end: CGPoint(x: 0, y: pSize.height), options: [])
            }
            if let paintedSky = UIImage(named: isLightTheme ? "sky-morning" : "sky-dusk") {
                let skyAlpha = IsometricMath.clamp(0.88 - CGFloat(max(0, stories - 20)) * 0.009, 0.48, 0.88)
                paintedSky.draw(in: CGRect(origin: .zero, size: pSize), blendMode: .normal, alpha: skyAlpha)
            }

            // Twinkling Dusk stars on tall monuments (matching live canvas & PWA postcard)
            if !isLightTheme && stories >= 15 {
                let starVis = IsometricMath.clamp(CGFloat(stories - 14) / 20.0, 0, 1) * 0.72
                var seed: UInt32 = 42197
                func nextStar() -> CGFloat {
                    seed = seed &* 1_664_525 &+ 1_013_904_223
                    return CGFloat(seed) / 4_294_967_296.0
                }
                for _ in 0..<36 {
                    let r = (1.6 + nextStar() * 2.2)
                    let sx = mat + nextStar() * (pSize.width - mat * 2)
                    let sy = mat + nextStar() * (pSize.height * 0.48)
                    let tw = 0.55 + nextStar() * 0.45
                    cg.setFillColor(UIColor(red: 0.99, green: 0.96, blue: 0.88, alpha: starVis * tw).cgColor)
                    cg.fillEllipse(in: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2))
                }
            }

            // Subtle 7-day skyline silhouettes behind the hero monument with grounded base stems (single path per tower to prevent seam banding)
            if !snap.skylineHistory.isEmpty {
                let baseY: CGFloat = 1265
                let slots: [CGFloat] = [0.14, 0.86, 0.23, 0.77, 0.10, 0.90, 0.30]
                let recent = Array(snap.skylineHistory.suffix(slots.count))
                let silFill = isLightTheme
                    ? UIColor(hex: 0x7A5E48).withAlphaComponent(0.11)
                    : UIColor(hex: 0x160F1D).withAlphaComponent(0.28)
                cg.setFillColor(silFill.cgColor)
                for (i, entry) in recent.enumerated() {
                    let cx = pSize.width * slots[i]
                    let stepH: CGFloat = 7.0
                    let scaleW: CGFloat = 0.26
                    let stemW: CGFloat = entry.slabs.first.map { max(16, CGFloat(max($0.w, $0.d)) * scaleW * 1.08) } ?? 24
                    let towerPath = CGMutablePath()
                    towerPath.addRect(CGRect(x: cx - stemW * 0.5, y: baseY - 1, width: stemW, height: pSize.height - mat - baseY + 4))
                    for (j, sl) in entry.slabs.prefix(48).enumerated() {
                        let flare: CGFloat = sl.tag == 2 ? 4.8 : (sl.tag == 1 ? 3.2 : 0)
                        let bw = max(14, CGFloat(max(sl.w, sl.d)) * scaleW) + flare
                        let bx = cx + CGFloat(sl.x - sl.z) * 0.12 - bw * 0.5
                        let by = baseY - CGFloat(j + 1) * stepH
                        towerPath.addRect(CGRect(x: bx, y: by, width: bw, height: stepH + 0.6))
                    }
                    cg.addPath(towerPath)
                    cg.fillPath()
                }
            }

            let pedDepth: CGFloat = 96
            let cardBaseW = tower.first?.w ?? IsometricMath.baseSize
            let cardBaseD = tower.first?.d ?? IsometricMath.baseSize
            let cardMaxDim = max(cardBaseW, cardBaseD)
            var minIX = CGFloat.infinity, maxIX = -CGFloat.infinity
            var minIY = CGFloat.infinity, maxIY = -CGFloat.infinity
            for s in tower {
                let ix = (s.x - s.z) * IsometricMath.cos30
                let hs = (s.w + s.d) * 0.5 * IsometricMath.cos30
                let iyTop = (s.x + s.z) * IsometricMath.sin30 - (s.y + IsometricMath.slabHeight + 92)
                let iyBot = (s.x + s.z) * IsometricMath.sin30 - s.y + (s.w + s.d) * 0.25
                minIX = min(minIX, ix - hs); maxIX = max(maxIX, ix + hs)
                minIY = min(minIY, iyTop);   maxIY = max(maxIY, iyBot)
            }
            let pedHs = (cardMaxDim + 56) * IsometricMath.cos30
            minIX = min(minIX, -pedHs); maxIX = max(maxIX, pedHs)
            maxIY = max(maxIY, pedDepth + (cardMaxDim + 54) * 0.52)

            let availTop: CGFloat = 415
            let availBot: CGFloat = 1265
            let availH = availBot - availTop
            let zScale = IsometricMath.clamp(min((pSize.width * 0.72) / max(340, maxIX - minIX + 80), (availH * 0.90) / max(320, maxIY - minIY + 60)), 0.18, 1.46)
            let midX = (minIX + maxIX) * 0.5
            let midY = (minIY + maxIY) * 0.5
            let centerY = (availTop + availBot) * 0.5
            let proj: (CGFloat, CGFloat, CGFloat) -> CGPoint = { wx, wy, wz in
                CGPoint(
                    x: pSize.width * 0.5 + ((wx - wz) * IsometricMath.cos30 - midX) * zScale,
                    y: centerY + ((wx + wz) * IsometricMath.sin30 - wy - midY) * zScale
                )
            }

            let plasterCG = UIImage(named: "tex-plaster")?.cgImage
            let stoneCG = UIImage(named: "tex-stone")?.cgImage

            func drawCardProp(named asset: String, wx: CGFloat, wy: CGFloat, wz: CGFloat, targetH: CGFloat) {
                guard let img = UIImage(named: asset) else { return }
                let drawH = targetH * zScale
                let ratio = img.size.width / max(1, img.size.height)
                let drawW = drawH * ratio
                let pt = proj(wx, wy + 0.5, wz)
                let shW = drawW * 0.72, shH = drawW * 0.32
                cg.setFillColor((isLightTheme ? UIColor(red: 0.21, green: 0.14, blue: 0.09, alpha: 0.18) : UIColor(red: 0.07, green: 0.04, blue: 0.09, alpha: 0.28)).cgColor)
                cg.fillEllipse(in: CGRect(x: pt.x - shW * 0.5, y: pt.y - shH * 0.5, width: shW, height: shH))
                img.draw(in: CGRect(x: pt.x - drawW * 0.5, y: pt.y - drawH * 0.90, width: drawW, height: drawH))
                if asset == "prop-lantern" {
                    let gr = drawH * (isLightTheme ? 0.26 : 0.40)
                    cg.saveGState()
                    cg.setBlendMode(.screen)
                    cg.setFillColor(UIColor(hex: 0xFFD97D, alpha: isLightTheme ? 0.16 : 0.30).cgColor)
                    cg.fillEllipse(in: CGRect(x: pt.x - gr, y: pt.y - drawH * 0.54 - gr, width: gr * 2, height: gr * 2))
                    cg.restoreGState()
                }
            }

            // Floating sky-island soft mist beneath plinth
            let mistPt = proj(0, -pedDepth - 30, 0)
            let mistRx = (cardMaxDim + 54) * 0.85 * zScale
            let mistRy = mistRx * 0.24
            cg.setFillColor((isLightTheme ? UIColor(hex: 0x5C4434) : UIColor(hex: 0x100A16)).withAlphaComponent(isLightTheme ? 0.14 : 0.32).cgColor)
            cg.fillEllipse(in: CGRect(x: mistPt.x - mistRx, y: mistPt.y - mistRy, width: mistRx * 2, height: mistRy * 2))

            func drawCardWindow(_ p0: CGPoint, _ p1: CGPoint, _ pPeak: CGPoint, _ p2: CGPoint, _ p3: CGPoint, isRight: Bool) {
                cg.saveGState()
                let fillCol = isLightTheme
                    ? (isRight ? UIColor(hex: 0x6F5744) : UIColor(hex: 0x8F7156))
                    : (isRight ? UIColor(hex: 0xE89B42) : UIColor(hex: 0xFFD478))
                let frameCol = isLightTheme
                    ? UIColor(white: 1, alpha: 0.44)
                    : UIColor(hex: 0xFFE6B8, alpha: 0.36)
                cg.beginPath()
                cg.move(to: p0)
                cg.addLine(to: p1)
                cg.addQuadCurve(to: p2, control: pPeak)
                cg.addLine(to: p3)
                cg.closePath()
                cg.setFillColor(fillCol.cgColor)
                cg.fillPath()
                cg.beginPath()
                cg.move(to: p0)
                cg.addLine(to: p1)
                cg.addQuadCurve(to: p2, control: pPeak)
                cg.addLine(to: p3)
                cg.closePath()
                cg.setStrokeColor(frameCol.cgColor)
                cg.setLineWidth(max(0.8, 0.9 * zScale))
                cg.strokePath()
                // Subtle mullion & sill accent
                let midBot = CGPoint(x: (p0.x + p3.x) * 0.5, y: (p0.y + p3.y) * 0.5)
                let midTop = CGPoint(x: (p1.x + p2.x) * 0.5, y: (p1.y + p2.y) * 0.5)
                cg.setStrokeColor((isLightTheme ? UIColor(hex: 0x3D2C1E, alpha: 0.28) : UIColor(hex: 0x6A3A14, alpha: 0.32)).cgColor)
                cg.setLineWidth(max(0.6, 0.7 * zScale))
                cg.move(to: midBot)
                cg.addLine(to: midTop)
                cg.strokePath()
                cg.restoreGState()
            }

            func drawCardBox(x: CGFloat, y: CGFloat, z: CGFloat, w: CGFloat, h: CGFloat, d: CGFloat, pal: SlabPalette, kind: SlabKind = .stone, level: Int = 0, balcony: Bool = false, side: BalconySide? = nil, overhang: CGFloat = 0, garden: Bool = false, corniceAccent: String? = nil, isPedestal: Bool = false) {
                let hw = w * 0.5, hd = d * 0.5
                let tBack = proj(x - hw, y + h, z - hd), tRight = proj(x + hw, y + h, z - hd)
                let tFront = proj(x + hw, y + h, z + hd), tLeft = proj(x - hw, y + h, z + hd)
                let bRight = proj(x + hw, y, z - hd), bFront = proj(x + hw, y, z + hd), bLeft = proj(x - hw, y, z + hd)

                if balcony && overhang > 8, let side {
                    let dropY = -min(IsometricMath.slabHeight * 0.65, overhang * 0.55)
                    let span = min(overhang * 0.88, ((side == .posX || side == .negX) ? hw : hd) * 0.9)
                    cg.setFillColor(((side == .posZ || side == .negX) ? pal.left : pal.right).cgColor)
                    if side == .posX {
                        cg.addLines(between: [proj(x + hw * 0.95, y, z - hd * 0.72), proj(x + hw * 0.95, y, z + hd * 0.72), proj(x + hw - span, y + dropY, z + hd * 0.72), proj(x + hw - span, y + dropY, z - hd * 0.72)])
                    } else if side == .posZ {
                        cg.addLines(between: [proj(x - hw * 0.72, y, z + hd * 0.95), proj(x + hw * 0.72, y, z + hd * 0.95), proj(x + hw * 0.72, y + dropY, z + hd - span), proj(x - hw * 0.72, y + dropY, z + hd - span)])
                    } else if side == .negX {
                        cg.addLines(between: [proj(x - hw * 0.95, y, z + hd * 0.72), proj(x - hw * 0.95, y, z + hd * 0.96), proj(x - hw + span * 0.7, y + dropY, z + hd * 0.96)])
                    } else {
                        cg.addLines(between: [proj(x + hw * 0.72, y, z - hd * 0.95), proj(x + hw * 0.96, y, z - hd * 0.95), proj(x + hw * 0.96, y + dropY, z - hd + span * 0.7)])
                    }
                    cg.closePath()
                    cg.fillPath()
                }

                let tileSide = max(32, 140 * zScale)
                cg.setFillColor(pal.left.cgColor)
                cg.addLines(between: [tLeft, tFront, bFront, bLeft]); cg.closePath(); cg.fillPath()
                if let pCG = plasterCG {
                    cg.saveGState()
                    cg.addLines(between: [tLeft, tFront, bFront, bLeft]); cg.closePath(); cg.clip()
                    let lTile = CGRect(x: tLeft.x, y: tLeft.y, width: tileSide, height: tileSide)
                    cg.setBlendMode(.multiply)
                    cg.setAlpha(0.18)
                    cg.draw(pCG, in: lTile, byTiling: true)
                    cg.restoreGState()
                }

                cg.setFillColor(pal.right.cgColor)
                cg.addLines(between: [tFront, tRight, bRight, bFront]); cg.closePath(); cg.fillPath()
                if let pCG = plasterCG {
                    cg.saveGState()
                    cg.addLines(between: [tFront, tRight, bRight, bFront]); cg.closePath(); cg.clip()
                    let rTile = CGRect(x: tFront.x, y: tFront.y, width: tileSide, height: tileSide)
                    cg.setBlendMode(.multiply)
                    cg.setAlpha(0.18)
                    cg.draw(pCG, in: rTile, byTiling: true)
                    cg.restoreGState()
                }

                if kind == .keystone {
                    let f: CGFloat = 4.5
                    let yHi = y + h * 0.63, yLo = y + h * 0.34
                    let l1 = proj(x - hw - f, yHi, z + hd + f), l2 = proj(x + hw + f, yHi, z + hd + f)
                    let l3 = proj(x + hw + f, yLo, z + hd + f), l4 = proj(x - hw - f, yLo, z + hd + f)
                    let r2 = proj(x + hw + f, yHi, z - hd - f), r3 = proj(x + hw + f, yLo, z - hd - f)
                    let inL = proj(x - hw, yHi, z + hd), inF = proj(x + hw, yHi, z + hd), inR = proj(x + hw, yHi, z - hd)
                    cg.setFillColor((isLightTheme ? UIColor(hex: 0xF3D584) : UIColor(hex: 0xF1D99D)).cgColor)
                    cg.addLines(between: [l1, l2, l3, l4]); cg.closePath(); cg.fillPath()
                    cg.setFillColor((isLightTheme ? UIColor(hex: 0xC89C3C) : UIColor(hex: 0xC9AE68)).cgColor)
                    cg.addLines(between: [l2, r2, r3, l3]); cg.closePath(); cg.fillPath()
                    cg.setFillColor((isLightTheme ? UIColor(hex: 0xFFF3CC) : UIColor(hex: 0xFFF0C4)).cgColor)
                    cg.addLines(between: [l1, inL, inF, l2]); cg.closePath(); cg.fillPath()
                    cg.setFillColor((isLightTheme ? UIColor(hex: 0xE8C872) : UIColor(hex: 0xE4C77B)).cgColor)
                    cg.addLines(between: [l2, inF, inR, r2]); cg.closePath(); cg.fillPath()
                }

                if kind == .arch {
                    for off in [-0.42 as CGFloat, 0.42] {
                        drawCardWindow(
                            proj(x + hw * off - hw * 0.14, y + h * 0.12, z + hd),
                            proj(x + hw * off - hw * 0.14, y + h * 0.54, z + hd),
                            proj(x + hw * off, y + h * 0.84, z + hd),
                            proj(x + hw * off + hw * 0.14, y + h * 0.54, z + hd),
                            proj(x + hw * off + hw * 0.14, y + h * 0.12, z + hd),
                            isRight: false
                        )
                        drawCardWindow(
                            proj(x + hw, y + h * 0.12, z + hd * off - hd * 0.14),
                            proj(x + hw, y + h * 0.54, z + hd * off - hd * 0.14),
                            proj(x + hw, y + h * 0.84, z + hd * off),
                            proj(x + hw, y + h * 0.54, z + hd * off + hd * 0.14),
                            proj(x + hw, y + h * 0.12, z + hd * off + hd * 0.14),
                            isRight: true
                        )
                    }
                } else if kind == .stone && level >= 1 && w >= 64 && d >= 64 && level % 2 == 1 {
                    let leftSide = level % 4 == 1
                    let winHalf = min(13, (leftSide ? hw : hd) * 0.20)
                    let offShift = CGFloat((level % 3) - 1) * min(20, (leftSide ? hw : hd) * 0.26)
                    if leftSide {
                        drawCardWindow(
                            proj(x + offShift - winHalf, y + h * 0.14, z + hd),
                            proj(x + offShift - winHalf, y + h * 0.54, z + hd),
                            proj(x + offShift, y + h * 0.82, z + hd),
                            proj(x + offShift + winHalf, y + h * 0.54, z + hd),
                            proj(x + offShift + winHalf, y + h * 0.14, z + hd),
                            isRight: false
                        )
                    } else {
                        drawCardWindow(
                            proj(x + hw, y + h * 0.14, z + offShift - winHalf),
                            proj(x + hw, y + h * 0.54, z + offShift - winHalf),
                            proj(x + hw, y + h * 0.82, z + offShift),
                            proj(x + hw, y + h * 0.54, z + offShift + winHalf),
                            proj(x + hw, y + h * 0.14, z + offShift + winHalf),
                            isRight: true
                        )
                    }
                }

                cg.saveGState()
                cg.addLines(between: [tBack, tRight, tFront, tLeft]); cg.closePath(); cg.clip()
                if let topGrad = CGGradient(
                    colorsSpace: CGColorSpaceCreateDeviceRGB(),
                    colors: [pal.top.cgColor, pal.top2.cgColor] as CFArray,
                    locations: [0, 1]
                ) {
                    cg.drawLinearGradient(topGrad, start: tBack, end: tFront, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                } else {
                    cg.setFillColor(pal.top.cgColor)
                    cg.fill(CGRect(x: tLeft.x, y: tBack.y, width: max(1, tRight.x - tLeft.x), height: max(1, tFront.y - tBack.y)))
                }
                if let topCG = (isPedestal ? stoneCG : plasterCG) {
                    let topTile = CGRect(x: tBack.x, y: tBack.y, width: tileSide, height: tileSide)
                    cg.setBlendMode(.multiply)
                    cg.setAlpha(isPedestal ? 0.16 : 0.22)
                    cg.draw(topCG, in: topTile, byTiling: true)
                }
                cg.restoreGState()
                if isLightTheme && kind == .arch {
                    cg.saveGState()
                    cg.setStrokeColor(UIColor(red: 0.30, green: 0.26, blue: 0.22, alpha: 0.22).cgColor)
                    cg.setLineWidth(max(0.9, 1.1 * zScale))
                    cg.addLines(between: [tLeft, tBack, tRight])
                    cg.strokePath()
                    cg.restoreGState()
                }
                cg.saveGState()
                cg.setStrokeColor(pal.edge.cgColor)
                cg.setLineWidth(max(1.0, 1.2 * zScale))
                cg.setLineJoin(.round)
                cg.addLines(between: [tLeft, tFront, tRight])
                cg.strokePath()
                cg.restoreGState()

                if garden {
                    let leafDeep = (isLightTheme ? UIColor(hex: 0x3B6D43) : UIColor(hex: 0x4E8A57)).cgColor
                    let leafMid = (isLightTheme ? UIColor(hex: 0x548F5A) : UIColor(hex: 0x6DB075)).cgColor
                    let bloomA = UIColor(hex: 0xE43F7C).cgColor
                    let bloomB = UIColor(hex: 0xF57662).cgColor
                    let anchors: [(CGFloat, CGFloat)]
                    switch side {
                    case .posX:
                        anchors = [(hw, -hd * 0.80), (hw, 0), (hw, hd * 0.80)]
                    case .posZ:
                        anchors = [(-hw * 0.80, hd), (0, hd), (hw * 0.80, hd)]
                    case .negX:
                        anchors = [(-hw * 0.92, hd), (-hw * 0.68, hd)]
                    case .negZ, .none:
                        anchors = [(hw, -hd * 0.92), (hw, -hd * 0.68)]
                    }
                    for (idx, (gx, gz)) in anchors.enumerated() {
                        let tp = proj(x + gx, y + h * 0.88, z + gz)
                        let drop = CGFloat(24 + (idx % 2) * 8) * zScale
                        cg.setStrokeColor(leafDeep)
                        cg.setLineWidth(max(1.5, 2.0 * zScale))
                        cg.setLineCap(.round)
                        cg.beginPath()
                        cg.move(to: tp)
                        cg.addQuadCurve(to: CGPoint(x: tp.x, y: tp.y + drop), control: CGPoint(x: tp.x + (idx % 2 == 0 ? 2.5 : -2.5) * zScale, y: tp.y + drop * 0.55))
                        cg.strokePath()
                        let lr = (3.3 + CGFloat(idx % 2)) * zScale
                        cg.setFillColor(leafMid)
                        cg.fillEllipse(in: CGRect(x: tp.x - lr, y: tp.y - lr, width: lr * 2, height: lr * 2))
                        let br = 2.0 * zScale
                        cg.setFillColor(idx % 2 == 0 ? bloomA : bloomB)
                        cg.fillEllipse(in: CGRect(x: tp.x + 1.8 * zScale - br, y: tp.y + drop * 0.55 - br, width: br * 2, height: br * 2))
                    }
                }
                if let accent = corniceAccent, (!garden || accent == "lantern") {
                    let pt = proj(x + hw, y + h * 0.72, z + hd)
                    if accent == "lantern" {
                        let hr = (isLightTheme ? 6.5 : 9.0) * zScale
                        cg.setFillColor(UIColor(hex: 0xFFD97D, alpha: isLightTheme ? 0.30 : 0.44).cgColor)
                        cg.fillEllipse(in: CGRect(x: pt.x - hr, y: pt.y + 4 * zScale - hr, width: hr * 2, height: hr * 2))
                        let bw = 4.4 * zScale, bh = 6.2 * zScale
                        let bRect = CGRect(x: pt.x - bw * 0.5, y: pt.y + 4.5 * zScale - bh * 0.5, width: bw, height: bh)
                        let bp = UIBezierPath(roundedRect: bRect, cornerRadius: 1.5 * zScale).cgPath
                        cg.addPath(bp)
                        cg.setFillColor(UIColor(hex: 0xFFE39B).cgColor)
                        cg.fillPath()
                        cg.addPath(bp)
                        cg.setStrokeColor(UIColor(hex: 0x6E4518, alpha: 0.72).cgColor)
                        cg.setLineWidth(max(0.8, 0.8 * zScale))
                        cg.strokePath()
                    } else {
                        let lr = 3.6 * zScale
                        cg.setFillColor((isLightTheme ? UIColor(hex: 0x4E8654) : UIColor(hex: 0x67A86D)).cgColor)
                        cg.fillEllipse(in: CGRect(x: pt.x - lr, y: pt.y + 2 * zScale - lr, width: lr * 2, height: lr * 2))
                        let b1 = 2.2 * zScale
                        cg.setFillColor(UIColor(hex: 0xE6467F).cgColor)
                        cg.fillEllipse(in: CGRect(x: pt.x - 2.2 * zScale - b1, y: pt.y + 3.5 * zScale - b1, width: b1 * 2, height: b1 * 2))
                        let b2 = 1.9 * zScale
                        cg.setFillColor(UIColor(hex: 0xF58A52).cgColor)
                        cg.fillEllipse(in: CGRect(x: pt.x + 2.4 * zScale - b2, y: pt.y + 5.2 * zScale - b2, width: b2 * 2, height: b2 * 2))
                    }
                }
            }

            func drawCardLedgeProps(lower: SlabRecord, upper: SlabRecord, frontOnly: Bool) {
                if let ssSide = lower.sunSpanLanternSide {
                    let rightExp = (lower.x + lower.w * 0.5) - (upper.x + upper.w * 0.5)
                    let leftExp = (upper.x - upper.w * 0.5) - (lower.x - lower.w * 0.5)
                    let frontExp = (lower.z + lower.d * 0.5) - (upper.z + upper.d * 0.5)
                    let backExp = (upper.z - upper.d * 0.5) - (lower.z - lower.d * 0.5)
                    let ssPos: (CGFloat, CGFloat, Bool)?
                    switch ssSide {
                    case .posX where rightExp >= 12:
                        ssPos = ((upper.x + upper.w * 0.5) + rightExp * 0.52, lower.z + lower.d * 0.16, true)
                    case .posZ where frontExp >= 12:
                        ssPos = (lower.x + lower.w * 0.16, (upper.z + upper.d * 0.5) + frontExp * 0.52, true)
                    case .negX where leftExp >= 12:
                        ssPos = ((upper.x - upper.w * 0.5) - leftExp * 0.52, lower.z + lower.d * 0.16, false)
                    case .negZ where backExp >= 12:
                        ssPos = (lower.x + lower.w * 0.16, (upper.z - upper.d * 0.5) - backExp * 0.52, false)
                    default:
                        ssPos = nil
                    }
                    if let (px, pz, isFront) = ssPos, isFront == frontOnly {
                        drawCardProp(named: "prop-lantern", wx: px, wy: lower.y + IsometricMath.slabHeight, wz: pz, targetH: 46)
                    }
                }
                let slabSpan = min(lower.w, lower.d)
                guard slabSpan >= 44 else { return }
                let widthFactor = IsometricMath.clamp(slabSpan / 118, 0.58, 1.0)
                let pool = ["prop-olive", "prop-lantern", "prop-flowerbox", "prop-awning", "prop-urn"]
                let heights: [String: CGFloat] = [
                    "prop-olive": 52, "prop-lantern": 50, "prop-flowerbox": 42, "prop-awning": 56, "prop-urn": 40
                ]
                let lMinX = lower.x - lower.w * 0.5, lMaxX = lower.x + lower.w * 0.5
                let lMinZ = lower.z - lower.d * 0.5, lMaxZ = lower.z + lower.d * 0.5
                let uMinX = upper.x - upper.w * 0.5, uMaxX = upper.x + upper.w * 0.5
                let uMinZ = upper.z - upper.d * 0.5, uMaxZ = upper.z + upper.d * 0.5

                var candidates: [(front: Bool, side: BalconySide, margin: CGFloat, x: CGFloat, z: CGFloat)] = []
                if lower.sunSpanLanternSide != .posX && lMaxX - uMaxX >= 22 {
                    candidates.append((true, .posX, lMaxX - uMaxX, uMaxX + (lMaxX - uMaxX) * 0.52, IsometricMath.clamp(lower.z + lower.d * 0.14, lMinZ + 14, lMaxZ - 14)))
                }
                if lower.sunSpanLanternSide != .posZ && lMaxZ - uMaxZ >= 22 {
                    candidates.append((true, .posZ, lMaxZ - uMaxZ, IsometricMath.clamp(lower.x + lower.w * 0.14, lMinX + 14, lMaxX - 14), uMaxZ + (lMaxZ - uMaxZ) * 0.52))
                }
                if lower.sunSpanLanternSide != .negX && uMinX - lMinX >= 24 {
                    candidates.append((false, .negX, uMinX - lMinX, lMinX + (uMinX - lMinX) * 0.48, IsometricMath.clamp(lower.z + lower.d * 0.28, lMinZ + 14, lMaxZ - 14)))
                }
                if lower.sunSpanLanternSide != .negZ && uMinZ - lMinZ >= 24 {
                    candidates.append((false, .negZ, uMinZ - lMinZ, IsometricMath.clamp(lower.x + lower.w * 0.28, lMinX + 14, lMaxX - 14), lMinZ + (uMinZ - lMinZ) * 0.48))
                }
                candidates.sort { $0.margin > $1.margin }
                let limit = (candidates.count >= 2 && candidates[1].margin >= 28) ? 2 : 1
                for i in 0..<min(limit, candidates.count) {
                    let c = candidates[i]
                    guard c.front == frontOnly else { continue }
                    var asset = pool[(lower.level * 3 + i * 2 + (lower.balcony ? 1 : 0)) % pool.count]
                    // Baked awning slopes toward +z (wall mount on -z); restrict strictly to +z ledges
                    if asset == "prop-awning" && c.side != .posZ {
                        asset = (lower.level + i) % 2 == 0 ? "prop-flowerbox" : "prop-urn"
                    }
                    if c.margin < 30 && (asset == "prop-awning" || asset == "prop-flowerbox") {
                        asset = (lower.level + i) % 2 == 0 ? "prop-lantern" : "prop-olive"
                    }
                    let sc = IsometricMath.clamp(c.margin / 34, 0.68, 1.14) * widthFactor
                    drawCardProp(named: asset, wx: c.x, wy: lower.y + IsometricMath.slabHeight, wz: c.z, targetH: (heights[asset] ?? 48) * sc)
                }
            }

            let pedPal = SlabPalette(
                top: isLightTheme ? UIColor(hex: 0xE4D7C3) : UIColor(hex: 0x6C5C5D),
                top2: isLightTheme ? UIColor(hex: 0xD7C7B0) : UIColor(hex: 0x594B4F),
                left: isLightTheme ? UIColor(hex: 0xC9B8A1) : UIColor(hex: 0x53454A),
                right: isLightTheme ? UIColor(hex: 0xAA9882) : UIColor(hex: 0x3A2F38),
                edge: UIColor(white: 1, alpha: isLightTheme ? 0.58 : 0.22)
            )
            drawCardBox(x: 0, y: -pedDepth, z: 0, w: cardBaseW + 28, h: pedDepth - 24, d: cardBaseD + 28, pal: pedPal, isPedestal: true)
            drawCardBox(x: 0, y: -24, z: 0, w: cardBaseW + 52, h: 24, d: cardBaseD + 52, pal: pedPal, isPedestal: true)

            let cardHx = cardBaseW * 0.5 + 14
            let cardHz = cardBaseD * 0.5 + 14
            let basePropAfterIdx = min(1, max(0, tower.count - 1))
            for (idx, s) in tower.enumerated() {
                if idx > 0 {
                    drawCardLedgeProps(lower: tower[idx - 1], upper: s, frontOnly: false)
                }
                let pal = IsometricMath.slabPalette(level: s.level, kind: s.kind, paletteOffset: paletteOffset, isLight: isLightTheme, styleId: snap.activeStyleId)
                drawCardBox(x: s.x, y: s.y, z: s.z, w: s.w, h: IsometricMath.slabHeight, d: s.d, pal: pal, kind: s.kind, level: s.level, balcony: s.balcony, side: s.balconySide, overhang: s.overhangAmt, garden: s.garden, corniceAccent: s.corniceAccent)
                if idx > 0 {
                    drawCardLedgeProps(lower: tower[idx - 1], upper: s, frontOnly: true)
                }
                if idx == basePropAfterIdx {
                    drawCardProp(named: "prop-olive",     wx: -cardHx, wy: 0, wz:  cardHz - 10, targetH: 55)
                    drawCardProp(named: "prop-lantern",   wx:  cardHx, wy: 0, wz: -(cardHz - 30), targetH: 52)
                    drawCardProp(named: "prop-urn",       wx:  cardHx, wy: 0, wz:  cardHz - 32, targetH: 39)
                    drawCardProp(named: "prop-flowerbox", wx:  -10,    wy: 0, wz:  cardHz, targetH: 39)
                }
            }

            // Crown rooftop pergola on postcard monuments of 3+ stories (or finished Zen towers)
            if (stories >= 3 || (mode == .zen && stories >= 1)), let top = tower.last, min(top.w, top.d) >= 34 {
                let sc = IsometricMath.clamp(min(top.w, top.d) / 138, 0.38, 1.08)
                drawCardProp(named: "prop-pergola", wx: top.x, wy: top.y + IsometricMath.slabHeight, wz: top.z, targetH: 92 * sc)
            }

            // Top & bottom atmospheric scrims for crisp editorial readability (3-stop top scrim matching PWA)
            let scrimBase = isLightTheme ? UIColor(hex: 0xFBF3E2) : UIColor(hex: 0x1C1319)
            if let topGrad = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    scrimBase.withAlphaComponent(isLightTheme ? 0.68 : 0.62).cgColor,
                    scrimBase.withAlphaComponent(isLightTheme ? 0.38 : 0.34).cgColor,
                    scrimBase.withAlphaComponent(0).cgColor
                ] as CFArray,
                locations: [0, 0.68, 1]
            ) {
                cg.drawLinearGradient(topGrad, start: CGPoint(x: 0, y: mat), end: CGPoint(x: 0, y: 440), options: [])
            }

            // Optional Rival horizon ribbon on postcard (both wins and targets, matching PWA)
            let rivalActive = mode != .zen && snap.beatTarget > 0 && snap.beatMode == mode
            let rivalBeaten = rivalActive && score > snap.beatTarget
            let hasPergola = stories >= 3 || (mode == .zen && stories >= 1)
            if rivalActive {
                let topSlab = tower.last
                let crownClear: CGFloat = hasPergola ? 96 : 26
                let topScreenY = proj(topSlab?.x ?? 0, (topSlab?.y ?? 0) + IsometricMath.slabHeight + crownClear, topSlab?.z ?? 0).y
                let ribY = min(456, max(432, topScreenY - 14))
                cg.saveGState()
                cg.setLineDash(phase: 0, lengths: [10, 8])
                let lineCol = rivalBeaten
                    ? (isLightTheme ? UIColor(red: 0.72, green: 0.47, blue: 0.07, alpha: 0.80) : UIColor(red: 1.0, green: 0.84, blue: 0.51, alpha: 0.84))
                    : (isLightTheme ? UIColor(red: 0.73, green: 0.24, blue: 0.13, alpha: 0.78) : UIColor(red: 1.0, green: 0.66, blue: 0.50, alpha: 0.82))
                cg.setStrokeColor(lineCol.cgColor)
                cg.setLineWidth(3)
                cg.move(to: CGPoint(x: mat + 48, y: ribY))
                cg.addLine(to: CGPoint(x: pSize.width - mat - 48, y: ribY))
                cg.strokePath()
                cg.setLineDash(phase: 0, lengths: [])
                let rPara = NSMutableParagraphStyle()
                rPara.alignment = .center
                let rWho = snap.beatBy.isEmpty ? "RIVAL " : "\(snap.beatBy.uppercased())'S "
                let rUnit = snap.beatTarget == 1 ? "PT" : "PTS"
                let rText = rivalBeaten
                    ? "BEAT \(rWho)\(snap.beatTarget) \(rUnit) (+\(score - snap.beatTarget))"
                    : "\(rWho)TARGET: \(snap.beatTarget) \(rUnit)"
                let rFont = UIFont(name: "Figtree-Bold", size: 20) ?? UIFont.systemFont(ofSize: 20, weight: .bold)
                let textSize = (rText as NSString).size(withAttributes: [.font: rFont])
                let pillW = min(pSize.width - mat * 2 - 96, max(168, textSize.width + 36))
                let pillH: CGFloat = 34
                let pillRect = CGRect(x: (pSize.width - pillW) * 0.5, y: ribY - pillH * 0.5, width: pillW, height: pillH)
                let pillPath = UIBezierPath(roundedRect: pillRect, cornerRadius: 12).cgPath
                let pillFill = rivalBeaten
                    ? (isLightTheme ? UIColor(hex: 0x9A6214) : UIColor(hex: 0x3A2C24))
                    : UIColor(hex: 0xB84222)
                let pillStroke = rivalBeaten
                    ? UIColor(hex: 0xF7D57E, alpha: 0.72)
                    : UIColor(hex: 0xFFF2E2, alpha: 0.55)
                cg.addPath(pillPath)
                cg.setFillColor(pillFill.cgColor)
                cg.fillPath()
                cg.addPath(pillPath)
                cg.setStrokeColor(pillStroke.cgColor)
                cg.setLineWidth(1.5)
                cg.strokePath()
                (rText as NSString).draw(
                    in: CGRect(x: pillRect.minX + 10, y: pillRect.midY - textSize.height * 0.5, width: pillRect.width - 20, height: textSize.height + 2),
                    withAttributes: [.font: rFont, .foregroundColor: UIColor(hex: 0xFFF8EE), .paragraphStyle: rPara]
                )
                cg.restoreGState()
            }

            if let botGrad = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [scrimBase.withAlphaComponent(0).cgColor, scrimBase.withAlphaComponent(0.84).cgColor, scrimBase.withAlphaComponent(1.0).cgColor] as CFArray,
                locations: [0, 0.45, 1]
            ) {
                cg.drawLinearGradient(botGrad, start: CGPoint(x: 0, y: 1180), end: CGPoint(x: 0, y: pSize.height - mat), options: [])
            }

            // Solid Cotton-Paper Outer Postcard Matte + Crisp Ex-Libris Inner Keylines
            let matFill = isLightTheme ? UIColor(hex: 0xFBF3E2) : UIColor(hex: 0x2A2127)
            cg.setFillColor(matFill.cgColor)
            cg.fill(CGRect(x: 0, y: 0, width: pSize.width, height: mat))
            cg.fill(CGRect(x: 0, y: pSize.height - mat, width: pSize.width, height: mat))
            cg.fill(CGRect(x: 0, y: mat, width: mat, height: pSize.height - mat * 2))
            cg.fill(CGRect(x: pSize.width - mat, y: mat, width: mat, height: pSize.height - mat * 2))

            let ink = isLightTheme ? UIColor(hex: 0x2A1E17) : UIColor(hex: 0xFDF6E7)
            let muted = isLightTheme ? UIColor(hex: 0x544336) : UIColor(hex: 0xE6D8C8)
            let tierCol = isLightTheme ? UIColor(hex: 0x9A3416) : UIColor(hex: 0xFFE0A3)
            let plateColor = isLightTheme ? UIColor(hex: 0xE4C39C) : UIColor(hex: 0xD88438)

            cg.setStrokeColor((isLightTheme ? UIColor(hex: 0x6E4E34) : UIColor(hex: 0xFDF6E7)).withAlphaComponent(0.28).cgColor)
            cg.setLineWidth(2)
            cg.stroke(CGRect(x: mat, y: mat, width: pSize.width - mat * 2, height: pSize.height - mat * 2))
            cg.setStrokeColor((isLightTheme ? UIColor(hex: 0x6E4E34) : UIColor(hex: 0xFDF6E7)).withAlphaComponent(0.11).cgColor)
            cg.setLineWidth(1.5)
            cg.stroke(CGRect(x: mat + 10, y: mat + 10, width: pSize.width - (mat + 10) * 2, height: pSize.height - (mat + 10) * 2))

            func bundledFont(_ name: String, size: CGFloat, fallbackWeight: UIFont.Weight = .bold) -> UIFont {
                UIFont(name: name, size: size) ?? UIFont.systemFont(ofSize: size, weight: fallbackWeight)
            }

            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            paragraph.lineBreakMode = .byTruncatingTail

            let displayFont = bundledFont("Fraunces72ptSuperSoftWonky-Bold", size: 84)
            let italicFont  = bundledFont("Fraunces72ptSuperSoftWonky-SemiBoldItalic", size: 38, fallbackWeight: .semibold)
            let uiBold      = bundledFont("Figtree-Bold", size: 22)
            let uiSemi      = bundledFont("Figtree-SemiBold", size: 26, fallbackWeight: .semibold)
            let cardDateKey = mode == .daily ? snap.dailyDateKey : DailyRNG.dateKey()

            // Painted Scalloped Postage Stamp in Top-Right Safe Zone (y >= 260) with clipped perforations & true scalloped drop shadow
            let stampRect = CGRect(x: pSize.width - mat - 208, y: 262, width: 172, height: 84)
            let hw = stampRect.width * 0.5
            let hh = stampRect.height * 0.5
            let stampFmt = UIGraphicsImageRendererFormat()
            stampFmt.scale = 1
            stampFmt.opaque = false
            let stampColor = UIColor(hex: 0xB84222)
            let stampImage = UIGraphicsImageRenderer(size: stampRect.size, format: stampFmt).image { src in
                let scg = src.cgContext
                let w = stampRect.width
                let h = stampRect.height
                scg.setFillColor(stampColor.cgColor)
                scg.fill(CGRect(x: 0, y: 0, width: w, height: h))

                scg.setBlendMode(.clear)
                let pr: CGFloat = 5.5
                let margin: CGFloat = 14
                let spanX = max(1, w - margin * 2)
                let notchesX = max(5, Int(round(spanX / 17.0)))
                for i in 0...notchesX {
                    let sx = margin + (spanX * CGFloat(i)) / CGFloat(notchesX)
                    scg.fillEllipse(in: CGRect(x: sx - pr, y: -pr, width: pr * 2, height: pr * 2))
                    scg.fillEllipse(in: CGRect(x: sx - pr, y: h - pr, width: pr * 2, height: pr * 2))
                }
                let spanY = max(1, h - margin * 2)
                let notchesY = max(3, Int(round(spanY / 17.0)))
                for j in 0...notchesY {
                    let sy = margin + (spanY * CGFloat(j)) / CGFloat(notchesY)
                    scg.fillEllipse(in: CGRect(x: -pr, y: sy - pr, width: pr * 2, height: pr * 2))
                    scg.fillEllipse(in: CGRect(x: w - pr, y: sy - pr, width: pr * 2, height: pr * 2))
                }
                scg.setBlendMode(.normal)
            }
            cg.saveGState()
            cg.translateBy(x: stampRect.midX, y: stampRect.midY)
            cg.rotate(by: 0.036)
            cg.saveGState()
            cg.setShadow(
                offset: CGSize(width: 3, height: 5),
                blur: 4,
                color: UIColor(hex: 0x120A0E).withAlphaComponent(isLightTheme ? 0.22 : 0.44).cgColor
            )
            stampImage.draw(in: CGRect(x: -hw, y: -hh, width: stampRect.width, height: stampRect.height))
            cg.restoreGState()
            cg.setStrokeColor(UIColor(hex: 0xFFF8EC).withAlphaComponent(0.56).cgColor)
            cg.setLineWidth(2)
            cg.stroke(CGRect(x: -hw + 11, y: -hh + 11, width: stampRect.width - 22, height: stampRect.height - 22))
            let rushMedal = mode == .rush ? RushMedal.evaluate(score: score).current : nil
            let laurelName = snap.runLaurelRank > 0 && snap.runLaurelRank < LaurelRank.names.count ? LaurelRank.names[snap.runLaurelRank] : ""
            let stampTop: String
            if rivalBeaten {
                let shortWho = snap.beatBy.isEmpty ? "\(snap.beatTarget)" : String(snap.beatBy.prefix(8)).uppercased()
                stampTop = "BEAT \(shortWho)!"
            } else if let rm = rushMedal, rm.rank > 0 {
                stampTop = rm.rank >= 4 ? "CYPRESS CROWN" : "\(rm.short.uppercased()) MEDAL"
            } else if !laurelName.isEmpty {
                stampTop = laurelName.uppercased()
            } else if mode == .daily {
                stampTop = "DAILY #\(DailyRNG.puzzleNumber(for: cardDateKey))"
            } else {
                let styleWord = ArchitecturalStyle.style(for: snap.activeStyleId).name.split(separator: " ").first.map(String.init)?.uppercased() ?? "AMALFI"
                stampTop = "\(styleWord) POST"
            }
            let stampTopSize: CGFloat = stampTop.count >= 12 ? 12.8 : 15.0
            (stampTop as NSString).draw(
                in: CGRect(x: -hw + 12, y: -22, width: stampRect.width - 24, height: 22),
                withAttributes: [.font: bundledFont("Figtree-Bold", size: stampTopSize), .foregroundColor: UIColor(hex: 0xFFF9F0), .paragraphStyle: paragraph]
            )
            (DailyRNG.niceDate(for: cardDateKey).uppercased() as NSString).draw(
                in: CGRect(x: -hw + 14, y: 4, width: stampRect.width - 28, height: 18),
                withAttributes: [.font: bundledFont("Figtree-SemiBold", size: 12.5, fallbackWeight: .semibold), .foregroundColor: UIColor(hex: 0xFFF9F0), .paragraphStyle: paragraph]
            )
            cg.setStrokeColor((isLightTheme ? UIColor(hex: 0x3C2A1E) : UIColor(hex: 0xF7EAD6)).withAlphaComponent(0.32).cgColor)
            cg.setLineWidth(2)
            cg.addArc(center: CGPoint(x: -hw - 4, y: hh - 8), radius: 28, startAngle: -0.9, endAngle: 1.4, clockwise: false)
            cg.strokePath()
            cg.setLineWidth(1.4)
            cg.addArc(center: CGPoint(x: -hw - 4, y: hh - 8), radius: 21, startAngle: -0.8, endAngle: 1.25, clockwise: false)
            cg.strokePath()
            cg.restoreGState()

            // Clean Optically Centered 2-Plate Woodcut TERRACE Wordmark (IG/TikTok Safe Zone y >= 260)
            let plateAttr = NSAttributedString(
                string: "TERRACE",
                attributes: [.font: displayFont, .foregroundColor: plateColor, .kern: 4, .paragraphStyle: paragraph]
            )
            plateAttr.draw(in: CGRect(x: 4, y: 264, width: pSize.width, height: 112))

            let faceAttr = NSAttributedString(
                string: "TERRACE",
                attributes: [.font: displayFont, .foregroundColor: ink, .kern: 4, .paragraphStyle: paragraph]
            )
            faceAttr.draw(in: CGRect(x: 0, y: 260, width: pSize.width, height: 112))

            let subHead = mode == .daily
                ? "Daily #\(DailyRNG.puzzleNumber(for: cardDateKey))   /   \(DailyRNG.niceDate(for: cardDateKey))"
                : "\(mode.label)   /   \(DailyRNG.niceDate(for: cardDateKey))"
            (subHead as NSString).draw(
                in: CGRect(x: 0, y: 364, width: pSize.width, height: 32),
                withAttributes: [.font: uiBold, .foregroundColor: muted, .paragraphStyle: paragraph]
            )

            // Luminous Storybook Italic Tier (or Rush Medal) + Hero Score with Explicit "pts" Unit
            let heroTitle = rushMedal.map { $0.name } ?? "The \(MonumentTier.name(for: stories))"
            (heroTitle as NSString).draw(
                in: CGRect(x: 0, y: 1296, width: pSize.width, height: 48),
                withAttributes: [.font: italicFont, .foregroundColor: tierCol, .paragraphStyle: paragraph]
            )

            let scoreFont = bundledFont("Fraunces72ptSuperSoftWonky-Bold", size: 116)
            let ptsFont = bundledFont("Figtree-SemiBold", size: 32, fallbackWeight: .semibold)
            let scoreCombo = NSMutableAttributedString(
                string: "\(score)",
                attributes: [.font: scoreFont, .foregroundColor: ink]
            )
            scoreCombo.append(NSAttributedString(
                string: score == 1 ? " pt" : " pts",
                attributes: [.font: ptsFont, .foregroundColor: muted]
            ))
            scoreCombo.addAttribute(.paragraphStyle, value: paragraph, range: NSRange(location: 0, length: scoreCombo.length))
            scoreCombo.draw(in: CGRect(x: 0, y: 1344, width: pSize.width, height: 152))

            let thirdStat: String
            if mode == .rush {
                thirdStat = ResultCardBuilder.plural(snap.hotDrops, "Hot Drop", "Hot Drops")
            } else if mode == .daily && DailyRNG.isDailyStreakDate(cardDateKey) && snap.dailyStreak > 0 {
                thirdStat = "\(snap.dailyStreak)d Streak"
            } else if mode.hasArches {
                thirdStat = ResultCardBuilder.plural(snap.balconies, "Balcony", "Balconies")
            } else {
                thirdStat = "\(snap.maxStreak) Max Streak"
            }
            let sub = "\(ResultCardBuilder.plural(stories, "Story", "Stories"))   /   \(ResultCardBuilder.plural(snap.perfects, "Perfect", "Perfects"))   /   \(thirdStat)"
            (sub as NSString).draw(
                in: CGRect(x: 0, y: 1504, width: pSize.width, height: 36),
                withAttributes: [.font: uiSemi, .foregroundColor: muted, .paragraphStyle: paragraph]
            )

            // Geometric emoji-free story brick strip (matching Game Over & PWA postcard)
            let recentBricks = Array(snap.runMarks.suffix(14))
            if !recentBricks.isEmpty {
                let bSz: CGFloat = 20
                let bGap: CGFloat = 8
                let totalW = CGFloat(recentBricks.count) * bSz + CGFloat(max(0, recentBricks.count - 1)) * bGap
                var bx = (pSize.width - totalW) * 0.5
                let by: CGFloat = 1568
                for mark in recentBricks {
                    let rect = CGRect(x: bx, y: by - bSz * 0.5, width: bSz, height: bSz)
                    switch mark {
                    case .keystone:
                        cg.setFillColor(UIColor(hex: 0xE6BE48).cgColor)
                        cg.fillEllipse(in: rect)
                        cg.setStrokeColor(UIColor(hex: 0x744A0E).withAlphaComponent(0.58).cgColor)
                        cg.setLineWidth(1.8)
                        cg.strokeEllipse(in: rect.insetBy(dx: 0.9, dy: 0.9))
                    case .freeze:
                        cg.setFillColor(UIColor(hex: 0x3B9CB5).cgColor)
                        cg.fillEllipse(in: rect)
                        cg.setStrokeColor(UIColor(hex: 0xF2FDFF).withAlphaComponent(0.90).cgColor)
                        cg.setLineWidth(2.0)
                        cg.strokeEllipse(in: rect.insetBy(dx: 2.6, dy: 2.6))
                    case .fiesta:
                        cg.saveGState()
                        cg.translateBy(x: rect.midX, y: rect.midY)
                        cg.rotate(by: .pi / 4)
                        let dPath = UIBezierPath(roundedRect: CGRect(x: -bSz * 0.36, y: -bSz * 0.36, width: bSz * 0.72, height: bSz * 0.72), cornerRadius: 3)
                        cg.setFillColor(UIColor(hex: 0xE05A3E).cgColor)
                        cg.addPath(dPath.cgPath)
                        cg.fillPath()
                        cg.restoreGState()
                    case .balcony:
                        let aPath = UIBezierPath(roundedRect: rect, byRoundingCorners: [.topLeft, .topRight], cornerRadii: CGSize(width: 9, height: 9))
                        cg.setFillColor(UIColor(hex: 0x5A9C5E).cgColor)
                        cg.addPath(aPath.cgPath)
                        cg.fillPath()
                    case .hotDrop:
                        let hPath = UIBezierPath(roundedRect: rect, byRoundingCorners: [.topRight, .bottomLeft], cornerRadii: CGSize(width: 9, height: 9))
                        cg.setFillColor(UIColor(hex: 0xE88822).cgColor)
                        cg.addPath(hPath.cgPath)
                        cg.fillPath()
                    case .perfect:
                        let pPath = UIBezierPath(roundedRect: rect, cornerRadius: 4)
                        cg.setFillColor(UIColor(hex: 0xE3C699).cgColor)
                        cg.addPath(pPath.cgPath)
                        cg.fillPath()
                        cg.setStrokeColor(UIColor(hex: 0x725236).withAlphaComponent(0.60).cgColor)
                        cg.setLineWidth(1.8)
                        cg.addPath(pPath.cgPath)
                        cg.strokePath()
                    case .stone:
                        let sPath = UIBezierPath(roundedRect: rect, cornerRadius: 4)
                        cg.setFillColor(UIColor(hex: 0xC96E4B).cgColor)
                        cg.addPath(sPath.cgPath)
                        cg.fillPath()
                    }
                    bx += bSz + bGap
                }
            }

            // Clean Actionable Colophon inside IG/TikTok Story Safe Zone (y <= 1650)
            let colophonText: String
            if mode == .zen {
                colophonText = "TERRACE — CALM ZEN SANCTUARY"
            } else if score > 0 {
                colophonText = "CAN YOU BEAT \(score) \(score == 1 ? "PT" : "PTS")?  ·  TERRACE"
            } else {
                colophonText = "TERRACE  ·  COURTYARD EDITION"
            }
            let colophonAttr = NSAttributedString(
                string: colophonText,
                attributes: [
                    .font: bundledFont("Figtree-SemiBold", size: 18, fallbackWeight: .semibold),
                    .foregroundColor: muted.withAlphaComponent(0.86),
                    .kern: 3.0,
                    .paragraphStyle: paragraph
                ]
            )
            colophonAttr.draw(in: CGRect(x: 0, y: 1624, width: pSize.width, height: 28))
        }
    }
}
