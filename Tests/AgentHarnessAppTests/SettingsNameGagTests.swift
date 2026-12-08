import AppKit
import CoreText
import XCTest
@testable import AgentHarnessApp

@MainActor
final class SettingsNameGagTests: XCTestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()
        try SettingsPagesTests.prepareAssets()
    }

    private func run(_ motion: inout SettingsNameMotion, for seconds: Double, each: ((SettingsNameMotion) -> Void)? = nil) {
        for _ in 0 ..< Int((seconds * 120).rounded()) {
            motion.step(1.0 / 120)
            each?(motion)
        }
    }

    func testAPullOpensRoomForTheLetterAndShowsItGray() {
        var motion = SettingsNameMotion()
        XCTAssertTrue(motion.resting)
        motion.pull()
        XCTAssertFalse(motion.resting)
        var highest: CGFloat = 0
        run(&motion, for: 1) { highest = max(highest, $0.open) }
        XCTAssertEqual(motion.open, 1)
        XCTAssertGreaterThan(highest, 1.02)
        XCTAssertLessThan(highest, 1.2)
        XCTAssertEqual(motion.shade, SettingsNameMotion.gray, accuracy: 0.001)
        XCTAssertEqual(motion.size, 1, accuracy: 0.001)
        XCTAssertFalse(motion.resting)
    }

    func testTheNeighboursPressBackAndShakeHarderTheFurtherTheBrainIsPulled() {
        var motion = SettingsNameMotion()
        motion.pull()
        run(&motion, for: 1)
        let light = motion.strain
        XCTAssertEqual(light, 0.45, accuracy: 0.01)
        motion.pull(1)
        var lanes: [[CGFloat]] = [[], [], []]
        run(&motion, for: 1) { now in
            for lane in 0 ..< 3 {
                lanes[lane].append(now.shiver(lane))
            }
        }
        XCTAssertEqual(motion.strain, 1, accuracy: 0.01)
        for lane in lanes {
            XCTAssertLessThanOrEqual(lane.map { abs($0) }.max() ?? 2, 1.0001)
            XCTAssertGreaterThan(lane.max() ?? 0, 0.5)
            XCTAssertLessThan(lane.min() ?? 0, -0.5)
            XCTAssertGreaterThan(zip(lane, lane.dropFirst()).filter { ($0 < 0) != ($1 < 0) }.count, 20)
        }
        XCTAssertGreaterThan(zip(lanes[0], lanes[1]).map { abs($0 - $1) }.max() ?? 0, 0.5)
        motion.pull(4)
        XCTAssertEqual(motion.tension, 1)
        motion.bang()
        run(&motion, for: 0.3)
        XCTAssertEqual(motion.strain, 0)
        XCTAssertEqual(motion.shiver(0), 0)
    }

    func testTheShakingEndsWithTheLetter() {
        var motion = SettingsNameMotion()
        motion.pull(1)
        run(&motion, for: 0.6)
        XCTAssertGreaterThan(motion.strain, 0.8)
        motion.drop()
        run(&motion, for: 1)
        XCTAssertEqual(motion.strain, 0)
        XCTAssertTrue(motion.resting)
    }

    func testLettingGoBeforeTheBangClosesTheNameWithoutCrossingTheLetters() {
        var motion = SettingsNameMotion()
        motion.pull()
        run(&motion, for: 0.2)
        motion.drop()
        var lowest: CGFloat = 1
        run(&motion, for: 0.8) { lowest = min(lowest, $0.open) }
        XCTAssertEqual(lowest, 0)
        XCTAssertTrue(motion.resting)
        XCTAssertEqual(motion.shade, 0)
    }

    func testTheBangInksTheLetterPunchesItAndThenTakesItAway() {
        var motion = SettingsNameMotion()
        motion.pull()
        run(&motion, for: 0.6)
        motion.bang()
        motion.drop()
        var largest: CGFloat = 0
        var darkest: CGFloat = 0
        run(&motion, for: 0.3) {
            largest = max(largest, $0.size)
            darkest = max(darkest, $0.shade)
        }
        XCTAssertGreaterThan(largest, 1.25)
        XCTAssertLessThan(largest, 1.6)
        XCTAssertGreaterThan(darkest, 0.97)
        XCTAssertTrue(motion.struck)
        XCTAssertEqual(motion.open, 1, accuracy: 0.01)
        run(&motion, for: SettingsNameMotion.stay - 0.3 + 0.05)
        XCTAssertFalse(motion.struck)
        XCTAssertFalse(motion.wanted)
        run(&motion, for: 1)
        XCTAssertTrue(motion.resting)
    }

    func testAPullRightAfterTheBangDoesNotKeepTheLetter() {
        var motion = SettingsNameMotion()
        motion.pull()
        run(&motion, for: 0.5)
        motion.bang()
        run(&motion, for: 0.2)
        motion.pull()
        run(&motion, for: 2)
        XCTAssertTrue(motion.resting)
    }

    func testABangWithoutAPullStillShowsTheLetter() {
        var motion = SettingsNameMotion()
        motion.bang()
        run(&motion, for: 0.4)
        XCTAssertGreaterThan(motion.open, 0.9)
        XCTAssertGreaterThan(motion.shade, 0.9)
        run(&motion, for: 2)
        XCTAssertTrue(motion.resting)
    }

    func testALongPauseBetweenFramesMovesNoFurtherThanAShortOne() {
        var motion = SettingsNameMotion()
        motion.pull()
        motion.step(30)
        XCTAssertLessThan(motion.open, 0.5)
        XCTAssertGreaterThan(motion.open, 0)
    }

    func testTheSlotSwapsSymbolsQuicklyWhileDraggedAndShowsTheLetterOnlyAtTheBang() {
        XCTAssertGreaterThan(SettingsNameCipher.symbols.count, 3)
        XCTAssertFalse(SettingsNameCipher.symbols.contains("k"))
        var cipher = SettingsNameCipher()
        var shown = cipher.shown("k")
        XCTAssertTrue(SettingsNameCipher.symbols.contains(shown))
        XCTAssertNil(cipher.gone)
        XCTAssertEqual(cipher.flip, 1)
        cipher.step(SettingsNameCipher.gap)
        XCTAssertFalse(cipher.drag(SettingsNameCipher.stride * 0.6))
        XCTAssertEqual(cipher.shown("k"), shown)
        XCTAssertTrue(cipher.drag(SettingsNameCipher.stride * 0.6))
        XCTAssertNotEqual(cipher.shown("k"), shown)
        XCTAssertEqual(cipher.gone, shown)
        XCTAssertEqual(cipher.flip, 0)
        shown = cipher.shown("k")
        cipher.step(SettingsNameCipher.gap / 2)
        XCTAssertEqual(cipher.flip, CGFloat(SettingsNameCipher.gap / 2 / SettingsNameCipher.change), accuracy: 0.001)
        XCTAssertFalse(cipher.drag(100))
        XCTAssertEqual(cipher.shown("k"), shown)
        cipher.step(SettingsNameCipher.gap)
        XCTAssertTrue(cipher.drag(0))
        shown = cipher.shown("k")
        cipher.step(SettingsNameCipher.change)
        XCTAssertEqual(cipher.flip, 1)
        XCTAssertNil(cipher.gone)
        cipher.step(SettingsNameCipher.idle - SettingsNameCipher.change + 0.001)
        XCTAssertTrue(cipher.drag(0))
        XCTAssertNotEqual(cipher.shown("k"), shown)
        for _ in 0 ..< 200 {
            shown = cipher.shown("k")
            cipher.step(SettingsNameCipher.gap)
            XCTAssertTrue(cipher.drag(SettingsNameCipher.stride))
            XCTAssertNotEqual(cipher.shown("k"), shown)
            XCTAssertTrue(SettingsNameCipher.symbols.contains(cipher.shown("k")))
        }
        XCTAssertFalse(cipher.solved)
        let last = cipher.shown("k")
        XCTAssertTrue(cipher.solve())
        XCTAssertEqual(cipher.shown("k"), "k")
        XCTAssertEqual(cipher.gone, last)
        XCTAssertEqual(cipher.flip, 0)
        XCTAssertFalse(cipher.solve())
        cipher.step(1)
        XCTAssertFalse(cipher.drag(100))
        XCTAssertEqual(cipher.shown("k"), "k")
        XCTAssertNil(cipher.gone)
    }

    func testTheSignDarkensFromGrayToTheTextColourAsThePullGrows() {
        var motion = SettingsNameMotion()
        var previous: CGFloat = 0
        for step in 0 ... 10 {
            let tension = CGFloat(step) / 10
            motion.pull(tension)
            run(&motion, for: 0.5)
            XCTAssertEqual(motion.shade, SettingsNameMotion.gray + (1 - SettingsNameMotion.gray) * tension, accuracy: 0.01)
            XCTAssertGreaterThanOrEqual(motion.shade, previous - 0.0001)
            previous = motion.shade
        }
        XCTAssertEqual(motion.shade, 1, accuracy: 0.001)
        motion.pull(0.2)
        run(&motion, for: 0.5)
        XCTAssertEqual(motion.shade, SettingsNameMotion.gray + (1 - SettingsNameMotion.gray) * 0.2, accuracy: 0.01)
        motion.drop()
        run(&motion, for: 1)
        XCTAssertEqual(motion.glow, 0)
        XCTAssertTrue(motion.resting)
    }

    func testEverySymbolFitsTheRoomMadeForTheLetter() throws {
        let cut = try XCTUnwrap(SettingsNameCut.measure(name(), adding: "k", scale: 2))
        for symbol in SettingsNameCipher.symbols {
            let line = CTLineCreateWithAttributedString(name(symbol))
            let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
            XCTAssertGreaterThan(width, 2, symbol)
            XCTAssertLessThan(width, cut.gap * 3, symbol)
        }
    }

    private func name(_ string: String = "Dictator") -> NSAttributedString {
        NSAttributedString(string: string, attributes: [
            .foregroundColor: NSColor.black,
            .font: NSFont.boldSystemFont(ofSize: 24)
        ])
    }

    func testTheNameIsCutBetweenTheTwoLettersOnAWholePixel() throws {
        let text = name()
        for scale in [CGFloat(1), 2] {
            let cut = try XCTUnwrap(SettingsNameCut.measure(text, adding: "k", scale: scale))
            XCTAssertEqual(cut.index, 3)
            let line = CTLineCreateWithAttributedString(text)
            let before = CTLineGetOffsetForStringIndex(line, 2, nil)
            let pen = CTLineGetOffsetForStringIndex(line, 3, nil)
            let after = CTLineGetOffsetForStringIndex(line, 4, nil)
            XCTAssertGreaterThan(cut.cut, before + (pen - before) * 0.7)
            XCTAssertLessThan(cut.cut, pen + (after - pen) * 0.3)
            for value in [cut.cut, cut.slot, cut.gap] {
                XCTAssertEqual((value * scale).rounded(), value * scale, accuracy: 0.0001)
            }
            let letter = CTLineGetTypographicBounds(CTLineCreateWithAttributedString(name("k")), nil, nil, nil)
            XCTAssertEqual(cut.gap, CGFloat(letter), accuracy: 2)
            XCTAssertEqual(cut.slot, pen, accuracy: 1.5)
        }
    }

    func testANameWithoutThePairGetsNoLetter() {
        XCTAssertNil(SettingsNameCut.measure(name("Teleharness"), adding: "k", scale: 2))
        XCTAssertNil(SettingsNameCut.measure(name(), adding: "", scale: 2))
        XCTAssertNil(SettingsNameCut.measure(name(), adding: "k", scale: 0))
    }

    func testTheNameIsCutBetweenEveryPairOfLettersOnAWholePixel() throws {
        let text = name()
        for scale in [CGFloat(1), 2] {
            let cut = try XCTUnwrap(SettingsNameCut.measure(text, adding: "k", scale: scale))
            let letters = try XCTUnwrap(SettingsNameLetters.measure(text, cut: cut, scale: scale))
            XCTAssertEqual(letters.split, 3)
            XCTAssertEqual(letters.widths.count, 8)
            XCTAssertEqual(letters.cuts.count, 7)
            XCTAssertEqual(letters.cuts[letters.split - 1], cut.cut)
            XCTAssertTrue(zip(letters.cuts, letters.cuts.dropFirst()).allSatisfy { $0 < $1 })
            for (index, value) in letters.cuts.enumerated() {
                XCTAssertEqual((value * scale).rounded(), value * scale, accuracy: 0.0001)
                XCTAssertGreaterThanOrEqual(value, letters.edges[index] - 1 / scale)
                XCTAssertLessThanOrEqual(value, letters.edges[index] + letters.spaces[index] + 1 / scale)
                XCTAssertGreaterThanOrEqual(letters.spaces[index], 0)
                XCTAssertLessThan(letters.spaces[index], cut.gap / 2)
            }
            XCTAssertTrue(letters.widths.allSatisfy { $0 > 1 && $0 < cut.gap * 2 })
        }
        XCTAssertNil(SettingsNameLetters.measure(name("Dictator"), cut: SettingsNameCut(index: 0, cut: 0, slot: 0, gap: 10), scale: 2))
    }

    private func squeeze(width: CGFloat = 0.8, pinch: CGFloat = 0.6, kick: CGFloat = 0, spin: CGFloat = 8) throws -> SettingsNameSqueeze {
        let text = name()
        let cut = try XCTUnwrap(SettingsNameCut.measure(text, adding: "k", scale: 2))
        let letters = try XCTUnwrap(SettingsNameLetters.measure(text, cut: cut, scale: 2))
        let gap = cut.gap
        let glyph = (cut.slot + gap / 2 - letters.edges[letters.split - 1]) / gap
        return SettingsNameSqueeze(offsets: letters.widths.indices.map { $0 < letters.split ? 0 : 1 }, masses: letters.widths.map { $0 / gap }, spaces: letters.spaces.map { $0 / gap }, split: letters.split, width: width, glyph: glyph, pinch: pinch, kick: kick, spin: spin)
    }

    private func run(_ squeeze: inout SettingsNameSqueeze, for seconds: Double, each: ((SettingsNameSqueeze, Double) -> Void)? = nil) {
        for frame in 0 ..< Int((seconds * 120).rounded()) {
            squeeze.step(1.0 / 120)
            each?(squeeze, Double(frame + 1) / 120)
        }
    }

    func testTheLettersSqueezeTheSignUntilItPopsOutAndFliesUp() throws {
        var squeeze = try squeeze()
        XCTAssertEqual(squeeze.opacity, 1)
        var popped: Double?
        var flattest: CGFloat = 1
        var highest: CGFloat = 0
        var lowest: CGFloat = 0
        var turned: CGFloat = 0
        var bursts = 0
        var drift: CGFloat?
        for frame in 1 ... 240 {
            if squeeze.step(1.0 / 120) {
                bursts += 1
            }
            if !squeeze.popped {
                flattest = min(flattest, squeeze.form)
                XCTAssertEqual(squeeze.glyph.y, 0)
                XCTAssertEqual(squeeze.opacity, 1)
                XCTAssertGreaterThan(squeeze.room, 0)
            } else if popped == nil {
                popped = Double(frame) / 120
            }
            highest = max(highest, squeeze.glyph.y)
            lowest = min(lowest, squeeze.glyph.y)
            if drift == nil, squeeze.flown >= SettingsNameSqueeze.fade.upperBound {
                drift = abs(squeeze.glyph.x - squeeze.start)
            }
            turned = max(turned, abs(squeeze.angle))
        }
        let when = try XCTUnwrap(popped)
        XCTAssertEqual(bursts, 1)
        XCTAssertGreaterThan(when, 0.08)
        XCTAssertLessThan(when, 0.35)
        XCTAssertLessThan(flattest, 0.75)
        XCTAssertGreaterThan(squeeze.stretch, 0)
        XCTAssertGreaterThan(highest, 1)
        XCTAssertLessThan(highest, 2.5)
        XCTAssertLessThan(lowest, -1)
        XCTAssertGreaterThan(turned, 2)
        XCTAssertLessThan(try XCTUnwrap(drift), 1.5)
        XCTAssertGreaterThanOrEqual(squeeze.flown, SettingsNameSqueeze.fade.upperBound)
        XCTAssertEqual(squeeze.opacity, 0)
    }

    func testTheSignStretchesTallWhileSqueezedAndWobblesBackAfterItPops() throws {
        var squeeze = try squeeze()
        var tallest: CGFloat = 1
        var widest: CGFloat = 0
        run(&squeeze, for: 1) { now, _ in
            if !now.popped {
                tallest = max(tallest, now.stretch)
                XCTAssertEqual(now.stretch, 1 / max(SettingsNameSqueeze.flattest, now.form).squareRoot(), accuracy: 0.0001)
            } else {
                widest = max(widest, now.form)
            }
        }
        XCTAssertGreaterThan(tallest, 1.12)
        XCTAssertLessThan(tallest, 1 / SettingsNameSqueeze.flattest.squareRoot() + 0.001)
        XCTAssertGreaterThan(widest, 1.03)
        XCTAssertEqual(squeeze.form, 1, accuracy: 0.01)
    }

    func testTheLettersNeverRunIntoEachOther() throws {
        var squeeze = try squeeze()
        run(&squeeze, for: 1.5) { now, _ in
            for index in 0 ..< now.offsets.count - 1 where now.popped || index != now.split - 1 {
                XCTAssertGreaterThanOrEqual(now.offsets[index + 1] - now.offsets[index] + now.spaces[index], -0.0001, "letters \(index) and \(index + 1)")
            }
            XCTAssertTrue(now.offsets.allSatisfy { $0.isFinite && abs($0) < 1.5 })
        }
    }

    func testWhileTheNameClosesTheTailBunchesUpBehindTheLetterThatHitsTheSign() throws {
        var squeeze = try squeeze()
        var bunched: CGFloat = 0
        run(&squeeze, for: 0.4) { now, _ in
            guard !now.popped else { return }
            bunched = max(bunched, now.offsets[now.split] - (now.offsets.last ?? 0))
        }
        XCTAssertGreaterThan(bunched, 0.08)
    }

    func testTheClackRunsThroughTheNameAndEveryLetterComesHome() throws {
        var squeeze = try squeeze()
        let split = squeeze.split
        var reached: [Int: Double] = [:]
        var tailLowest: CGFloat = 0
        var settled: Double?
        run(&squeeze, for: 2) { now, time in
            for index in 0 ..< split where reached[index] == nil && now.offsets[index] < -0.02 {
                reached[index] = time
            }
            if now.popped {
                tailLowest = min(tailLowest, now.offsets[split ..< now.offsets.count].min() ?? 0)
            }
            if settled == nil, now.settled {
                settled = time
            }
        }
        let near = try XCTUnwrap(reached[split - 1])
        let far = try XCTUnwrap(reached[0])
        XCTAssertLessThan(near, far)
        XCTAssertLessThan(tailLowest, -0.05)
        let done = try XCTUnwrap(settled)
        XCTAssertLessThan(done, 1.3)
        XCTAssertTrue(squeeze.offsets.allSatisfy { $0 == 0 })
        XCTAssertTrue(squeeze.speeds.allSatisfy { $0 == 0 })
    }

    func testASignTooThinToFlattenStillGetsSqueezedOut() throws {
        var squeeze = try squeeze(width: 0.12)
        run(&squeeze, for: 0.6)
        XCTAssertTrue(squeeze.popped)
        run(&squeeze, for: 2)
        XCTAssertTrue(squeeze.settled)
    }

    func testTheKickAndTheSpinSendTheSignTheirWay() throws {
        var left = try squeeze(kick: -0.8, spin: -9)
        var right = try squeeze(kick: 0.8, spin: 9)
        run(&left, for: 0.6)
        run(&right, for: 0.6)
        XCTAssertLessThan(left.glyph.x, right.glyph.x)
        XCTAssertLessThan(left.angle, 0)
        XCTAssertGreaterThan(right.angle, 0)
    }

    func testALongPauseBetweenSqueezeFramesMovesNoFurtherThanAShortOne() throws {
        var long = try squeeze()
        var short = try squeeze()
        long.step(30)
        short.step(0.05)
        XCTAssertEqual(long.offsets, short.offsets)
        XCTAssertEqual(long.clock, short.clock, accuracy: 0.0000001)
    }
}
