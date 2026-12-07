import HarnessCore

final class ModelPageState {
    var expanded: String?
    var showsAll = false
    var working: Set<String> = []
    var errors: [String: String] = [:]
    var name = ""
    var address = ""
    var api: CustomLLMEndpoint.API = .auto
    var sendsEffort = true
    var model = ""
    var automaticContext = true
    var context = ""
    var key = ""
}

enum ModelSettingsPage {
    static func ordered(_ accounts: [Harness.ModelAccount]) -> [Harness.ModelAccount] {
        func use(_ account: Harness.ModelAccount) -> Int {
            account.active ? 0 : account.connected ? 1 : 2
        }
        func kind(_ provider: LLMProvider) -> Int {
            provider.signIn ? 0 : provider.isLocal ? 2 : provider.isCustom ? 3 : 1
        }
        return accounts.enumerated().sorted { left, right in
            (use(left.element), kind(left.element.provider), left.offset) < (use(right.element), kind(right.element.provider), right.offset)
        }.map(\.element)
    }
}
