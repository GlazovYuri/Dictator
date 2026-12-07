import AppKit
import HarnessCore
import LoomCore
@_spi(LoomTools) import LoomUI
import XCTest
@testable import AgentHarnessApp

@MainActor
final class SettingsSidebarLoomTests: XCTestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()
        try SettingsPagesTests.prepareAssets()
        SettingsTheme.apply()
        DictatorLoomCatalog.clearCache()
    }

    private func previewState(named name: String) throws -> HarnessController.PreviewState {
        try XCTUnwrap(SettingsPagesTests.states.first { $0.0 == name }?.1, "Missing preview state \(name)")
    }

    private func findElement(id: String, in root: Element) -> Element? {
        if root.style.id == id {
            return root
        }
        for child in root.children {
            if let found = findElement(id: id, in: child) {
                return found
            }
        }
        return nil
    }

    private func findElement(id: String, in view: SettingsSidebarLoomView) -> Element? {
        findElement(id: id, in: view.loomView.runtime.root)
    }

    // MARK: - Compilation

    func testSettingsSidebarDocumentCompiles() throws {
        let document = try DictatorLoomCatalog.document(id: "settings_sidebar")
        XCTAssertFalse(document.nodes.isEmpty)

        let slots = Set(document.state.map(\.name))
        let expectedSlots: Set<String> = [
            "query",
            "emptySearchText",
            "groups",
            "searchResults",
            "monochrome",
            "hoveredRowID",
            "statusTitle",
            "statusSubtitle",
            "statusColorKind",
            "statusSymbol",
            "statusBusy",
            "statusLabel",
            "statusCanOpen",
            "statusHint",
            "statusHovered"
        ]
        XCTAssertTrue(
            expectedSlots.isSubset(of: slots),
            "Missing settings_sidebar slots: \(expectedSlots.subtracting(slots))"
        )
    }

    // MARK: - Grouped Sections, Badges & Selection

    func testSettingsSidebarRendersGroupedSectionsBadgesAndSelection() throws {
        let view = SettingsSidebarLoomView(frame: NSMakeRect(0, 0, SettingsSidebarLoomView.width, 640))
        XCTAssertEqual(view.loomView.backgroundToken, "clear")
        XCTAssertFalse(view.loomView.passesThroughUnpainted)
        XCTAssertFalse(view.isOpaque)

        var selectedSections: [Section] = []
        view.onSelectSection = { selectedSections.append($0) }

        let badges: [Section: Int] = [
            .overview: 2,
            .secrets: 3,
            .updates: 1
        ]
        var state = SettingsSidebarLoomView.State(
            query: "",
            selected: .overview,
            groups: SettingsSidebarLoomView.makeGroups(selected: .overview, badges: badges),
            searchResults: [],
            status: SettingsSidebarLoomView.Status(
                title: "Ready",
                subtitle: "Telegram connected",
                colorKind: "mint",
                symbol: "stop.fill",
                busy: false,
                label: "Stop the agent",
                canOpen: true
            )
        )
        view.update(state)
        view.layoutSubtreeIfNeeded()
        view.loomView.updateNow()

        guard case let .list(groupValues)? = view.loomView.runtime.value(of: "groups") else {
            return XCTFail("Expected groups list in runtime state")
        }
        XCTAssertEqual(groupValues.count, state.groups.count)

        XCTAssertNotNil(view.loomView.findTappable("sidebar-section-overview"))
        XCTAssertNotNil(view.loomView.findTappable("sidebar-section-dictation"))
        XCTAssertNotNil(view.loomView.findTappable("sidebar-section-model"))
        XCTAssertNotNil(view.loomView.findTappable("sidebar-section-secrets"))
        XCTAssertNotNil(view.loomView.findTappable("sidebar-section-updates"))
        XCTAssertNil(findElement(id: "sidebar-no-results", in: view))

        XCTAssertNotNil(findElement(id: "sidebar-badge-overview", in: view))
        XCTAssertNotNil(findElement(id: "sidebar-badge-secrets", in: view))
        XCTAssertNotNil(findElement(id: "sidebar-badge-updates", in: view))
        XCTAssertNil(findElement(id: "sidebar-badge-model", in: view))

        let telegramRow = try XCTUnwrap(view.loomView.findTappable("sidebar-section-telegram"))
        view.loomView.tap(telegramRow)
        XCTAssertEqual(selectedSections, [.telegram])

        // Updating state.selected reconciles selected flag and selected/unselected icons.
        state.selected = .model
        view.update(state)
        view.loomView.updateNow()

        guard case let .list(updatedGroups)? = view.loomView.runtime.value(of: "groups") else {
            return XCTFail("Expected updated groups list")
        }
        var foundOverviewSelected: Bool?
        var foundOverviewIcon: String?
        var foundModelSelected: Bool?
        var foundModelIcon: String?
        for groupValue in updatedGroups {
            guard case let .record(groupRecord) = groupValue,
                  case let .list(items)? = groupRecord.dictionary["items"] else { continue }
            for itemValue in items {
                guard case let .record(item) = itemValue,
                      case let .string(id)? = item.dictionary["id"] else { continue }
                if id == Section.overview.rawValue {
                    if case let .bool(selected)? = item.dictionary["selected"] {
                        foundOverviewSelected = selected
                    }
                    foundOverviewIcon = item.dictionary["icon"]?.asString
                } else if id == Section.model.rawValue {
                    if case let .bool(selected)? = item.dictionary["selected"] {
                        foundModelSelected = selected
                    }
                    foundModelIcon = item.dictionary["icon"]?.asString
                }
            }
        }
        XCTAssertEqual(foundOverviewSelected, false)
        XCTAssertEqual(foundOverviewIcon, SettingsSidebarLoomView.iconName(for: .overview, selected: false))
        XCTAssertEqual(foundModelSelected, true)
        XCTAssertEqual(foundModelIcon, SettingsSidebarLoomView.iconName(for: .model, selected: true))
    }

    // MARK: - Search Filtering & Result Emission

    func testSettingsSidebarSearchFilteringResultEmissionAndClear() throws {
        let view = SettingsSidebarLoomView(frame: NSMakeRect(0, 0, SettingsSidebarLoomView.width, 640))
        var opened: [(Section, String?)] = []
        var queries: [String] = []
        view.onOpenSearchResult = { section, focus in
            opened.append((section, focus))
        }
        view.onSearchChange = { query in
            queries.append(query)
        }

        let results = SettingsSidebarLoomView.makeSearchResults(for: "telegram", setupDone: true)
        XCTAssertFalse(results.isEmpty)
        let focusedResult = try XCTUnwrap(results.first { $0.focus != nil })

        let state = SettingsSidebarLoomView.State(
            query: "telegram",
            selected: .overview,
            groups: SettingsSidebarLoomView.makeGroups(selected: .overview),
            searchResults: results,
            status: SettingsSidebarLoomView.Status(title: "Ready", subtitle: "Telegram connected", colorKind: "mint")
        )
        view.update(state)
        view.layoutSubtreeIfNeeded()
        view.loomView.updateNow()

        XCTAssertNil(view.loomView.findTappable("sidebar-section-overview"), "grouped sections hide while searching")
        XCTAssertNil(findElement(id: "sidebar-no-results", in: view))

        let resultRow = try XCTUnwrap(view.loomView.findTappable("sidebar-result-\(focusedResult.id)"))
        view.loomView.tap(resultRow)
        XCTAssertEqual(opened.count, 1)
        XCTAssertEqual(opened.first?.0, focusedResult.section)
        XCTAssertEqual(opened.first?.1, focusedResult.focus)

        // Pressing Return emits submitSearch which opens the first search result.
        view.loomView.onEmit?("submitSearch", [])
        XCTAssertEqual(opened.count, 2)
        XCTAssertEqual(opened.last?.0, results.first?.section)
        XCTAssertEqual(opened.last?.1, results.first?.focus)

        // Tapping clear button resets query and notifies onSearchChange("").
        let clearButton = try XCTUnwrap(view.loomView.findTappable("sidebar-search-clear"))
        view.loomView.tap(clearButton)
        XCTAssertEqual(view.loomView.runtime.value(of: "query"), .string(""))
        XCTAssertEqual(queries.last, "")
    }

    func testSettingsSidebarEmptySearchState() throws {
        let view = SettingsSidebarLoomView(frame: NSMakeRect(0, 0, SettingsSidebarLoomView.width, 640))
        var opened: [(Section, String?)] = []
        view.onOpenSearchResult = { opened.append(($0, $1)) }

        let state = SettingsSidebarLoomView.State(
            query: "zzzz-no-match",
            selected: .overview,
            groups: SettingsSidebarLoomView.makeGroups(selected: .overview),
            searchResults: [],
            status: SettingsSidebarLoomView.Status(title: "Stopped", subtitle: "Telegram not connected", colorKind: "gray")
        )
        view.update(state)
        view.layoutSubtreeIfNeeded()
        view.loomView.updateNow()

        XCTAssertNotNil(findElement(id: "sidebar-no-results", in: view))
        XCTAssertEqual(
            view.loomView.runtime.value(of: "emptySearchText"),
            .string(L10n.tr("settingsWindow.no.settings.match", L10n.argument("zzzz-no-match")))
        )
        XCTAssertNil(view.loomView.findTappable("sidebar-section-overview"))

        view.loomView.onEmit?("submitSearch", [])
        XCTAssertTrue(opened.isEmpty, "submitSearch does nothing when searchResults is empty")
    }

    // MARK: - Status Card

    func testSettingsSidebarStatusCardUpdatesAndActionEmission() throws {
        let view = SettingsSidebarLoomView(frame: NSMakeRect(0, 0, SettingsSidebarLoomView.width, 640))
        var actionCount = 0
        var openCount = 0
        view.onStatusAction = { actionCount += 1 }
        view.onOpenStatus = { openCount += 1 }

        // First-run (unpaired): cannot open status, no action button.
        let firstRunController = HarnessController.preview(try previewState(named: "first-run"))
        let firstRunStatus = SettingsSidebarLoomView.makeStatus(for: firstRunController)
        XCTAssertFalse(firstRunStatus.canOpen)
        XCTAssertNil(firstRunStatus.symbol)

        view.update(SettingsSidebarLoomView.State(
            selected: .overview,
            groups: SettingsSidebarLoomView.makeGroups(selected: .overview),
            status: firstRunStatus
        ))
        view.layoutSubtreeIfNeeded()
        view.loomView.updateNow()

        XCTAssertNil(view.loomView.findTappable("sidebar-status-action"))
        view.loomView.onEmit?("openStatus", [])
        XCTAssertEqual(openCount, 0, "openStatus must be ignored when statusCanOpen is false")

        // Ready (paired & running): can open status, stop button present.
        var readyPreview = try previewState(named: "ready")
        readyPreview.running = true
        let readyController = HarnessController.preview(readyPreview)
        let readyStatus = SettingsSidebarLoomView.makeStatus(for: readyController)
        XCTAssertTrue(readyStatus.canOpen)
        XCTAssertEqual(readyStatus.symbol, "stop.fill")
        XCTAssertEqual(readyStatus.colorKind, "mint")
        XCTAssertFalse(readyStatus.busy)

        view.update(SettingsSidebarLoomView.State(
            selected: .overview,
            groups: SettingsSidebarLoomView.makeGroups(selected: .overview),
            status: readyStatus
        ))
        view.layoutSubtreeIfNeeded()
        view.loomView.updateNow()

        XCTAssertNotNil(findElement(id: "sidebar-status-dot", in: view))
        XCTAssertNil(findElement(id: "sidebar-status-spinner", in: view))

        let actionButton = try XCTUnwrap(view.loomView.findTappable("sidebar-status-action"))
        view.loomView.tap(actionButton)
        XCTAssertEqual(actionCount, 1)

        let openButton = try XCTUnwrap(view.loomView.findTappable("sidebar-status-open"))
        view.loomView.tap(openButton)
        XCTAssertEqual(openCount, 1)

        // Busy state swaps dot for Spinner.
        var busyStatus = readyStatus
        busyStatus.busy = true
        busyStatus.symbol = nil
        view.update(SettingsSidebarLoomView.State(
            selected: .overview,
            groups: SettingsSidebarLoomView.makeGroups(selected: .overview),
            status: busyStatus
        ))
        view.layoutSubtreeIfNeeded()
        view.loomView.updateNow()

        XCTAssertNotNil(findElement(id: "sidebar-status-spinner", in: view))
        XCTAssertNil(findElement(id: "sidebar-status-dot", in: view))
        XCTAssertNil(view.loomView.findTappable("sidebar-status-action"))

        // Setup-failed preview variant renders cleanly.
        let failedController = HarnessController.preview(try previewState(named: "setup-failed"))
        let failedStatus = SettingsSidebarLoomView.makeStatus(for: failedController)
        view.update(SettingsSidebarLoomView.State(
            selected: .overview,
            groups: SettingsSidebarLoomView.makeGroups(selected: .overview),
            status: failedStatus
        ))
        view.loomView.updateNow()
        XCTAssertEqual(view.loomView.runtime.value(of: "statusTitle"), .string(failedStatus.title))
    }

    // MARK: - Focus & Theme

    func testSettingsSidebarFocusSearchAndThemeUpdate() throws {
        let host = NSWindow(
            contentRect: NSMakeRect(0, 0, SettingsSidebarLoomView.width, 640),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        let view = SettingsSidebarLoomView(frame: NSMakeRect(0, 0, SettingsSidebarLoomView.width, 640))
        host.contentView = view
        view.update(SettingsSidebarLoomView.State(
            selected: .overview,
            groups: SettingsSidebarLoomView.makeGroups(selected: .overview),
            status: SettingsSidebarLoomView.Status(title: "Ready", subtitle: "Telegram connected", colorKind: "mint")
        ))
        view.layoutSubtreeIfNeeded()
        view.loomView.updateNow()

        let field = try XCTUnwrap(view.searchField, "search NSTextField should be materialized inside LoomView")
        XCTAssertTrue(field.isEditable)

        view.focusSearch()
        let firstResponder = host.firstResponder
        let focusedField = (firstResponder === field) || ((firstResponder as? NSTextView)?.delegate as? NSTextField === field)
        XCTAssertTrue(focusedField, "focusSearch() should focus the search NSTextField")

        view.updateTheme()
        XCTAssertEqual(view.loomView.backgroundToken, "clear")
        XCTAssertNotNil(view.loomView.theme.images?(SettingsSidebarLoomView.iconName(for: .overview, selected: false)))
        XCTAssertNotNil(view.loomView.theme.images?(SettingsSidebarLoomView.iconName(for: .overview, selected: true)))
    }
}
