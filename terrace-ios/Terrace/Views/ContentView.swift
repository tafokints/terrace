import Combine
import SpriteKit
import StoreKit
import SwiftUI
import UIKit

// MARK: - Color Hex Helper, Bundled OFL Fonts & Direction 2 Palette

private extension Color {
    init(hex: UInt32, a: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: a
        )
    }
}

private enum TerraceFont {
    static func displayBold(_ size: CGFloat) -> Font {
        .custom("Fraunces72ptSuperSoftWonky-Bold", size: size)
    }
    static func displayItalic(_ size: CGFloat) -> Font {
        .custom("Fraunces72ptSuperSoftWonky-SemiBoldItalic", size: size)
    }
    static func uiMedium(_ size: CGFloat) -> Font {
        .custom("Figtree-Medium", size: size)
    }
    static func uiSemi(_ size: CGFloat) -> Font {
        .custom("Figtree-SemiBold", size: size)
    }
    static func uiBold(_ size: CGFloat) -> Font {
        .custom("Figtree-Bold", size: size)
    }
}

private struct PaperTheme {
    let isLight: Bool

    var paper: Color         { isLight ? Color(hex: 0xFBF3E2) : Color(hex: 0x2C2328) }
    var paperMuted: Color    { isLight ? Color(hex: 0xEFE3CE) : Color(hex: 0x3D3137) }
    var paperEdge: Color     { isLight ? Color(hex: 0xC9B79C) : Color(hex: 0x181215) }
    var paperBorder: Color   { isLight ? Color(hex: 0x6E4E34, a: 0.22) : Color(hex: 0xFBF0DC, a: 0.16) }
    var paperRule: Color     { isLight ? Color(hex: 0x6E4E34, a: 0.15) : Color(hex: 0xFBF0DC, a: 0.11) }
    var paperInk: Color      { isLight ? Color(hex: 0x2A1E17) : Color(hex: 0xF8EEDB) }
    var paperInkSoft: Color  { isLight ? Color(hex: 0x655244) : Color(hex: 0xCABCB1) }
    var paperWell: Color     { isLight ? Color(hex: 0xEFE4D0) : Color(hex: 0x211A1E) }

    var pennantBg: Color     { isLight ? Color(hex: 0xFBF3E2) : Color(hex: 0x3E3136) }
    var pennantInk: Color    { isLight ? Color(hex: 0x3C2B21) : Color(hex: 0xF6ECDA) }
    var pennantSub: Color    { isLight ? Color(hex: 0x6D5645) : Color(hex: 0xCFC0B3) }
    var pennantDot: Color    { isLight ? Color(hex: 0xB84423) : Color(hex: 0xDF9642) }
    var pennantDotInk: Color { isLight ? Color(hex: 0xFDF6E8) : Color(hex: 0x231814) }

    // Theme-matched matte ceramic discs (warm espresso in Dusk, parchment in Morning)
    var discBg: Color        { isLight ? Color(hex: 0xFBF3E2) : Color(hex: 0x3E3239) }
    var discInk: Color       { isLight ? Color(hex: 0x473225) : Color(hex: 0xF4E8D6) }
    var discEdge: Color      { isLight ? Color(hex: 0xC7B59A) : Color(hex: 0x1D161A) }
    var discBorder: Color    { isLight ? Color(hex: 0x6E4E34, a: 0.20) : Color(hex: 0xFBF0DC, a: 0.22) }

    var stampBg: Color       { isLight ? Color(hex: 0xB84423) : Color(hex: 0xDF9642) }
    var stampInk: Color      { isLight ? Color(hex: 0xFDF6E8) : Color(hex: 0x231814) }
    var stampEdge: Color     { isLight ? Color(hex: 0x7C2A13) : Color(hex: 0x9E5E24) }
    var stampShadow: Color   { isLight ? Color(hex: 0x442616, a: 0.18) : Color(hex: 0x120B10, a: 0.30) }

    var ticketBg: Color      { isLight ? Color(hex: 0xEFE3CF) : Color(hex: 0x3C3036) }
    var ticketInk: Color     { isLight ? Color(hex: 0x2A1E17) : Color(hex: 0xF8EEDB) }
    var ticketEdge: Color    { isLight ? Color(hex: 0xC6B396) : Color(hex: 0x1D161A) }
    var ticketBorder: Color  { isLight ? Color(hex: 0x6E4E34, a: 0.20) : Color(hex: 0xFBF0DC, a: 0.17) }

    var tabBg: Color         { isLight ? Color(hex: 0xF3E8D5) : Color(hex: 0x3C3037) }
    var tabInk: Color        { isLight ? Color(hex: 0x524034) : Color(hex: 0xE7DBCC) }
    var tabBorder: Color     { isLight ? Color(hex: 0x6E4E34, a: 0.22) : Color(hex: 0xFBF0DC, a: 0.18) }
    // WCAG AA darkened Cypress Sage (>= 5.4:1 with cream ink)
    var sageBg: Color        { isLight ? Color(hex: 0x436247) : Color(hex: 0x48664A) }
    var sageRing: Color      { isLight ? Color(hex: 0x436247) : Color(hex: 0x8CC28E) }
    var sageEdge: Color      { isLight ? Color(hex: 0x2E4530) : Color(hex: 0x263A29) }
    var tabActiveBg: Color   { sageBg }
    var tabActiveInk: Color  { Color(hex: 0xFCF7EC) }

    var aegeanBg: Color      { isLight ? Color(hex: 0x1D6477) : Color(hex: 0x1E6C80) }
    var aegeanRing: Color    { isLight ? Color(hex: 0x1D6477) : Color(hex: 0x6EC6DA) }
    var vermilionBg: Color   { isLight ? Color(hex: 0xB0321C) : Color(hex: 0xB83822) }
    var crimsonBg: Color     { isLight ? Color(hex: 0x921B1E) : Color(hex: 0x9B1F22) }
    // WCAG AA text accents on paperWell / paperMuted / Dusk paper (>= 5.4:1 contrast)
    var accentText: Color      { isLight ? Color(hex: 0x9C3418) : Color(hex: 0xDF9642) }
    var destructiveText: Color { isLight ? Color(hex: 0xB0321C) : Color(hex: 0xF0856E) }

    var wmFace: Color        { isLight ? Color(hex: 0x2A1E17) : Color(hex: 0xFDF6E7) }
    var wmPlate: Color       { isLight ? Color(hex: 0xE9C9A2) : Color(hex: 0xD88438) }
    var cueInk: Color        { isLight ? Color(hex: 0x3A291F) : Color(hex: 0xF8EEDB) }
    var scoreInk: Color      { isLight ? Color(hex: 0x2A1E17) : Color(hex: 0xFDF6E7) }
    var scoreDrop: Color     { isLight ? Color(hex: 0xFBF3E2, a: 0.72) : Color(hex: 0x180F16, a: 0.42) }
    var veil: Color          { isLight ? Color(hex: 0x36261A, a: 0.24) : Color(hex: 0x181014, a: 0.36) }
}

// MARK: - Direction 2 Custom Shapes & Lineless Cut-Paper Button Styles

private struct BookmarkPennantShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: 0))
        p.addLine(to: CGPoint(x: rect.maxX, y: 0))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY * 0.86))
        p.addLine(to: CGPoint(x: 0, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

private struct NotchedTicketShape: Shape {
    var notchRadius: CGFloat = 5.5
    var cornerRadius: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = cornerRadius
        let nr = notchRadius
        let midY = rect.midY

        p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + r), control: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: midY - nr))
        p.addArc(center: CGPoint(x: rect.maxX, y: midY), radius: nr, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        p.addQuadCurve(to: CGPoint(x: rect.maxX - r, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - r), control: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: midY + nr))
        p.addArc(center: CGPoint(x: rect.minX, y: midY), radius: nr, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addQuadCurve(to: CGPoint(x: rect.minX + r, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY))
        p.closeSubpath()
        return p
    }
}

private struct DiamondPipShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let cx = rect.midX, cy = rect.midY
        let rx = rect.width * 0.46
        let ry = rect.height * 0.46
        p.move(to: CGPoint(x: cx, y: cy - ry))
        p.addLine(to: CGPoint(x: cx + rx, y: cy))
        p.addLine(to: CGPoint(x: cx, y: cy + ry))
        p.addLine(to: CGPoint(x: cx - rx, y: cy))
        p.closeSubpath()
        return p
    }
}

private struct ScallopedStampShape: Shape {
    var scallopRadius: CGFloat = 3.2

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addRect(rect)
        let r = scallopRadius
        let xCount = max(4, Int(round(rect.width / 10)))
        let xStep = rect.width / CGFloat(xCount)
        for i in 0..<xCount {
            let cx = rect.minX + (CGFloat(i) + 0.5) * xStep
            p.addEllipse(in: CGRect(x: cx - r, y: rect.minY - r, width: r * 2, height: r * 2))
            p.addEllipse(in: CGRect(x: cx - r, y: rect.maxY - r, width: r * 2, height: r * 2))
        }
        let yCount = max(2, Int(round(rect.height / 10)))
        let yStep = rect.height / CGFloat(yCount)
        for j in 0..<yCount {
            let cy = rect.minY + (CGFloat(j) + 0.5) * yStep
            p.addEllipse(in: CGRect(x: rect.minX - r, y: cy - r, width: r * 2, height: r * 2))
            p.addEllipse(in: CGRect(x: rect.maxX - r, y: cy - r, width: r * 2, height: r * 2))
        }
        return p
    }
}

private struct TerraceWoodcutWordmark: View {
    let theme: PaperTheme
    var body: some View {
        ZStack {
            Text("TERRACE")
                .font(TerraceFont.displayBold(48))
                .tracking(1.6)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundStyle(theme.wmPlate)
                .offset(x: 2.5, y: 2.5)
            Text("TERRACE")
                .font(TerraceFont.displayBold(48))
                .tracking(1.6)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundStyle(theme.wmFace)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("TERRACE")
        .accessibilityAddTraits(.isHeader)
    }
}

private struct PaperStampButtonStyle: ButtonStyle {
    let theme: PaperTheme
    var fullWidth: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let edge: CGFloat = pressed ? 0 : 3
        let yOff: CGFloat = (pressed && !reduceMotion) ? 3 : 0
        let scale: CGFloat = (pressed && !reduceMotion) ? 0.985 : 1.0
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let anim: Animation? = reduceMotion
            ? nil
            : (pressed ? .easeIn(duration: 0.045) : .spring(response: 0.24, dampingFraction: 0.68))

        configuration.label
            .font(TerraceFont.uiBold(16))
            .lineLimit(1)
            .minimumScaleFactor(0.84)
            .foregroundStyle(theme.stampInk)
            .padding(.horizontal, 26)
            .frame(minWidth: fullWidth ? nil : 180, maxWidth: fullWidth ? .infinity : nil, minHeight: 48)
            .background(
                ZStack {
                    shape.fill(theme.stampEdge).offset(y: edge)
                    shape.fill(theme.stampBg)
                }
            )
            .shadow(color: theme.stampShadow, radius: pressed ? 2 : 9, x: 0, y: pressed ? 1 : 5)
            .scaleEffect(scale)
            .offset(y: yOff)
            .padding(.bottom, 3)
            .animation(anim, value: pressed)
    }
}

private struct PaperTicketButtonStyle: ButtonStyle {
    let theme: PaperTheme
    var featured: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let edge: CGFloat = pressed ? 0 : 2
        let yOff: CGFloat = (pressed && !reduceMotion) ? 2 : 0
        let scale: CGFloat = (pressed && !reduceMotion) ? 0.985 : 1.0
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        let anim: Animation? = reduceMotion
            ? nil
            : (pressed ? .easeIn(duration: 0.045) : .spring(response: 0.24, dampingFraction: 0.70))

        configuration.label
            .font(featured ? TerraceFont.uiBold(12.5) : TerraceFont.uiSemi(12.5))
            .lineLimit(1)
            .minimumScaleFactor(0.84)
            .foregroundStyle(featured ? Color(hex: 0xFCF7EC) : theme.ticketInk)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 6)
            .background(
                ZStack {
                    shape.fill(featured ? theme.sageEdge : theme.ticketEdge).offset(y: edge)
                    shape.fill(featured ? theme.sageBg : theme.ticketBg)
                    shape.strokeBorder(featured ? Color(hex: 0xFCF7EC, a: 0.16) : theme.ticketBorder, lineWidth: 1)
                }
            )
            .scaleEffect(scale)
            .offset(y: yOff)
            .padding(.bottom, 2)
            .animation(anim, value: pressed)
    }
}

private struct CeramicDiscButtonStyle: ButtonStyle {
    let theme: PaperTheme
    var isDimmed: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let edge: CGFloat = (pressed || isDimmed) ? 0.5 : 2
        let yOff: CGFloat = (pressed && !reduceMotion) ? 2 : 0
        let scale: CGFloat = (pressed && !reduceMotion) ? 0.96 : 1.0
        let anim: Animation? = reduceMotion
            ? nil
            : (pressed ? .easeIn(duration: 0.045) : .spring(response: 0.24, dampingFraction: 0.68))

        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(theme.discInk)
            .frame(width: 44, height: 44)
            .background(
                ZStack {
                    Circle().fill(theme.discEdge).offset(y: edge)
                    Circle().fill(theme.discBg)
                    Circle().strokeBorder(theme.discBorder, lineWidth: 1)
                }
            )
            .opacity(isDimmed ? 0.68 : 1.0)
            .shadow(color: Color(hex: 0x180E12, a: 0.20), radius: pressed ? 2 : 6, x: 0, y: pressed ? 1 : 3)
            .scaleEffect(scale)
            .offset(y: yOff)
            .padding(.bottom, 2)
            .animation(anim, value: pressed)
    }
}

private struct ArchTabButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let anim: Animation? = reduceMotion
            ? nil
            : (pressed ? .easeIn(duration: 0.045) : .spring(response: 0.24, dampingFraction: 0.72))

        configuration.label
            .scaleEffect((pressed && !reduceMotion) ? 0.97 : 1.0, anchor: .bottom)
            .offset(y: (pressed && !reduceMotion) ? 2.5 : 0)
            .animation(anim, value: pressed)
    }
}

// MARK: - Game Coordinator

@MainActor
final class GameCoordinator: ObservableObject {
    @Published var mode: GameMode = PersistenceManager.shared.selectedMode
    @Published var phase: GamePhase = .menu
    @Published var score: Int = 0
    @Published var baseScore: Int = 0
    @Published var displayedGoScore: Int = 0
    @Published var liveRushMedalName: String = "Terracotta"
    @Published var revealedBonusCount: Int = 0
    @Published var stories: Int = 0
    @Published var perfects: Int = 0
    @Published var balconies: Int = 0
    @Published var hotDrops: Int = 0
    @Published var hotChain: Int = 0
    @Published var maxStreak: Int = 0
    @Published var timeLeft: Double = 0
    @Published var frenzyLeft: Double = 0
    @Published var frenzyMax: Double = 5.0
    @Published var freezeLeft: Double = 0
    @Published var solarFever: Bool = false
    @Published var buzzerActive: Bool = false
    @Published var buzzerLeft: Double = 0
    @Published var fiestaCount: Int = 0
    @Published var freezeCount: Int = 0
    @Published var rushBonuses: [RushBonusItem] = []
    @Published var runStartBest: Int = 0
    @Published var whiffFlash: Bool = false
    @Published var scorePulse: Bool = false
    @Published var bestPulse: Bool = false
    @Published var whisper: String? = nil
    @Published var isNewBest: Bool = false
    @Published var isMuted: Bool = PersistenceManager.shared.isMuted
    @Published var themePref: String = PersistenceManager.shared.themePreference
    @Published var showGuide: Bool = false
    @Published var folioTab: Int = 0
    @Published var monumentZen: Bool = PersistenceManager.shared.monumentZenEnabled
    @Published var monumentPure: Bool = PersistenceManager.shared.monumentPureEnabled
    @Published var ambienceEnabled: Bool = PersistenceManager.shared.ambienceEnabled
    @Published var hapticsEnabled: Bool = PersistenceManager.shared.hapticsEnabled
    @Published var shapesEnabled: Bool = PersistenceManager.shared.shapesEnabled
    @Published var iCloudSyncEnabled: Bool = PersistenceManager.shared.iCloudSyncEnabled
    @Published var playerNickname: String = PersistenceManager.shared.playerNickname
    @Published var activeStyleId: String = PersistenceManager.shared.activeStyleId
    @Published var previewStyleId: String? = nil
    @Published var unlockedStyleIds: [String] = PersistenceManager.shared.unlockedStyleIds
    @Published var unseenStyleUnlock: Bool = PersistenceManager.shared.unseenStyleUnlock
    @Published var totalLaurels: Int = PersistenceManager.shared.totalLaurels
    @Published var runLaurelRank: Int = 0
    @Published var earnedNewLaurel: Bool = false
    @Published var runUnlockedStyles: [String] = []
    @Published var gameOverUnlocked: Bool = true
    @Published var copiedToast: Bool = false
    @Published var postcardImage: UIImage? = nil
    @Published var marksPreview: String = ""
    @Published var recentMarks: [RunMark] = []
    @Published var shouldRequestReview: Bool = false
    @Published var savedRun: SavedRunSnapshot? = nil
    @Published var siestaGraceArmed: Bool = PersistenceManager.shared.isSiestaGraceArmedToday
    @Published var beatTarget: Int = 0
    @Published var beatMode: GameMode? = nil
    @Published var beatStories: Int = 0
    @Published var beatBy: String = ""
    @Published var beatDate: String = ""
    @Published var tallyComplete: Bool = true
    @Published var overtimeLatched: Bool = false
    @Published var isFinishingRun: Bool = false
    @Published var showLevels: Bool = false
    @Published var activeBlueprintIndex: Int = 0
    @Published var sprintElapsed: Double = 0
    @Published var sprintSplits: [SprintSplit] = []
    @Published var sprintSplitFlashText: String? = nil
    @Published var sprintSplitFlashAhead: Bool = true
    @Published var focusCharge: Double = 1.0
    @Published var focusBracing: Bool = false
    @Published var tension: Double = 0
    @Published var levelWon: Bool = false
    @Published var levelStars: Int = 0
    @Published var levelFailReason: String? = nil
    @Published var sprintCompleted: Bool = false
    @Published var blueprintProgressVersion: Int = 0

    private var marks: [RunMark] = []
    private var lastSyncedScore: Int = 0
    private var bestPulseFired: Bool = false
    private var tallyWorkItems: [Task<Void, Never>] = []
    private var reviewPromptWork: Task<Void, Never>?
    private var whiffFlashWork: Task<Void, Never>?
    private var copiedToastWork: Task<Void, Never>?
    private var scorePulseWork: Task<Void, Never>?
    private var bestPulseWork: Task<Void, Never>?
    private var gameOverUnlockWork: Task<Void, Never>?
    private var cancellables: Set<AnyCancellable> = []
    private var postcardGenSeq: Int = 0
    private var lastMenuDateKey: String = DailyRNG.dateKey()
    private var lastGraceStreakEligible: Bool = true
    private var lastAnnouncedWhisper: String? = nil
    private var lastAnnounceTime: TimeInterval = 0
    private var overtimeAnnounced: Bool = false
    private var buzzerAnnounced: Bool = false

    let scene: TerraceScene = {
        let s = TerraceScene(size: CGSize(width: 393, height: 852))
        s.scaleMode = .resizeFill
        return s
    }()

