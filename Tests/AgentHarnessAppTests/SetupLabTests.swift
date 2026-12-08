import AppKit
import HarnessCore
import LoomCore
import XCTest
@testable import AgentHarnessApp

@MainActor
final class SetupLabTests: XCTestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()
        try SettingsPagesTests.prepareAssets()
    }

    private func homeState(_ lab: SetupRehearsal) -> [String: Value] {
        let page = SetupLabLoomPage(rehearsal: lab, invalidate: {})
        return page.homePage.makeState()
    }

    private func labState(_ lab: SetupRehearsal) -> [String: Value] {
        let page = SetupLabLoomPage(rehearsal: lab, invalidate: {})
        return page.makeState()
    }

    func testPlaysTheWholeSetup() {
        let lab = SetupRehearsal()
        let controller = lab.controller
        XCTAssertEqual(controller.phase, .notProvisioned)
        XCTAssertEqual(homeState(lab)["showJourney"], .bool(true))
        lab.skip(4)
        XCTAssertEqual(controller.phase, .provisioning)
        XCTAssertEqual(controller.setup?[.download].state, .active)
        XCTAssertFalse(controller.paired)
        lab.skip(14)
        XCTAssertTrue(controller.paired)
        XCTAssertFalse(controller.hasModelKey)
        lab.skip(14)
        XCTAssertTrue(controller.hasModelKey)
        XCTAssertEqual(controller.phase, .provisioning)
        lab.skip(SetupRehearsal.began + SetupRehearsal.installs - 32 + 1)
        XCTAssertTrue(controller.isProvisioned)
        XCTAssertEqual(controller.phase, .starting)
        XCTAssertTrue(HomeSettingsPage.finishing(controller))
        XCTAssertEqual(homeState(lab)["showJourney"], .bool(true))
        lab.skip(SetupRehearsal.boots)
        XCTAssertEqual(controller.phase, .ready)
        XCTAssertEqual(controller.setup?.isFinished, true)
        XCTAssertTrue(HomeSettingsPage.showsReady(controller))
        XCTAssertTrue(lab.finished)
        let readyState = homeState(lab)
        XCTAssertEqual(readyState["showReady"], .bool(true))
        XCTAssertEqual(readyState["showJourney"], .bool(false))
        controller.dismissReadyTip(openTelegram: true)
        lab.pause()
        XCTAssertFalse(HomeSettingsPage.showsReady(controller))
        XCTAssertEqual(homeState(lab)["showPresence"], .bool(false), "the rehearsal must not show rows that change real settings")
        lab.skip(5)
        XCTAssertTrue(controller.working)
        lab.skip(11)
        XCTAssertFalse(controller.working)
    }

    func testWaitsForTheUserWhenTheStepsAreTheirs() {
        let lab = SetupRehearsal()
        let controller = lab.controller
        lab.setHands(false)
        lab.skip(SetupRehearsal.began + SetupRehearsal.installs + 1)
        XCTAssertTrue(controller.isProvisioned)
        XCTAssertEqual(controller.phase, .stopped)
        XCTAssertFalse(controller.paired)
        XCTAssertFalse(HomeSettingsPage.setupDone(controller))
        XCTAssertFalse(HomeSettingsPage.finishing(controller))
        controller.connect()
        lab.pause()
        XCTAssertTrue(controller.pairingRequested)
        lab.skip(6)
        XCTAssertTrue(controller.paired)
        XCTAssertTrue(controller.telegramConnected)
        lab.chooseModel()
        lab.pause()
        XCTAssertEqual(controller.phase, .starting)
        XCTAssertTrue(controller.isRunning)
        lab.skip(SetupRehearsal.boots + 1)
        XCTAssertEqual(controller.phase, .ready)
        XCTAssertTrue(HomeSettingsPage.showsReady(controller))
        controller.stop()
        lab.pause()
        XCTAssertTrue(controller.stopping)
        lab.skip(3)
        XCTAssertEqual(controller.phase, .stopped)
        XCTAssertFalse(controller.isRunning)
        XCTAssertTrue(controller.canStart)
    }

    func testTroubles() {
        let lab = SetupRehearsal()
        let controller = lab.controller
        lab.raise(.failed)
        lab.pause()
        XCTAssertEqual(controller.phase, .provisioning)
        lab.skip(5)
        XCTAssertEqual(controller.phase, .failed)
        XCTAssertEqual(controller.setup?.isFailed, true)
        XCTAssertNotNil(HomeSettingsPage.setupFailure(controller))
        XCTAssertNotNil(controller.message)
        XCTAssertFalse(controller.isProvisioned)

        lab.raise(.boot)
        lab.pause()
        XCTAssertEqual(controller.phase, .starting)
        lab.skip(5)
        XCTAssertEqual(controller.phase, .failed)
        XCTAssertEqual(controller.setup?[.start].state, .failed)
        XCTAssertEqual(homeState(lab)["progressFailed"], .bool(true))
        controller.retrySetup()
        lab.pause()
        XCTAssertEqual(controller.phase, .starting)
        lab.skip(SetupRehearsal.boots + 1)
        XCTAssertEqual(controller.phase, .ready)

        lab.raise(.offline)
        lab.pause()
        lab.skip(3)
        XCTAssertEqual(controller.setupBlocked, SetupNetwork.offlineMessage)
        XCTAssertEqual(controller.phase, .notProvisioned)

        lab.raise(.declined)
        lab.pause()
        XCTAssertTrue(controller.pairingRequested)
        lab.skip(6)
        XCTAssertTrue(controller.pairingDeclined)
        XCTAssertFalse(controller.paired)

        lab.raise(.telegram)
        lab.pause()
        XCTAssertNotNil(controller.telegramAppProblem)
        XCTAssertEqual(homeState(lab)["hasTelegramProblem"], .bool(true))
        lab.skip(15)
        XCTAssertFalse(controller.pairingRequested, "nothing asks Telegram while the wrong one is installed")
        controller.getTelegramForTeleharness()
        lab.pause()
        XCTAssertNil(controller.telegramAppProblem)
        lab.skip(9)
        XCTAssertTrue(controller.paired)

        lab.raise(.signedOut)
        lab.pause()
        XCTAssertTrue(HomeSettingsPage.signedOut(controller))
        XCTAssertEqual(homeState(lab)["showJourney"], .bool(true))
    }

    func testEverySceneBuildsItsPage() {
        let lab = SetupRehearsal()
        var seen: [SetupRehearsal.Scene: String] = [:]
        var last: TimeInterval = -1
        for scene in SetupRehearsal.Scene.allCases {
            XCTAssertGreaterThan(scene.time, last, scene.rawValue)
            last = scene.time
            lab.jump(to: scene)
            lab.pause()
            XCTAssertEqual(lab.clock, SetupTime.clock(scene.time), scene.rawValue)
            let snapshot = labState(lab)
            if case let .string(transportTitle)? = snapshot["transportTitle"] {
                XCTAssertTrue(transportTitle.contains(lab.clock), "\(scene.rawValue): \(transportTitle)")
            } else {
                XCTFail("Expected transportTitle for \(scene.rawValue)")
            }
            XCTAssertNotNil(homeState(lab)["heroStatus"], scene.rawValue)
            seen[scene] = lab.stage
        }
        XCTAssertEqual(seen[.launch], "Waiting")
        XCTAssertEqual(seen[.download], "Download Linux")
        XCTAssertEqual(seen[.boot], "Unpack the disk", "a scene opens a moment before its stage begins, so the change is seen")
        XCTAssertEqual(seen[.plugins], "Install the agent, Toolbox, Deep Memory")
        XCTAssertEqual(seen[.start], "Start the agent")
        XCTAssertEqual(seen[.ready], "Starting the agent")
        XCTAssertEqual(seen[.settled], "Running")
        XCTAssertEqual(lab.controller.phase, .ready)
        XCTAssertFalse(lab.controller.showsReadyTip)
    }

    func testTheClockOfTheRehearsalDrivesTheHomePage() {
        let lab = SetupRehearsal()
        lab.jump(to: .agent)
        lab.pause()
        let controller = lab.controller
        XCTAssertEqual(controller.now, lab.now)
        let started = controller.setup?.startedAt
        XCTAssertEqual(started.map { lab.now.timeIntervalSince($0) } ?? 0, SetupRehearsal.Scene.agent.time - SetupRehearsal.began, accuracy: 0.01)
        XCTAssertFalse(controller.readyCelebrated)
        controller.readyCelebrated = true
        XCTAssertTrue(lab.celebrated)
        XCTAssertFalse(UserDefaults.standard.bool(forKey: HarnessController.readyCelebratedKey) && !HarnessController.shared.readyCelebrated)
    }

    func testTheLabStaysOutOfTheSidebarAndTheSearchUnlessAsked() {
        let defaults = UserDefaults.standard
        let before = defaults.object(forKey: Section.developerPagesKey)
        defer { defaults.set(before, forKey: Section.developerPagesKey) }
        defaults.set(false, forKey: Section.developerPagesKey)
        XCTAssertFalse(Section.groups.flatMap(\.1).contains(.setupLab))
        defaults.set(true, forKey: Section.developerPagesKey)
        XCTAssertEqual(Section.groups.first { $0.1.contains(.setupLab) }?.0, "Developer")
        XCTAssertFalse(SettingsSearch.entries.contains { $0.section == .setupLab })
        XCTAssertEqual(Section(rawValue: "setupLab"), .setupLab)
    }
}
