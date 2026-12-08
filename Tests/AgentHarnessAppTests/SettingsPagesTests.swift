import AppKit
import HarnessCore
import LoomCore
import XCTest
@testable import AgentHarnessApp

@MainActor
final class SettingsPagesTests: XCTestCase {
    static func setupInProgress() -> SetupProgress {
        let now = Date()
        var setup = SetupProgress(at: now.addingTimeInterval(-150))
        setup.finish(.download, at: now.addingTimeInterval(-105))
        setup.finish(.unpack, at: now.addingTimeInterval(-97))
        setup.begin(.boot, at: now.addingTimeInterval(-97))
        setup.apply(guestLine: "provision: packages ready", at: now.addingTimeInterval(-47))
        setup.apply(guestLine: "provision: installing the agent (v0.23.0)", at: now.addingTimeInterval(-46))
        setup.apply(guestLine: "provision: installing opencode", at: now.addingTimeInterval(-46))
        setup.apply(guestLine: "plugin memory: installing Hindsight", at: now.addingTimeInterval(-40))
        setup.apply(guestLine: "plugin toolbox: installing system packages", at: now.addingTimeInterval(-30))
        setup.apply(guestLine: "provision: agent: Installing dependencies (hash-verified via uv.lock)", at: now.addingTimeInterval(-10))
        return setup
    }

    static let states: [(String, HarnessController.PreviewState)] = {
        var firstRun = HarnessController.PreviewState()
        firstRun.phase = .provisioning
        firstRun.setup = setupInProgress()
        firstRun.progress = 0.35
        var paired = firstRun
        paired.paired = true
        paired.hasModelKey = true
        paired.provider = "chatgpt"
        paired.providerTitle = "ChatGPT"
        paired.model = "gpt-6-astra"
        var ready = paired
        ready.phase = .ready
        ready.setup = nil
        ready.progress = nil
        ready.provisioned = true
        ready.telegramConnected = true
        ready.installedPlugins = ["toolbox", "memory"]
        ready.requestsToday = 42
        var justSetUp = ready
        justSetUp.readyTip = true
        var failed = paired
        failed.phase = .failed
        var stopped = setupInProgress()
        stopped.failSetup("couldn't download the agent installer from raw.githubusercontent.com. If GitHub is blocked on this network, turn on a VPN that covers the whole Mac")
        failed.setup = stopped
        return [("first-run", firstRun), ("setting-up", paired), ("ready", ready), ("just-set-up", justSetUp), ("setup-failed", failed)]
    }()

    override func setUpWithError() throws {
        try super.setUpWithError()
        try SettingsPagesTests.prepareAssets()
    }

    static func prepareAssets() throws {
        _ = NSApplication.shared
        SettingsTheme.apply()
    }

    override func tearDown() {
        SettingsSections.override = nil
        super.tearDown()
    }

    func testEveryLoomPageBuildsInEveryKeyState() throws {
        let sections: [Section] = [
            .overview, .dictation, .plugins, .model, .computer,
            .telegram, .mac, .secrets, .memory, .updates, .setupLab
        ]
        for open in [false, true] {
            SettingsSections.override = open
            for (stateName, preview) in SettingsPagesTests.states {
                let controller = HarnessController.preview(preview)
                let rehearsal = SetupRehearsal()
                for section in sections {
                    let page = try XCTUnwrap(
                        DictatorLoomPages.makePage(
                            for: section,
                            controller: controller,
                            homeState: HomePageState(),
                            pluginsState: PluginsPageState(),
                            dictationState: DictationPageState(),
                            memoryState: MemoryPageState(),
                            modelState: ModelPageState(),
                            telegramState: TelegramPageState(),
                            telegramActivity: TelegramActivityFeed(url: URL(fileURLWithPath: "/nonexistent/telegram-actions.log")),
                            computerState: ComputerPageState(),
                            setupRehearsal: section == .setupLab ? rehearsal : nil,
                            openSection: { _, _ in },
                            invalidate: {}
                        ),
                        "\(section) \(stateName) open \(open)"
                    )
                    let state = page.makeState()
                    XCTAssertFalse(state.isEmpty, "\(section) \(stateName) open \(open)")
                    let document = try DictatorLoomCatalog.document(id: page.screenID)
                    XCTAssertFalse(document.state.isEmpty, "\(page.screenID)")
                }
            }
        }
    }

    func testPickerLoomPanelFiltersAndChooses() throws {
        var chosen: [String] = []
        let copy = PickerLoomPanel.Copy(
            searchPlaceholder: "Search models",
            emptyTitle: "No models found",
            emptySubtitle: "Try a different model or provider name."
        )
        let panel = PickerLoomPanel(
            title: "Model",
            options: ["saved/model", "openai/gpt-5-mini", "anthropic/claude-sonnet-5.5", "openai/gpt-5-mini"].map { .init(id: $0, title: $0) },
            selectedID: "saved/model",
            copy: copy
        ) { chosen.append($0) }
        XCTAssertEqual(panel.results.map(\.id), ["saved/model", "openai/gpt-5-mini", "anthropic/claude-sonnet-5.5"])
        panel.filter("  MINI OpenAI  ")
        XCTAssertEqual(panel.results.map(\.id), ["openai/gpt-5-mini"])
        XCTAssertTrue(panel.activateHighlighted())
        XCTAssertEqual(chosen, ["openai/gpt-5-mini"])
        XCTAssertEqual(SettingsTheme.inset(PickerLoomPanel.width), 20)
        XCTAssertEqual(SettingsTheme.inset(SettingsTheme.contentWidth + 400), 200)
    }