    init() {
        if mode == .monument || mode == .zen || mode == .pure {
            let hasZenKey = UserDefaults.standard.object(forKey: "terrace_monument_zen") != nil
            let hasPureKey = UserDefaults.standard.object(forKey: "terrace_monument_pure") != nil
            if !hasZenKey && mode == .zen {
                monumentZen = true
                PersistenceManager.shared.monumentZenEnabled = true
            }
            if !hasPureKey && mode == .pure {
                monumentPure = true
                PersistenceManager.shared.monumentPureEnabled = true
            }
            if monumentZen && monumentPure {
                monumentPure = false
                PersistenceManager.shared.monumentPureEnabled = false
            }
            let reconciled: GameMode = monumentZen ? .zen : (monumentPure ? .pure : .monument)
            if mode != reconciled {
                mode = reconciled
                PersistenceManager.shared.selectedMode = reconciled
            }
        }
        PersistenceManager.shared.purgeExpiredDailySavedRun()
        scene.coordinator = self
        savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: mode)
        scene.setShapesEnabled(shapesEnabled)
        NotificationCenter.default.publisher(for: PersistenceManager.cloudDidSyncNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.unlockedStyleIds = PersistenceManager.shared.unlockedStyleIds
                    self.activeStyleId = PersistenceManager.shared.activeStyleId
                    self.totalLaurels = PersistenceManager.shared.totalLaurels
                    if let prevId = self.previewStyleId, self.unlockedStyleIds.contains(prevId) {
                        self.previewStyleId = nil
                        IsometricMath.previewStyleId = nil
                    }
                    let dkForGrace = self.phase == .menu ? self.scene.activeDailyDateKey : self.scene.currentDailyDateKey
                    self.siestaGraceArmed = PersistenceManager.shared.isSiestaGraceArmed(for: dkForGrace)
                    self.scene.refreshActiveStyle()
                    self.scene.refreshCloudSkyline()
                    if self.phase == .menu {
                        self.savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: self.scene.activeDailyDateKey, preferredMode: self.mode)
                    } else if self.phase == .gameover {
                        self.refreshPostcardIfGameOver()
                    }
                    self.blueprintProgressVersion &+= 1
                    self.objectWillChange.send()
                }
            }
            .store(in: &cancellables)
        NotificationCenter.default.publisher(for: CourtyardAudioEngine.routeUnavailableNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.whiffFlashWork?.cancel()
                    self.whiffFlashWork = nil
                    self.whiffFlash = false
                    self.scene.pauseGame()
                }
            }
            .store(in: &cancellables)
    }

    private func announceForAccessibility(_ text: String, force: Bool = false) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        let now = CACurrentMediaTime()
        if !force && text == lastAnnouncedWhisper && (now - lastAnnounceTime) < 1.2 {
            return
        }
        lastAnnouncedWhisper = text
        lastAnnounceTime = now
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    var activeRunConfig: RunConfig {
        RunConfig.resolve(mode: mode, blueprintIndex: activeBlueprintIndex)
    }

    var activeBlueprint: BlueprintLevel? {
        activeRunConfig.blueprint
    }

    var blueprintStats: (cleared: Int, stars: Int, maxStars: Int) {
        _ = blueprintProgressVersion
        let s = PersistenceManager.shared.blueprintStatsSummary()
        return (s.cleared, s.stars, s.total * 3)
    }

    var bestSprintTime: Double {
        _ = blueprintProgressVersion
        return PersistenceManager.shared.bestTimeAttack
    }

    var preferredColorScheme: ColorScheme? {
        if phase != .menu, let mood = activeBlueprint?.skyMood, mood == "dark" {
            return .dark
        }
        switch themePref {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }

    var displayedBest: Int {
        let dk = mode == .daily ? (phase == .menu ? scene.activeDailyDateKey : scene.currentDailyDateKey) : nil
        return max(PersistenceManager.shared.bestScore(for: mode, dateKey: dk), (phase == .playing || phase == .paused) ? score : 0)
    }

    var isRivalActive: Bool {
        mode != .zen && beatTarget > 0 && beatMode == mode
    }

    var isDailyArchiveActive: Bool {
        mode == .daily && !beatDate.isEmpty && beatDate != DailyRNG.dateKey() && !isRivalActive
    }

    var isRivalBeaten: Bool {
        isRivalActive && score > beatTarget
    }

    private func cancelTally() {
        for item in tallyWorkItems { item.cancel() }
        tallyWorkItems.removeAll()
        reviewPromptWork?.cancel()
        reviewPromptWork = nil
        shouldRequestReview = false
        copiedToastWork?.cancel()
        copiedToastWork = nil
        copiedToast = false
    }

    private func reconcileMonumentVariant() {
        guard mode == .monument || mode == .zen || mode == .pure else { return }
        let expected: GameMode = monumentZen ? .zen : (monumentPure ? .pure : .monument)
        if mode != expected {
            mode = expected
            scene.selectMode(expected)
        }
    }

    func clearChallenge() {
        beatTarget = 0
        beatMode = nil
        beatStories = 0
        beatBy = ""
        beatDate = ""
        scene.clearChallenge()
        savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: mode)
        if !isMuted { CourtyardAudioEngine.shared.playUiTick() }
        HapticsManager.shared.playUiTick()
    }

    func handleIncomingURL(_ url: URL) {
        guard let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let items = comps.queryItems else { return }
        let map = Dictionary(
            items.compactMap { item -> (String, String)? in
                guard let raw = item.value else { return nil }
                let val = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !val.isEmpty else { return nil }
                return (item.name.lowercased(), val)
            },
            uniquingKeysWith: { _, last in last }
        )
        let rawMode = map["mode"] ?? map["m"]
        let parsedMode = rawMode.flatMap { GameMode(rawValue: $0.lowercased()) }
        let modeExplicitlyInvalid = rawMode != nil && parsedMode == nil
        let rawBeat = Int(map["beat"] ?? map["s"] ?? "") ?? 0
        var targetMode = parsedMode ?? mode
        if parsedMode == nil && rawBeat > 0 && targetMode == .zen {
            targetMode = .monument
        }
        let beatVal = (!modeExplicitlyInvalid && targetMode != .zen && rawBeat > 0 && rawBeat <= 99_999) ? rawBeat : 0
        let hVal = min(999, max(0, Int(map["h"] ?? "") ?? 0))
        let rawBy = map["by"] ?? ""
        let cleanBy = String(rawBy.precomposedStringWithCanonicalMapping.filter { ch in
            ch.unicodeScalars.count == 1 && (ch.isLetter || ch.isNumber || ch == " " || ch == "_" || ch == "-" || ch == ".")
        }.prefix(14)).trimmingCharacters(in: .whitespaces)
        let rawDate = map["d"] ?? ""
        let validDate = (!modeExplicitlyInvalid && targetMode == .daily && DailyRNG.isValidDateKey(rawDate)) ? rawDate : ""
        guard parsedMode != nil || beatVal > 0 || !validDate.isEmpty else { return }
        if previewStyleId != nil {
            previewStyleId = nil
            IsometricMath.previewStyleId = nil
        }
        showGuide = false
        whiffFlashWork?.cancel()
        whiffFlashWork = nil
        whiffFlash = false
        if phase != .menu {
            if phase == .playing {
                scene.finalizePendingGameOverSilently()
                scene.saveActiveRunSnapshotIfEligible()
            }
            cancelTally()
            postcardGenSeq += 1
            postcardImage = nil
            scene.showMenu(mode: targetMode)
        }
        if beatVal > 0 {
            beatTarget = beatVal
            beatMode = targetMode
            beatStories = hVal
            beatBy = cleanBy
            beatDate = validDate
            scene.setChallenge(mode: targetMode, beat: beatVal, stories: hVal, by: cleanBy, dateKey: validDate)
        } else if !validDate.isEmpty {
            beatTarget = 0
            beatMode = nil
            beatStories = 0
            beatBy = ""
            beatDate = validDate
            scene.setChallenge(mode: .daily, beat: 0, stories: 0, by: "", dateKey: validDate)
        } else {
            beatTarget = 0
            beatMode = nil
            beatStories = 0
            beatBy = ""
            beatDate = ""
            scene.clearChallenge()
        }
        selectMode(targetMode, silent: true)
        siestaGraceArmed = PersistenceManager.shared.isSiestaGraceArmed(for: scene.activeDailyDateKey)
        savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: targetMode)
    }

    private func renderPostcardAsync() {
        postcardGenSeq += 1
        let seq = postcardGenSeq
        let snap = scene.capturePostcardSnapshot()
        // Render on main actor after drop animation settles (UIImage(named:) & NSString.draw are main-thread-only!)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(50))
            guard let self, self.phase == .gameover, self.postcardGenSeq == seq else { return }
            self.postcardImage = TerraceScene.renderPostcardImage(from: snap)
        }
    }

    func refreshPostcardIfGameOver() {
        if phase == .gameover {
            renderPostcardAsync()
        }
    }

    func toggleTheme(currentLight: Bool) {
        let next = currentLight ? "dark" : "light"
        themePref = next
        PersistenceManager.shared.themePreference = next
        scene.setLightTheme(next == "light")
        if phase == .gameover {
            renderPostcardAsync()
        }
        CourtyardAudioEngine.shared.playUiTick()
        HapticsManager.shared.playUiTick()
    }

    func openGuide(tab: Int = 0) {
        if phase == .gameover && !tallyComplete {
            cancelTally()
            displayedGoScore = score
            liveRushMedalName = RushMedal.evaluate(score: score).current.name
            revealedBonusCount = rushBonuses.count
            tallyComplete = true
        }
        folioTab = tab
        showGuide = true
        if unseenStyleUnlock {
            unseenStyleUnlock = false
            PersistenceManager.shared.unseenStyleUnlock = false
        }
        if !isMuted { CourtyardAudioEngine.shared.playUiTick() }
        HapticsManager.shared.playUiTick()
    }

    func setFolioTab(_ tab: Int) {
        folioTab = tab
        if tab != 0 && previewStyleId != nil {
            previewStyleId = nil
            IsometricMath.previewStyleId = nil
            scene.refreshActiveStyle()
        }
        CourtyardAudioEngine.shared.playUiTick()
        HapticsManager.shared.playUiTick()
    }

    func closeGuide() {
        showGuide = false
        if previewStyleId != nil {
            previewStyleId = nil
            IsometricMath.previewStyleId = nil
            scene.refreshActiveStyle()
        }
        if phase == .menu || phase == .gameover {
            GameCenterManager.shared.presentPendingAuthIfNeeded()
        }
        CourtyardAudioEngine.shared.playUiTick()
        HapticsManager.shared.playUiTick()
    }

    func selectPillarMode(_ pillar: GameMode) {
        let resolved: GameMode
        if pillar == .monument {
            if monumentZen { resolved = .zen }
            else if monumentPure { resolved = .pure }
            else { resolved = .monument }
        } else {
            resolved = pillar
        }
        selectMode(resolved)
    }

    func toggleMonumentZen() {
        monumentZen.toggle()
        if monumentZen { monumentPure = false }
        PersistenceManager.shared.monumentZenEnabled = monumentZen
        PersistenceManager.shared.monumentPureEnabled = monumentPure
        CourtyardAudioEngine.shared.playUiTick()
        HapticsManager.shared.playUiTick()
        if phase == .menu && (mode == .monument || mode == .zen || mode == .pure) {
            let next: GameMode = monumentZen ? .zen : (monumentPure ? .pure : .monument)
            mode = next
            scene.selectMode(next)
            savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: next)
        }
    }

    func toggleMonumentPure() {
        monumentPure.toggle()
        if monumentPure { monumentZen = false }
        PersistenceManager.shared.monumentPureEnabled = monumentPure
        PersistenceManager.shared.monumentZenEnabled = monumentZen
        CourtyardAudioEngine.shared.playUiTick()
        HapticsManager.shared.playUiTick()
        if phase == .menu && (mode == .monument || mode == .zen || mode == .pure) {
            let next: GameMode = monumentPure ? .pure : (monumentZen ? .zen : .monument)
            mode = next
            scene.selectMode(next)
            savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: next)
        }
    }

    func toggleAmbience() {
        ambienceEnabled.toggle()
        PersistenceManager.shared.ambienceEnabled = ambienceEnabled
        if !ambienceEnabled {
            CourtyardAudioEngine.shared.setAmbientActive(false)
        } else if (phase == .playing && mode.rushSeconds <= 0) || (phase == .gameover && mode == .zen) {
            CourtyardAudioEngine.shared.setAmbientActive(true, stories: stories, zenBoost: mode == .zen)
        }
        CourtyardAudioEngine.shared.playUiTick()
        HapticsManager.shared.playUiTick()
    }

    func toggleHaptics() {
        hapticsEnabled.toggle()
        PersistenceManager.shared.hapticsEnabled = hapticsEnabled
        CourtyardAudioEngine.shared.playUiTick()
        if hapticsEnabled {
            HapticsManager.shared.prepare()
            HapticsManager.shared.playUiTick()
        }
    }

    func toggleShapes() {
        shapesEnabled.toggle()
        PersistenceManager.shared.shapesEnabled = shapesEnabled
        scene.setShapesEnabled(shapesEnabled)
        CourtyardAudioEngine.shared.playUiTick()
        HapticsManager.shared.playUiTick()
    }

    func toggleICloudSync() {
        iCloudSyncEnabled.toggle()
        PersistenceManager.shared.iCloudSyncEnabled = iCloudSyncEnabled
        unlockedStyleIds = PersistenceManager.shared.unlockedStyleIds
        activeStyleId = PersistenceManager.shared.activeStyleId
        totalLaurels = PersistenceManager.shared.totalLaurels
        if let prevId = previewStyleId, unlockedStyleIds.contains(prevId) {
            previewStyleId = nil
            IsometricMath.previewStyleId = nil
        }
        let dkForGrace = phase == .menu ? scene.activeDailyDateKey : scene.currentDailyDateKey
        siestaGraceArmed = PersistenceManager.shared.isSiestaGraceArmed(for: dkForGrace)
        scene.refreshActiveStyle()
        scene.refreshCloudSkyline()
        refreshPostcardIfGameOver()
        CourtyardAudioEngine.shared.playUiTick()
        HapticsManager.shared.playUiTick()
    }

    func resetAllLocalData() {
        PersistenceManager.shared.resetAllLocalData()
        GameCenterManager.shared.clearPendingSubmissions()
        isMuted = false
        CourtyardAudioEngine.shared.isMuted = false
        unlockedStyleIds = PersistenceManager.shared.unlockedStyleIds
        activeStyleId = PersistenceManager.shared.activeStyleId
        unseenStyleUnlock = PersistenceManager.shared.unseenStyleUnlock
        totalLaurels = PersistenceManager.shared.totalLaurels
        playerNickname = PersistenceManager.shared.playerNickname
        monumentZen = PersistenceManager.shared.monumentZenEnabled
        monumentPure = PersistenceManager.shared.monumentPureEnabled
        ambienceEnabled = PersistenceManager.shared.ambienceEnabled
        hapticsEnabled = PersistenceManager.shared.hapticsEnabled
        shapesEnabled = PersistenceManager.shared.shapesEnabled
        iCloudSyncEnabled = PersistenceManager.shared.iCloudSyncEnabled
        themePref = PersistenceManager.shared.themePreference
        siestaGraceArmed = false
        savedRun = nil
        previewStyleId = nil
        IsometricMath.previewStyleId = nil
        runUnlockedStyles = []
        runLaurelRank = 0
        earnedNewLaurel = false
        showGuide = false
        showLevels = false
        blueprintProgressVersion &+= 1
        scene.setShapesEnabled(shapesEnabled)
        scene.refreshActiveStyle()
        scene.refreshCloudSkyline()
        mode = PersistenceManager.shared.selectedMode
        if phase != .menu {
            showMenu()
        } else {
            scene.showMenu(mode: mode)
        }
        CourtyardAudioEngine.shared.playUiConfirm()
        HapticsManager.shared.playUiConfirm()
    }

    func updatePlayerNickname(_ value: String) {
        let filtered = String(value.precomposedStringWithCanonicalMapping.filter { ch in
            ch.unicodeScalars.count == 1 && (ch.isLetter || ch.isNumber || ch == " " || ch == "_" || ch == "-" || ch == ".")
        }.prefix(14))
        playerNickname = filtered
        PersistenceManager.shared.playerNickname = filtered
    }

    func previewLockedStyle(_ id: String) {
        if previewStyleId == id {
            previewStyleId = nil
        } else {
            previewStyleId = id
        }
        IsometricMath.previewStyleId = previewStyleId
        scene.refreshActiveStyle()
        CourtyardAudioEngine.shared.playUiTick()
        HapticsManager.shared.playUiTick()
    }

    func equipStyle(_ id: String, fromBanner: Bool = false) {
        guard unlockedStyleIds.contains(id) else { return }
        previewStyleId = nil
        IsometricMath.previewStyleId = nil
        activeStyleId = id
        PersistenceManager.shared.activeStyleId = id
        let keepUnseen = fromBanner && runUnlockedStyles.count > 1
        unseenStyleUnlock = keepUnseen
        PersistenceManager.shared.unseenStyleUnlock = keepUnseen
        scene.refreshActiveStyle()
        if phase == .gameover {
            renderPostcardAsync()
        }
        if !isMuted { CourtyardAudioEngine.shared.playUiConfirm() }
        HapticsManager.shared.playUiConfirm()
    }

    func selectMode(_ m: GameMode, silent: Bool = false) {
        if !silent && m != mode {
            let pillar = (m == .zen || m == .pure) ? .monument : m
            let idx = GameMode.pillarCases.firstIndex(of: pillar) ?? 0
            if !isMuted { CourtyardAudioEngine.shared.playUiTab(index: idx) }
            HapticsManager.shared.playUiTab()
        }
        if m == .zen {
            monumentZen = true
            monumentPure = false
            PersistenceManager.shared.monumentZenEnabled = true
            PersistenceManager.shared.monumentPureEnabled = false
        } else if m == .pure {
            monumentPure = true
            monumentZen = false
            PersistenceManager.shared.monumentPureEnabled = true
            PersistenceManager.shared.monumentZenEnabled = false
        } else if m == .monument {
            monumentZen = false
            monumentPure = false
            PersistenceManager.shared.monumentZenEnabled = false
            PersistenceManager.shared.monumentPureEnabled = false
        }
        mode = m
        scene.selectMode(m)
        if phase == .menu {
            savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: m)
        }
    }

    func playModeImmediately(_ m: GameMode) {
        if m == .daily && !beatDate.isEmpty {
            beatDate = ""
            if beatMode == .daily {
                beatTarget = 0
                beatMode = nil
                beatStories = 0
                beatBy = ""
            }
            scene.clearChallenge()
        }
        selectMode(m)
        startGame()
    }

    func openLevels() {
        showGuide = false
        showLevels = true
        if !isMuted { CourtyardAudioEngine.shared.playUiTick() }
        HapticsManager.shared.playUiTick()
    }

    func closeLevels() {
        showLevels = false
        if !isMuted { CourtyardAudioEngine.shared.playUiTick() }
        HapticsManager.shared.playUiTick()
    }

    func startBlueprint(index: Int) {
        let clamped = max(0, min(BlueprintLevel.all.count - 1, index))
        activeBlueprintIndex = clamped
        mode = .level
        cancelTally()
        whiffFlashWork?.cancel()
        whiffFlashWork = nil
        whiffFlash = false
        showGuide = false
        showLevels = false
        previewStyleId = nil
        IsometricMath.previewStyleId = nil
        overtimeLatched = false
        overtimeAnnounced = false
        buzzerAnnounced = false
        lastSyncedScore = 0
        bestPulseFired = false
        postcardGenSeq += 1
        postcardImage = nil
        scene.startBlueprint(index: clamped)
    }

    func nextBlueprint() {
        guard activeBlueprintIndex + 1 < BlueprintLevel.all.count else {
            openLevels()
            return
        }
        startBlueprint(index: activeBlueprintIndex + 1)
    }

    func setFocusBracing(_ active: Bool) {
        scene.setFocusBracing(active)
    }

    func startGame() {
        if mode == .level {
            startBlueprint(index: activeBlueprintIndex)
            return
        }
        cancelTally()
        whiffFlashWork?.cancel()
        whiffFlashWork = nil
        whiffFlash = false
        reconcileMonumentVariant()
        showGuide = false
        showLevels = false
        previewStyleId = nil
        IsometricMath.previewStyleId = nil
        overtimeLatched = false
        overtimeAnnounced = false
        buzzerAnnounced = false
        lastSyncedScore = 0
        bestPulseFired = false
        postcardGenSeq += 1
        postcardImage = nil
        scene.startGame()
        savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: mode)
    }

    func continueSavedRun() {
        guard let snap = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: mode) else {
            savedRun = nil
            return
        }
        cancelTally()
        whiffFlashWork?.cancel()
        whiffFlashWork = nil
        whiffFlash = false
        showGuide = false
        showLevels = false
        overtimeAnnounced = false
        buzzerAnnounced = false
        lastSyncedScore = snap.score
        bestPulseFired = snap.passedBest
        savedRun = nil
        mode = snap.mode
        if snap.mode == .zen {
            monumentZen = true
            monumentPure = false
            PersistenceManager.shared.monumentZenEnabled = true
            PersistenceManager.shared.monumentPureEnabled = false
        } else if snap.mode == .pure {
            monumentPure = true
            monumentZen = false
            PersistenceManager.shared.monumentPureEnabled = true
            PersistenceManager.shared.monumentZenEnabled = false
        } else if snap.mode == .monument {
            monumentZen = false
            monumentPure = false
            PersistenceManager.shared.monumentZenEnabled = false
            PersistenceManager.shared.monumentPureEnabled = false
        }
        if !isMuted { CourtyardAudioEngine.shared.playUiConfirm() }
        HapticsManager.shared.playUiConfirm()
        scene.restoreSavedRun(snap)
    }

    func pauseGame() {
        whiffFlashWork?.cancel()
        whiffFlashWork = nil
        whiffFlash = false
        if !isFinishingRun {
            if !isMuted { CourtyardAudioEngine.shared.playUiTick() }
            HapticsManager.shared.playUiTick()
        }
        scene.pauseGame()
    }

    func resumeGame() {
        if !isMuted { CourtyardAudioEngine.shared.playUiStamp() }
        HapticsManager.shared.playUiStamp()
        scene.resumeGame()
    }

    func finishMonument() {
        HapticsManager.shared.playUiTick()
        scene.finishVoluntarily()
    }

    func showMenu() {
        cancelTally()
        whiffFlashWork?.cancel()
        whiffFlashWork = nil
        whiffFlash = false
        if mode == .level {
            mode = PersistenceManager.shared.selectedMode
        }
        reconcileMonumentVariant()
        showGuide = false
        showLevels = false
        overtimeLatched = false
        overtimeAnnounced = false
        buzzerAnnounced = false
        postcardGenSeq += 1
        postcardImage = nil
        lastMenuDateKey = DailyRNG.dateKey()
        savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: mode)
        if !isMuted { CourtyardAudioEngine.shared.playUiTick() }
        HapticsManager.shared.playUiTick()
        scene.showMenu(mode: mode)
        GameCenterManager.shared.presentPendingAuthIfNeeded()
    }

    func checkDailyRollover() {
        let purgedSavedRun = PersistenceManager.shared.purgeExpiredDailySavedRun()
        let todayKey = DailyRNG.dateKey()
        let dkForCard = phase == .menu ? scene.activeDailyDateKey : scene.currentDailyDateKey
        let streakEligibleNow = DailyRNG.isDailyStreakDate(dkForCard)
        let dateChanged = todayKey != lastMenuDateKey
        let graceExpiredOnCard = phase == .gameover && mode == .daily && lastGraceStreakEligible && !streakEligibleNow
        let savedRunExpiredOnMenu = phase == .menu && savedRun?.mode == .daily && !DailyRNG.isDailyStreakDate(savedRun?.dailyDateKey ?? "")
        guard dateChanged || graceExpiredOnCard || savedRunExpiredOnMenu || purgedSavedRun else { return }
        let prevGrace = siestaGraceArmed
        siestaGraceArmed = PersistenceManager.shared.isSiestaGraceArmed(for: dkForCard)
        lastGraceStreakEligible = streakEligibleNow
        if dateChanged {
            lastMenuDateKey = todayKey
            scene.refreshCloudSkyline()
        }
        if phase == .menu {
            if dateChanged {
                scene.showMenu(mode: mode)
            }
            savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: mode)
        } else if phase == .gameover && (dateChanged || graceExpiredOnCard || siestaGraceArmed != prevGrace) {
            renderPostcardAsync()
        }
        objectWillChange.send()
    }

    func handleAppForegrounded() {
        if CourtyardAudioEngine.hasInitialized {
            CourtyardAudioEngine.shared.resumeFromForeground()
        }
        GameCenterManager.shared.flushPendingSubmissions()
        if phase == .menu || phase == .gameover {
            GameCenterManager.shared.presentPendingAuthIfNeeded()
        }
        PersistenceManager.shared.purgeExpiredDailySavedRun()
        scene.refreshCloudSkyline()
        let todayKey = DailyRNG.dateKey()
        let dateChanged = todayKey != lastMenuDateKey
        let prevGrace = siestaGraceArmed
        let dkForGrace = phase == .menu ? scene.activeDailyDateKey : scene.currentDailyDateKey
        let streakEligibleNow = DailyRNG.isDailyStreakDate(dkForGrace)
        let graceExpiredOnCard = phase == .gameover && mode == .daily && lastGraceStreakEligible && !streakEligibleNow
        lastGraceStreakEligible = streakEligibleNow
        siestaGraceArmed = PersistenceManager.shared.isSiestaGraceArmed(for: dkForGrace)
        if phase == .menu {
            if dateChanged {
                lastMenuDateKey = todayKey
                scene.showMenu(mode: mode)
            }
            savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: mode)
        } else {
            if dateChanged {
                lastMenuDateKey = todayKey
            }
            if phase == .gameover && (dateChanged || graceExpiredOnCard || siestaGraceArmed != prevGrace) {
                renderPostcardAsync()
            }
        }
        objectWillChange.send()
    }

    func handleAppBackgrounded() {
        reviewPromptWork?.cancel()
        reviewPromptWork = nil
        shouldRequestReview = false
        whiffFlashWork?.cancel()
        whiffFlashWork = nil
        whiffFlash = false
        copiedToastWork?.cancel()
        copiedToastWork = nil
        copiedToast = false
        scene.saveActiveRunSnapshotIfEligible()
        scene.pauseGame(backgrounding: true)
        if !tallyWorkItems.isEmpty {
            for item in tallyWorkItems { item.cancel() }
            tallyWorkItems.removeAll()
        }
        if phase == .gameover && !tallyComplete {
            displayedGoScore = score
            revealedBonusCount = rushBonuses.count
            if mode.rushSeconds > 0 {
                liveRushMedalName = RushMedal.evaluate(score: score).current.name
            }
            tallyComplete = true
        }
        if CourtyardAudioEngine.hasInitialized {
            CourtyardAudioEngine.shared.pauseForBackground()
        }
    }

    func toggleMute() {
        isMuted.toggle()
        if isMuted && !CourtyardAudioEngine.hasInitialized {
            PersistenceManager.shared.isMuted = true
        } else {
            CourtyardAudioEngine.shared.isMuted = isMuted
        }
        HapticsManager.shared.playUiTick()
        if !isMuted {
            CourtyardAudioEngine.shared.playUiTick()
        }
    }

    func resultCardText() -> String {
        if mode == .timeattack {
            let medal = sprintCompleted ? TimeAttackMedal.evaluate(seconds: sprintElapsed).name : "Incomplete (\(stories)/20F)"
            let timeStr = sprintCompleted ? String(format: "%.2fs", sprintElapsed) : "\(stories)/20F"
            let splitsStr = sprintSplits.map { String(format: "%dF %.2fs", $0.story, $0.time) }.joined(separator: " · ")
            var lines = [
                "TERRACE · Sprint 20F — \(timeStr) (\(medal))",
                "\(perfects) perfects · \(hotDrops) hot drops"
            ]
            if !splitsStr.isEmpty { lines.append(splitsStr) }
            lines.append("https://tafokints.github.io/terrace/?mode=timeattack")
            return lines.joined(separator: "\n")
        }
        if mode == .level, let bp = activeBlueprint {
            let starLine = levelWon ? String(repeating: "★", count: levelStars) + String(repeating: "☆", count: max(0, 3 - levelStars)) : "\(stories)/\(bp.targetStories)F"
            let extra = bp.timeLimit > 0 ? String(format: " · %.2fs", sprintElapsed) : " · \(perfects) perfects"
            return [
                "TERRACE · \(bp.num). \(bp.name) — \(starLine)",
                "\(stories)/\(bp.targetStories) stories\(extra)",
                "https://tafokints.github.io/terrace/"
            ].joined(separator: "\n")
        }
        let dk = scene.currentDailyDateKey
        return ResultCardBuilder.build(
            mode: mode,
            score: score,
            stories: stories,
            perfects: perfects,
            balconies: balconies,
            hotDrops: hotDrops,
            maxStreak: maxStreak,
            dailyStreak: PersistenceManager.shared.dailyStreak,
            dailyAttempt: max(1, PersistenceManager.shared.dailyAttempts(for: dk)),
            dailyDateKey: dk,
            marks: marks,
            tower: scene.tower,
            laurelRank: runLaurelRank,
            beatTarget: isRivalActive ? beatTarget : 0,
            beatBy: beatBy,
            playerName: playerNickname
        )
    }

    func copyResultCard() {
        let text = resultCardText()
        UIPasteboard.general.string = text
        if !isMuted { CourtyardAudioEngine.shared.playUiConfirm() }
        HapticsManager.shared.playUiConfirm()
        announceForAccessibility("Result copied", force: true)
        copiedToastWork?.cancel()
        copiedToast = true
        copiedToastWork = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(1800))
            guard !Task.isCancelled, let self else { return }
            self.copiedToast = false
            self.copiedToastWork = nil
        }
    }

    func triggerWhiffFlash() {
        guard phase == .playing else { return }
        whiffFlashWork?.cancel()
        whiffFlash = true
        whiffFlashWork = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(460))
            guard !Task.isCancelled, let self else { return }
            self.whiffFlash = false
            self.whiffFlashWork = nil
        }
    }

    func syncTimer(
        _ remaining: Double,
        frenzyLeft: Double = 0,
        frenzyMax: Double = 5.0,
        freezeLeft: Double = 0,
        solarFever: Bool = false,
        buzzerActive: Bool = false,
        buzzerLeft: Double = 0,
        whisper: String? = nil
    ) {
        timeLeft = remaining
        if mode.rushSeconds > 0 && remaining <= mode.overtimeSeconds {
            overtimeLatched = true
        }
        self.frenzyLeft = frenzyLeft
        self.frenzyMax = max(5.0, frenzyMax)
        self.freezeLeft = freezeLeft
        self.solarFever = solarFever
        self.buzzerActive = buzzerActive
        self.buzzerLeft = buzzerLeft
        self.whisper = whisper
        if phase == .playing, let w = whisper, !w.isEmpty {
            if w.hasPrefix("Final 8s") {
                if !overtimeAnnounced {
                    overtimeAnnounced = true
                    announceForAccessibility(w, force: true)
                }
            } else if w.hasPrefix("Final Bell") {
                if !buzzerAnnounced {
                    buzzerAnnounced = true
                    announceForAccessibility(w, force: true)
                }
            } else if w.contains("Clock Halted") {
                announceForAccessibility(w)
            }
        }
    }

    func syncFromScene(
        phase: GamePhase,
        score: Int,
        stories: Int,
        perfects: Int,
        balconies: Int,
        hotDrops: Int = 0,
        hotChain: Int = 0,
        maxStreak: Int,
        timeLeft: Double = 0,
        frenzyLeft: Double = 0,
        frenzyMax: Double = 5.0,
        freezeLeft: Double = 0,
        solarFever: Bool = false,
        buzzerActive: Bool = false,
        runStartBest: Int = 0,
        whisper: String?,
        isNewBest: Bool,
        marks: [RunMark],
        rushBonuses: [RushBonusItem] = [],
        baseScore: Int? = nil,
        laurelRank: Int = 0,
        earnedNewLaurel: Bool = false,
        unlockedStyles: [String] = []
    ) {
        let prevPhase = self.phase
        let enteringGameOver = phase == .gameover && prevPhase != .gameover
        let enteringMenu = phase == .menu && prevPhase != .menu
        let scoredUp = phase == .playing && score > lastSyncedScore
        lastSyncedScore = score
        self.phase = phase
        if phase != .playing {
            whiffFlashWork?.cancel()
            whiffFlashWork = nil
            whiffFlash = false
        }
        self.score = score
        self.baseScore = baseScore ?? score
        self.stories = stories
        self.perfects = perfects
        self.balconies = balconies
        self.hotDrops = hotDrops
        self.hotChain = hotChain
        self.maxStreak = maxStreak
        self.timeLeft = timeLeft
        if phase == .menu || (phase == .playing && stories == 0 && score == 0 && timeLeft > mode.overtimeSeconds) {
            overtimeLatched = false
            overtimeAnnounced = false
            buzzerAnnounced = false
        } else if mode.rushSeconds > 0 && timeLeft <= mode.overtimeSeconds && phase == .playing {
            overtimeLatched = true
        }
        self.frenzyLeft = frenzyLeft
        self.frenzyMax = max(5.0, frenzyMax)
        self.freezeLeft = freezeLeft
        self.solarFever = solarFever
        self.buzzerActive = buzzerActive
        if !buzzerActive { buzzerLeft = 0 }
        fiestaCount = marks.filter { $0 == .fiesta }.count
        freezeCount = min(3, marks.filter { $0 == .freeze }.count)
        self.rushBonuses = rushBonuses
        self.runStartBest = runStartBest
        self.whisper = whisper
        self.isNewBest = isNewBest
        self.marks = marks
        marksPreview = marks.suffix(16).map(\.rawValue).joined()
        recentMarks = Array(marks.suffix(16))
        runLaurelRank = laurelRank
        self.earnedNewLaurel = earnedNewLaurel
        runUnlockedStyles = unlockedStyles
        unlockedStyleIds = PersistenceManager.shared.unlockedStyleIds
        activeStyleId = PersistenceManager.shared.activeStyleId
        unseenStyleUnlock = PersistenceManager.shared.unseenStyleUnlock
        totalLaurels = PersistenceManager.shared.totalLaurels
        let dkForGrace = phase == .menu ? scene.activeDailyDateKey : scene.currentDailyDateKey
        lastGraceStreakEligible = DailyRNG.isDailyStreakDate(dkForGrace)
        siestaGraceArmed = PersistenceManager.shared.isSiestaGraceArmed(for: dkForGrace)
        if phase == .menu || enteringGameOver {
            savedRun = PersistenceManager.shared.loadSavedRun(matchingDailyDate: scene.activeDailyDateKey, preferredMode: mode)
        }
        if enteringMenu && !showGuide {
            GameCenterManager.shared.presentPendingAuthIfNeeded()
        }
        if phase == .playing, let w = whisper, !w.isEmpty {
            if w.hasPrefix("Final 8s") {
                if !overtimeAnnounced {
                    overtimeAnnounced = true
                    announceForAccessibility(w, force: true)
                }
            } else if w.hasPrefix("Final Bell") {
                if !buzzerAnnounced {
                    buzzerAnnounced = true
                    announceForAccessibility(w, force: true)
                }
            } else if !w.hasPrefix("Time Freeze — ") || w.contains("Clock Halted") {
                announceForAccessibility(w)
            }
        }

        if scoredUp {
            scorePulseWork?.cancel()
            scorePulse = true
            scorePulseWork = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(140))
                guard !Task.isCancelled, let self else { return }
                self.scorePulse = false
                self.scorePulseWork = nil
            }
        }
        if phase == .playing && mode != .zen && !bestPulseFired && runStartBest > 0 && score > runStartBest {
            bestPulseFired = true
            bestPulseWork?.cancel()
            bestPulse = true
            bestPulseWork = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(340))
                guard !Task.isCancelled, let self else { return }
                self.bestPulse = false
                self.bestPulseWork = nil
            }
        }
        if enteringGameOver {
            cancelTally()
            gameOverUnlocked = false
            renderPostcardAsync()
            if !showGuide {
                GameCenterManager.shared.presentPendingAuthIfNeeded()
            }
            let appActive = UIApplication.shared.applicationState == .active
            let unit = score == 1 ? "point" : "points"
            let storyUnit = stories == 1 ? "story" : "stories"
            let bestSuffix = isNewBest && mode != .zen ? ", New Best!" : ""
            if appActive {
                announceForAccessibility("Run complete. \(score) \(unit), \(stories) \(storyUnit)\(bestSuffix)", force: true)
            }

            let runsDone = UserDefaults.standard.integer(forKey: "terrace_runs_completed") + 1
            UserDefaults.standard.set(runsDone, forKey: "terrace_runs_completed")
            let failedRival = isRivalActive && !isRivalBeaten
            let meaningfulRun = stories >= 8 || laurelRank >= 1
            if appActive && runsDone >= 4 && isNewBest && meaningfulRun && mode != .zen && !failedRival && !UserDefaults.standard.bool(forKey: "terrace_review_prompted") {
                reviewPromptWork = Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(1000))
                    guard !Task.isCancelled, let self, self.phase == .gameover, !self.showGuide else { return }
                    self.reviewPromptWork = nil
                    self.shouldRequestReview = true
                }
            }

            let startVal = baseScore ?? score
            let reduceMotion = UIAccessibility.isReduceMotionEnabled
            if mode == .rush && !rushBonuses.isEmpty && !reduceMotion && appActive && startVal < score {
                tallyComplete = false
                displayedGoScore = startVal
                liveRushMedalName = RushMedal.evaluate(score: startVal).current.name
                revealedBonusCount = 0
                let stepDelay = min(0.18, 0.56 / Double(max(1, rushBonuses.count)))
                var running = startVal
                var prevRank = RushMedal.evaluate(score: startVal).current.rank
                for (idx, bonus) in rushBonuses.enumerated() {
                    running += bonus.pts
                    let targetScore = running
                    let revealIdx = idx + 1
                    let medalNow = RushMedal.evaluate(score: targetScore).current
                    let upgraded = medalNow.rank > prevRank
                    prevRank = medalNow.rank
                    let delayMs = Int(((0.14 + Double(idx) * stepDelay) * 1000).rounded())
                    let task = Task { @MainActor [weak self] in
                        try? await Task.sleep(for: .milliseconds(delayMs))
                        guard !Task.isCancelled, let self, self.phase == .gameover else { return }
                        self.displayedGoScore = targetScore
                        self.revealedBonusCount = revealIdx
                        self.liveRushMedalName = medalNow.name
                        if upgraded {
                            CourtyardAudioEngine.shared.playTierCrossing()
                        }
                        CourtyardAudioEngine.shared.playUiStamp(semitone: idx * 2, userInitiated: false)
                        HapticsManager.shared.playUiTick()
                    }
                    tallyWorkItems.append(task)
                }
                let finalDelayMs = Int(((0.26 + Double(rushBonuses.count) * 0.11) * 1000).rounded())
                let finalTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(finalDelayMs))
                    guard !Task.isCancelled, let self, self.phase == .gameover else { return }
                    self.displayedGoScore = score
                    self.liveRushMedalName = RushMedal.evaluate(score: score).current.name
                    self.revealedBonusCount = rushBonuses.count
                    self.tallyComplete = true
                }
                tallyWorkItems.append(finalTask)
            } else {
                tallyComplete = true
                displayedGoScore = score
                liveRushMedalName = RushMedal.evaluate(score: score).current.name
                revealedBonusCount = rushBonuses.count
            }

            gameOverUnlockWork?.cancel()
            gameOverUnlockWork = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(160))
                guard !Task.isCancelled, let self, self.phase == .gameover else { return }
                self.gameOverUnlocked = true
                self.gameOverUnlockWork = nil
            }
        } else if phase != .gameover {
            cancelTally()
            gameOverUnlockWork?.cancel()
            gameOverUnlockWork = nil
            tallyComplete = true
            displayedGoScore = score
            liveRushMedalName = RushMedal.evaluate(score: score).current.name
            revealedBonusCount = rushBonuses.count
            gameOverUnlocked = true
        }
    }

    func syncSprintAndControls(
        sprintElapsed: Double,
        sprintSplits: [SprintSplit],
        sprintSplitFlash: (text: String, ahead: Bool)?,
        focusCharge: Double,
        focusBracing: Bool,
        tension: Double,
        levelWon: Bool,
        levelStars: Int,
        levelFailReason: String?,
        sprintCompleted: Bool
    ) {
        self.sprintElapsed = sprintElapsed
        self.sprintSplits = sprintSplits
        self.sprintSplitFlashText = sprintSplitFlash?.text
        self.sprintSplitFlashAhead = sprintSplitFlash?.ahead ?? true
        self.focusCharge = focusCharge
        self.focusBracing = focusBracing
        self.tension = tension
        self.levelWon = levelWon
        self.levelStars = levelStars
        self.levelFailReason = levelFailReason
        self.sprintCompleted = sprintCompleted
        if phase == .gameover || phase == .menu {
            blueprintProgressVersion &+= 1
        }
    }
}

