import SwiftUI

@main
struct TerraceApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var coordinator = GameCoordinator()

    var body: some Scene {
        WindowGroup {
            ContentView(coordinator: coordinator)
                .preferredColorScheme(coordinator.preferredColorScheme)
                .onAppear {
                    let isBusy: () -> Bool = { [weak coordinator] in
                        coordinator?.phase == .playing || coordinator?.phase == .paused || coordinator?.showGuide == true
                    }
                    GameCenterManager.shared.isPlayingProvider = isBusy
                    AgeAssuranceManager.shared.isPlayingProvider = isBusy
                    GameCenterManager.shared.authenticate()
                    AgeAssuranceManager.shared.checkComplianceIfNeeded()
                }
                .onOpenURL { url in
                    coordinator.handleIncomingURL(url)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        coordinator.handleAppForegrounded()
                        AgeAssuranceManager.shared.checkComplianceIfNeeded()
                    } else {
                        coordinator.handleAppBackgrounded()
                    }
                }
        }
    }
}
