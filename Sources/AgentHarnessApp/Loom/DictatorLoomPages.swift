import AppKit

@MainActor
enum DictatorLoomPages {
    static func makePage(
        for section: Section,
        controller: HarnessController,
        memoryState: MemoryPageState = MemoryPageState(),
        modelState: ModelPageState = ModelPageState(),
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
        default:
            return nil
        }
    }
}