// MARK: - Main ContentView (Direction 2: Terracotta Stamp & Paper)

struct ContentView: View {
    @ObservedObject var coordinator: GameCoordinator
    @ObservedObject private var gc = GameCenterManager.shared
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL
    private static let rolloverTimer = Timer.publish(every: 15, on: .main, in: .common).autoconnect()
    @Environment(\.requestReview) private var requestReview
    @State private var showResetConfirm: Bool = false
    @State private var showPrivacySheet: Bool = false
    @State private var showSupportAlert: Bool = false
    @FocusState private var rootFocused: Bool

    private var theme: PaperTheme {
        PaperTheme(isLight: colorScheme == .light)
    }

    private var zenQuiet: Bool {
        coordinator.mode == .zen && coordinator.phase == .playing && coordinator.stories >= 1
    }

    private var menuPennantVisible: Bool {
        guard coordinator.phase == .menu else { return false }
        if coordinator.mode == .timeattack { return coordinator.bestSprintTime > 0 }
        return coordinator.mode != .zen && coordinator.mode != .level && coordinator.displayedBest > 0
    }

    var body: some View {
        ZStack {
            Color.clear
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .focusable(!showPrivacySheet)
                .focusEffectDisabled()
                .focused($rootFocused)

            SpriteView(
                scene: coordinator.scene,
                preferredFramesPerSecond: 120,
                options: [.ignoresSiblingOrder, .shouldCullNonVisibleNodes]
            )
                .ignoresSafeArea()
                .accessibilityLabel(coordinator.phase == .playing ? "Drop terrace slab" : "Terrace tower stacking canvas")
                .accessibilityHint(coordinator.phase == .playing ? "Activate to drop the gliding terrace slab" : "")
                .accessibilityAddTraits(coordinator.phase == .playing ? .isButton : [])
                .accessibilityAction(.default) {
                    if coordinator.phase == .playing {
                        coordinator.scene.triggerDrop()
                    }
                }
                .accessibilityDirectTouch(coordinator.phase == .playing, options: .silentOnTouch)
                .accessibilityHidden(coordinator.showGuide || coordinator.showLevels || coordinator.phase == .paused)
                .onAppear { coordinator.scene.setLightTheme(colorScheme == .light) }
                .onChange(of: colorScheme) { _, scheme in
                    coordinator.scene.setLightTheme(scheme == .light)
                    coordinator.refreshPostcardIfGameOver()
                }

            // Narrow-Ledge Tension Breath — subtle warm edge vignette on slender slabs or final 2 goal stories
            if coordinator.phase == .playing && coordinator.tension > 0.04 {
                RadialGradient(
                    colors: [
                        .clear,
                        .clear,
                        (theme.isLight ? Color(hex: 0x9C441E) : Color(hex: 0xD87638))
                            .opacity(min(0.28, coordinator.tension * (theme.isLight ? 0.20 : 0.26)))
                    ],
                    center: .center,
                    startRadius: 120,
                    endRadius: 520
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }

            // Ultra-gentle top sky edge breath only on Menu
            if coordinator.phase == .menu {
                VStack {
                    LinearGradient(
                        colors: [
                            theme.isLight ? Color(hex: 0xFAF3E6, a: 0.42) : Color(hex: 0x18101E, a: 0.34),
                            .clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 220)
                    Spacer()
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }

            // Warm unblurred sepia/dusk veil behind Pause Bookplate, Courtyard Guide, or Blueprints Sheet
            if coordinator.phase == .paused {
                theme.veil
                    .ignoresSafeArea()
            } else if coordinator.showLevels {
                theme.veil
                    .ignoresSafeArea()
                    .onTapGesture { coordinator.closeLevels() }
            } else if coordinator.showGuide {
                (coordinator.previewStyleId != nil ? Color.black.opacity(0.06) : theme.veil)
                    .ignoresSafeArea()
                    .onTapGesture { coordinator.closeGuide() }
            }

            GeometryReader { proxy in
                let topInset = proxy.safeAreaInsets.top
                let bottomInset = proxy.safeAreaInsets.bottom
                let isCompactSE = proxy.size.height <= 670
                let isCompactLandscape = proxy.size.height <= 460 && proxy.size.width >= 500
                let hideHeaderForModal = coordinator.showGuide || coordinator.showLevels || coordinator.phase == .paused

                ZStack(alignment: .top) {
                    // Clean Optically Centered Woodcut TERRACE Wordmark floating freely in open sky
                    if coordinator.phase == .menu {
                        VStack {
                            Spacer().frame(height: isCompactLandscape ? 16 : (menuPennantVisible ? 96 : (isCompactSE ? 52 : 58)))
                            TerraceWoodcutWordmark(theme: theme)
                                .scaleEffect(isCompactLandscape ? 0.72 : (isCompactSE ? 0.88 : 1.0))
                            Spacer()
                        }
                        .allowsHitTesting(false)
                        .accessibilityHidden(hideHeaderForModal)
                    }

                    // Overlay topHeader + liveScoreBanner so hidden modal headers never reserve layout height on compact landscape
                    VStack(spacing: 0) {
                        if !hideHeaderForModal {
                            ZStack(alignment: .top) {
                                topHeader(topInset: topInset)
                                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)

                                if coordinator.phase == .playing && isCompactLandscape {
                                    liveScoreBanner(isCompactSE: isCompactSE, isCompactLandscape: true)
                                        .padding(.top, max(6, topInset + 4))
                                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                                }
                            }
                        }

                        if coordinator.phase == .playing && !isCompactLandscape {
                            liveScoreBanner(isCompactSE: isCompactSE, isCompactLandscape: false)
                                .padding(.top, isCompactSE ? 6 : 14)
                                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        }

                        Spacer(minLength: hideHeaderForModal ? topInset : 0)

                        if coordinator.showLevels {
                            levelsCard(bottomInset: bottomInset, isCompactSE: isCompactSE, isCompactLandscape: isCompactLandscape)
                        } else if coordinator.showGuide {
                            guideCard(bottomInset: bottomInset, isCompactSE: isCompactSE, isCompactLandscape: isCompactLandscape)
                        } else if coordinator.phase == .menu {
                            startBottomZone(bottomInset: bottomInset, isCompactSE: isCompactSE, isCompactLandscape: isCompactLandscape)
                        } else if coordinator.phase == .paused {
                            pauseCard(bottomInset: bottomInset, isCompactSE: isCompactSE, isCompactLandscape: isCompactLandscape)
                        } else if coordinator.phase == .gameover {
                            gameOverCard(bottomInset: bottomInset, isCompactSE: isCompactSE, isCompactLandscape: isCompactLandscape, proxyHeight: proxy.size.height)
                        }
                    }
                    .ignoresSafeArea(.container, edges: [.top, .bottom])

                    // Hold-to-Brace "Breath Focus" circular button at bottom-left (keeps canvas tap at 0ms!)
                    if coordinator.phase == .playing && coordinator.activeRunConfig.holdBrace && !coordinator.isFinishingRun {
                        VStack {
                            Spacer()
                            HStack {
                                focusBraceButton
                                    .padding(.leading, 18)
                                    .padding(.bottom, max(20, bottomInset + 14))
                                Spacer()
                            }
                        }
                        .ignoresSafeArea(.container, edges: [.bottom])
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
        }
        .onAppear {
            if !showPrivacySheet {
                rootFocused = true
            }
        }
        .onChange(of: coordinator.phase) { _, _ in
            if !showPrivacySheet {
                rootFocused = true
            }
        }
        .onChange(of: coordinator.showGuide) { _, showing in
            if !showing && !showPrivacySheet {
                Task { @MainActor in rootFocused = true }
            }
        }
        .onChange(of: coordinator.showLevels) { _, showing in
            if !showing && !showPrivacySheet {
                Task { @MainActor in rootFocused = true }
            }
        }
        .onChange(of: scenePhase) { _, phaseNow in
            if phaseNow == .active && !showPrivacySheet && !coordinator.showGuide && !coordinator.showLevels {
                Task { @MainActor in rootFocused = true }
            }
        }
        .onChange(of: showResetConfirm) { _, showing in
            if !showing && !showPrivacySheet && !coordinator.showGuide && !coordinator.showLevels {
                Task { @MainActor in rootFocused = true }
            }
        }
        .onChange(of: showSupportAlert) { _, showing in
            if !showing && !showPrivacySheet && !coordinator.showGuide && !coordinator.showLevels {
                Task { @MainActor in rootFocused = true }
            }
        }
        .onReceive(Self.rolloverTimer) { _ in
            if scenePhase == .active {
                coordinator.checkDailyRollover()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            if scenePhase == .active {
                coordinator.checkDailyRollover()
            }
        }
        .onChange(of: coordinator.shouldRequestReview) { _, shouldPrompt in
            guard shouldPrompt else { return }
            coordinator.shouldRequestReview = false
            guard scenePhase == .active,
                  coordinator.phase == .gameover,
                  !coordinator.showGuide,
                  !coordinator.showLevels,
                  !showPrivacySheet,
                  !showResetConfirm,
                  !showSupportAlert,
                  GameCenterManager.presentableRootViewController() != nil else { return }
            UserDefaults.standard.set(true, forKey: "terrace_review_prompted")
            requestReview()
        }
        .onKeyPress(.space, phases: .down) { press in
            guard rootFocused, press.modifiers.intersection([.command, .control, .option]).isEmpty, !coordinator.showGuide, !coordinator.showLevels, !showPrivacySheet else { return .ignored }
            if coordinator.phase == .playing { coordinator.scene.triggerDrop(); return .handled }
            if coordinator.phase == .menu || (coordinator.phase == .gameover && coordinator.gameOverUnlocked) { coordinator.startGame(); return .handled }
            return .ignored
        }
        .onKeyPress(.return, phases: .down) { press in
            guard rootFocused, press.modifiers.intersection([.command, .control, .option]).isEmpty, !coordinator.showGuide, !coordinator.showLevels, !showPrivacySheet else { return .ignored }
            if coordinator.phase == .playing { coordinator.scene.triggerDrop(); return .handled }
            if coordinator.phase == .menu || (coordinator.phase == .gameover && coordinator.gameOverUnlocked) { coordinator.startGame(); return .handled }
            return .ignored
        }
        .onKeyPress(.downArrow, phases: .down) { press in
            guard press.modifiers.intersection([.command, .control, .option]).isEmpty, !coordinator.showGuide, !coordinator.showLevels, !showPrivacySheet else { return .ignored }
            if coordinator.phase == .playing { coordinator.scene.triggerDrop(); return .handled }
            return .ignored
        }
        .onKeyPress(.escape, phases: .down) { press in
            guard press.modifiers.intersection([.command, .control, .option]).isEmpty, !showPrivacySheet, !showResetConfirm, !showSupportAlert else { return .ignored }
            if coordinator.showLevels { coordinator.closeLevels(); return .handled }
            if coordinator.showGuide { coordinator.closeGuide(); return .handled }
            if coordinator.phase == .playing { coordinator.pauseGame(); return .handled }
            if coordinator.phase == .paused { coordinator.resumeGame(); return .handled }
            return .ignored
        }
        .onKeyPress(characters: CharacterSet(charactersIn: "pPrRmM"), phases: .down) { press in
            guard press.modifiers.intersection([.command, .control, .option]).isEmpty, !coordinator.showGuide, !coordinator.showLevels, !showPrivacySheet else { return .ignored }
            let ch = press.characters.lowercased()
            if ch == "p" {
                if coordinator.phase == .playing { coordinator.pauseGame(); return .handled }
                if coordinator.phase == .paused { coordinator.resumeGame(); return .handled }
            } else if ch == "r" {
                if coordinator.phase == .playing {
                    coordinator.scene.finalizePendingGameOverSilently()
                    coordinator.startGame()
                    return .handled
                }
                if coordinator.phase == .paused || (coordinator.phase == .gameover && coordinator.gameOverUnlocked) {
                    coordinator.startGame()
                    return .handled
                }
            } else if ch == "m" {
                coordinator.toggleMute()
                return .handled
            }
            return .ignored
        }
        .sheet(isPresented: $showPrivacySheet, onDismiss: {
            Task { @MainActor in
                rootFocused = true
            }
        }) {
            offlinePrivacySheet
                .preferredColorScheme(coordinator.preferredColorScheme)
        }
        .alert("Contact Support", isPresented: $showSupportAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Could not open browser automatically. https://tafokints.github.io/terrace/support.html has been copied to your clipboard.")
        }
    }

    private var offlinePrivacySheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("TERRACE Privacy Policy")
                        .font(TerraceFont.displayBold(24))
                        .foregroundStyle(theme.paperInk)
                        .accessibilityAddTraits(.isHeader)
                    Text("TERRACE is built to play 100% offline with zero third-party analytics, zero ad SDKs, and zero behavioral tracking.")
                        .font(TerraceFont.uiMedium(14))
                        .foregroundStyle(theme.paperInk)
                    Text("Local & iCloud Storage")
                        .font(TerraceFont.uiBold(15))
                        .foregroundStyle(theme.paperInk)
                        .accessibilityAddTraits(.isHeader)
                    Text("Your high scores, Daily streaks, Courtyard Laurels, unlocked courtyard styles, and 7-day skyline silhouettes are stored locally on your device. If iCloud Progress Sync is enabled in Courtyard Folio, Apple's private iCloud Key-Value Store syncs those records across your own devices. Your optional Challenge Name stays strictly local to this device and is never synced to iCloud.")
                        .font(TerraceFont.uiMedium(13.5))
                        .foregroundStyle(theme.paperInkSoft)
                    Text("Children's Privacy & Regional Age Assurance")
                        .font(TerraceFont.uiBold(15))
                        .foregroundStyle(theme.paperInk)
                        .accessibilityAddTraits(.isHeader)
                    Text("TERRACE is an all-ages (4+) game with no accounts, no chat, no ads, and no personal data collection. Where required by regional age-assurance laws (such as California AB 1043 or Texas SB 2420), TERRACE may request an OS-provided age bracket through Apple's Declared Age Range API on iOS 26.2+. TERRACE never receives a birthdate, never writes age signals to external servers, and never uses them for analytics or advertising.")
                        .font(TerraceFont.uiMedium(13.5))
                        .foregroundStyle(theme.paperInkSoft)
                    Text("Game Center, Shared Links & Postcards")
                        .font(TerraceFont.uiBold(15))
                        .foregroundStyle(theme.paperInk)
                        .accessibilityAddTraits(.isHeader)
                    Text("Optional Game Center leaderboards use Apple's GameKit framework. If you enter an optional Challenge Name in Courtyard Folio, it is included as a ?by= parameter only when you copy or share a challenge link. Postcard images are rendered entirely on-device and are only saved or shared when you explicitly tap Postcard.")
                        .font(TerraceFont.uiMedium(13.5))
                        .foregroundStyle(theme.paperInkSoft)
                    Text("Deleting Your Data & Support")
                        .font(TerraceFont.uiBold(15))
                        .foregroundStyle(theme.paperInk)
                        .accessibilityAddTraits(.isHeader)
                    Text("Use Reset Local Data in Courtyard Folio at any time to wipe all local scores, streaks, styles, and saved runs. For support, visit tafokints.github.io/terrace/support.html.")
                        .font(TerraceFont.uiMedium(13.5))
                        .foregroundStyle(theme.paperInkSoft)
                }
                .padding(20)
            }
            .background(theme.paper.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showPrivacySheet = false }
                        .font(TerraceFont.uiBold(14))
                        .foregroundStyle(theme.accentText)
                }
            }
        }
    }

