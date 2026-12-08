import AppKit
import CoreText

struct SettingsNameMotion {
    static let gray: CGFloat = 0.42
    static let stay: CFTimeInterval = 0.8
    static let blow: CGFloat = 34
    private static let pull: CGFloat = 300
    private static let wobble: CGFloat = 520
    private(set) var open: CGFloat = 0
    private(set) var ink: CGFloat = 0
    private(set) var punch: CGFloat = 0
    private(set) var strain: CGFloat = 0
    private(set) var glow: CGFloat = 0
    private(set) var wanted = false
    private(set) var struck = false
    private(set) var braced = false
    private(set) var tension: CGFloat = 0
    private var speed: CGFloat = 0
    private var swing: CGFloat = 0
    private var hold: CFTimeInterval = 0
    private var clock: Double = 0

    var resting: Bool {
        return !wanted && open == 0 && speed == 0 && punch == 0 && swing == 0 && strain == 0 && glow == 0
    }

    var shade: CGFloat {
        return min(1, max(0, open)) * (SettingsNameMotion.gray + (1 - SettingsNameMotion.gray) * max(ink, glow))
    }

    var size: CGFloat {
        return max(0.01, (0.5 + 0.5 * open) * (1 + 0.45 * punch))
    }

    func shiver(_ lane: Int) -> CGFloat {
        let turn = clock * 2 * .pi
        let seat = Double(lane)
        return strain * CGFloat(0.6 * sin(turn * 21 + seat * 2.1) + 0.4 * sin(turn * 34 + seat * 4.7))
    }

    mutating func pull(_ tension: CGFloat = 0) {
        guard !struck, !braced else { return }
        wanted = true
        self.tension = min(1, max(0, tension))
    }

    mutating func drop() {
        guard !struck, !braced else { return }
        wanted = false
        tension = 0
    }

    mutating func brace() {
        guard !struck else { return }
        wanted = true
        braced = true
        tension = 1
    }

    mutating func bang() {
        wanted = true
        tension = 0
        struck = true
        hold = SettingsNameMotion.stay
        swing += SettingsNameMotion.blow
    }

    mutating func snap() {
        self = SettingsNameMotion()
    }

    mutating func step(_ passed: CFTimeInterval) {
        var left = min(0.05, max(0, passed))
        while left > 0 {
            let slice = min(left, 0.004)
            advance(CGFloat(slice))
            left -= slice
            if struck {
                hold -= slice
                if hold <= 0 {
                    struck = false
                    wanted = false
                }
            }
        }
    }

    private mutating func advance(_ slice: CGFloat) {
        let goal: CGFloat = wanted ? 1 : 0
        let grip: CGFloat = wanted ? 0.6 : 1
        speed += (SettingsNameMotion.pull * (goal - open) - 2 * grip * sqrt(SettingsNameMotion.pull) * speed) * slice
        open += speed * slice
        if open < 0 {
            open = 0
            speed = 0
        } else if abs(goal - open) < 0.002 && abs(speed) < 0.05 {
            open = goal
            speed = 0
        }
        swing += (-SettingsNameMotion.wobble * punch - 2 * 0.34 * sqrt(SettingsNameMotion.wobble) * swing) * slice
        punch += swing * slice
        if abs(punch) < 0.01 && abs(swing) < 0.3 {
            punch = 0
            swing = 0
        }
        let tone: CGFloat = struck ? 1 : 0
        ink += (tone - ink) * min(1, (struck ? 30 : 9) * slice)
        if abs(tone - ink) < 0.004 {
            ink = tone
        }
        let fight: CGFloat = wanted && !struck ? (0.45 + 0.55 * tension) * min(1, max(0, open)) : 0
        strain += (fight - strain) * min(1, (fight > strain ? 8 : 24) * slice)
        if fight == 0, strain < 0.004 {
            strain = 0
        }
        clock = strain > 0 ? clock + Double(slice) : 0
        let aim: CGFloat = wanted && !struck ? tension : 0
        glow += (aim - glow) * min(1, 14 * slice)
        if abs(aim - glow) < 0.004 {
            glow = aim
        }
    }
}

