import Foundation

@MainActor
final class DictationPageState {
    var moreOptions = false
    var showsLog = false
    var ticks = false
    let shortcut = ShortcutRecorderModel(role: .dictation)
    let cancel = ShortcutRecorderModel(role: .cancel)
}
