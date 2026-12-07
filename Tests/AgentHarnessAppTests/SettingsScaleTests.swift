import AppKit
import XCTest
@testable import AgentHarnessApp

@MainActor
final class SettingsScaleTests: XCTestCase {
    private var saved: CGFloat = 2

    override func setUpWithError() throws {
        try super.setUpWithError()
        try SettingsPagesTests.prepareAssets()
        saved = SettingsTheme.backingScale
    }

    override func tearDown() {
        _ = SettingsTheme.updateScale(saved == 2 ? 1 : 2)
        _ = SettingsTheme.updateScale(saved)
        super.tearDown()
    }

    func testAOneXScreenGetsOneXIconsThatAreDrawnAtTheirSize() throws {
        XCTAssertTrue(SettingsTheme.updateScale(2) || SettingsTheme.backingScale == 2)
        let retina = try XCTUnwrap(SettingsTheme.icon("mic.fill", .systemBlue))
        XCTAssertEqual(CGFloat(retina.width), SettingsTheme.iconSize * 2)
        XCTAssertTrue(SettingsTheme.updateScale(1))
        XCTAssertFalse(SettingsTheme.updateScale(1))
        XCTAssertFalse(SettingsTheme.updateScale(nil))
        XCTAssertFalse(SettingsTheme.updateScale(0.5))
        XCTAssertEqual(SettingsTheme.backingScale, 1)
        let plain = try XCTUnwrap(SettingsTheme.icon("mic.fill", .systemBlue))
        XCTAssertEqual(CGFloat(plain.width), SettingsTheme.iconSize, "the icon cache is cleared when the scale changes")
        XCTAssertEqual(CGFloat(plain.height), SettingsTheme.iconSize)
        let theme = DictatorLoomTheme.theme()
        XCTAssertEqual(theme.imageScale, 1)
    }
}
