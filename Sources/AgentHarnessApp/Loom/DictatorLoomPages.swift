import AppKit

@MainActor
enum DictatorLoomPages {
    static func makePage(
        for section: Section,
        controller: HarnessController,
        invalidate: @escaping () -> Void
    ) -> (any DictatorLoomPage)? {
        switch section {
        case .updates:
            return UpdatesLoomPage(controller: controller, invalidate: invalidate)
        case .mac:
            return MacLoomPage(controller: controller, invalidate: invalidate)
        case .secrets:
            return SecretsLoomPage(controller: controller, invalidate: invalidate)
        default:
            return nil
        }
    }
}