struct SettingsNameCipher {
    static let all = ["ᔑ", "ʖ", "ᓵ", "↸", "ᒷ", "⎓", "⊣", "⍑", "╎", "⋮", "ꖌ", "ꖎ", "ᒲ", "リ", "ᑑ", "∷", "ᓭ", "ℸ", "⚍", "⍊", "∴", "⨅", "⟟", "⟒", "⏃", "⋏", "⍜", "⌇", "⊑", "⍀", "⟊", "☊"]
    static let symbols: [String] = {
        let font = NSFont.systemFont(ofSize: NSFont.systemFontSize) as CTFont
        let found = all.filter { symbol in
            let fallback = CTFontCreateForString(font, symbol as CFString, CFRange(location: 0, length: symbol.utf16.count))
            return !(CTFontCopyPostScriptName(fallback) as String).contains("LastResort")
        }
        return found.isEmpty ? ["∴", "⋮", "∷"] : found
    }()
    static let stride: CGFloat = 3
    static let gap: CFTimeInterval = 0.035
    static let idle: CFTimeInterval = 0.12
    static let change: CFTimeInterval = 0.09
    private(set) var solved = false
    private(set) var flip: CGFloat = 1
    private(set) var gone: String?
    private var symbol = Int.random(in: 0 ..< SettingsNameCipher.symbols.count)
    private var travel: CGFloat = 0
    private var since: CFTimeInterval = 0

    func shown(_ letter: String) -> String {
        return solved ? letter : SettingsNameCipher.symbols[symbol]
    }

    mutating func step(_ passed: CFTimeInterval) {
        let passed = max(0, passed)
        since += passed
        guard flip < 1 else { return }
        flip = min(1, flip + CGFloat(passed / SettingsNameCipher.change))
        if flip >= 1 {
            gone = nil
        }
    }

    mutating func drag(_ moved: CGFloat) -> Bool {
        guard !solved else { return false }
        travel += max(0, moved)
        guard since >= SettingsNameCipher.gap, travel >= SettingsNameCipher.stride || since >= SettingsNameCipher.idle else { return false }
        gone = SettingsNameCipher.symbols[symbol]
        shuffle()
        travel = 0
        since = 0
        flip = 0
        return true
    }

    mutating func solve() -> Bool {
        guard !solved else { return false }
        gone = SettingsNameCipher.symbols[symbol]
        solved = true
        flip = 0
        return true
    }

    private mutating func shuffle() {
        let count = SettingsNameCipher.symbols.count
        guard count > 1 else { return }
        symbol = (symbol + Int.random(in: 1 ..< count)) % count
    }
}

struct SettingsNameCut: Equatable {
    static let pair = "ct"
    let index: Int
    let cut: CGFloat
    let slot: CGFloat
    let gap: CGFloat

    static func measure(_ text: NSAttributedString, adding letter: String, scale: CGFloat) -> SettingsNameCut? {
        let found = (text.string as NSString).range(of: pair)
        guard found.location != NSNotFound, !letter.isEmpty, scale > 0 else { return nil }
        let index = found.location + 1
        let added = NSAttributedString(string: letter, attributes: text.attributes(at: found.location, effectiveRange: nil))
        let joined = NSMutableAttributedString(attributedString: text)
        joined.insert(added, at: index)
        let whole = CTLineCreateWithAttributedString(text)
        let longer = CTLineCreateWithAttributedString(joined)
        let lead = CTLineCreateWithAttributedString(text.attributedSubstring(from: NSMakeRange(0, index)))
        let rest = CTLineCreateWithAttributedString(text.attributedSubstring(from: NSMakeRange(index, text.length - index)))
        let pen = CTLineGetOffsetForStringIndex(whole, index, nil)
        let ends = CTLineGetBoundsWithOptions(lead, .useGlyphPathBounds).maxX
        let starts = pen + CTLineGetBoundsWithOptions(rest, .useGlyphPathBounds).minX
        let slot = CTLineGetOffsetForStringIndex(longer, index, nil)
        let after = CTLineGetOffsetForStringIndex(longer, index + added.length, nil)
        func snap(_ value: CGFloat) -> CGFloat {
            return (value * scale).rounded() / scale
        }
        let gap = snap(after - pen)
        guard gap > 0, ends.isFinite, starts.isFinite else { return nil }
        return SettingsNameCut(index: index, cut: snap((ends + starts) / 2), slot: snap(slot), gap: gap)
    }
}

struct SettingsNameLetters: Equatable {
    let cuts: [CGFloat]
    let edges: [CGFloat]
    let spaces: [CGFloat]
    let widths: [CGFloat]
    let split: Int

