import XCTest

@MainActor
final class ScreenshotTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    private func captureScreen(arg: String, name: String) {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", arg]
        app.launch()
        // Wait for SceneKit 3D USDZ models & SwiftUI layout to render cleanly
        sleep(5)
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        app.terminate()
    }

    func testCapture01Home() {
        captureScreen(arg: "-screen-home", name: "01-home")
    }

    func testCapture02Armory() {
        captureScreen(arg: "-screen-armory", name: "02-armory")
    }

    func testCapture03CombatHUD() {
        captureScreen(arg: "-screen-combat", name: "03-combat-hud")
    }

    func testCapture04BossWave() {
        captureScreen(arg: "-screen-boss", name: "04-boss-wave")
    }

    func testCapture05SquadTag() {
        captureScreen(arg: "-screen-squad", name: "05-squad-tag")
    }

    func testCapture06Victory() {
        captureScreen(arg: "-screen-victory", name: "06-victory")
    }
}
