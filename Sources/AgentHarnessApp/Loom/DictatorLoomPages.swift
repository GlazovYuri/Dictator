import AppKit

@MainActor
enum DictatorLoomPages {
    static func makePage(
        for section: Section,
        controller: HarnessController,
        homeState: HomePageState = HomePageState(),
        pluginsState: PluginsPageState = PluginsPageState(),
        dictationState: DictationPageState? = nil,
        memoryState: MemoryPageState = MemoryPageState(),
        modelState: ModelPageState = ModelPageState(),
        telegramState: TelegramPageState = TelegramPageState(),
        telegramActivity: TelegramActivityFeed? = nil,
        computerState: ComputerPageState = ComputerPageState(),
        setupRehearsal: SetupRehearsal? = nil,
        openSection: @escaping @MainActor (Section, String?) -> Void = { _, _ in },
        anchor: @escaping @MainActor () -> NSView? = { NSApp.keyWindow?.contentView },
        invalidate: @escaping () -> Void
    ) -> (any DictatorLoomPage)? {
        switch section {
        case .overview:
            return HomeLoomPage(controller: controller, state: homeState, openSection: openSection, invalidate: invalidate)
        case .setupLab:
            return SetupLabLoomPage(rehearsal: setupRehearsal ?? SetupRehearsal(), invalidate: invalidate)
        case .plugins:
            return PluginsLoomPage(controller: controller, state: pluginsState, openSection: { openSection($0, nil) }, invalidate: invalidate)
        case .updates:
            return UpdatesLoomPage(controller: controller, invalidate: invalidate)
        case .mac:
            return MacLoomPage(controller: controller, invalidate: invalidate)
        case .secrets:
            return SecretsLoomPage(controller: controller, invalidate: invalidate)
        case .memory:
            return MemoryLoomPage(controller: controller, state: memoryState, invalidate: invalidate)
        case .model:
            return ModelLoomPage(controller: controller, state: modelState, invalidate: invalidate)
        case .dictation:
            return DictationLoomPage(controller: controller, state: dictationState ?? DictationPageState(), invalidate: invalidate)
        case .telegram:
            let feed = telegramActivity ?? TelegramActivityFeed(urls: [])
            return TelegramLoomPage(controller: controller, state: telegramState, activity: feed, invalidate: invalidate)
        case .computer:
            return ComputerLoomPage(controller: controller, state: computerState, anchor: anchor, invalidate: invalidate)
        default:
            return nil
        }
    }
}