    // Hanging Notched Bookmark Pennant (hidden on cold-launch menu, 0-story Run-1 Game Over, Run-1 playing/paused, Levels, and Zen) + Theme-Matched Ceramic Discs
    private func topHeader(topInset: CGFloat) -> some View {
        let isSprint = coordinator.mode == .timeattack
        let isLevel = coordinator.mode == .level
        let sprintBest = coordinator.bestSprintTime
        let hidePennant = coordinator.mode == .zen
            || isLevel
            || (isSprint && (sprintBest <= 0 || coordinator.phase == .playing))
            || (!isSprint && ((coordinator.phase == .menu || coordinator.phase == .gameover) && coordinator.displayedBest == 0))
            || (!isSprint && ((coordinator.phase == .playing || coordinator.phase == .paused) && coordinator.runStartBest == 0))
        let headerTopPad = max(14, topInset + 4)
        let activeDailyKey = coordinator.phase == .menu ? coordinator.scene.activeDailyDateKey : coordinator.scene.currentDailyDateKey
        let isHistoricalDaily = coordinator.mode == .daily && activeDailyKey != DailyRNG.dateKey()
        let pennantTitle = isHistoricalDaily ? "Daily #\(DailyRNG.puzzleNumber(for: activeDailyKey))" : coordinator.mode.label
        let pennantSub = (coordinator.mode == .daily && !isHistoricalDaily) ? "TODAY" : "BEST"
        let pennantValue = isSprint ? String(format: "%.2fs", sprintBest) : "\(coordinator.displayedBest)"

        return HStack(alignment: .top, spacing: 8) {
            if !hidePennant {
                VStack(spacing: 2) {
                    Text(pennantTitle)
                        .font(TerraceFont.uiSemi(11))
                        .foregroundStyle(theme.pennantInk)
                        .lineLimit(1)
                    Text(pennantSub)
                        .font(TerraceFont.uiBold(9))
                        .tracking(0.8)
                        .foregroundStyle(theme.pennantSub)
                    Text(pennantValue)
                        .font(TerraceFont.uiBold(13))
                        .monospacedDigit()
                        .foregroundStyle(theme.pennantDotInk)
                        .frame(minWidth: 30, minHeight: 28)
                        .padding(.horizontal, 6)
                        .background(theme.pennantDot, in: Capsule())
                        .padding(.top, 2)
                }
                .frame(minWidth: 72)
                .padding(.top, headerTopPad)
                .padding(.horizontal, 10)
                .padding(.bottom, 18)
                .background(theme.pennantBg, in: BookmarkPennantShape())
                .shadow(color: Color(hex: 0x140C10, a: 0.24), radius: 5, x: 0, y: 3)
                .offset(y: (coordinator.bestPulse && !reduceMotion) ? 5 : 0)
                .opacity(zenQuiet ? 0.22 : 1.0)
                .animation(reduceMotion ? nil : .spring(response: 0.26, dampingFraction: 0.52), value: coordinator.bestPulse)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.28), value: zenQuiet)
                .accessibilityElement(children: .combine)
            }

            Spacer()