    static func measure(_ text: NSAttributedString, cut: SettingsNameCut, scale: CGFloat) -> SettingsNameLetters? {
        let string = text.string as NSString
        var ranges: [NSRange] = []
        string.enumerateSubstrings(in: NSMakeRange(0, string.length), options: [.byComposedCharacterSequences, .substringNotRequired]) { _, range, _, _ in
            ranges.append(range)
        }
        guard ranges.count > 1, let split = ranges.firstIndex(where: { $0.location == cut.index }), split > 0 else { return nil }
        let whole = CTLineCreateWithAttributedString(text)
        func ink(_ range: NSRange) -> CGRect {
            return CTLineGetBoundsWithOptions(CTLineCreateWithAttributedString(text.attributedSubstring(from: range)), .useGlyphPathBounds)
        }
        var cuts: [CGFloat] = []
        var edges: [CGFloat] = []
        var spaces: [CGFloat] = []
        for range in ranges.dropFirst() {
            let index = range.location
            let lead = ink(NSMakeRange(0, index))
            let rest = ink(NSMakeRange(index, string.length - index))
            guard !lead.isNull, !rest.isNull else { return nil }
            let end = lead.maxX
            let start = CTLineGetOffsetForStringIndex(whole, index, nil) + rest.minX
            guard end.isFinite, start.isFinite else { return nil }
            cuts.append(index == cut.index ? cut.cut : ((end + start) / 2 * scale).rounded() / scale)
            edges.append(end)
            spaces.append(max(0, start - end))
        }
        let widths = ranges.map { range -> CGFloat in
            let bounds = ink(range)
            return bounds.isNull ? 0 : bounds.width
        }
        guard zip(cuts, cuts.dropFirst()).allSatisfy({ $0 < $1 }) else { return nil }
        return SettingsNameLetters(cuts: cuts, edges: edges, spaces: spaces, widths: widths, split: split)
    }
}

struct SettingsNameSqueeze {
    static let home: CGFloat = 160
    static let homeDamping: CGFloat = 0.45
    static let link: CGFloat = 450
    static let linkDamping: CGFloat = 0.12
    static let grip: CGFloat = 500
    static let weight: CGFloat = 0.5
    static let drag: CGFloat = 10
    static let bounce: CGFloat = 0.35
    static let gravity: CGFloat = 50
    static let gain: CGFloat = 1.6
    static let lift: ClosedRange<CGFloat> = 13 ... 15.5
    static let carry: CGFloat = 0.35
    static let drift: CGFloat = 2.5
    static let jelly: CGFloat = 1600
    static let flattest: CGFloat = 0.45
    static let stall: CFTimeInterval = 0.14
    static let fade: ClosedRange<CFTimeInterval> = 0.35 ... 0.65
    static let limit: CFTimeInterval = 3
    let masses: [CGFloat]
    let spaces: [CGFloat]
    let split: Int
    let width: CGFloat
    let start: CGFloat
    let pinch: CGFloat
    let kick: CGFloat
    let spin: CGFloat
    private(set) var offsets: [CGFloat]
    private(set) var speeds: [CGFloat]
    private(set) var glyph: CGPoint
    private(set) var form: CGFloat = 1
    private(set) var angle: CGFloat = 0
    private(set) var popped = false
    private(set) var flown: CFTimeInterval = 0
    private(set) var clock: CFTimeInterval = 0
    private var glyphSpeed = CGVector.zero
    private var formSpeed: CGFloat = 0
    private var pinned: CFTimeInterval = 0

    init(offsets: [CGFloat], masses: [CGFloat], spaces: [CGFloat], split: Int, width: CGFloat, glyph: CGFloat, pinch: CGFloat, kick: CGFloat, spin: CGFloat) {
        let count = offsets.count
        self.offsets = offsets
        self.speeds = Array(repeating: 0, count: count)
        self.masses = (0 ..< count).map { $0 < masses.count ? max(0.25, masses[$0]) : 1 }
        self.spaces = (0 ..< max(0, count - 1)).map { $0 < spaces.count ? max(0, spaces[$0]) : 0 }
        self.split = min(max(1, split), max(1, count - 1))
        self.width = max(0.1, width)
        self.start = glyph
        self.glyph = CGPoint(x: glyph, y: 0)
        self.pinch = pinch
        self.kick = kick
        self.spin = spin
    }

    var opacity: CGFloat {
        guard popped else { return 1 }
        let fade = SettingsNameSqueeze.fade
        let time = CGFloat(min(1, max(0, (flown - fade.lowerBound) / (fade.upperBound - fade.lowerBound))))
        return 1 - time * time * (3 - 2 * time)
    }

    var stretch: CGFloat {
        return 1 / max(SettingsNameSqueeze.flattest, form).squareRoot()
    }

