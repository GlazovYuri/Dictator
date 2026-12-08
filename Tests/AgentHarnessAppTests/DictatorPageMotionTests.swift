import AppKit
import LoomCore
import LoomUI
import XCTest
@testable import AgentHarnessApp
@testable import HarnessCore

@MainActor
final class DictatorPageMotionTests: XCTestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()
        try SettingsPagesTests.prepareAssets()
        SettingsTheme.apply()
        DictatorLoomCatalog.clearCache()
    }

    private func secretsPage() throws -> DictatorLoomPageView {
        let page = SecretsLoomPage(controller: HarnessController.preview(), invalidate: {})
        let view = try DictatorLoomPageView(page: page, frame: NSMakeRect(0, 0, 720, 600))
        view.layoutSubtreeIfNeeded()
        view.loomView.updateNow()
        return view
    }

    func testPageExposesContentAndRenderedHeaderIcon() throws {
        let view = try secretsPage()
        let loom = view.loomView
        let content = try XCTUnwrap(loom.element(id: DictatorPageMotion.contentID))
        XCTAssertGreaterThan(content.layoutChildren.count, 2)
        let (_, icon) = try XCTUnwrap(DictatorPageMotion.headerIcon(of: view))
        XCTAssertEqual(icon.style.image, "icon:key.fill:amber")
        XCTAssertNotNil(icon.renderObject as? CALayer)
        XCTAssertNotNil(DictatorLoomTheme.image(named: icon.style.image))
        XCTAssertEqual(loom.absoluteFrame(icon).size, NSMakeSize(28, 28))
    }

    func testMotionIsNoOpWithoutWindow() throws {
        let view = try secretsPage()
        let root = NSView(frame: NSMakeRect(0, 0, 900, 600))
        root.wantsLayer = true
        root.addSubview(view)
        XCTAssertNil(DictatorPageMotion.capture(view.frame, in: root))
        XCTAssertFalse(DictatorPageMotion.cascade(view, from: 14))
        DictatorPageMotion.flyIcon(in: root, from: NSMakeRect(10, 10, 26, 26), to: view)
        XCTAssertTrue(root.layer?.sublayers?.allSatisfy { $0.delegate is NSView } ?? true)
        let (_, icon) = try XCTUnwrap(DictatorPageMotion.headerIcon(of: view))
        XCTAssertNil((icon.renderObject as? CALayer)?.animationKeys())
    }

    func testHostedViewsWithoutLoomHaveNoHeaderIcon() {
        XCTAssertNil(DictatorPageMotion.headerIcon(of: NSView()))
        XCTAssertNil(DictatorPageMotion.headerIcon(of: nil))
    }
}
