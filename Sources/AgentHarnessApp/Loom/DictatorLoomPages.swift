import AppKit

@MainActor
enum DictatorLoomPages {
    static func makePage(
        for section: Section,
        controller: HarnessController,
        dictationState: DictationPageState? = nil,
        memoryState: MemoryPageState = MemoryPageState(),
        modelState: ModelPageState = ModelPageState(),
        telegramState: TelegramPageState = TelegramPageState(),
        telegramActivity: TelegramActivityFeed? = nil,
        computerState: ComputerPageState = ComputerPageState(),
        anchor: @escaping @MainActor () -> NSView? = { NSApp.keyWindow?.contentView },
        invalidate: @escaping () -> Void
    ) -> (any DictatorLoomPage)? {
        switch section {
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