    func testCalendarConnectionsBeforeStartingTheVMWithAndWithoutGoogleConfiguration() throws {
        let controller = HarnessController.preview(SettingsPagesTests.states[0].1)
        XCTAssertFalse(controller.isRunning)
        let client = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: client) }
        let integrations = Integrations(url: nil, journal: Journal(url: nil), googleConfigured: {
            GoogleOAuthClient.load(file: nil, bundledFile: nil, environment: ["DICTATOR_GOOGLE_OAUTH_CLIENT_FILE": client.path]) != nil
        })
        for configured in [false, true] {
            if configured { try Data(#"{"installed":{"client_id":"test","client_secret":"test"}}"#.utf8).write(to: client) }
            controller.integrations = integrations.all
            for tab in [PluginsPageState.Tab.apps, .services] {
                let state = PluginsPageState()
                state.tab = tab
                state.query = "Calendar"
                let page = PluginsLoomPage(controller: controller, state: state, openSection: { _ in }, invalidate: {})
                let snapshot = page.makeState()
                var ids: [String] = []
                if case let .list(categories)? = snapshot["serviceCategories"] {
                    for category in categories {
                        if case let .record(catRec) = category, case let .list(rows)? = catRec.dictionary["items"] {
                            for row in rows {
                                if case let .record(rowRec) = row, case let .string(id)? = rowRec.dictionary["itemId"] {
                                    ids.append(id)
                                }
                            }
                        }
                    }
                }
                if case let .list(rows)? = snapshot["appsMacApps"] {
                    for row in rows {
                        if case let .record(rowRec) = row, case let .string(id)? = rowRec.dictionary["itemId"] {
                            ids.append(id)
                        }
                    }
                }
                XCTAssertEqual(ids.filter { $0 == "googlecalendar" }.count, configured ? 1 : 0)
                XCTAssertEqual(ids.filter { $0 == "maccalendar" }.count, 1)
            }
        }
    }

    func testComputerCardsCollapseToTheirHeaderRow() {
        let controller = HarnessController.preview(SettingsPagesTests.states[2].1)
        controller.computerTab = .overview
        SettingsSections.override = false
        let collapsed = ComputerLoomPage(controller: controller, state: ComputerPageState(), invalidate: {}).makeState()
        XCTAssertEqual(collapsed["vmOpen"], .bool(false))
        XCTAssertEqual(collapsed["consoleOpen"], .bool(false))
        XCTAssertEqual(collapsed["softwareOpen"], .bool(false))
        SettingsSections.override = true
        let expanded = ComputerLoomPage(controller: controller, state: ComputerPageState(), invalidate: {}).makeState()
        XCTAssertEqual(expanded["vmOpen"], .bool(true))
        XCTAssertEqual(expanded["consoleOpen"], .bool(true))
        XCTAssertEqual(expanded["softwareOpen"], .bool(true))
    }

    func testHomeFollowsSetup() {
        let firstRun = HarnessController.preview(SettingsPagesTests.states[0].1)
        let firstState = HomeLoomPage(controller: firstRun, state: HomePageState(), openSection: { _, _ in }, invalidate: {}).makeState()
        XCTAssertEqual(firstState["showJourney"], .bool(true))
        XCTAssertEqual(firstState["showStats"], .bool(false))
        XCTAssertEqual(firstState["showPresence"], .bool(false))

        let ready = HarnessController.preview(SettingsPagesTests.states[2].1)
        let state = HomePageState()
        state.detects = false
        let readyState = HomeLoomPage(controller: ready, state: state, openSection: { _, _ in }, invalidate: {}).makeState()
        XCTAssertEqual(readyState["showStats"], .bool(true))
        XCTAssertEqual(readyState["showPresence"], .bool(true))
        XCTAssertEqual(readyState["showJourney"], .bool(false))
    }

    func testUpdatesHaveTheirOwnPage() {
        let controller = HarnessController.preview(SettingsPagesTests.states[2].1)
        SettingsSections.override = true
        let openState = UpdatesLoomPage(controller: controller, invalidate: {}).makeState()
        XCTAssertEqual(openState["agentOpen"], .bool(true))
        XCTAssertEqual(openState["appOpen"], .bool(true))

        SettingsSections.override = false
        let closedState = UpdatesLoomPage(controller: controller, invalidate: {}).makeState()
        XCTAssertEqual(closedState["agentOpen"], .bool(false))
        XCTAssertEqual(closedState["appOpen"], .bool(false))
        XCTAssertEqual(Section.groups.first { $0.1.contains(.updates) }?.0, "Other")
        XCTAssertNotNil(SettingsSearch.entries.first { $0.section == .updates })
    }

    func testEveryLogoDrawsAsANativeTile() {
        for id in BrandMarks.slugs.keys.sorted() + BrandMarks.fallbacks.sorted() {
            let style = AppStyle.of(id)
            let tile = SettingsTheme.brand(id, style.symbol, style.color)
            XCTAssertNotNil(tile, id)
            XCTAssertEqual(tile?.width, Int(SettingsTheme.iconSize * 2), id)
        }
    }
}
