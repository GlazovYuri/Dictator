import AppKit

@MainActor
enum DictatorLoomPages {
    static func makePage(
        for section: Section,
        controller: HarnessController,
        invalidate: @escaping () -> Void
    ) -> (any DictatorLoomPage)? {
        switch section {
        default:
            return nil
        }
    }
}
