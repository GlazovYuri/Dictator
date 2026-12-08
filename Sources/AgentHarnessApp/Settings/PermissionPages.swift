import AppKit

enum SecretsSettingsPage {
    @MainActor
    static func confirmRemove(_ name: String, _ controller: HarnessController) {
        SettingsAlert.confirm(L10n.tr("permissionPages.remove", L10n.argument(name)), L10n.tr("permissionPages.it.is.deleted.from.your.keychain.and.from"), ok: L10n.tr("modelPage.remove"), destructive: true) {
            SettingsDust.arm()
            controller.removeSecret(name)
            controller.message = L10n.tr("permissionPages.removed", L10n.argument(name))
        }
    }
}

enum SettingsColors {
    static let accent = NSColor(red: 0.16, green: 0.62, blue: 0.95, alpha: 1)
    static let violet = NSColor(red: 0.49, green: 0.36, blue: 0.98, alpha: 1)
    static let mint = NSColor(red: 0.20, green: 0.80, blue: 0.62, alpha: 1)
    static let amber = NSColor(red: 0.98, green: 0.69, blue: 0.20, alpha: 1)
    static let rose = NSColor(red: 0.96, green: 0.36, blue: 0.42, alpha: 1)
}
