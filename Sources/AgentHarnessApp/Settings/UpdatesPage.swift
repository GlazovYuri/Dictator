import HarnessCore

enum UpdatesSettingsPage {
    @MainActor
    static func badge(_ controller: HarnessController) -> Int {
        return (controller.agentUpdateAvailable != nil ? 1 : 0) + (controller.appUpdateReady != nil ? 1 : 0)
    }

    @MainActor
    static func agentCard(_ controller: HarnessController) -> String {
        return controller.agentUpdateAvailable != nil ? "updates.agent.available" : "updates.agent"
    }

    @MainActor
    static func appCard(_ controller: HarnessController) -> String {
        return controller.appUpdateReady != nil ? "updates.app.ready" : "updates.app"
    }
}