    var room: CGFloat {
        return spaces[split - 1] + offsets[split] - offsets[split - 1]
    }

    var settled: Bool {
        if clock >= SettingsNameSqueeze.limit {
            return true
        }
        return popped && flown >= SettingsNameSqueeze.fade.upperBound && offsets.allSatisfy { abs($0) < 0.003 } && speeds.allSatisfy { abs($0) < 0.03 }
    }

    @discardableResult
    mutating func step(_ passed: CFTimeInterval) -> Bool {
        var left = min(0.05, max(0, passed))
        var burst = false
        while left > 0 {
            let slice = min(left, 0.001)
            burst = advance(CGFloat(slice)) || burst
            left -= slice
        }
        return burst
    }

    private mutating func advance(_ slice: CGFloat) -> Bool {
        let count = offsets.count
        clock += CFTimeInterval(slice)
        var forces = Array(repeating: CGFloat(0), count: count)
        let home = SettingsNameSqueeze.home
        let homeDamping = 2 * SettingsNameSqueeze.homeDamping * home.squareRoot()
        for index in 0 ..< count {
            forces[index] -= masses[index] * (home * offsets[index] + homeDamping * speeds[index])
        }
        let link = SettingsNameSqueeze.link
        for index in 0 ..< count - 1 where index != split - 1 {
            let damping = 2 * SettingsNameSqueeze.linkDamping * (link * min(masses[index], masses[index + 1])).squareRoot()
            let pull = link * (offsets[index + 1] - offsets[index]) + damping * (speeds[index + 1] - speeds[index])
            forces[index] += pull
            forces[index + 1] -= pull
        }
        var burst = false
        var shove: CGFloat = 0
        if !popped {
            let grip = SettingsNameSqueeze.grip
            let half = width / 2
            let inner = max(0, offsets[split - 1] - (glyph.x - half))
            let outer = max(0, glyph.x + half - (spaces[split - 1] + offsets[split]))
            forces[split - 1] -= grip * inner
            forces[split] += grip * outer
            shove = grip * (inner - outer)
            form = min(1, max(SettingsNameSqueeze.flattest, 1 - (inner + outer) / width))
            if inner > 0, outer > 0 {
                pinned += CFTimeInterval(slice)
            }
            if form < pinch || pinned > SettingsNameSqueeze.stall {
                let energy = grip * (inner * inner + outer * outer) / 2
                let lift = SettingsNameSqueeze.lift
                let drift = SettingsNameSqueeze.drift
                popped = true
                burst = true
                glyphSpeed = CGVector(dx: min(drift, max(-drift, glyphSpeed.dx * SettingsNameSqueeze.carry + kick)), dy: min(lift.upperBound, max(lift.lowerBound, SettingsNameSqueeze.gain * (2 * energy / SettingsNameSqueeze.weight).squareRoot())))
                formSpeed = 0
            }
        }
        for index in 0 ..< count {
            speeds[index] += forces[index] / masses[index] * slice
            offsets[index] += speeds[index] * slice
        }
        for index in 0 ..< count - 1 where popped || index != split - 1 {
            let gap = offsets[index + 1] - offsets[index] + spaces[index]
            guard gap < 0 else { continue }
            let first = masses[index]
            let second = masses[index + 1]
            let closing = speeds[index + 1] - speeds[index]
            if closing < 0 {
                let impulse = -(1 + SettingsNameSqueeze.bounce) * closing / (1 / first + 1 / second)
                speeds[index] -= impulse / first
                speeds[index + 1] += impulse / second
            }
            offsets[index] += gap * second / (first + second)
            offsets[index + 1] -= gap * first / (first + second)
        }
        if popped {
            flown += CFTimeInterval(slice)
            glyphSpeed.dy -= SettingsNameSqueeze.gravity * slice
            glyph.x += glyphSpeed.dx * slice
            glyph.y += glyphSpeed.dy * slice
            angle += spin * slice
            let jelly = SettingsNameSqueeze.jelly
            formSpeed += (-jelly * (form - 1) - 2 * 0.2 * jelly.squareRoot() * formSpeed) * slice
            form += formSpeed * slice
        } else {
            glyphSpeed.dx += (shove / SettingsNameSqueeze.weight - SettingsNameSqueeze.drag * glyphSpeed.dx) * slice
            glyph.x += glyphSpeed.dx * slice
        }
        if settled {
            offsets = Array(repeating: 0, count: count)
            speeds = Array(repeating: 0, count: count)
        }
        return burst
    }
}
