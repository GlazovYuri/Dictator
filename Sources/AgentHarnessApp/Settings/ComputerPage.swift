import AppKit
import HarnessCore

enum ComputerTab: String, CaseIterable {
    case overview
    case desktop
    case activity

    var title: String {
        switch self {
        case .overview: return L10n.tr("computerPage.overview")
        case .desktop: return L10n.tr("computerPage.desktop")
        case .activity: return L10n.tr("computerPage.activity")
        }
    }

    var symbol: String {
        switch self {
        case .overview: return "gauge.with.dots.needle.33percent"
        case .desktop: return "display"
        case .activity: return "waveform.path.ecg"
        }
    }
}

final class ComputerPageState {
    var resources = HarnessResources(HarnessConfig.default)
    var base: HarnessResources?
    var command = ""
    var commandRevision = 0
    var packages = ""
    var pip = false
    var filter = ""
    var problemsOnly = false
    var sharing = false
}

enum ComputerSettingsPage {
    static let problemWords = ["error", "failed", "crashed", "declined", "dropped", "not answer", "isn't responding", "warning", "restarting"]

    static func transcript(_ entry: ConsoleEntry) -> String {
        let status = entry.code.map { $0 == 0 ? "" : "\n[exit \($0)]" } ?? "\n…"
        return "$ \(entry.command)\n\(entry.output.trimmingCharacters(in: .newlines))\(status)"
    }

    static func bytes(_ value: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: value, countStyle: .memory)
    }

    static func memoryDetail(_ stats: VMStats) -> String {
        let used = L10n.tr("computerPage.of", L10n.argument(bytes(stats.memoryTotal - stats.memoryAvailable)), L10n.argument(bytes(stats.memoryTotal)))
        let swapped = stats.swapTotal - stats.swapFree
        guard stats.swapTotal > 0, swapped > 0 else {
            return used
        }
        return used + L10n.tr("computer.memory.compressed", bytes(swapped))
    }

    static func duration(_ seconds: Int) -> String {
        let formatter = DateComponentsFormatter()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = L10n.formatLocale()
        formatter.calendar = calendar
        formatter.unitsStyle = .abbreviated
        formatter.allowedUnits = seconds < 60 ? [.second] : seconds < 3600 ? [.minute] : seconds < 86400 ? [.hour, .minute] : [.day, .hour]
        formatter.maximumUnitCount = 2
        return formatter.string(from: TimeInterval(max(0, seconds))) ?? L10n.argument(seconds)
    }

    static func shown(_ text: String, _ state: ComputerPageState) -> String {
        let query = state.filter.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty || state.problemsOnly else {
            return text
        }
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).filter { line in
            (query.isEmpty || line.localizedCaseInsensitiveContains(query)) && (!state.problemsOnly || problemWords.contains { line.localizedCaseInsensitiveContains($0) })
        }
        return lines.isEmpty ? L10n.tr("computerPage.nothing.matches") : lines.joined(separator: "\n")
    }

    static func diskCopyTitle(_ copy: VMDiskCopy) -> String {
        switch copy.kind {
        case .beforeReset:
            return L10n.tr("computerPage.disk.from.before.a.reset")
        case .beforeUpdate:
            return L10n.tr("computerPage.disk.from.before.an.agent.update")
        case .other:
            return copy.url.lastPathComponent
        }
    }

    static func diskCopySubtitle(_ copy: VMDiskCopy) -> String {
        let saved = L10n.tr("computerPage.saved.on.disk", L10n.argument(HarnessController.diskCopyDate(copy.kept)), L10n.argument(VMStorage.bytes(copy.allocatedBytes)))
        let removal: String
        switch copy.kind {
        case .beforeReset:
            removal = L10n.tr("computerPage.removed.automatically.on", L10n.argument(HarnessController.diskCopyDate(copy.removesAt ?? copy.kept)))
        case .beforeUpdate:
            removal = L10n.tr("computerPage.removed.once.the.updated.agent.answers.or.on", L10n.argument(HarnessController.diskCopyDate(copy.removesAt ?? copy.kept)))
        case .other:
            removal = L10n.tr("computerPage.not.removed.automatically")
        }
        return saved + "\n" + removal
    }
}

final class DiagnosticsSharer: NSObject, NSSharingServicePickerDelegate {
    static let shared = DiagnosticsSharer()

    func share(_ url: URL, from view: NSView?) {
        guard let view, view.window != nil else {
            NSWorkspace.shared.activateFileViewerSelecting([url])
            return
        }
        let picker = NSSharingServicePicker(items: [url])
        picker.delegate = self
        picker.show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
    }

    func sharingServicePicker(_ sharingServicePicker: NSSharingServicePicker, sharingServicesForItems items: [Any], proposedSharingServices proposedServices: [NSSharingService]) -> [NSSharingService] {
        guard let url = items.first as? URL else {
            return proposedServices
        }
        let finder = NSSharingService(title: L10n.tr("computerPage.show.in.finder"), image: NSImage(systemSymbolName: "folder", accessibilityDescription: nil) ?? NSImage(), alternateImage: nil) {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
        return [finder] + proposedServices
    }
}