            HStack(spacing: 8) {
                if coordinator.phase == .menu || coordinator.phase == .gameover {
                    Button { coordinator.openGuide(tab: 0) } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "book.pages.fill")
                            if coordinator.unseenStyleUnlock {
                                Circle()
                                    .fill(theme.stampBg)
                                    .frame(width: 9, height: 9)
                                    .overlay(Circle().stroke(theme.discBg, lineWidth: 1.5))
                                    .offset(x: 5, y: -5)
                            }
                        }
                    }
                    .buttonStyle(CeramicDiscButtonStyle(theme: theme))
                    .accessibilityLabel("Courtyard Folio and Field Guide")
                }

                if coordinator.phase == .menu || coordinator.phase == .gameover {
                    Button { coordinator.toggleTheme(currentLight: theme.isLight) } label: {
                        Image(systemName: theme.isLight ? "moon.fill" : "sun.max.fill")
                    }
                    .buttonStyle(CeramicDiscButtonStyle(theme: theme))
                    .accessibilityLabel(theme.isLight ? "Switch to Dusk theme" : "Switch to Morning theme")
                }

                if gc.isAuthenticated && (coordinator.phase == .menu || coordinator.phase == .gameover) && coordinator.mode.leaderboardID != nil {
                    Button {
                        CourtyardAudioEngine.shared.playUiTick()
                        HapticsManager.shared.playUiTick()
                        gc.presentLeaderboard(for: coordinator.mode)
                    } label: {
                        Image(systemName: "trophy.fill")
                    }
                    .buttonStyle(CeramicDiscButtonStyle(theme: theme))
                    .accessibilityLabel("Leaderboards")
                }

                if coordinator.phase == .playing && !coordinator.isFinishingRun {
                    Button { coordinator.pauseGame() } label: {
                        Image(systemName: "pause.fill")
                    }
                    .buttonStyle(CeramicDiscButtonStyle(theme: theme))
                    .opacity(zenQuiet ? 0.48 : 1.0)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.28), value: zenQuiet)
                    .accessibilityLabel("Pause game")
                }

                Button { coordinator.toggleMute() } label: {
                    Image(systemName: coordinator.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                }
                .buttonStyle(CeramicDiscButtonStyle(theme: theme, isDimmed: coordinator.isMuted))
                .opacity(zenQuiet ? 0.48 : 1.0)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.28), value: zenQuiet)
                .accessibilityLabel(coordinator.isMuted ? "Unmute sound" : "Mute sound")
            }
            .padding(.top, headerTopPad)
        }
        .padding(.horizontal, 16)
    }

    // Unified Fraunces Live Score / Sprint Stopwatch / Blueprint Goal + Notched Paper Ticket
    private func liveScoreBanner(isCompactSE: Bool, isCompactLandscape: Bool) -> some View {
        let cfg = coordinator.activeRunConfig
        let isSprint = cfg.isSprint
        let isLevel = cfg.isLevel
        let heroText: String = {
            if isSprint { return String(format: "%.2fs", max(0, coordinator.sprintElapsed)) }
            if isLevel && cfg.targetStories > 0 { return "\(coordinator.stories)/\(cfg.targetStories)" }
            return "\(coordinator.score)"
        }()
        let heroFontSize: CGFloat = {
            if isSprint { return isCompactLandscape ? 36 : (isCompactSE ? 44 : 54) }
            if isLevel { return isCompactLandscape ? 36 : (isCompactSE ? 44 : 54) }
            return isCompactLandscape ? 40 : (isCompactSE ? 48 : 60)
        }()
        let heroA11y: String = {
            if isSprint { return String(format: "Sprint time %.2f seconds, story %d of %d", coordinator.sprintElapsed, coordinator.stories, cfg.targetStories) }
            if isLevel { return "Story \(coordinator.stories) of \(cfg.targetStories)" }
            return "Score \(coordinator.score)"
        }()
        let scoreView = Text(heroText)
            .font(TerraceFont.displayBold(heroFontSize))
            .monospacedDigit()
            .foregroundStyle(theme.scoreInk)
            .shadow(color: theme.scoreDrop, radius: 0, x: 0, y: 2)
            .scaleEffect((coordinator.scorePulse && !reduceMotion && !isSprint) ? 1.07 : 1.0)
            .animation(reduceMotion ? nil : .spring(response: 0.18, dampingFraction: 0.62), value: coordinator.scorePulse)
            .opacity(zenQuiet ? 0.22 : 1.0)
            .contentTransition(reduceMotion || isSprint ? .identity : .numericText())
            .accessibilityLabel(heroA11y)

        return VStack(spacing: isCompactLandscape ? 4 : (isCompactSE ? 6 : 8)) {
            if isCompactLandscape && (cfg.rushSeconds > 0 || isSprint || isLevel) {
                HStack(spacing: 10) {
                    scoreView
                    if cfg.rushSeconds > 0 {
                        rushPaperTicket
                    } else if isSprint {
                        sprintPaperTicket
                    } else if isLevel {
                        blueprintPaperTicket
                    }
                }
            } else {
                scoreView

                if cfg.rushSeconds > 0 {
                    rushPaperTicket
                } else if isSprint {
                    sprintPaperTicket
                } else if isLevel {
                    blueprintPaperTicket
                }
            }

            if isSprint, let splitTxt = coordinator.sprintSplitFlashText {
                Text(splitTxt)
                    .font(TerraceFont.uiBold(12))
                    .monospacedDigit()
                    .foregroundStyle(Color(hex: 0xFFFDF5))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(
                        Capsule().fill(coordinator.sprintSplitFlashAhead ? theme.sageBg : theme.vermilionBg)
                    )
                    .shadow(color: Color(hex: 0x140C10, a: 0.20), radius: 5, x: 0, y: 2)
            }

            if let whisper = coordinator.whisper, !whisper.isEmpty {
                Text(whisper)
                    .font(TerraceFont.uiSemi(12))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .foregroundStyle(theme.paperInk)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(theme.paperEdge).offset(y: 2)
                            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(theme.paper)
                        }
                    )
                    .padding(.horizontal, 12)
                    .opacity(zenQuiet ? 0.52 : 1.0)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.28), value: zenQuiet)
            }
        }
        .allowsHitTesting(false)
    }

    private var sprintPaperTicket: some View {
        let cfg = coordinator.activeRunConfig
        let target = max(1, cfg.targetStories)
        let frac = max(0, min(1, Double(coordinator.stories) / Double(target)))
        let pb = coordinator.bestSprintTime
        let rightText = pb > 0 ? String(format: "PB %.2fs", pb) : "20F RACE"
        let flowBoost = min(28, coordinator.hotChain * 7)

        return HStack(spacing: 0) {
            HStack(spacing: 5) {
                Image(systemName: "stopwatch.fill")
                    .font(.system(size: 11, weight: .bold))
                Text("\(coordinator.stories) / \(target)F")
                    .font(TerraceFont.uiBold(14.5))
                    .monospacedDigit()
            }
            .foregroundStyle(theme.paperInk)
            .padding(.leading, 15)
            .padding(.trailing, 12)
            .padding(.top, 7)
            .padding(.bottom, 9)
            .background(theme.paper)
            .overlay(alignment: .bottomLeading) {
                Rectangle()
                    .fill(theme.stampBg)
                    .frame(height: 3.5)
                    .scaleEffect(x: max(0.0001, frac), y: 1, anchor: .leading)
            }

            HStack(spacing: 4) {
                if flowBoost >= 14 {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(theme.accentText)
                }
                Text(flowBoost >= 14 ? "+\(flowBoost)%" : rightText)
                    .font(TerraceFont.uiBold(12.5))
                    .monospacedDigit()
                    .foregroundStyle(flowBoost >= 14 ? theme.accentText : theme.paperInkSoft)
            }
            .padding(.leading, 11)
            .padding(.trailing, 15)
            .padding(.top, 7)
            .padding(.bottom, 9)
            .background(theme.paperMuted)
        }
        .fixedSize(horizontal: false, vertical: true)
        .clipShape(NotchedTicketShape())
        .background(NotchedTicketShape().fill(theme.paperEdge).offset(y: 2))
        .shadow(color: Color(hex: 0x140C10, a: 0.22), radius: 7, x: 0, y: 4)
    }

    private var blueprintPaperTicket: some View {
        let cfg = coordinator.activeRunConfig
        let bp = cfg.blueprint
        let target = max(1, cfg.targetStories)
        let frac = max(0, min(1, Double(coordinator.stories) / Double(target)))
        let hasTimer = cfg.timeLimit > 0
        let remTime = max(0, cfg.timeLimit - coordinator.sprintElapsed)
        let urgent = hasTimer && remTime <= 4.5
        let rightText: String = {
            if hasTimer { return String(format: "%.1fs", remTime) }
            if cfg.targetBalconies > 0 { return "\(coordinator.balconies)/\(cfg.targetBalconies) Balc" }
            return "\(Int(cfg.baseW))×\(Int(cfg.baseD))"
        }()

        return HStack(spacing: 0) {
            Text(bp.map { "\($0.num) · \($0.name)" } ?? "Blueprint")
                .font(TerraceFont.uiBold(13))
                .lineLimit(1)
                .foregroundStyle(theme.paperInk)
                .padding(.leading, 15)
                .padding(.trailing, 12)
                .padding(.top, 7)
                .padding(.bottom, 9)
                .background(theme.paper)
                .overlay(alignment: .bottomLeading) {
                    Rectangle()
                        .fill(theme.sageBg)
                        .frame(height: 3.5)
                        .scaleEffect(x: max(0.0001, frac), y: 1, anchor: .leading)
                }

            Text(rightText)
                .font(TerraceFont.uiBold(12.5))
                .monospacedDigit()
                .foregroundStyle(urgent ? Color(hex: 0xFFFDF5) : theme.paperInkSoft)
                .padding(.leading, 11)
                .padding(.trailing, 15)
                .padding(.top, 7)
                .padding(.bottom, 9)
                .background(urgent ? theme.stampBg : theme.paperMuted)
        }
        .fixedSize(horizontal: false, vertical: true)
        .clipShape(NotchedTicketShape())
        .background(NotchedTicketShape().fill(theme.paperEdge).offset(y: 2))
        .shadow(color: Color(hex: 0x140C10, a: 0.22), radius: 7, x: 0, y: 4)
    }

    private var focusBraceButton: some View {
        let charge = max(0, min(1, coordinator.focusCharge))
        let bracing = coordinator.focusBracing
        let depleted = charge <= 0.04
        return ZStack {
            Circle()
                .fill(bracing
                    ? (theme.isLight ? Color(hex: 0xB85A18) : Color(hex: 0xC86B1E))
                    : (theme.isLight ? Color(hex: 0xFBF3E2, a: 0.92) : Color(hex: 0x261B23, a: 0.88)))
                .frame(width: 62, height: 62)
                .shadow(color: Color(hex: 0x140C10, a: bracing ? 0.34 : 0.22), radius: bracing ? 10 : 6, x: 0, y: 3)

            Circle()
                .stroke(theme.paperBorder, lineWidth: 3.5)
                .frame(width: 56, height: 56)

            Circle()
                .trim(from: 0, to: CGFloat(charge))
                .stroke(
                    bracing ? Color(hex: 0xFFE699) : (theme.isLight ? Color(hex: 0xB85A18) : Color(hex: 0xF2B961)),
                    style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: 56, height: 56)

            VStack(spacing: 1) {
                Image(systemName: "scope")
                    .font(.system(size: 16, weight: .bold))
                Text("FOCUS")
                    .font(TerraceFont.uiBold(8.5))
                    .tracking(0.6)
            }
            .foregroundStyle(bracing ? Color(hex: 0xFFFDF5) : theme.paperInk)
        }
        .opacity(depleted && !bracing ? 0.48 : 1.0)
        .scaleEffect(bracing ? 0.94 : 1.0)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: bracing)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    coordinator.setFocusBracing(true)
                }
                .onEnded { _ in
                    coordinator.setFocusBracing(false)
                }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Breath Focus, hold to slow slab")
        .accessibilityValue("\(Int(round(charge * 100))) percent charge")
    }

    private var rushPaperTicket: some View {
        let frozen = coordinator.freezeLeft > 0
        let buzzer = coordinator.buzzerActive
        let isOT = coordinator.overtimeLatched || coordinator.timeLeft <= coordinator.mode.overtimeSeconds
        let whiffing = coordinator.whiffFlash
        let frenzyActive = coordinator.frenzyLeft > 0
        let fever = frenzyActive && coordinator.solarFever
        let frenzyCap = max(5.0, coordinator.frenzyMax)

        // WCAG AA darkened ochre/amber tones (>= 5.0:1 with cream ink)
        let timerBg: Color = buzzer
            ? Color(hex: 0x9E5908)
            : (whiffing ? theme.vermilionBg : (frozen ? theme.aegeanBg : (isOT ? theme.stampBg : theme.paper)))
        let timerFg: Color = buzzer
            ? Color(hex: 0xFFFDF5)
            : (whiffing ? Color(hex: 0xFFF8EE) : (frozen ? Color(hex: 0xF4FEFF) : (isOT ? theme.stampInk : theme.paperInk)))
        let frenzyBg: Color = fever
            ? Color(hex: 0x9E4A08)
            : (frenzyActive ? (isOT ? theme.crimsonBg : theme.vermilionBg) : theme.paperMuted)
        let frenzyFg: Color = (frenzyActive || fever) ? Color(hex: 0xFFF8EE) : theme.paperInkSoft

        let timerFrac = buzzer
            ? max(0, min(1, coordinator.buzzerLeft / 1.4))
            : max(0, min(1, coordinator.timeLeft / max(1, coordinator.mode.rushSeconds)))
        let frenzyFrac: Double = frenzyActive
            ? max(0, min(1, coordinator.frenzyLeft / frenzyCap))
            : max(0, min(1, Double(min(3, coordinator.hotChain)) / 3.0))
        let tagText: String = {
            if fever && isOT { return "×8" }
            if fever { return "×4" }
            if frenzyActive && isOT { return "×6" }
            return "×3"
        }()

        return HStack(spacing: 0) {
            HStack(spacing: 4) {
                if buzzer {
                    Image(systemName: "bell.fill").font(.system(size: 11.5, weight: .bold))
                    Text("LAST DROP")
                        .font(TerraceFont.uiBold(14.5))
                        .monospacedDigit()
                } else {
                    if frozen && !whiffing {
                        Image(systemName: "snowflake").font(.system(size: 12, weight: .bold))
                    }
                    Text(String(format: "%.1fs", max(0, coordinator.timeLeft)))
                        .font(TerraceFont.uiBold(16))
                        .monospacedDigit()
                }
            }
            .foregroundStyle(timerFg)
            .padding(.leading, 16)
            .padding(.trailing, 13)
            .padding(.top, 7)
            .padding(.bottom, 9)
            .frame(minWidth: 74, maxHeight: .infinity)
            .background(timerBg)
            .overlay(alignment: .bottomLeading) {
                Rectangle()
                    .fill(timerFg.opacity(0.85))
                    .frame(height: 3.5)
                    .scaleEffect(x: max(0.0001, timerFrac), y: 1, anchor: .leading)
            }

            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { idx in
                    let filled = frenzyActive
                        ? (coordinator.frenzyLeft / frenzyCap) * 3.0 > Double(idx)
                        : coordinator.hotChain > idx
                    let pipCol: Color = {
                        if fever && filled { return Color(hex: 0xFFF1B8) }
                        if frenzyActive && filled { return Color(hex: 0xFFE394) }
                        if frenzyActive { return Color(hex: 0xFFF5E4, a: 0.65) }
                        if filled { return theme.stampBg }
                        return theme.paperInk.opacity(0.55)
                    }()
                    ZStack {
                        if filled {
                            DiamondPipShape()
                                .fill(pipCol)
                                .frame(width: 10, height: 10)
                        } else {
                            DiamondPipShape()
                                .stroke(pipCol, lineWidth: 1.4)
                                .frame(width: 9, height: 9)
                        }
                    }
                    .frame(width: 10, height: 10)
                }
                Text(tagText)
                    .font(TerraceFont.uiBold(13))
                    .monospacedDigit()
                    .foregroundStyle(frenzyFg)
            }
            .padding(.leading, 12)
            .padding(.trailing, 16)
            .padding(.top, 7)
            .padding(.bottom, 9)
            .frame(maxHeight: .infinity)
            .background(
                Group {
                    if fever {
                        LinearGradient(
                            colors: [Color(hex: 0x9E4A08), theme.aegeanBg],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    } else {
                        frenzyBg
                    }
                }
            )
            .overlay(alignment: .bottomLeading) {
                Rectangle()
                    .fill(frenzyActive ? Color(hex: 0xFFE394, a: 0.90) : theme.stampBg.opacity(0.78))
                    .frame(height: 3.5)
                    .scaleEffect(x: max(0.0001, frenzyFrac), y: 1, anchor: .leading)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .clipShape(NotchedTicketShape())
        .background(
            NotchedTicketShape()
                .fill(theme.paperEdge)
                .offset(y: 2)
        )
        .shadow(color: Color(hex: 0x140C10, a: 0.22), radius: 7, x: 0, y: 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel({
            let clockPart: String = buzzer
                ? "Final Bell, last drop"
                : "\(String(format: "%.1f", max(0, coordinator.timeLeft))) seconds left\(frozen ? ", clock frozen" : "")"
            let chainPart: String = frenzyActive
                ? "\(fever ? "Solar Fever" : "Frenzy") \(tagText) multiplier active"
                : "Hot Chain \(min(3, coordinator.hotChain)) of 3"
            return "\(clockPart), \(chainPart)"
        }())
        .accessibilityAddTraits(.updatesFrequently)
    }

    // Crisp 1-Line Mode Cue Pill + Rival/Continue Banner + Detached Stamp CTA + Zero-Jump Zen Slot + 3 Iconic Arch Tabs
    private func startBottomZone(bottomInset: CGFloat, isCompactSE: Bool, isCompactLandscape: Bool) -> some View {
        let activeDailyDate = coordinator.scene.activeDailyDateKey
        let isTodayDaily = activeDailyDate == DailyRNG.dateKey()
        let streakVal = PersistenceManager.shared.dailyStreak
        let dailyCueSuffix: String = {
            guard isTodayDaily else { return "same for everyone" }
            if streakVal > 0 && coordinator.siestaGraceArmed {
                return "\(streakVal)d streak, Siesta Grace armed"
            }
            if streakVal > 0 {
                return "\(streakVal)d streak"
            }
            if coordinator.siestaGraceArmed {
                return "Siesta Grace armed"
            }
            return "same for everyone"
        }()
        let sprintBest = coordinator.bestSprintTime
        let cueText: String = {
            if coordinator.mode == .daily {
                return "Daily #\(DailyRNG.puzzleNumber(for: activeDailyDate)) (\(DailyRNG.niceDate(for: activeDailyDate))), \(dailyCueSuffix)"
            }
            if coordinator.mode == .timeattack && sprintBest > 0 {
                return String(format: "20-story speedrun · Best %.2fs", sprintBest)
            }
            return coordinator.mode.subtitle
        }()
        let tabBottomPad = max(isCompactLandscape ? 10 : (isCompactSE ? 14 : 20), bottomInset + 6)
        let dailyPlayed = PersistenceManager.shared.bestScore(for: .daily, dateKey: activeDailyDate) > 0
        let rushUnplayed = PersistenceManager.shared.bestScore(for: .rush) == 0
        let onMonumentPillar = coordinator.mode == .monument || coordinator.mode == .zen || coordinator.mode == .pure
        let hideCueForCompactBanner = isCompactLandscape && (coordinator.isRivalActive || coordinator.isDailyArchiveActive || coordinator.savedRun != nil)
        let bpSummary = coordinator.blueprintStats

        return VStack(spacing: isCompactLandscape ? 5 : (isCompactSE ? 8 : 11)) {
            if coordinator.isRivalActive {
                let who = coordinator.beatBy.isEmpty ? "" : "\(coordinator.beatBy)'s "
                HStack(spacing: 4) {
                    Text("Beat \(who)\(coordinator.beatTarget) pts")
                        .font(TerraceFont.uiBold(12))
                        .foregroundStyle(Color(hex: 0xFFF8EE))
                        .lineLimit(1)
                    Button {
                        coordinator.clearChallenge()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color(hex: 0xFFF8EE))
                            .frame(width: 24, height: 24)
                            .background(Color.black.opacity(0.22), in: Circle())
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, -8)
                    .padding(.trailing, -6)
                    .accessibilityLabel("Dismiss rival challenge")
                }
                .padding(.leading, 14)
                .padding(.trailing, 8)
                .padding(.vertical, 4)
                .background(theme.vermilionBg, in: Capsule())
                .shadow(color: Color(hex: 0x140C10, a: 0.20), radius: 5, x: 0, y: 2)
            } else if coordinator.isDailyArchiveActive {
                HStack(spacing: 4) {
                    Text("Archive: Daily #\(DailyRNG.puzzleNumber(for: activeDailyDate)) (\(DailyRNG.niceDate(for: activeDailyDate)))")
                        .font(TerraceFont.uiBold(12))
                        .foregroundStyle(Color(hex: 0xFFF8EE))
                        .lineLimit(1)
                    Button {
                        coordinator.clearChallenge()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color(hex: 0xFFF8EE))
                            .frame(width: 24, height: 24)
                            .background(Color.black.opacity(0.22), in: Circle())
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, -8)
                    .padding(.trailing, -6)
                    .accessibilityLabel("Return to today's Daily")
                }
                .padding(.leading, 14)
                .padding(.trailing, 8)
                .padding(.vertical, 4)
                .background(theme.sageBg, in: Capsule())
                .shadow(color: Color(hex: 0x140C10, a: 0.20), radius: 5, x: 0, y: 2)
            }

            if !hideCueForCompactBanner {
                Text(cueText)
                    .font(TerraceFont.uiSemi(13))
                    .foregroundStyle(theme.cueInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(theme.isLight ? Color(hex: 0xFBF3E2, a: 0.92) : Color(hex: 0x261B23, a: 0.84))
                    )
                    .overlay(
                        Capsule()
                            .strokeBorder(theme.paperBorder, lineWidth: 1)
                    )
                    .padding(.horizontal, 16)
            }

            if let snap = coordinator.savedRun {
                Button {
                    coordinator.continueSavedRun()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 13.5, weight: .bold))
                        Text("Continue \(snap.mode.label) (\(ResultCardBuilder.plural(snap.stories, "story", "stories")))")
                            .font(TerraceFont.uiBold(12))
                    }
                    .foregroundStyle(Color(hex: 0xFCF7EC))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .frame(minHeight: 44)
                    .background(theme.sageBg, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color(hex: 0xFCF7EC, a: 0.24), lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            Button {
                coordinator.startGame()
            } label: {
                HStack(spacing: 8) {
                    Text(coordinator.mode.ctaLabel)
                    Image(systemName: coordinator.mode.symbolName)
                        .font(.system(size: 15, weight: .bold))
                }
            }
            .buttonStyle(PaperStampButtonStyle(theme: theme))

            // Fixed-height secondary pill row (0pt jump across all 4 tabs; Levels centers cleanly on non-Monument tabs)
            HStack(spacing: 8) {
                if onMonumentPillar {
                    Button {
                        coordinator.toggleMonumentZen()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: coordinator.monumentZen ? "leaf.circle.fill" : "leaf.circle")
                                .font(.system(size: 13, weight: .semibold))
                            Text(coordinator.monumentZen ? "Calm Zen: On" : "Calm Zen: Off")
                                .font(TerraceFont.uiSemi(11.5))
                        }
                        .foregroundStyle(coordinator.monumentZen ? Color(hex: 0xFCF7EC) : theme.cueInk)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(coordinator.monumentZen
                                    ? theme.sageBg
                                    : (theme.isLight ? Color(hex: 0xFBF3E2, a: 0.90) : Color(hex: 0x261B23, a: 0.82)))
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(coordinator.monumentZen ? Color(hex: 0xFCF7EC, a: 0.25) : theme.paperBorder, lineWidth: 1)
                        )
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(coordinator.monumentZen ? "Calm Zen: On" : "Calm Zen: Off")
                }

                Button {
                    coordinator.openLevels()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "map.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(theme.accentText)
                        Text("Levels (\(bpSummary.cleared)/\(BlueprintLevel.all.count))")
                            .font(TerraceFont.uiBold(11.5))
                            .foregroundStyle(theme.cueInk)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(theme.isLight ? Color(hex: 0xFBF3E2, a: 0.92) : Color(hex: 0x261B23, a: 0.84))
                    )
                    .overlay(
                        Capsule()
                            .strokeBorder(theme.accentText.opacity(0.45), lineWidth: 1.2)
                    )
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Courtyard Blueprints, \(bpSummary.cleared) of \(BlueprintLevel.all.count) cleared")
            }
            .frame(minHeight: 44)

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(GameMode.pillarCases) { m in
                    let active = (m == .monument) ? onMonumentPillar : (coordinator.mode == m)
                    let badgeText: String? = {
                        if m == .daily { return dailyPlayed ? "✓" : "#\(DailyRNG.puzzleNumber(for: activeDailyDate))" }
                        if m == .rush && rushUnplayed { return "25s" }
                        if m == .timeattack {
                            return sprintBest > 0 ? String(format: "%.1fs", sprintBest) : "20F"
                        }
                        return nil
                    }()
                    let badgeIsDone = (m == .daily && dailyPlayed) || (m == .timeattack && sprintBest > 0)
                    let monumentTabTitle: String = coordinator.monumentZen ? "Zen Flow" : (coordinator.monumentPure ? "Pure" : m.label)
                    let monumentTabSymbol: String = coordinator.monumentZen ? GameMode.zen.symbolName : (coordinator.monumentPure ? GameMode.pure.symbolName : m.symbolName)
                    let archShape = UnevenRoundedRectangle(
                        topLeadingRadius: 24,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: 0,
                        topTrailingRadius: 24,
                        style: .continuous
                    )
                    Button {
                        coordinator.selectPillarMode(m)
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            VStack(spacing: 4) {
                                Image(systemName: m == .monument ? monumentTabSymbol : m.symbolName)
                                    .font(.system(size: isCompactSE ? 15 : 16.5, weight: .bold))
                                Text(m == .monument ? monumentTabTitle : m.label)
                                    .font(active ? TerraceFont.uiBold(11.5) : TerraceFont.uiSemi(11.5))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.76)
                            }
                            .foregroundStyle(active ? theme.tabActiveInk : theme.tabInk)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 4)
                            .padding(.top, active ? (isCompactSE ? 16 : 20) : (isCompactSE ? 15 : 17))
                            .padding(.bottom, tabBottomPad)
                            .frame(minHeight: active ? (isCompactSE ? 76 : 86) + tabBottomPad * 0.35 : (isCompactSE ? 68 : 78) + tabBottomPad * 0.35)

                            if let badge = badgeText, !active {
                                Text(badge)
                                    .font(TerraceFont.uiBold(8))
                                    .foregroundStyle(badgeIsDone ? Color(hex: 0xFCF7EC) : theme.stampInk)
                                    .padding(.horizontal, 4.5)
                                    .padding(.vertical, 1.5)
                                    .background(badgeIsDone ? theme.sageBg : theme.stampBg, in: Capsule())
                                    .padding(.top, 5)
                                    .padding(.trailing, 6)
                            }
                        }
                        .background(archShape.fill(active ? theme.tabActiveBg : theme.tabBg))
                        .overlay(archShape.strokeBorder(active ? Color(hex: 0xFCF7EC, a: 0.24) : theme.tabBorder, lineWidth: 1.5))
                        .shadow(color: Color(hex: 0x140C10, a: active ? 0.24 : 0.16), radius: 7, x: 0, y: -2)
                    }
                    .buttonStyle(ArchTabButtonStyle())
                    .accessibilityAddTraits(active ? .isSelected : [])
                    .animation(reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.82), value: active)
                }
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: 440)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    // Flush-Docked Courtyard Blueprints Sheet (8 Handcrafted Modular Levels with 1–3 Star Mastery)
    private func levelsCard(bottomInset: CGFloat, isCompactSE: Bool, isCompactLandscape: Bool) -> some View {
        let sheetShape = UnevenRoundedRectangle(
            topLeadingRadius: 22,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: 22,
            style: .continuous
        )
        let bpSummary = coordinator.blueprintStats
        let progressMap = PersistenceManager.shared.blueprintProgress

        return VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center, spacing: 8) {
                Text("Courtyard Blueprints")
                    .font(TerraceFont.displayBold(isCompactSE ? 21 : 24))
                    .foregroundStyle(theme.paperInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("\(bpSummary.cleared)/\(BlueprintLevel.all.count) · \(bpSummary.stars)/\(bpSummary.maxStars)★")
                    .font(TerraceFont.uiBold(11))
                    .monospacedDigit()
                    .foregroundStyle(theme.accentText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(theme.paperWell, in: Capsule())

                Button {
                    coordinator.closeLevels()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(theme.paperInkSoft)
                        .frame(width: 34, height: 34)
                        .background(theme.paperWell, in: Circle())
                        .overlay(Circle().strokeBorder(theme.paperBorder, lineWidth: 1))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(-5)
                .accessibilityLabel("Close Blueprints")
            }

            Text("Handcrafted architectural foundations, wind gusts, twilight mist & balcony commissions.")
                .font(TerraceFont.uiMedium(11.5))
                .foregroundStyle(theme.paperInkSoft)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 8) {
                    ForEach(Array(BlueprintLevel.all.enumerated()), id: \.element.id) { idx, bp in
                        let rec = progressMap[bp.id]
                        let earnedStars = rec?.stars ?? 0
                        Button {
                            coordinator.startBlueprint(index: idx)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(alignment: .center, spacing: 6) {
                                    Text(bp.num)
                                        .font(TerraceFont.displayBold(13))
                                        .foregroundStyle(theme.accentText)
                                        .frame(width: 28, alignment: .leading)
                                    Text(bp.name)
                                        .font(TerraceFont.uiBold(14))
                                        .foregroundStyle(theme.paperInk)
                                        .lineLimit(1)
                                    Spacer()
                                    HStack(spacing: 2) {
                                        ForEach(1...3, id: \.self) { starIdx in
                                            Image(systemName: "star.fill")
                                                .font(.system(size: 11.5, weight: .bold))
                                                .foregroundStyle(starIdx <= earnedStars ? Color(hex: 0xD69B2E) : theme.paperInkSoft.opacity(0.22))
                                        }
                                    }
                                }

                                Text(bp.desc)
                                    .font(TerraceFont.uiMedium(11.5))
                                    .foregroundStyle(theme.paperInkSoft)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)

                                HStack(spacing: 5) {
                                    ForEach(bp.chips, id: \.self) { chip in
                                        Text(chip)
                                            .font(TerraceFont.uiSemi(10))
                                            .foregroundStyle(theme.paperInk)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3)
                                            .background(theme.paper, in: Capsule())
                                            .overlay(Capsule().strokeBorder(theme.paperBorder, lineWidth: 0.8))
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(theme.accentText)
                                }
                            }
                            .padding(11)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(earnedStars > 0 ? theme.paperMuted : theme.paperWell)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(earnedStars >= 3 ? Color(hex: 0xD69B2E, a: 0.55) : theme.paperBorder, lineWidth: earnedStars >= 3 ? 1.4 : 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
            .frame(maxHeight: isCompactLandscape ? 190 : (isCompactSE ? 340 : 440))

            Button("Done") { coordinator.closeLevels() }
                .buttonStyle(PaperStampButtonStyle(theme: theme, fullWidth: true))
                .padding(.top, 2)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.top, isCompactSE ? 15 : 20)
        .padding(.horizontal, isCompactSE ? 15 : 19)
        .padding(.bottom, max(isCompactSE ? 16 : 24, bottomInset + 10))
        .frame(maxWidth: isCompactLandscape ? 540 : 430)
        .background(sheetShape.fill(theme.paper))
        .overlay(
            sheetShape
                .strokeBorder(theme.paperRule, lineWidth: 1)
                .padding(.top, 7)
                .padding(.horizontal, 7)
        )
        .overlay(sheetShape.strokeBorder(theme.paperBorder, lineWidth: 1))
        .shadow(color: Color(hex: 0x120A0E, a: theme.isLight ? 0.16 : 0.38), radius: 18, x: 0, y: -6)
        .contentShape(Rectangle())
        .onTapGesture {}
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { coordinator.closeLevels() }
    }

    // Flush-Docked 2-Tab Courtyard Folio Stationery Sheet (Scrollable on SE + Styles, Pure, Name, Audio/A11y)
    private func guideCard(bottomInset: CGFloat, isCompactSE: Bool, isCompactLandscape: Bool) -> some View {
        let sheetShape = UnevenRoundedRectangle(
            topLeadingRadius: 22,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: 22,
            style: .continuous
        )
        let isPeeking = coordinator.previewStyleId != nil
        let todayCad = DailyCadenceConfig.today()
        let dailyShift = (5 - todayCad.archPeriod) * 2

        return VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center, spacing: 8) {
                Text(coordinator.folioTab == 0 ? "Courtyard Folio" : "Field Guide")
                    .font(TerraceFont.displayBold(isCompactSE ? 22 : 25))
                    .foregroundStyle(theme.paperInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "laurel.leading")
                    Text("\(coordinator.totalLaurels)")
                        .monospacedDigit()
                    Image(systemName: "laurel.trailing")
                }
                .font(TerraceFont.uiBold(12))
                .foregroundStyle(theme.accentText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(theme.paperWell, in: Capsule())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(coordinator.totalLaurels == 1 ? "1 Laurel earned" : "\(coordinator.totalLaurels) Laurels earned")

                Button {
                    coordinator.closeGuide()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(theme.paperInkSoft)
                        .frame(width: 34, height: 34)
                        .background(theme.paperWell, in: Circle())
                        .overlay(Circle().strokeBorder(theme.paperBorder, lineWidth: 1))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(-5)
                .accessibilityLabel("Close Folio")
            }

            if !isPeeking {
                Text("Monument/Pure 25/50/85/135, Daily \(22 + dailyShift)/\(42 + dailyShift)/\(75 + dailyShift)/\(115 + dailyShift), Rush 80/140/220/300")
                    .font(TerraceFont.uiMedium(10))
                    .foregroundStyle(theme.paperInkSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)

                HStack(spacing: 6) {
                    folioTabPill(title: "Styles (\(coordinator.unlockedStyleIds.count)/\(ArchitecturalStyle.all.count))", index: 0)
                    folioTabPill(title: "Field Guide", index: 1)
                }
            }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 10) {
                    if coordinator.folioTab == 0 {
                        if coordinator.unlockedStyleIds.count < ArchitecturalStyle.all.count {
                            Text("Tap a locked stone to preview on the courtyard.")
                                .font(TerraceFont.uiMedium(10.5))
                                .foregroundStyle(theme.paperInkSoft)
                        }
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                            ForEach(ArchitecturalStyle.all) { style in
                                let unlocked = coordinator.unlockedStyleIds.contains(style.id)
                                let equipped = coordinator.activeStyleId == style.id
                                let previewing = coordinator.previewStyleId == style.id
                                let swatchIndices = [0, 1, 3, 4].filter { $0 < style.stops.count }
                                Button {
                                    if unlocked { coordinator.equipStyle(style.id) }
                                    else { coordinator.previewLockedStyle(style.id) }
                                } label: {
                                    VStack(alignment: .leading, spacing: 5) {
                                        HStack(spacing: 3) {
                                            ForEach(swatchIndices, id: \.self) { idx in
                                                let st = style.stops[idx]
                                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                    .fill(hslColor(h: st.h, s: st.s, l: st.l))
                                                    .frame(height: 11)
                                            }
                                        }
                                        .opacity(unlocked || previewing ? 1.0 : 0.82)
                                        HStack(spacing: 4) {
                                            Text(style.name)
                                                .font(TerraceFont.uiBold(11.5))
                                                .foregroundStyle(unlocked || previewing ? theme.paperInk : theme.paperInkSoft)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.84)
                                            Spacer(minLength: 2)
                                            if equipped {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(theme.sageRing)
                                                    .accessibilityHidden(true)
                                            } else if !unlocked {
                                                Image(systemName: previewing ? "eye.fill" : "lock.fill")
                                                    .font(.system(size: 10))
                                                    .foregroundStyle(previewing ? theme.accentText : theme.paperInkSoft)
                                                    .accessibilityHidden(true)
                                            }
                                        }
                                        Text(equipped ? "Equipped" : (previewing ? "Preview — \(style.hint)" : (unlocked ? "Tap to equip" : style.hint)))
                                            .font(TerraceFont.uiMedium(10))
                                            .foregroundStyle(previewing ? theme.accentText : theme.paperInkSoft)
                                            .lineLimit(2)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .padding(9)
                                    .frame(minHeight: 72, alignment: .topLeading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(equipped || previewing ? theme.paperMuted : theme.paperWell)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(previewing ? theme.stampBg : (equipped ? theme.sageRing : theme.paperBorder), lineWidth: (equipped || previewing) ? 1.8 : 1)
                                    )
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits((equipped || previewing) ? .isSelected : [])
                                .accessibilityHint(unlocked ? (equipped ? "Currently equipped" : "Equips this stone palette") : (previewing ? "Hides locked preview" : "Previews locked stone palette on the courtyard"))
                            }
                        }

                        Button {
                            coordinator.toggleMonumentZen()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Monument Calm Flow (Zen)")
                                        .font(TerraceFont.uiBold(12.5))
                                        .foregroundStyle(theme.paperInk)
                                    Text("No-fail stacking, pause anytime to finish")
                                        .font(TerraceFont.uiMedium(10.5))
                                        .foregroundStyle(theme.paperInkSoft)
                                }
                                Spacer()
                                Image(systemName: coordinator.monumentZen ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(coordinator.monumentZen ? theme.sageRing : theme.paperInkSoft)
                                    .accessibilityHidden(true)
                            }
                            .frame(minHeight: 44)
                            .padding(.top, 8)
                            .padding(.bottom, 4)
                            .contentShape(Rectangle())
                            .overlay(alignment: .top) {
                                Rectangle().fill(theme.paperRule).frame(height: 1)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(coordinator.monumentZen ? "On" : "Off")

                        Button {
                            coordinator.toggleMonumentPure()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Pure Precision Mode")
                                        .font(TerraceFont.uiBold(12.5))
                                        .foregroundStyle(theme.paperInk)
                                    Text("No arches, tighter windows past floor 25")
                                        .font(TerraceFont.uiMedium(10.5))
                                        .foregroundStyle(theme.paperInkSoft)
                                }
                                Spacer()
                                Image(systemName: coordinator.monumentPure ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(coordinator.monumentPure ? theme.sageRing : theme.paperInkSoft)
                                    .accessibilityHidden(true)
                            }
                            .frame(minHeight: 44)
                            .padding(.top, 8)
                            .padding(.bottom, 4)
                            .contentShape(Rectangle())
                            .overlay(alignment: .top) {
                                Rectangle().fill(theme.paperRule).frame(height: 1)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(coordinator.monumentPure ? "On" : "Off")

                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Challenge Name")
                                    .font(TerraceFont.uiBold(11.5))
                                    .foregroundStyle(theme.paperInk)
                                Text("Shown on shared banners")
                                    .font(TerraceFont.uiMedium(9.5))
                                    .foregroundStyle(theme.paperInkSoft)
                            }
                            TextField("Optional (e.g. Claire)", text: Binding(
                                get: { coordinator.playerNickname },
                                set: { coordinator.updatePlayerNickname($0) }
                            ))
                            .font(TerraceFont.uiMedium(13))
                            .foregroundStyle(theme.paperInk)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled(true)
                            .submitLabel(.done)
                            .onSubmit { rootFocused = true }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 7)
                            .frame(minHeight: 44)
                            .background(theme.paper, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(theme.paperBorder, lineWidth: 1))
                            .accessibilityLabel("Challenge Name")
                        }
                        .padding(.top, 10)
                        .padding(.bottom, 4)
                        .overlay(alignment: .top) {
                            Rectangle().fill(theme.paperRule).frame(height: 1)
                        }

                        let folioAmbTitle: String = !coordinator.ambienceEnabled
                            ? "Ambience: Off"
                            : (coordinator.isMuted ? "Ambience (Muted)" : "Ambience: On")
                        let folioAmbVal: String = !coordinator.ambienceEnabled
                            ? "Off"
                            : (coordinator.isMuted ? "On, muted" : "On")
                        let folioCols = Array(
                            repeating: GridItem(.flexible(), spacing: 6),
                            count: isCompactLandscape
                                ? (HapticsManager.shared.supportsHaptics ? 4 : 3)
                                : (HapticsManager.shared.supportsHaptics ? 2 : 3)
                        )
                        LazyVGrid(columns: folioCols, spacing: 6) {
                            miniToggleChip(title: coordinator.isMuted ? "Sound: Off" : "Sound: On", active: !coordinator.isMuted) {
                                coordinator.toggleMute()
                            }
                            miniToggleChip(
                                title: folioAmbTitle,
                                active: coordinator.ambienceEnabled && !coordinator.isMuted,
                                customLabel: "Ambience",
                                customValue: folioAmbVal
                            ) {
                                coordinator.toggleAmbience()
                            }
                            if HapticsManager.shared.supportsHaptics {
                                miniToggleChip(title: coordinator.hapticsEnabled ? "Haptics: On" : "Haptics: Off", active: coordinator.hapticsEnabled) {
                                    coordinator.toggleHaptics()
                                }
                            }
                            miniToggleChip(title: coordinator.shapesEnabled ? "Icon Cues: On" : "Icon Cues: Off", active: coordinator.shapesEnabled) {
                                coordinator.toggleShapes()
                            }
                        }

                        Button {
                            coordinator.toggleICloudSync()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("iCloud Progress Sync")
                                        .font(TerraceFont.uiBold(12))
                                        .foregroundStyle(theme.paperInk)
                                    Text("Sync best scores, styles & skyline across your devices")
                                        .font(TerraceFont.uiMedium(10))
                                        .foregroundStyle(theme.paperInkSoft)
                                }
                                Spacer()
                                Image(systemName: coordinator.iCloudSyncEnabled ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(coordinator.iCloudSyncEnabled ? theme.sageRing : theme.paperInkSoft)
                                    .accessibilityHidden(true)
                            }
                            .frame(minHeight: 44)
                            .padding(.top, 8)
                            .padding(.bottom, 4)
                            .contentShape(Rectangle())
                            .overlay(alignment: .top) {
                                Rectangle().fill(theme.paperRule).frame(height: 1)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(coordinator.iCloudSyncEnabled ? "On" : "Off")
                    } else {
                        VStack(alignment: .leading, spacing: 9) {
                            guideRow(icon: "hand.tap.fill", title: "Core Controls", detail: "Tap anywhere to drop each gliding stone slab onto the tower. Overhangs are trimmed away — clean alignment builds your monument higher.")
                            guideRow(icon: "flame.fill", title: "Hot Drops & Golden Hour", detail: "Land a Perfect or Balcony on the first pass for ×2. Chain 3+ for ×3 Sunlit Rhythm and 6+ for ×4 Golden Hour.")
                            guideRow(icon: "leaf.fill", title: "Pale Arches & Sun-Span", detail: "Tap off-center into the balcony zone to bloom a balcony without breaking streaks. Anchor the next slab cleanly to widen +8.")
                            guideRow(icon: "rectangle.split.2x1.fill", title: "Double-Loggia Arches", detail: "From story 13 onward, back-to-back Arches let you Hot-Drop opposite flanks for an immediate Sun-Span widen!")
                            guideRow(icon: "building.columns.fill", title: "Gilded Keystones", detail: "Every 10th story widens your courtyard stone (and in Rush 25 grants +2 Frenzy charge on first pass, or +1.8s while in Frenzy).")
                            guideRow(icon: "hourglass", title: "Rush 25 Frenzy, Solar Fever & Final Bell", detail: "Chain 3 First-Pass Perfects or center Coral Fiesta for ×3 Frenzy; center Freeze or Fiesta during Frenzy for ×4/×8 Solar Fever, and land a Perfect on the Final Bell for +8!")
                        }
                        .padding(.top, 2)

                        Text("100% offline, zero tracking. Daily Streak keeps a 1-day Siesta Grace after earning today's Olive Laurel.")
                            .font(TerraceFont.uiMedium(10.5))
                            .foregroundStyle(theme.paperInkSoft)
                            .padding(.top, 2)

                        HStack(spacing: 12) {
                            Button {
                                showPrivacySheet = true
                            } label: {
                                Text("Privacy Policy")
                                    .frame(minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .font(TerraceFont.uiSemi(11))
                            .foregroundStyle(theme.accentText)
                            .buttonStyle(.plain)

                            Button {
                                if let url = URL(string: "https://tafokints.github.io/terrace/support.html") {
                                    openURL(url) { accepted in
                                        if !accepted {
                                            UIPasteboard.general.string = "https://tafokints.github.io/terrace/support.html"
                                            showSupportAlert = true
                                        }
                                    }
                                } else {
                                    UIPasteboard.general.string = "https://tafokints.github.io/terrace/support.html"
                                    showSupportAlert = true
                                }
                            } label: {
                                Text("Support")
                                    .frame(minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .font(TerraceFont.uiSemi(11))
                            .foregroundStyle(theme.accentText)
                            .buttonStyle(.plain)

                            Spacer()

                            Button {
                                showResetConfirm = true
                            } label: {
                                Text("Reset Local Data")
                                    .frame(minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .font(TerraceFont.uiSemi(11))
                            .foregroundStyle(theme.destructiveText)
                            .buttonStyle(.plain)
                            .confirmationDialog(
                                "Reset all local TERRACE data?",
                                isPresented: $showResetConfirm,
                                titleVisibility: .visible
                            ) {
                                Button("Reset Local Data", role: .destructive) {
                                    coordinator.resetAllLocalData()
                                }
                                Button("Cancel", role: .cancel) {}
                            } message: {
                                Text("Clears local best scores, daily streaks, unlocked styles, and saved runs on this device, and pauses iCloud Sync so cloud data does not return.")
                            }
                        }
                        .padding(.top, 2)
                    }
                }
            }
            .id(coordinator.folioTab)
            .scrollDismissesKeyboard(.interactively)
            .frame(maxHeight: isPeeking ? (isCompactLandscape ? 120 : (isCompactSE ? 150 : 185)) : (isCompactLandscape ? 185 : (isCompactSE ? 320 : 410)))

            Button("Done") { coordinator.closeGuide() }
                .buttonStyle(PaperStampButtonStyle(theme: theme, fullWidth: true))
                .padding(.top, 2)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.top, isCompactSE ? 15 : 20)
        .padding(.horizontal, isCompactSE ? 15 : 19)
        .padding(.bottom, max(isCompactSE ? 16 : 24, bottomInset + 10))
        .frame(maxWidth: isCompactLandscape ? 540 : 430)
        .background(sheetShape.fill(theme.paper))
        .overlay(
            sheetShape
                .strokeBorder(theme.paperRule, lineWidth: 1)
                .padding(.top, 7)
                .padding(.horizontal, 7)
        )
        .overlay(sheetShape.strokeBorder(theme.paperBorder, lineWidth: 1))
        .shadow(color: Color(hex: 0x120A0E, a: theme.isLight ? 0.16 : 0.38), radius: 18, x: 0, y: -6)
        .contentShape(Rectangle())
        .onTapGesture {}
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { coordinator.closeGuide() }
    }

    private func miniToggleChip(title: String, active: Bool, neutral: Bool = false, customLabel: String? = nil, customValue: String? = nil, action: @escaping @MainActor () -> Void) -> some View {
        let parts = title.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
        let a11yLabel = customLabel ?? (parts.count == 2 ? parts[0] : title)
        let a11yVal = customValue ?? (parts.count == 2 ? parts[1] : (neutral ? "" : (active ? "On" : "Off")))
        return Button(action: action) {
            Text(title)
                .font(TerraceFont.uiBold(11))
                .foregroundStyle((active && !neutral) ? Color(hex: 0xFCF7EC) : (neutral ? theme.paperInk : theme.paperInkSoft))
                .lineLimit(1)
                .minimumScaleFactor(0.80)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.horizontal, 4)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill((active && !neutral) ? theme.sageBg : theme.paperWell)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder((active && !neutral) ? Color(hex: 0xFCF7EC, a: 0.20) : theme.paperBorder, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(a11yLabel)
        .accessibilityValue(a11yVal)
    }

    private func folioTabPill(title: String, index: Int) -> some View {
        let active = coordinator.folioTab == index
        return Button {
            coordinator.setFolioTab(index)
            if index != 0 { rootFocused = true }
        } label: {
            Text(title)
                .font(active ? TerraceFont.uiBold(12) : TerraceFont.uiSemi(12))
                .foregroundStyle(active ? Color(hex: 0xFCF7EC) : theme.paperInkSoft)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(active ? theme.sageBg : theme.paperWell)
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private func hslColor(h: CGFloat, s: CGFloat, l: CGFloat) -> Color {
        let s1 = Double(s) / 100.0
        let l1 = Double(l) / 100.0
        let v = l1 + s1 * min(l1, 1.0 - l1)
        let sv = v <= 0.0001 ? 0.0 : 2.0 * (1.0 - l1 / v)
        return Color(hue: Double(h) / 360.0, saturation: max(0, min(1, sv)), brightness: max(0, min(1, v)))
    }

    private func guideRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(theme.accentText)
                .frame(width: 22, height: 22)
                .background(theme.paperWell, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(TerraceFont.uiBold(13))
                    .foregroundStyle(theme.paperInk)
                Text(detail)
                    .font(TerraceFont.uiMedium(12))
                    .foregroundStyle(theme.paperInkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // Flush-Docked Pause Bookplate Stationery Card with Quick Toggles & Zen 1-Story Finish
    private func pauseCard(bottomInset: CGFloat, isCompactSE: Bool, isCompactLandscape: Bool) -> some View {
        let sheetShape = UnevenRoundedRectangle(
            topLeadingRadius: 22,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: 22,
            style: .continuous
        )
        let cfg = coordinator.activeRunConfig
        let isRush = cfg.rushSeconds > 0
        let isSprint = cfg.isSprint
        let isLevel = cfg.isLevel
        let minFinishStories = coordinator.mode == .zen ? 1 : 4
        let pauseStatus: String = (isRush || isSprint)
            ? "Timed run paused"
            : (isLevel ? "Blueprint paused" : (coordinator.scene.lastPauseDidSave ? "Paused, progress saved" : "Paused"))
        let pauseBadge: String = {
            if isRush {
                return "\(coordinator.score) \(coordinator.score == 1 ? "pt" : "pts") / \(coordinator.buzzerActive ? "Final Bell" : String(format: "%.1fs", max(0, coordinator.timeLeft)))"
            }
            if isSprint {
                return "\(coordinator.stories)/\(cfg.targetStories)F · \(String(format: "%.2fs", coordinator.sprintElapsed))"
            }
            if isLevel {
                return "\(coordinator.stories)/\(cfg.targetStories)F"
            }
            return "\(coordinator.score) \(coordinator.score == 1 ? "pt" : "pts")"
        }()
        let ambTitle: String = !coordinator.ambienceEnabled
            ? "Ambience: Off"
            : (coordinator.isMuted ? "Ambience (Muted)" : "Ambience: On")
        let ambVal: String = !coordinator.ambienceEnabled
            ? "Off"
            : (coordinator.isMuted ? "On, muted" : "On")

        let cardBody = VStack(alignment: .leading, spacing: isCompactLandscape ? 9 : (isCompactSE ? 11 : 14)) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline) {
                    Text(cfg.label)
                        .font(TerraceFont.displayBold(isCompactSE ? 22 : 25))
                        .foregroundStyle(theme.paperInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Text(pauseBadge)
                        .font(TerraceFont.uiBold(14))
                        .monospacedDigit()
                        .foregroundStyle(theme.paperInkSoft)
                }
                Text(pauseStatus)
                    .font(TerraceFont.uiMedium(12.5))
                    .foregroundStyle(theme.paperInkSoft)
            }

            let toggleCols = Array(
                repeating: GridItem(.flexible(), spacing: 6),
                count: isCompactLandscape
                    ? (HapticsManager.shared.supportsHaptics ? 4 : 3)
                    : (HapticsManager.shared.supportsHaptics ? 2 : 3)
            )
            LazyVGrid(columns: toggleCols, spacing: 6) {
                miniToggleChip(title: coordinator.isMuted ? "Sound: Off" : "Sound: On", active: !coordinator.isMuted) {
                    coordinator.toggleMute()
                }
                miniToggleChip(
                    title: theme.isLight ? "Morning" : "Dusk",
                    active: false,
                    neutral: true,
                    customLabel: theme.isLight ? "Morning, switch to Dusk theme" : "Dusk, switch to Morning theme",
                    customValue: ""
                ) {
                    coordinator.toggleTheme(currentLight: theme.isLight)
                }
                miniToggleChip(
                    title: ambTitle,
                    active: coordinator.ambienceEnabled && !coordinator.isMuted,
                    customLabel: "Ambience",
                    customValue: ambVal
                ) {
                    coordinator.toggleAmbience()
                }
                if HapticsManager.shared.supportsHaptics {
                    miniToggleChip(title: coordinator.hapticsEnabled ? "Haptics: On" : "Haptics: Off", active: coordinator.hapticsEnabled) {
                        coordinator.toggleHaptics()
                    }
                }
            }

            Button("Resume") { coordinator.resumeGame() }
                .buttonStyle(PaperStampButtonStyle(theme: theme, fullWidth: true))

            if !isRush && !isSprint && !isLevel && coordinator.stories >= minFinishStories {
                Button("Finish & Save Monument") { coordinator.finishMonument() }
                    .buttonStyle(PaperTicketButtonStyle(theme: theme))
            }

            HStack(spacing: 8) {
                Button { coordinator.startGame() } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.counterclockwise").font(.system(size: 13, weight: .bold))
                        Text("Restart")
                    }
                }
                .buttonStyle(PaperTicketButtonStyle(theme: theme))

                Button { coordinator.showMenu() } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "square.grid.2x2.fill").font(.system(size: 12, weight: .bold))
                        Text("Modes")
                    }
                }
                .buttonStyle(PaperTicketButtonStyle(theme: theme))
            }
        }

        return ViewThatFits(in: .vertical) {
            cardBody
            ScrollView(.vertical, showsIndicators: false) {
                cardBody
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .frame(maxHeight: isCompactLandscape ? 320 : 520)
        .padding(.top, isCompactSE ? 17 : 22)
        .padding(.horizontal, isCompactSE ? 16 : 20)
        .padding(.bottom, max(isCompactSE ? 18 : 24, bottomInset + 10))
        .frame(maxWidth: isCompactLandscape ? 524 : 430)
        .background(sheetShape.fill(theme.paper))
        .overlay(
            sheetShape
                .strokeBorder(theme.paperRule, lineWidth: 1)
                .padding(.top, 7)
                .padding(.horizontal, 7)
        )
        .overlay(sheetShape.strokeBorder(theme.paperBorder, lineWidth: 1))
        .shadow(color: Color(hex: 0x120A0E, a: theme.isLight ? 0.16 : 0.38), radius: 18, x: 0, y: -6)
        .contentShape(Rectangle())
        .onTapGesture {}
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { coordinator.resumeGame() }
    }

    // Flush-Docked Mediterranean Postcard Game Over Stationery Sheet (Adaptive ViewThatFits — compact on iPad, scrollable on SE)
    private func gameOverCard(bottomInset: CGFloat, isCompactSE: Bool, isCompactLandscape: Bool, proxyHeight: CGFloat) -> some View {
        let sheetShape = UnevenRoundedRectangle(
            topLeadingRadius: 22,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: 22,
            style: .continuous
        )
        let cfg = coordinator.activeRunConfig
        let isRush = coordinator.mode == .rush
        let isSprint = coordinator.mode == .timeattack
        let isLevel = coordinator.mode == .level
        let isZen = coordinator.mode == .zen
        let activeBp = cfg.blueprint
        let nextBp: BlueprintLevel? = (isLevel && coordinator.activeBlueprintIndex + 1 < BlueprintLevel.all.count)
            ? BlueprintLevel.all[coordinator.activeBlueprintIndex + 1]
            : nil
        let runDailyDate = coordinator.scene.currentDailyDateKey
        let isTodayDaily = DailyRNG.isDailyStreakDate(runDailyDate)
        let rivalActive = coordinator.isRivalActive && !isSprint && !isLevel
        let rivalBeaten = coordinator.isRivalBeaten && !isSprint && !isLevel
        let rivalWho = coordinator.beatBy.isEmpty ? "\(coordinator.beatTarget)" : coordinator.beatBy
        let rivalStampWho = String(rivalWho.prefix(8)).uppercased()
        let liveRushEval = isRush ? RushMedal.evaluate(score: coordinator.displayedGoScore) : nil
        let finalRushEval = isRush ? RushMedal.evaluate(score: coordinator.score) : nil
        let sprintMedal = isSprint && coordinator.sprintCompleted ? TimeAttackMedal.evaluate(seconds: coordinator.sprintElapsed) : nil
        let nextSprintMedal = isSprint && coordinator.sprintCompleted ? TimeAttackMedal.nextFaster(than: coordinator.sprintElapsed) : nil
        let nextTier = MonumentTier.next(for: coordinator.stories)
        let diffBest = coordinator.runStartBest > 0 ? (coordinator.score - coordinator.runStartBest) : 0
        let nearBestMargin = max(4, Int(round(Double(coordinator.runStartBest) * 0.08)))
        let isNearBest = !isZen && !isSprint && !isLevel && !rivalActive && coordinator.runStartBest > 0 && diffBest < 0 && abs(diffBest) <= nearBestMargin
        let rivalDiff = rivalActive ? (coordinator.score - coordinator.beatTarget) : 0
        let rivalNeed = rivalActive && rivalDiff <= 0 ? (abs(rivalDiff) + 1) : 0
        let isFirstRun = coordinator.runStartBest == 0 && coordinator.stories > 0 && coordinator.mode != .daily && !isRush && !isZen && !isSprint && !isLevel && !rivalActive
        let shortFirstRun = isFirstRun && coordinator.stories < 8 && coordinator.mode == .monument && PersistenceManager.shared.bestScore(for: .rush) == 0
        let todayDateKey = DailyRNG.dateKey()
        let tryDailyFallback = !shortFirstRun && isFirstRun && coordinator.stories < 8 && coordinator.mode != .daily && !isZen && !isSprint && !isLevel && !rivalActive && PersistenceManager.shared.bestScore(for: .daily, dateKey: todayDateKey) == 0
        let allowNewBestStamp = coordinator.isNewBest && !(rivalActive && !rivalBeaten) && !isZen && !isSprint && !isLevel
        let earnedLaurelName: String? = (!isRush && !isZen && !isSprint && !isLevel && coordinator.runLaurelRank > 0 && coordinator.runLaurelRank < LaurelRank.names.count)
            ? LaurelRank.names[coordinator.runLaurelRank]
            : nil
        let retryLabel: String = {
            if isSprint { return "Sprint Again" }
            if isLevel { return coordinator.levelWon ? "Replay Level" : "Retry Level" }
            if isZen { return "Build Again" }
            if rivalNeed > 0 && rivalNeed <= 10 {
                return "Retry (\(rivalNeed) \(rivalNeed == 1 ? "pt" : "pts") to Beat)"
            }
            if isNearBest {
                return "Retry (\(abs(diffBest)) \(abs(diffBest) == 1 ? "pt" : "pts") to Best)"
            }
            if !isRush, let nt = nextTier, nt.remaining <= 2 {
                return "Retry (\(nt.remaining) to \(nt.name))"
            }
            if let nxtMedal = finalRushEval?.next, (nxtMedal.min - coordinator.score) <= 16 {
                return "Retry (\(nxtMedal.min - coordinator.score) to \(nxtMedal.short.isEmpty ? nxtMedal.name : nxtMedal.short))"
            }
            return "Play Again"
        }()

        let metricsBody = VStack(alignment: .leading, spacing: isCompactSE ? 8 : 10) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    if isSprint {
                        Text(sprintMedal?.name ?? "Incomplete Sprint")
                            .font(TerraceFont.displayItalic(isCompactSE ? 18.5 : 20))
                            .foregroundStyle(theme.accentText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                            .accessibilityAddTraits(.isHeader)

                        if coordinator.sprintCompleted {
                            if let nxt = nextSprintMedal {
                                let rem = max(0.01, coordinator.sprintElapsed - nxt.maxSeconds)
                                Text(String(format: "%.2fs faster for %@", rem, nxt.name))
                                    .font(TerraceFont.uiMedium(11.5))
                                    .foregroundStyle(theme.paperInkSoft)
                                    .lineLimit(1)
                            } else {
                                Text("Fastest Courtyard Crown Achieved!")
                                    .font(TerraceFont.uiMedium(11.5))
                                    .foregroundStyle(theme.paperInkSoft)
                                    .lineLimit(1)
                            }
                        } else {
                            Text("Reached \(coordinator.stories) of \(cfg.targetStories) stories")
                                .font(TerraceFont.uiMedium(11.5))
                                .foregroundStyle(theme.paperInkSoft)
                                .lineLimit(1)
                        }

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(coordinator.sprintCompleted ? String(format: "%.2fs", coordinator.sprintElapsed) : "\(coordinator.stories)/\(cfg.targetStories)")
                                .font(TerraceFont.displayBold(isCompactSE ? 38 : 46))
                                .monospacedDigit()
                                .foregroundStyle(theme.paperInk)
                            Text(coordinator.sprintCompleted ? "20F" : "stories")
                                .font(TerraceFont.uiSemi(13))
                                .foregroundStyle(theme.paperInkSoft)
                        }

                        if coordinator.sprintCompleted && coordinator.bestSprintTime > 0 {
                            let pb = coordinator.bestSprintTime
                            let deltaTxt = coordinator.isNewBest
                                ? "New Personal Best!"
                                : String(format: "+%.2fs vs PB (%.2fs)", max(0, coordinator.sprintElapsed - pb), pb)
                            Text(deltaTxt)
                                .font(TerraceFont.uiBold(12))
                                .monospacedDigit()
                                .foregroundStyle(coordinator.isNewBest ? (theme.isLight ? theme.sageBg : Color(hex: 0x8CC28E)) : theme.paperInkSoft)
                        }
                    } else if isLevel, let bp = activeBp {
                        Text("\(bp.num). \(bp.name)")
                            .font(TerraceFont.displayItalic(isCompactSE ? 18.5 : 20))
                            .foregroundStyle(theme.accentText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                            .accessibilityAddTraits(.isHeader)

                        if coordinator.levelWon {
                            HStack(spacing: 5) {
                                ForEach(1...3, id: \.self) { starIdx in
                                    Image(systemName: "star.fill")
                                        .font(.system(size: isCompactSE ? 20 : 24, weight: .bold))
                                        .foregroundStyle(starIdx <= coordinator.levelStars ? Color(hex: 0xD69B2E) : theme.paperInkSoft.opacity(0.22))
                                }
                            }
                            .padding(.vertical, 3)

                            let starHint: String = {
                                if coordinator.levelStars >= 3 { return "3★ Mastery Complete!" }
                                if coordinator.levelStars == 2 { return "3★ goal: \(bp.star3Hint)" }
                                return "2★ goal: \(bp.star2Hint) · 3★: \(bp.star3Hint)"
                            }()
                            Text(starHint)
                                .font(TerraceFont.uiSemi(11.5))
                                .foregroundStyle(theme.paperInkSoft)
                                .lineLimit(2)
                        } else {
                            Text(coordinator.levelFailReason ?? "Reached \(coordinator.stories) of \(bp.targetStories) stories")
                                .font(TerraceFont.uiSemi(12))
                                .foregroundStyle(theme.accentText)
                                .lineLimit(2)

                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text("\(coordinator.stories)/\(bp.targetStories)")
                                    .font(TerraceFont.displayBold(isCompactSE ? 38 : 44))
                                    .monospacedDigit()
                                    .foregroundStyle(theme.paperInk)
                                Text("stories")
                                    .font(TerraceFont.uiSemi(13))
                                    .foregroundStyle(theme.paperInkSoft)
                            }
                        }

                        if coordinator.levelWon && bp.timeLimit > 0 {
                            Text(String(format: "Finished in %.2fs (limit %.0fs)", coordinator.sprintElapsed, bp.timeLimit))
                                .font(TerraceFont.uiBold(12))
                                .monospacedDigit()
                                .foregroundStyle(theme.isLight ? theme.sageBg : Color(hex: 0x8CC28E))
                        }
                    } else {
                        Text(isRush ? coordinator.liveRushMedalName : "The \(MonumentTier.name(for: coordinator.stories))")
                            .font(TerraceFont.displayItalic(isCompactSE ? 18.5 : 20))
                            .foregroundStyle(theme.accentText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                            .accessibilityAddTraits(.isHeader)

                        if isRush, let nxt = liveRushEval?.next {
                            let rem = max(1, nxt.min - coordinator.displayedGoScore)
                            Text("\(rem) \(rem == 1 ? "pt" : "pts") to \(nxt.name)")
                                .font(TerraceFont.uiMedium(11.5))
                                .foregroundStyle(theme.paperInkSoft)
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)
                        } else if isRush && coordinator.displayedGoScore >= 300 {
                            Text("Top Courtyard Crown Achieved")
                                .font(TerraceFont.uiMedium(11.5))
                                .foregroundStyle(theme.paperInkSoft)
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)
                        } else if !isRush && !isZen, let nt = nextTier {
                            Text("\(ResultCardBuilder.plural(nt.remaining, "more story", "more stories")) to The \(nt.name)")
                                .font(TerraceFont.uiMedium(11.5))
                                .foregroundStyle(theme.paperInkSoft)
                                .lineLimit(1)
                                .minimumScaleFactor(0.76)
                        }

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(coordinator.displayedGoScore)")
                                .font(TerraceFont.displayBold(isCompactSE ? 40 : 48))
                                .monospacedDigit()
                                .foregroundStyle(theme.paperInk)
                                .contentTransition(reduceMotion ? .identity : .numericText())
                                .animation(reduceMotion ? nil : .spring(response: 0.20, dampingFraction: 0.78), value: coordinator.displayedGoScore)
                            Text(coordinator.displayedGoScore == 1 ? "pt" : "pts")
                                .font(TerraceFont.uiSemi(13))
                                .foregroundStyle(theme.paperInkSoft)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(coordinator.displayedGoScore) \(coordinator.displayedGoScore == 1 ? "point" : "points")")

                        if coordinator.tallyComplete {
                            if rivalActive {
                                let deltaColor: Color = rivalBeaten
                                    ? (theme.isLight ? theme.sageBg : Color(hex: 0x8CC28E))
                                    : (rivalNeed <= 10 ? (theme.isLight ? Color(hex: 0xA64A17) : Color(hex: 0xF3C46B)) : theme.paperInkSoft)
                                let txt = rivalBeaten
                                    ? "Beat \(rivalWho) (+\(rivalDiff))!"
                                    : (rivalDiff == 0 ? "Tied \(rivalWho) (1 pt to win)" : "\(rivalNeed) \(rivalNeed == 1 ? "pt" : "pts") to beat \(rivalWho)")
                                Text(txt)
                                    .font(TerraceFont.uiBold(12))
                                    .monospacedDigit()
                                    .foregroundStyle(deltaColor)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.84)
                            } else if !isZen && coordinator.runStartBest > 0 {
                                let deltaColor: Color = diffBest > 0
                                    ? (theme.isLight ? theme.sageBg : Color(hex: 0x8CC28E))
                                    : (isNearBest ? (theme.isLight ? Color(hex: 0xA64A17) : Color(hex: 0xF3C46B)) : theme.paperInkSoft)
                                Text(diffBest > 0 ? "+\(diffBest) vs best" : (diffBest == 0 ? "tied best" : "\u{2212}\(abs(diffBest)) from best"))
                                    .font(TerraceFont.uiBold(12))
                                    .monospacedDigit()
                                    .foregroundStyle(deltaColor)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.84)
                            }
                        }
                    }
                }

                Spacer(minLength: 4)

                // True Scalloped Postage Stamp (waits for Rush tally before slamming!)
                if isSprint && coordinator.sprintCompleted {
                    PostageStampView(
                        text: coordinator.isNewBest ? "NEW PB" : "20F\nDONE",
                        bg: coordinator.isNewBest ? theme.sageBg : theme.aegeanBg,
                        angle: 2,
                        ready: coordinator.tallyComplete
                    )
                } else if isLevel && coordinator.levelWon {
                    PostageStampView(
                        text: "CLEARED",
                        bg: theme.sageBg,
                        angle: 2,
                        ready: coordinator.tallyComplete
                    )
                } else if rivalBeaten {
                    PostageStampView(
                        text: "BEAT\n\(rivalStampWho)!",
                        bg: theme.sageBg,
                        angle: 2,
                        ready: coordinator.tallyComplete
                    )
                } else if isFirstRun {
                    PostageStampView(
                        text: "FIRST\nTOWER",
                        bg: theme.aegeanBg,
                        angle: -2,
                        ready: coordinator.tallyComplete
                    )
                } else if allowNewBestStamp {
                    PostageStampView(
                        text: coordinator.mode == .daily ? "DAILY #\(DailyRNG.puzzleNumber(for: runDailyDate))\nBEST" : "NEW BEST",
                        bg: theme.sageBg,
                        angle: 2,
                        ready: coordinator.tallyComplete
                    )
                } else if coordinator.mode == .daily {
                    PostageStampView(
                        text: "DAILY #\(DailyRNG.puzzleNumber(for: runDailyDate))",
                        bg: theme.aegeanBg,
                        angle: -2,
                        ready: coordinator.tallyComplete
                    )
                }
            }

            // Earned Laurel + Daily Siesta Grace indicator pills (wrap cleanly on compact widths / large Dynamic Type)
            if earnedLaurelName != nil || (coordinator.mode == .daily && coordinator.siestaGraceArmed) {
                let pills = Group {
                    if let laurel = earnedLaurelName {
                        let laurelText = coordinator.earnedNewLaurel ? "New Laurel — \(laurel)" : laurel
                        HStack(spacing: 4) {
                            Image(systemName: "laurel.leading")
                            Text(laurelText)
                                .lineLimit(1)
                                .minimumScaleFactor(0.84)
                            Image(systemName: "laurel.trailing")
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .font(TerraceFont.uiBold(11))
                        .foregroundStyle(theme.accentText)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(theme.paperWell, in: Capsule())
                        .overlay(Capsule().strokeBorder(theme.accentText.opacity(0.42), lineWidth: 1))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(coordinator.earnedNewLaurel ? "New Laurel earned: \(laurel)" : "Laurel earned: \(laurel)")
                    }
                    if coordinator.mode == .daily && coordinator.siestaGraceArmed {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(theme.aegeanRing)
                                .accessibilityHidden(true)
                            Text("Siesta Grace Armed")
                                .lineLimit(1)
                                .minimumScaleFactor(0.84)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .font(TerraceFont.uiBold(11))
                        .foregroundStyle(theme.paperInk)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(theme.paperWell, in: Capsule())
                        .overlay(Capsule().strokeBorder(theme.aegeanRing, lineWidth: 1))
                    }
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) { pills }
                    VStack(alignment: .leading, spacing: 5) { pills }
                }
            }

            // Newly Unlocked Architectural Style celebration banner (1-tap Equip directly, guarded against accidental tap!)
            if let firstNewId = coordinator.runUnlockedStyles.first {
                let styleObj = ArchitecturalStyle.style(for: firstNewId)
                let extraCount = max(0, coordinator.runUnlockedStyles.count - 1)
                let extraSuffix = extraCount > 0 ? " (+\(extraCount) more)" : ""
                let justEquipped = coordinator.activeStyleId == firstNewId
                Button {
                    if justEquipped {
                        coordinator.openGuide(tab: 0)
                    } else {
                        coordinator.equipStyle(firstNewId, fromBanner: true)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: justEquipped ? "checkmark.circle.fill" : "paintpalette.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(hex: 0xFCF7EC))
                        Text(justEquipped ? "Equipped: \(styleObj.name)\(extraSuffix)" : "Unlocked: \(styleObj.name)\(extraSuffix)")
                            .font(TerraceFont.uiBold(11.5))
                            .foregroundStyle(Color(hex: 0xFCF7EC))
                            .lineLimit(1)
                        Spacer()
                        Text(justEquipped ? "Folio" : "Equip")
                            .font(TerraceFont.uiBold(11))
                            .foregroundStyle(Color(hex: 0xFFE8B0))
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .frame(minHeight: 44)
                    .background(theme.sageBg, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(!coordinator.gameOverUnlocked)
            }

            // Unboxed Slash-Separated Editorial Stat Line (Zero KPI Grid)
            HStack {
                statPair(value: "\(coordinator.stories)", label: coordinator.stories == 1 ? "Story" : "Stories")
                Spacer()
                Text("/")
                    .foregroundStyle(theme.paperInkSoft.opacity(0.38))
                    .accessibilityHidden(true)
                Spacer()
                statPair(value: "\(coordinator.perfects)", label: coordinator.perfects == 1 ? "Perfect" : "Perfects")
                Spacer()
                Text("/")
                    .foregroundStyle(theme.paperInkSoft.opacity(0.38))
                    .accessibilityHidden(true)
                Spacer()
                let showDailyStreak = coordinator.mode == .daily && isTodayDaily
                let thirdVal = showDailyStreak
                    ? "\(max(coordinator.stories > 0 ? 1 : 0, PersistenceManager.shared.dailyStreak))d"
                    : ((isRush || isSprint) ? "\(coordinator.hotDrops)" : (cfg.hasArches ? "\(coordinator.balconies)" : "\(coordinator.maxStreak)"))
                let thirdLbl = showDailyStreak
                    ? "Streak"
                    : ((isRush || isSprint) ? "Hot" : (cfg.hasArches ? (coordinator.balconies == 1 ? "Balcony" : "Balconies") : "Streak"))
                statPair(value: thirdVal, label: thirdLbl)
            }
            .padding(.top, 10)
            .overlay(alignment: .top) {
                Rectangle().fill(theme.paperInk.opacity(0.12)).frame(height: 1)
            }

            // Sprint 5/10/15/20 Split Chips
            if isSprint && !coordinator.sprintSplits.isEmpty {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 84), spacing: 6, alignment: .leading)],
                    alignment: .leading,
                    spacing: 6
                ) {
                    ForEach(coordinator.sprintSplits) { split in
                        bonusTag(String(format: "%dF  %.2fs", split.story, split.time), icon: "stopwatch.fill", iconColor: theme.accentText)
                    }
                }
            }

            // Rush 25 Stamp-Pop Festival Bonus Chips (point bonuses separated cleanly from Fiesta/Freeze badges)
            if isRush && !coordinator.rushBonuses.isEmpty {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 145), spacing: 6, alignment: .leading)],
                    alignment: .leading,
                    spacing: 6
                ) {
                    ForEach(Array(coordinator.rushBonuses.enumerated()), id: \.element.id) { idx, bonus in
                        let revealed = idx < coordinator.revealedBonusCount
                        bonusTag("\(bonus.label) +\(bonus.pts)")
                            .opacity(revealed ? 1 : 0)
                            .scaleEffect((revealed || reduceMotion) ? 1 : 0.78)
                            .accessibilityHidden(!revealed)
                    }
                }
                .animation(reduceMotion ? nil : .spring(response: 0.24, dampingFraction: 0.68), value: coordinator.revealedBonusCount)
            }
            if isRush && (coordinator.fiestaCount > 0 || coordinator.freezeCount > 0) {
                HStack(spacing: 6) {
                    if coordinator.fiestaCount > 0 { bonusTag("\(coordinator.fiestaCount) Fiesta", icon: "flame.fill", iconColor: theme.accentText) }
                    if coordinator.freezeCount > 0 { bonusTag("\(coordinator.freezeCount) Freeze", icon: "snowflake", iconColor: theme.aegeanRing) }
                    Spacer(minLength: 0)
                }
            }

            if !coordinator.recentMarks.isEmpty {
                StoryBrickRow(marks: coordinator.recentMarks, theme: theme)
            }
        }

        let ctaFooter = VStack(spacing: isCompactSE ? 7 : 9) {
            if isLevel && coordinator.levelWon, let nxt = nextBp {
                Button("Next: \(nxt.num) · \(nxt.name) →") { coordinator.nextBlueprint() }
                    .buttonStyle(PaperStampButtonStyle(theme: theme, fullWidth: true))
            } else {
                Button(retryLabel) { coordinator.startGame() }
                    .buttonStyle(PaperStampButtonStyle(theme: theme, fullWidth: true))
            }

            if isLevel && coordinator.levelWon && nextBp != nil {
                Button("Replay \(activeBp?.num ?? "")") { coordinator.startGame() }
                    .buttonStyle(PaperTicketButtonStyle(theme: theme))
            } else if shortFirstRun {
                Button {
                    coordinator.playModeImmediately(.rush)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "hourglass")
                            .font(.system(size: 12.5, weight: .bold))
                        Text("Try Rush 25 (25s Fiesta)")
                    }
                }
                .buttonStyle(PaperTicketButtonStyle(theme: theme, featured: true))
            } else if tryDailyFallback {
                Button {
                    coordinator.playModeImmediately(.daily)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "sun.max.fill")
                            .font(.system(size: 12.5, weight: .bold))
                        Text("Try Daily #\(DailyRNG.puzzleNumber(for: todayDateKey))")
                    }
                }
                .buttonStyle(PaperTicketButtonStyle(theme: theme, featured: true))
            }

            HStack(spacing: 8) {
                Button {
                    coordinator.copyResultCard()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: coordinator.copiedToast ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 12.5, weight: .bold))
                        Text(coordinator.copiedToast ? "Copied" : (rivalBeaten ? "Send (\(coordinator.score))" : "Copy"))
                    }
                }
                .buttonStyle(PaperTicketButtonStyle(theme: theme))

                let shareTitle = coordinator.mode == .daily
                    ? "TERRACE Daily #\(DailyRNG.puzzleNumber(for: runDailyDate))"
                    : "TERRACE \(cfg.label)"
                let featurePostcard = !shortFirstRun && !tryDailyFallback && !isLevel
                if let img = coordinator.postcardImage {
                    ShareLink(
                        item: Image(uiImage: img),
                        message: Text(coordinator.resultCardText()),
                        preview: SharePreview(shareTitle, image: Image(uiImage: img))
                    ) {
                        HStack(spacing: 5) {
                            Image(systemName: "photo.on.rectangle")
                                .font(.system(size: 12.5, weight: .bold))
                            Text("Postcard")
                        }
                    }
                    .buttonStyle(PaperTicketButtonStyle(theme: theme, featured: featurePostcard))
                } else {
                    Button {} label: {
                        HStack(spacing: 5) {
                            Image(systemName: "photo.on.rectangle")
                                .font(.system(size: 12.5, weight: .bold))
                            Text("Postcard")
                        }
                    }
                    .buttonStyle(PaperTicketButtonStyle(theme: theme, featured: featurePostcard))
                    .disabled(true)
                    .opacity(0.6)
                }

                if isLevel {
                    Button { coordinator.openLevels() } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "map.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text("Levels")
                        }
                    }
                    .buttonStyle(PaperTicketButtonStyle(theme: theme))
                } else {
                    Button { coordinator.showMenu() } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "square.grid.2x2.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text("Modes")
                        }
                    }
                    .buttonStyle(PaperTicketButtonStyle(theme: theme))
                }
            }
        }
        .disabled(!coordinator.gameOverUnlocked)

        let maxMetricsHeight = max(isCompactLandscape ? 110 : 140, min(proxyHeight * 0.34, isCompactSE ? 235 : 310))

        return VStack(spacing: 8) {
            if !isCompactLandscape {
                Text("Tap sky to rebuild")
                    .font(TerraceFont.uiSemi(11))
                    .foregroundStyle(theme.cueInk.opacity(0.86))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 4)
                    .background(
                        Capsule().fill(theme.isLight ? Color(hex: 0xFBF3E2, a: 0.78) : Color(hex: 0x221820, a: 0.74))
                    )
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: isCompactSE ? 9 : 11) {
                ViewThatFits(in: .vertical) {
                    metricsBody
                    ScrollView(.vertical, showsIndicators: false) {
                        metricsBody
                    }
                }
                .frame(maxHeight: maxMetricsHeight)

                ctaFooter
            }
            .padding(.top, isCompactSE ? 15 : 20)
            .padding(.horizontal, isCompactSE ? 15 : 19)
            .padding(.bottom, max(isCompactSE ? 16 : 24, bottomInset + 10))
            .frame(maxWidth: isCompactLandscape ? 520 : 430)
            .background(sheetShape.fill(theme.paper))
            .overlay(
                sheetShape
                    .strokeBorder(theme.paperRule, lineWidth: 1)
                    .padding(.top, 7)
                    .padding(.horizontal, 7)
            )
            .overlay(sheetShape.strokeBorder(theme.paperBorder, lineWidth: 1))
            .shadow(color: Color(hex: 0x120A0E, a: theme.isLight ? 0.16 : 0.38), radius: 18, x: 0, y: -6)
            .contentShape(Rectangle())
            .onTapGesture {}
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func statPair(value: String, label: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(value)
                .font(TerraceFont.uiBold(15))
                .monospacedDigit()
                .foregroundStyle(theme.paperInk)
            Text(label)
                .font(TerraceFont.uiMedium(12.5))
                .foregroundStyle(theme.paperInkSoft)
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }

    private func bonusTag(_ text: String, icon: String? = nil, iconColor: Color? = nil) -> some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(iconColor ?? theme.accentText)
                    .accessibilityHidden(true)
            }
            Text(text)
                .lineLimit(1)
                .minimumScaleFactor(0.84)
        }
        .font(TerraceFont.uiSemi(11))
        .foregroundStyle(theme.paperInk)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(theme.paperWell, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct StoryBrickRow: View {
    let marks: [RunMark]
    let theme: PaperTheme

    private func brickColor(for mark: RunMark) -> Color {
        switch mark {
        case .keystone: return Color(hex: 0xD6A13C)
        case .balcony:  return Color(hex: 0x4E7D54)
        case .hotDrop:  return Color(hex: 0xC8542E)
        case .perfect:  return theme.isLight ? Color(hex: 0xD8CBB8) : Color(hex: 0xEFE4D0)
        case .stone:    return theme.isLight ? Color(hex: 0x9B7E68) : Color(hex: 0x7A6254)
        case .fiesta:   return Color(hex: 0xE67346)
        case .freeze:   return Color(hex: 0x48ADC4)
        }
    }

    private func markLabel(for mark: RunMark) -> String {
        switch mark {
        case .keystone: return "Keystone"
        case .balcony:  return "Balcony"
        case .hotDrop:  return "Hot Drop"
        case .perfect:  return "Perfect"
        case .stone:    return "Stone"
        case .fiesta:   return "Fiesta"
        case .freeze:   return "Freeze"
        }
    }

    @ViewBuilder
    private func brickGlyph(for mark: RunMark) -> some View {
        let fill = brickColor(for: mark)
        let ringColor = theme.isLight ? Color(hex: 0x2A1E17, a: 0.45) : Color(hex: 0xF8EEDB, a: 0.55)
        switch mark {
        case .keystone:
            Circle()
                .fill(fill)
                .frame(width: 11, height: 11)
                .overlay(Circle().strokeBorder(ringColor, lineWidth: 1.0))
        case .freeze:
            Circle()
                .fill(fill)
                .frame(width: 11, height: 11)
                .overlay(
                    Circle()
                        .inset(by: 2.2)
                        .strokeBorder(Color(hex: 0xF4FEFF, a: 0.85), lineWidth: 1.2)
                )
        case .fiesta:
            RoundedRectangle(cornerRadius: 2.0, style: .continuous)
                .fill(fill)
                .frame(width: 9.5, height: 9.5)
                .overlay(RoundedRectangle(cornerRadius: 2.0, style: .continuous).strokeBorder(ringColor, lineWidth: 0.8))
                .rotationEffect(.degrees(45))
                .frame(width: 11, height: 11)
        case .balcony:
            UnevenRoundedRectangle(
                topLeadingRadius: 5.5,
                bottomLeadingRadius: 1.5,
                bottomTrailingRadius: 1.5,
                topTrailingRadius: 5.5,
                style: .continuous
            )
            .fill(fill)
            .frame(width: 11, height: 11)
            .overlay(
                UnevenRoundedRectangle(
                    topLeadingRadius: 5.5,
                    bottomLeadingRadius: 1.5,
                    bottomTrailingRadius: 1.5,
                    topTrailingRadius: 5.5,
                    style: .continuous
                )
                .strokeBorder(theme.paperBorder, lineWidth: 0.7)
            )
        case .hotDrop:
            UnevenRoundedRectangle(
                topLeadingRadius: 4.5,
                bottomLeadingRadius: 1.0,
                bottomTrailingRadius: 4.5,
                topTrailingRadius: 1.0,
                style: .continuous
            )
            .fill(fill)
            .frame(width: 11, height: 11)
            .overlay(
                UnevenRoundedRectangle(
                    topLeadingRadius: 4.5,
                    bottomLeadingRadius: 1.0,
                    bottomTrailingRadius: 4.5,
                    topTrailingRadius: 1.0,
                    style: .continuous
                )
                .strokeBorder(theme.paperBorder, lineWidth: 0.7)
            )
        case .perfect:
            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                .fill(fill)
                .frame(width: 11, height: 11)
                .overlay(
                    RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                        .strokeBorder(ringColor, lineWidth: 1.2)
                )
        case .stone:
            RoundedRectangle(cornerRadius: 2.0, style: .continuous)
                .fill(fill)
                .frame(width: 11, height: 11)
                .overlay(
                    RoundedRectangle(cornerRadius: 2.0, style: .continuous)
                        .strokeBorder(theme.paperBorder, lineWidth: 0.6)
                )
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Text("Tower")
                .font(TerraceFont.uiBold(10.5))
                .foregroundStyle(theme.paperInkSoft)
            HStack(spacing: 4) {
                ForEach(Array(marks.enumerated()), id: \.offset) { _, mark in
                    brickGlyph(for: mark)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Recent stories: \(marks.map(markLabel).joined(separator: ", "))")
    }
}

private struct PostageStampView: View {
    let text: String
    let bg: Color
    let angle: Double
    var ready: Bool = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var slammed: Bool = false

    private func triggerSlamIfReady() {
        guard ready else { return }
        if reduceMotion {
            slammed = true
            return
        }
        withAnimation(.spring(response: 0.30, dampingFraction: 0.66)) {
            slammed = true
        }
    }

    var body: some View {
        Text(text)
            .font(TerraceFont.uiBold(10.5))
            .tracking(0.6)
            .multilineTextAlignment(.center)
            .foregroundStyle(Color(hex: 0xFCF7EC))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                ScallopedStampShape()
                    .fill(bg, style: FillStyle(eoFill: true))
                    .clipShape(Rectangle())
            )
            .overlay(
                Rectangle()
                    .strokeBorder(Color(hex: 0xFCF7EC, a: 0.44), lineWidth: 1)
                    .padding(4.5)
            )
            .rotationEffect(.degrees(angle))
            .shadow(color: Color(hex: 0x140C10, a: 0.22), radius: 3, x: 0, y: 2)
            .scaleEffect((slammed || (reduceMotion && ready)) ? 1.0 : 1.24)
            .opacity((slammed || (reduceMotion && ready)) ? 1.0 : 0.0)
            .accessibilityHidden(!ready)
            .fixedSize()
            .onAppear {
                triggerSlamIfReady()
            }
            .onChange(of: ready) { _, isReady in
                if isReady { triggerSlamIfReady() }
            }
    }
}
