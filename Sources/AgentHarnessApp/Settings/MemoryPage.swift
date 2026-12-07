import HarnessCore

final class MemoryPageState {
    var learned = false
    var question = ""
    var showAll = false
    var kind = MemoryItem.Kind.fact
}

enum MemorySettingsPage {
    static func groups(_ memories: [MemoryItem], limit: Int?) -> [(kind: MemoryItem.Kind, total: Int, items: [MemoryItem])] {
        var left = limit ?? memories.count
        var result: [(kind: MemoryItem.Kind, total: Int, items: [MemoryItem])] = []
        for kind in MemoryItem.Kind.allCases {
            let all = memories.filter { $0.kind == kind }
            let items = Array(all.prefix(left))
            guard !items.isEmpty else { continue }
            left -= items.count
            result.append((kind, all.count, items))
        }
        return result
    }
}
