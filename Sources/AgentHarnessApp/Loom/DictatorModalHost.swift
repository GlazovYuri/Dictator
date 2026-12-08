import AppKit

private final class DictatorModalPanel: NSPanel {
    var onKeyEvent: ((NSEvent) -> Bool)?
    var onCancel: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func keyDown(with event: NSEvent) {
        if onKeyEvent?(event) == true {
            return
        }
        super.keyDown(with: event)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if onKeyEvent?(event) == true {
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }
}

private final class DictatorModalContainerView: NSView {
    var backgroundProvider: () -> NSColor = { .windowBackgroundColor }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 14
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        applyColors()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyColors()
    }

    func applyColors() {
        SettingsTheme.apply()
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = backgroundProvider().cgColor
            let isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            layer?.borderColor = NSColor.labelColor.withAlphaComponent(isDark ? 0.14 : 0.1).cgColor
        }
    }
}

@MainActor
class DictatorModalController: NSObject, NSWindowDelegate {
    let frame: NSRect
    private(set) weak var panel: NSPanel?
    private weak var parentWindow: NSWindow?

    private var backingView: NSView?
    private(set) var isViewLoaded = false
    private var presentedAsSheet = false
    nonisolated(unsafe) private var keyMonitor: Any?

    var view: NSView {
        if let backingView {
            if !isViewLoaded {
                isViewLoaded = true
                viewDidLoad()
            }
            return backingView
        }
        let created = makeView()
        backingView = created
        isViewLoaded = true
        viewDidLoad()
        return created
    }

    var containerBackground: NSColor {
        .windowBackgroundColor
    }

    var shouldCloseAllTheSameModals: Bool {
        false
    }

    func updateTheme() {}

    init(frame: NSRect) {
        self.frame = frame
        super.init()
    }

    deinit {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }

    func makeView() -> NSView {
        let content = NSView(frame: NSRect(origin: .zero, size: frame.size))
        content.wantsLayer = true
        content.autoresizingMask = [.width, .height]
        return content
    }

    func loadViewIfNeeded() {
        _ = view
    }

    func viewDidLoad() {}

    func viewDidDisappear(_ animated: Bool) {}

    func returnKeyAction() -> Bool {
        false
    }

    func escapeKeyAction() -> Bool {
        close()
        return true
    }

    func handleKeyEvent(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        if flags == .command {
            let typed = [event.charactersIgnoringModifiers, event.characters].compactMap { $0?.lowercased() }
            if typed.contains("w") {
                return escapeKeyAction()
            }
            return false
        }

        guard flags.isEmpty else { return false }

        switch event.keyCode {
        case 53: // Escape
            return escapeKeyAction()
        case 36, 76: // Return / Keypad Enter
            return returnKeyAction()
        default:
            return false
        }
    }

    @discardableResult
    fileprivate func present(in parent: NSWindow?) -> NSPanel {
        close()

        let contentView = view
        let size = frame.size
        let origin = Self.centeredOrigin(for: size, in: parent)

        let container = DictatorModalContainerView(frame: NSRect(origin: .zero, size: size))
        container.backgroundProvider = { [weak self] in
            self?.containerBackground ?? .windowBackgroundColor
        }
        container.applyColors()

        contentView.removeFromSuperview()
        contentView.frame = container.bounds
        contentView.autoresizingMask = [.width, .height]
        container.addSubview(contentView)

        let window = DictatorModalPanel(
            contentRect: NSRect(origin: origin, size: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.contentView = container
        if let label = contentView.accessibilityLabel(), !label.isEmpty {
            window.setAccessibilityLabel(label)
        }
        window.onKeyEvent = { [weak self] event in
            self?.handleKeyEvent(event) ?? false
        }
        window.onCancel = { [weak self] in
            _ = self?.escapeKeyAction()
        }

        panel = window
        parentWindow = parent

        installKeyMonitor()

        if let parent, parent.isVisible, parent.attachedSheet == nil {
            presentedAsSheet = true
            parent.beginSheet(window) { _ in }
        } else {
            presentedAsSheet = false
            window.makeKeyAndOrderFront(nil)
        }

        return window
    }

    func close() {
        removeKeyMonitor()

        guard let window = panel else {
            DictatorModals.unregister(self)
            return
        }
        panel = nil
        window.delegate = nil
        if let modalPanel = window as? DictatorModalPanel {
            modalPanel.onKeyEvent = nil
            modalPanel.onCancel = nil
        }

        let parent = parentWindow
        let wasSheet = presentedAsSheet
        parentWindow = nil
        presentedAsSheet = false

        DictatorModals.unregister(self)

        if wasSheet, let parent {
            parent.endSheet(window)
        }
        window.orderOut(nil)

        viewDidDisappear(false)
    }

    func windowWillClose(_ notification: Notification) {
        guard let panel, notification.object as? NSWindow === panel else { return }
        close()
    }

    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let consumed = MainActor.assumeIsolated { () -> Bool in
                guard let self, let panel = self.panel, event.window === panel else {
                    return false
                }
                return self.handleKeyEvent(event)
            }
            return consumed ? nil : event
        }
    }

    private func removeKeyMonitor() {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
    }

    private static func centeredOrigin(for size: NSSize, in parent: NSWindow?) -> NSPoint {
        if let parent {
            return NSPoint(
                x: round(parent.frame.midX - size.width / 2),
                y: round(parent.frame.midY - size.height / 2)
            )
        }
        if let screen = NSScreen.main?.visibleFrame {
            return NSPoint(
                x: round(screen.midX - size.width / 2),
                y: round(screen.midY - size.height / 2)
            )
        }
        return .zero
    }
}

@MainActor
enum DictatorModals {
    private struct Entry {
        let controller: DictatorModalController
        let panel: NSPanel
        weak var parent: NSWindow?
    }

    private static var entries: [Entry] = []

    static func show(_ controller: DictatorModalController, in parent: NSWindow?) {
        prune()
        if controller.shouldCloseAllTheSameModals {
            let modalType = type(of: controller)
            let duplicates = entries
                .filter { $0.parent === parent && type(of: $0.controller) == modalType }
                .map(\.controller)
            for duplicate in duplicates {
                duplicate.close()
            }
        }
        if controller.panel != nil {
            controller.close()
        }
        let panel = controller.present(in: parent)
        entries.append(Entry(controller: controller, panel: panel, parent: parent))
    }

    static func closeAll(in parent: NSWindow?) {
        prune()
        let targets: [DictatorModalController]
        if let parent {
            targets = entries.filter { $0.parent === parent }.map(\.controller)
        } else {
            targets = entries.map(\.controller)
        }
        for controller in targets.reversed() {
            controller.close()
        }
        PickerLoomPanel.closeAll(in: parent)
    }

    static func hasModals(in parent: NSWindow?) -> Bool {
        prune()
        if PickerLoomPanel.hasOpenPanel(in: parent) {
            return true
        }
        guard let parent else {
            return !entries.isEmpty
        }
        return entries.contains { $0.parent === parent }
    }

    static func updateTheme() {
        prune()
        SettingsTheme.apply()
        for entry in entries {
            (entry.panel.contentView as? DictatorModalContainerView)?.applyColors()
            entry.controller.updateTheme()
        }
        PickerLoomPanel.updateThemeAll()
    }

    fileprivate static func unregister(_ controller: DictatorModalController) {
        entries.removeAll { $0.controller === controller }
    }

    private static func prune() {
        entries.removeAll { $0.controller.panel == nil }
    }
}
