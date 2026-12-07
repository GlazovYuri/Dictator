import AppKit
import LoomCompiler
import LoomCore
import LoomUI
import XCTest
@testable import AgentHarnessApp

@MainActor
final class DictatorLoomHostTests: XCTestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()
        try SettingsPagesTests.prepareAssets()
        SettingsTheme.apply()
        DictatorLoomCatalog.clearCache()
    }

    func testPreludeCompilesWithSampleScreenAndEmitsEvents() throws {
        let prelude = try DictatorLoomCatalog.preludeSource()
        let source = """
        state title = "Dictator"
        state enabled = false

        SettingsPage {
            PageHeader(icon: "icon:sparkles:violet", title: title, subtitle: "Loom host smoke test")
            SectionCaption(text: "CONTROLS")
            SettingsCard {
                SettingsRow(icon: "icon:checkmark.circle.fill:mint", title: "Auto Mode", subtitle: "Runs automatically") {
                    Toggle(value: enabled).onTap { emit("toggle", !enabled) }.accessibilityLabel("Auto Mode").id("auto")
                }
                RowDivider()
                SettingsRow(title: "Action", subtitle: "Trigger host callback") {
                    PrimaryButton(title: "Run").onTap { emit("run", title) }.id("run")
                }
            }
            SectionNote(text: "Rendered via LoomView.")
        }
        """

        let document = try LoomCompiler.compile(source, prelude: prelude, libraries: nil, trust: .app)
        let context = DictatorLoomTheme.context()
        let view = LoomView(
            document: document,
            context: context,
            initialState: ["title": .string("Dictator"), "enabled": .bool(false)],
            frame: NSMakeRect(0, 0, 720, 500),
            trust: .app
        )

        var emitted: [(String, [Value])] = []
        view.onEmit = { event, args in
            emitted.append((event, args))
        }

        view.layoutSubtreeIfNeeded()
        view.updateNow()

        view.runtime.set("title", .string("Updated"))
        view.runtime.set("enabled", .bool(true))
        view.updateNow()

        XCTAssertEqual(view.runtime.value(of: "title"), .string("Updated"))
        XCTAssertEqual(view.runtime.value(of: "enabled"), .bool(true))
        XCTAssertTrue(emitted.isEmpty)

        view.update(theme: DictatorLoomTheme.context())
    }

    func testThemeResolvesDictatorIconTokens() {
        let context = DictatorLoomTheme.context()
        XCTAssertNotNil(context.theme.images?("icon:sparkles:violet"))
        XCTAssertNotNil(context.theme.images?("mark:checkmark.circle.fill:mint"))
        XCTAssertNotNil(context.theme.images?("disclosure"))
        XCTAssertEqual(context.localize("section.updates"), L10n.tr("section.updates"))
        XCTAssertTrue(context.nativeControls.contains(.textField))
    }

    func testNativeSecureTextFieldCreatesNSSecureTextField() throws {
        let prelude = try DictatorLoomCatalog.preludeSource()
        let source = """
        state secret = ""
        state plain = ""
        VStack(spacing: 8) {
            TextField("Secret", text: $secret).secure().id("sec")
            TextField("Plain", text: $plain).id("plain")
        }
        """
        let document = try LoomCompiler.compile(source, prelude: prelude, libraries: nil, trust: .app)
        let context = DictatorLoomTheme.context()
        let view = LoomView(
            document: document,
            context: context,
            initialState: [:],
            frame: NSMakeRect(0, 0, 400, 120),
            trust: .app
        )
        view.layoutSubtreeIfNeeded()
        view.updateNow()

        let fields = view.subviews.compactMap { $0 as? NSTextField }
        XCTAssertEqual(fields.count, 2)
        XCTAssertEqual(fields.filter { $0 is NSSecureTextField }.count, 1)
    }

    func testLoomPagesResolveLocalizedStringsInsteadOfRawKeys() throws {
        let controller = HarnessController.preview(SettingsPagesTests.states[2].1)
        let page = UpdatesLoomPage(controller: controller, invalidate: {})
        let pageView = try DictatorLoomPageView(page: page, frame: NSMakeRect(0, 0, 720, 600))
        pageView.layoutSubtreeIfNeeded()
        pageView.loomView.updateNow()

        var texts: [String] = []
        func collect(_ element: Element) {
            if !element.style.text.isEmpty {
                texts.append(element.style.text)
            }
            for child in element.children {
                collect(child)
            }
        }
        collect(pageView.loomView.runtime.root)

        XCTAssertTrue(texts.contains(L10n.tr("section.updates")), "Expected localized Updates title, got: \(texts)")
        XCTAssertFalse(texts.contains("section.updates"), "Raw localization key leaked into UI: \(texts)")
        XCTAssertFalse(texts.contains("updatesPage.agent.and.app.updates.kept.up.to"), "Raw localization key leaked into UI: \(texts)")
    }
}
