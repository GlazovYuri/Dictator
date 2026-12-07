import AppKit
import ColorPalette
import LoomCore
import LoomUI
import TGUIKit

@MainActor
enum DictatorLoomTheme {
    static func color(named name: String) -> NSColor {
        switch name {
        case "accent": return SettingsColors.accent
        case "violet": return SettingsColors.violet
        case "mint": return SettingsColors.mint
        case "amber": return SettingsColors.amber
        case "rose": return SettingsColors.rose
        case "gray": return .systemGray
        case "dictation": return Section.dictation.nsColor
        case "computer": return Section.computer.nsColor
        case "telegram": return Section.telegram.nsColor
        case "memory": return Section.memory.nsColor
        default: return SettingsColors.accent
        }
    }

    static func image(named name: String) -> CGImage? {
        if name == "disclosure" {
            return SettingsTheme.disclosure
        }
        if name.hasPrefix("icon:") {
            let parts = name.split(separator: ":", maxSplits: 2).map(String.init)
            guard parts.count >= 2 else { return nil }
            let tint = parts.count >= 3 ? color(named: parts[2]) : SettingsColors.accent
            return SettingsTheme.icon(parts[1], tint)
        }
        if name.hasPrefix("mark:") {
            let parts = name.split(separator: ":", maxSplits: 2).map(String.init)
            guard parts.count >= 2 else { return nil }
            let tint = parts.count >= 3 ? color(named: parts[2]) : SettingsColors.accent
            return SettingsTheme.mark(parts[1], tint)
        }
        if name.hasPrefix("brand:") {
            let parts = name.split(separator: ":", maxSplits: 3).map(String.init)
            guard parts.count >= 3 else { return nil }
            let tint = parts.count >= 4 ? color(named: parts[3]) : SettingsColors.accent
            return SettingsTheme.brand(parts[1], parts[2], tint)
        }
        return nil
    }

    static func theme() -> LoomTheme {
        let colors = presentation.colors
        let isDark = colors.isDark
        let accent = SettingsTheme.monochrome ? (isDark ? NSColor(0x9a9a9a) : NSColor(0x000000)) : colors.accent
        let accentText = SettingsTheme.monochrome ? colors.underSelectedColor : NSColor.white
        let surface = colors.grayBackground

        let palette: [String: CGColor] = [
            "text": colors.text.cgColor,
            "secondary": colors.grayText.cgColor,
            "muted": colors.darkGrayText.cgColor,
            "accent": accent.cgColor,
            "accentText": accentText.cgColor,
            "background": colors.background.cgColor,
            "groupedBackground": colors.listBackground.cgColor,
            "surface": surface.cgColor,
            "card": colors.background.cgColor,
            "separator": colors.border.cgColor,
            "track": colors.grayForeground.cgColor,
            "overlay": NSColor.black.withAlphaComponent(isDark ? 0.55 : 0.35).cgColor,
            "red": colors.redUI.cgColor,
            "green": SettingsColors.mint.cgColor,
            "orange": SettingsColors.amber.cgColor,
            "blue": SettingsColors.accent.cgColor,
            "yellow": SettingsColors.amber.cgColor,
            "purple": SettingsColors.violet.cgColor,
            "pink": SettingsColors.rose.cgColor,
            "gray": colors.grayIcon.cgColor,
            "teal": Section.computer.nsColor.cgColor,
            "indigo": SettingsColors.violet.cgColor,
            "white": NSColor.white.cgColor,
            "black": NSColor.black.cgColor,
            "clear": NSColor.clear.cgColor
        ]

        let fonts: [String: (CGFloat, String)] = [
            "largeTitle": (26, "bold"),
            "title": (22, "bold"),
            "title2": (18, "bold"),
            "headline": (15, "medium"),
            "body": (13, "regular"),
            "callout": (11.5, "regular"),
            "subheadline": (12.5, "medium"),
            "caption": (13, "medium"),
            "footnote": (12, "regular")
        ]

        var result = LoomTheme(colors: palette, fontSizes: fonts, isDark: isDark, images: { name in
            MainActor.assumeIsolated {
                DictatorLoomTheme.image(named: name)
            }
        })
        result.imageScale = System.backingScale
        return result
    }

    static func context() -> LoomUIContext {
        LoomUIContext(
            theme: theme(),
            localize: { key in
                L10n.tr(key)
            },
            nativeControls: [.textField],
            makeNativeControl: { element, changed in
                guard element.kind == .textField else { return nil }
                return DictatorNativeTextField(secure: element.style.secure, changed: changed)
            }
        )
    }
}

@MainActor
enum DictatorLoomMenu {
    static func present(_ menu: ContextMenu, selectedItem: NSMenuItem? = nil) {
        if let event = NSApp.currentEvent, let view = event.window?.contentView ?? NSApp.keyWindow?.contentView {
            SettingsMenuPresenter.present(menu, event: event, in: view)
            return
        }
        menu.popUp(positioning: selectedItem, at: NSEvent.mouseLocation, in: nil)
    }
}

private final class DictatorNativeTextField: NSObject, LoomNativeTextInput, NSTextFieldDelegate {
    private let field: NSTextField
    private let changed: (Value) -> Void
    private var limit: Int = 0
    private var lastEmittedText: String?
    var onSubmit: ((String) -> Void)?

    var view: NSView { field }
    var responder: NSResponder? { field }

    init(secure: Bool, changed: @escaping (Value) -> Void) {
        self.field = secure ? NSSecureTextField() : NSTextField()
        self.changed = changed
        super.init()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.cell?.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.delegate = self
    }

    func update(_ element: Element, theme: LoomTheme, animated: Bool) {
        limit = element.style.limit
        field.appearance = NSAppearance(named: theme.isDark ? .darkAqua : .aqua)
        let font = theme.font(element.effectiveFont)
        field.font = font
        field.textColor = NSColor(cgColor: theme.color(element.effectiveForeground, default: "text"))
        let placeholderColor = NSColor(cgColor: theme.color(nil, default: "secondary")) ?? .secondaryLabelColor
        let placeholder = NSAttributedString(
            string: element.style.placeholder,
            attributes: [.font: font, .foregroundColor: placeholderColor]
        )
        if field.placeholderAttributedString != placeholder {
            field.placeholderAttributedString = placeholder
        }
        field.isEnabled = !element.style.disabled
        field.setAccessibilityLabel(element.style.accessibilityLabel.isEmpty ? element.style.placeholder : element.style.accessibilityLabel)
        let incoming = element.style.text
        if incoming == lastEmittedText {
            lastEmittedText = nil
            return
        }
        lastEmittedText = nil
        if field.stringValue != incoming {
            if let editor = field.currentEditor() as? NSTextView {
                editor.string = incoming
            }
            field.stringValue = incoming
        }
    }

    func shake() {
        let animation = CAKeyframeAnimation(keyPath: "transform.translation.x")
        animation.values = [0, -6, 6, -4, 4, -2, 2, 0]
        animation.duration = 0.3
        field.wantsLayer = true
        field.layer?.add(animation, forKey: "shake")
    }

    func controlTextDidChange(_ obj: Notification) {
        var text = field.stringValue
        if limit > 0, text.count > limit {
            text = String(text.prefix(limit))
            field.stringValue = text
        }
        lastEmittedText = text
        changed(.string(text))
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            onSubmit?(field.stringValue)
            return true
        }
        return false
    }
}
